; build_schematics.il - Build full 8-bit 10 MS/s Asynchronous SAR ADC hierarchy in sar_adc_90nm
; Creates: bootstrapped_sh, strongarm_comp, cdac_array_8b, cdac_8b,
;          sar_logic_8b (veriloga+symbol), ideal_dac_8b (veriloga+symbol),
;          sar_adc_top, tb_sar_adc_top

procedure(sarStubWire(cv pt dx dy netName)
    let((p2 wObj)
        p2 = list(car(pt) + dx cadr(pt) + dy)
        wObj = car(schCreateWire(cv "draw" "full" list(pt p2) 0.0625 0.0625 0.0))
        when(wObj
            schCreateWireLabel(cv wObj p2 netName "lowerLeft" "R0" "stick" 0.05 nil)
        )
        p2
    )
)

procedure(sarPlaceInst(cv lib cell view instName xy rot props)
    let((master inst)
        master = dbOpenCellViewByType(lib cell view "" "r")
        unless(master
            error(sprintf(nil "Missing master %s/%s/%s" lib cell view))
        )
        inst = dbCreateInst(cv master instName xy rot)
        foreach(kv props
            let((k v vt)
                k = car(kv)
                v = cadr(kv)
                vt = if(length(kv) >= 3 caddr(kv) "string")
                dbReplaceProp(inst k vt v)
            )
        )
        inst
    )
)

procedure(sarGetPinCenter(inst termName)
    let((master term fig bb cx cy pt)
        master = inst~>master
        term = dbFindTermByName(master termName)
        unless(term
            error(sprintf(nil "Missing term %s on %s" termName master~>cellName))
        )
        fig = car(term~>pins)~>fig
        bb = fig~>bBox
        cx = 0.5 * (caar(bb) + caadr(bb))
        cy = 0.5 * (cadar(bb) + cadadr(bb))
        pt = dbTransformPoint(list(cx cy) inst~>transform)
        pt
    )
)

procedure(sarWirePin(cv inst termName dx dy netName)
    let((pt)
        pt = sarGetPinCenter(inst termName)
        sarStubWire(cv pt dx dy netName)
    )
)

procedure(sarAddPin(cv pinName dir xy)
    let((pinMaster)
        pinMaster = cond(
            (dir == "input"       dbOpenCellViewByType("basic" "ipin"  "symbol" "" "r"))
            (dir == "output"      dbOpenCellViewByType("basic" "opin"  "symbol" "" "r"))
            (t                    dbOpenCellViewByType("basic" "iopin" "symbol" "" "r"))
        )
        schCreatePin(cv pinMaster pinName dir nil xy "R0")
        sarStubWire(cv xy 0.25 0.0 pinName)
    )
)

procedure(sarCheckAndSave(cv label)
    let((res errs warns)
        res = schCheck(cv)
        errs = car(res)
        warns = cadr(res)
        dbSave(cv)
        printf("=== SCHCHECK %-20s errors=%d warnings=%d ===\n" label errs warns)
        dbClose(cv)
        list(errs warns)
    )
)

procedure(sarMakeSymbol(libName cellName inPins outPins ioPins)
    let((cv allLeft allRight maxN h w y idx p pinFig pRect pinObj termObj masterLbl instLbl selBox)
        cv = dbOpenCellViewByType(libName cellName "symbol" "schematicSymbol" "w")
        allLeft = append(inPins ioPins)
        allRight = outPins
        maxN = max(length(allLeft) length(allRight))
        if(maxN < 2 then maxN = 2)
        h = 0.25 * (maxN + 1)
        w = 2.0

        ; Symbol body
        dbCreateRect(cv list("device" "drawing") list(list(0.0 0.0) list(w h)))
        selBox = dbCreateRect(cv list("instance" "drawing") list(list(-0.25 -0.125) list(w + 0.25 h + 0.125)))
        dbCreateLabel(cv list("annotate" "drawing7") list(w/2.0 h+0.125) "[@cellName]" "centerCenter" "R0" "stick" 0.0625)
        dbCreateLabel(cv list("annotate" "drawing7") list(w/2.0 -0.125) "[@instanceName]" "centerCenter" "R0" "stick" 0.0625)

        idx = 1
        foreach(p allLeft
            y = h - 0.25 * idx
            let((dir)
                dir = if(member(p ioPins) "inputOutput" "input")
                dbCreateLine(cv list("device" "drawing") list(list(-0.25 y) list(0.0 y)))
                pinFig = dbCreateRect(cv list("pin" "drawing") list(list(-0.275 y-0.025) list(-0.225 y+0.025)))
                dbCreateLabel(cv list("pin" "drawing") list(0.0625 y) p "centerLeft" "R0" "stick" 0.05)
                termObj = dbCreateNet(cv p)
                termObj = dbCreateTerm(termObj p dir)
                dbCreatePin(termObj~>net pinFig nil termObj)
            )
            idx = idx + 1
        )
        idx = 1
        foreach(p allRight
            y = h - 0.25 * idx
            dbCreateLine(cv list("device" "drawing") list(list(w y) list(w+0.25 y)))
            pinFig = dbCreateRect(cv list("pin" "drawing") list(list(w+0.225 y-0.025) list(w+0.275 y+0.025)))
            dbCreateLabel(cv list("pin" "drawing") list(w-0.0625 y) p "centerRight" "R0" "stick" 0.05)
            termObj = dbCreateNet(cv p)
            termObj = dbCreateTerm(termObj p "output")
            dbCreatePin(termObj~>net pinFig nil termObj)
            idx = idx + 1
        )
        dbSave(cv)
        dbClose(cv)
    )
)

; Helper to add CMOS transistor row neatly
procedure(sarPlaceMos(cv isPmos name xy fw fingers l gNet dNet sNet bNet)
    let((cell wStr props inst)
        cell = if(isPmos "pmos1v" "nmos1v")
        wStr = sprintf(nil "%gu" fw * fingers)
        props = list(
            list("fw" sprintf(nil "%gu" fw))
            list("fingers" sprintf(nil "%d" fingers))
            list("w" wStr)
            list("l" l)
            list("m" "1")
        )
        inst = sarPlaceInst(cv "gpdk090" cell "symbol" name xy "R0" props)
        sarWirePin(cv inst "G" -0.25  0.0 gNet)
        sarWirePin(cv inst "D"  0.25  0.0 dNet)
        sarWirePin(cv inst "S"  0.25  0.0 sNet)
        sarWirePin(cv inst "B"  0.375 0.0 bNet)
        inst
    )
)

procedure(sarPlaceMim(cv name xy wUm lUm mVal pNet mNet)
    let((areaStr perimStr cVal cStr props inst)
        areaStr  = sprintf(nil "%.4fp" wUm * lUm)
        perimStr = sprintf(nil "%.4fu" 2.0 * (wUm + lUm))
        cVal     = wUm * lUm * 1.0 + 2.0 * (wUm + lUm) * 0.1
        cStr     = sprintf(nil "%.4ff" cVal)
        props = list(
            list("w" sprintf(nil "%.4fu" wUm))
            list("l" sprintf(nil "%.4fu" lUm))
            list("area" areaStr)
            list("perim" perimStr)
            list("c" cStr)
            list("m" sprintf(nil "%d" mVal))
        )
        inst = sarPlaceInst(cv "gpdk090" "mimcap" "symbol" name xy "R0" props)
        sarWirePin(cv inst "PLUS"  0.0  0.1875 pNet)
        sarWirePin(cv inst "MINUS" 0.0 -0.1875 mNet)
        inst
    )
)

let((libName cv logOut results vaDir)
    ddGetObj("gpdk090")
    libName = "sar_adc_90nm"
    vaDir = "/home/work/vlsi_workspace/sar_project/va"
    unless(ddGetObj(libName)
        let((newLib)
            newLib = ddCreateLib(libName "/home/work/vlsi_workspace/sar_adc_90nm")
            techBindTechFile(newLib "gpdk090")
        )
    )
    results = '()

    ; -------------------------------------------------------------------------
    ; 1. bootstrapped_sh (Dessouky-Kaiser / Abo-Gray constant-Vgs NMOS switch)
    ; -------------------------------------------------------------------------
    cv = dbOpenCellViewByType(libName "bootstrapped_sh" "schematic" "schematic" "w")
    sarAddPin(cv "VIN"  "inputOutput" list(-2.0 3.0))
    sarAddPin(cv "VOUT" "inputOutput" list(-2.0 2.5))
    sarAddPin(cv "CLK"  "input"       list(-2.0 2.0))
    sarAddPin(cv "VDD"  "inputOutput" list(-2.0 1.5))
    sarAddPin(cv "VSS"  "inputOutput" list(-2.0 1.0))

    ; Clock inverter: CLK -> CLKB
    sarPlaceMos(cv t   "MP_INV" list(0.0 3.0) 1.0 1 "100n" "CLK" "CLKB" "VDD" "VDD")
    sarPlaceMos(cv nil "MN_INV" list(0.0 1.5) 0.5 1 "100n" "CLK" "CLKB" "VSS" "VSS")

    ; Bootstrap capacitor Cboot = 501.7 fF (22.2u x 22.2u, m=1)
    sarPlaceMim(cv "C_BOOT" list(2.25 3.0) 22.2 22.2 1 "VT" "VB")

    ; Charging PMOS M1: VDD -> VT (body tied to VT)
    sarPlaceMos(cv t   "M1_CHG"     list(4.25 3.5) 2.0 1 "100n" "VG"   "VT"    "VDD" "VT")
    ; Bottom reset NMOS M2: VB -> VSS when CLKB=1
    sarPlaceMos(cv nil "M2_BRST"    list(4.25 2.0) 2.0 1 "100n" "CLKB" "VB"    "VSS" "VSS")
    ; Bottom input tracking NMOS M3: VB <-> VIN when VG high
    sarPlaceMos(cv nil "M3_VBIN"    list(4.25 0.5) 2.0 1 "100n" "VG"   "VB"    "VIN" "VSS")

    ; Bootstrapped pass PMOS M4: VT -> VG (body tied to VT, gate NG)
    sarPlaceMos(cv t   "M4_PASS"    list(6.75 3.5) 2.0 2 "100n" "NG"   "VG"    "VT"  "VT")
    ; Cascode pull-down M5 (shield) & M6 (CLKB)
    sarPlaceMos(cv nil "M5_SHLD"    list(6.75 2.0) 2.0 1 "100n" "VDD"  "VG"    "NINT" "VSS")
    sarPlaceMos(cv nil "M6_PD"      list(6.75 0.5) 2.0 1 "100n" "CLKB" "NINT"  "VSS"  "VSS")

    ; Self-timed gate control M9 (NMOS NG->VB), M10 (PMOS NG->VT), M_KICK (startup)
    sarPlaceMos(cv nil "M9_NGON"    list(9.25 3.5) 2.0 1 "100n" "VG"   "NG"    "VB"  "VSS")
    sarPlaceMos(cv t   "M10_NGOFF"  list(9.25 2.0) 0.3 1 "200n" "VG"   "NG"    "VT"  "VT")
    sarPlaceMos(cv nil "M_KICK"     list(9.25 0.5) 1.0 1 "100n" "CLK"  "VG"    "VDD" "VSS")

    ; Main sampling switch MN_SW (W = 16u, L = 100n, 4 fingers x 4u)
    sarPlaceMos(cv nil "MN_SW"      list(11.75 2.0) 4.0 4 "100n" "VG"  "VOUT"  "VIN" "VSS")

    results = cons(cons("bootstrapped_sh" sarCheckAndSave(cv "bootstrapped_sh")) results)
    sarMakeSymbol(libName "bootstrapped_sh" '("CLK") '() '("VIN" "VOUT" "VDD" "VSS"))

    ; -------------------------------------------------------------------------
    ; 2. strongarm_comp (Dynamic StrongARM latch comparator)
    ; -------------------------------------------------------------------------
    cv = dbOpenCellViewByType(libName "strongarm_comp" "schematic" "schematic" "w")
    sarAddPin(cv "VINP" "input"       list(-2.0 3.5))
    sarAddPin(cv "VINN" "input"       list(-2.0 3.0))
    sarAddPin(cv "CLK"  "input"       list(-2.0 2.5))
    sarAddPin(cv "OUTP" "output"      list(-2.0 2.0))
    sarAddPin(cv "OUTN" "output"      list(-2.0 1.5))
    sarAddPin(cv "VDD"  "inputOutput" list(-2.0 1.0))
    sarAddPin(cv "VSS"  "inputOutput" list(-2.0 0.5))

    ; Tail switch
    sarPlaceMos(cv nil "M_TAIL" list(0.5 0.5) 2.0 2 "100n" "CLK"  "TAIL" "VSS"  "VSS")
    ; Differential input pair (ABBA layout target: fw=2u, fingers=4 => W=8u, L=200n)
    sarPlaceMos(cv nil "M_IN1"  list(0.5 2.0) 2.0 4 "200n" "VINP" "DI_N" "TAIL" "VSS")
    sarPlaceMos(cv nil "M_IN2"  list(3.0 2.0) 2.0 4 "200n" "VINN" "DI_P" "TAIL" "VSS")
    ; Cross-coupled NMOS latch
    sarPlaceMos(cv nil "M_N1"   list(0.5 3.5) 1.0 2 "100n" "OUTP" "OUTN" "DI_N" "VSS")
    sarPlaceMos(cv nil "M_N2"   list(3.0 3.5) 1.0 2 "100n" "OUTN" "OUTP" "DI_P" "VSS")
    ; Cross-coupled PMOS latch
    sarPlaceMos(cv t   "M_P1"   list(0.5 5.0) 2.0 2 "100n" "OUTP" "OUTN" "VDD"  "VDD")
    sarPlaceMos(cv t   "M_P2"   list(3.0 5.0) 2.0 2 "100n" "OUTN" "OUTP" "VDD"  "VDD")
    ; 4 PMOS reset switches
    sarPlaceMos(cv t   "M_R1"   list(5.75 2.0) 1.0 1 "100n" "CLK" "DI_N" "VDD" "VDD")
    sarPlaceMos(cv t   "M_R2"   list(5.75 3.5) 1.0 1 "100n" "CLK" "DI_P" "VDD" "VDD")
    sarPlaceMos(cv t   "M_R3"   list(5.75 5.0) 1.0 1 "100n" "CLK" "OUTN" "VDD" "VDD")
    sarPlaceMos(cv t   "M_R4"   list(8.00 5.0) 1.0 1 "100n" "CLK" "OUTP" "VDD" "VDD")

    results = cons(cons("strongarm_comp" sarCheckAndSave(cv "strongarm_comp")) results)
    sarMakeSymbol(libName "strongarm_comp" '("VINP" "VINN" "CLK") '("OUTP" "OUTN") '("VDD" "VSS"))

    ; -------------------------------------------------------------------------
    ; 3. cdac_array_8b (Single-ended 8-bit binary-weighted MIMCAP array: 256 Cu)
    ;    Clean subcell for exact 1-to-1 LVS with 2D common-centroid layout!
    ; -------------------------------------------------------------------------
    cv = dbOpenCellViewByType(libName "cdac_array_8b" "schematic" "schematic" "w")
    sarAddPin(cv "VTOP" "inputOutput" list(-2.0 4.0))
    let((bIdx mList yPin xCap bNet)
        mList = '(1 2 4 8 16 32 64 128)
        bIdx = 0
        foreach(mVal mList
            bNet = sprintf(nil "B%d" bIdx)
            yPin = 0.5 + bIdx * 0.4
            sarAddPin(cv bNet "inputOutput" list(-2.0 yPin))
            xCap = 0.5 + bIdx * 2.0
            sarPlaceMim(cv sprintf(nil "C%d" bIdx) list(xCap 2.0) 4.28 4.28 mVal "VTOP" bNet)
            bIdx = bIdx + 1
        )
        sarAddPin(cv "BDUM" "inputOutput" list(-2.0 0.0))
        sarPlaceMim(cv "CDUM" list(16.5 2.0) 4.28 4.28 1 "VTOP" "BDUM")
    )
    results = cons(cons("cdac_array_8b" sarCheckAndSave(cv "cdac_array_8b")) results)
    sarMakeSymbol(libName "cdac_array_8b" '() '() '("VTOP" "B7" "B6" "B5" "B4" "B3" "B2" "B1" "B0" "BDUM"))

    ; -------------------------------------------------------------------------
    ; 4. cdac_8b (Full differential 8-bit CDAC with CMOS ref/sample switches)
    ; -------------------------------------------------------------------------
    cv = dbOpenCellViewByType(libName "cdac_8b" "schematic" "schematic" "w")
    let((pinsY yOff)
        yOff = 0.0
        foreach(pn '("VSAMP_P" "VSAMP_N" "VTOPP" "VTOPN" "VCM" "VREFP" "VREFN" "CLK_SAMP" "CLK_SAMPB" "VDD" "VSS")
            sarAddPin(cv pn "inputOutput" list(-2.0 yOff))
            yOff = yOff + 0.35
        )
        for(bi 0 7
            sarAddPin(cv sprintf(nil "BP%d" bi) "input" list(-4.5 bi * 0.35))
            sarAddPin(cv sprintf(nil "BN%d" bi) "input" list(-4.5 3.2 + bi * 0.35))
        )
    )

    ; Top-plate CM sampling CMOS transmission gates (VTOPP <-> VCM, VTOPN <-> VCM)
    sarPlaceMos(cv nil "MN_TP" list(0.5 6.5) 2.0 2 "100n" "CLK_SAMP"  "VTOPP" "VCM" "VSS")
    sarPlaceMos(cv t   "MP_TP" list(0.5 8.0) 4.0 2 "100n" "CLK_SAMPB" "VTOPP" "VCM" "VDD")
    sarPlaceMos(cv nil "MN_TN" list(3.0 6.5) 2.0 2 "100n" "CLK_SAMP"  "VTOPN" "VCM" "VSS")
    sarPlaceMos(cv t   "MP_TN" list(3.0 8.0) 4.0 2 "100n" "CLK_SAMPB" "VTOPN" "VCM" "VDD")

    ; Instantiate P-side and N-side cdac_array_8b
    let((instP instN)
        instP = sarPlaceInst(cv libName "cdac_array_8b" "symbol" "I_ARR_P" list(10.0 3.0) "R0" nil)
        sarWirePin(cv instP "VTOP" -0.3 0.0 "VTOPP")
        sarWirePin(cv instP "BDUM" -0.3 0.0 "VREFN")
        for(bi 0 7
            sarWirePin(cv instP sprintf(nil "B%d" bi) -0.3 0.0 sprintf(nil "CAP_BP%d" bi))
        )
        instN = sarPlaceInst(cv libName "cdac_array_8b" "symbol" "I_ARR_N" list(14.5 3.0) "R0" nil)
        sarWirePin(cv instN "VTOP" -0.3 0.0 "VTOPN")
        sarWirePin(cv instN "BDUM" -0.3 0.0 "VREFP")
        for(bi 0 7
            sarWirePin(cv instN sprintf(nil "B%d" bi) -0.3 0.0 sprintf(nil "CAP_BN%d" bi))
        )
    )

    ; Bottom-plate switches per bit (scaled binary? keep fast uniform switches sized for <1ns)
    ; During CLK_SAMP=1: connect CAP_BPk -> VSAMP_P, CAP_BNk -> VSAMP_N via NMOS TG
    ; During CLK_SAMPB=1: connect CAP_BPk -> VREFP if BPk=1 else VREFN (via NAND/NOR-style pass)
    for(bi 0 7
        let((xC yC wSw nCapP nCapN bp bn invP invN gHiP gLoP gHiN gLoN)
            xC = 0.5 + (bi / 2) * 3.0 ; wait use simple vertical stack
            yC = -1.5 - bi * 3.5
            nCapP = sprintf(nil "CAP_BP%d" bi)
            nCapN = sprintf(nil "CAP_BN%d" bi)
            bp    = sprintf(nil "BP%d" bi)
            bn    = sprintf(nil "BN%d" bi)
            wSw   = cond((bi == 7 4.0) (bi == 6 2.0) (bi == 5 1.0) (t 0.5))
            gHiP  = sprintf(nil "GHP%d" bi)
            gLoP  = sprintf(nil "GLP%d" bi)
            gHiN  = sprintf(nil "GHN%d" bi)
            gLoN  = sprintf(nil "GLN%d" bi)

            ; P-side sampling switch (VSAMP_P -> CAP_BPk during CLK_SAMP=1)
            sarPlaceMos(cv nil sprintf(nil "MN_SP%d" bi) list(0.5  yC) wSw 1 "100n" "CLK_SAMP"  nCapP "VSAMP_P" "VSS")
            sarPlaceMos(cv t   sprintf(nil "MP_SP%d" bi) list(2.5  yC) 2*wSw 1 "100n" "CLK_SAMPB" nCapP "VSAMP_P" "VDD")
            ; P-side reference switch (active when CLK_SAMPB=1): PMOS to VREFP (when gHiP=0), NMOS to VREFN (when gLoP=1)
            ; gHiP = NAND(BPk, CLK_SAMPB) -> 0 iff BPk=1 & convert
            sarPlaceMos(cv t   sprintf(nil "MP_NHP1_%d" bi) list(4.5 yC) 0.5 1 "100n" bp          gHiP "VDD" "VDD")
            sarPlaceMos(cv t   sprintf(nil "MP_NHP2_%d" bi) list(6.0 yC) 0.5 1 "100n" "CLK_SAMPB" gHiP "VDD" "VDD")
            sarPlaceMos(cv nil sprintf(nil "MN_NHP1_%d" bi) list(4.5 yC-1.2) 0.5 1 "100n" bp          gHiP sprintf(nil "NHPm%d" bi) "VSS")
            sarPlaceMos(cv nil sprintf(nil "MN_NHP2_%d" bi) list(6.0 yC-1.2) 0.5 1 "100n" "CLK_SAMPB" sprintf(nil "NHPm%d" bi) "VSS" "VSS")
            ; gLoP = AND(BNk, CLK_SAMPB) via NOR(BPk, CLK_SAMP) -> 1 iff BPk=0 & sample=0!
            sarPlaceMos(cv t   sprintf(nil "MP_RLP1_%d" bi) list(7.5 yC) 0.5 1 "100n" bp         sprintf(nil "RLPm%d" bi) "VDD" "VDD")
            sarPlaceMos(cv t   sprintf(nil "MP_RLP2_%d" bi) list(9.0 yC) 0.5 1 "100n" "CLK_SAMP" gLoP sprintf(nil "RLPm%d" bi) "VDD")
            sarPlaceMos(cv nil sprintf(nil "MN_RLP1_%d" bi) list(7.5 yC-1.2) 0.5 1 "100n" bp         gLoP "VSS" "VSS")
            sarPlaceMos(cv nil sprintf(nil "MN_RLP2_%d" bi) list(9.0 yC-1.2) 0.5 1 "100n" "CLK_SAMP" gLoP "VSS" "VSS")
            ; Final ref drivers for P-side
            sarPlaceMos(cv t   sprintf(nil "MP_REFP_%d" bi) list(10.75 yC) 2*wSw 1 "100n" gHiP nCapP "VREFP" "VDD")
            sarPlaceMos(cv nil sprintf(nil "MN_REFN_%d" bi) list(10.75 yC-1.2) wSw 1 "100n" gLoP nCapP "VREFN" "VSS")

            ; N-side sampling switch (VSAMP_N -> CAP_BNk during CLK_SAMP=1)
            sarPlaceMos(cv nil sprintf(nil "MN_SN%d" bi) list(13.5 yC) wSw 1 "100n" "CLK_SAMP"  nCapN "VSAMP_N" "VSS")
            sarPlaceMos(cv t   sprintf(nil "MP_SN%d" bi) list(15.5 yC) 2*wSw 1 "100n" "CLK_SAMPB" nCapN "VSAMP_N" "VDD")
            ; gHiN = NAND(BNk, CLK_SAMPB)
            sarPlaceMos(cv t   sprintf(nil "MP_NHN1_%d" bi) list(17.5 yC) 0.5 1 "100n" bn          gHiN "VDD" "VDD")
            sarPlaceMos(cv t   sprintf(nil "MP_NHN2_%d" bi) list(19.0 yC) 0.5 1 "100n" "CLK_SAMPB" gHiN "VDD" "VDD")
            sarPlaceMos(cv nil sprintf(nil "MN_NHN1_%d" bi) list(17.5 yC-1.2) 0.5 1 "100n" bn          gHiN sprintf(nil "NHNm%d" bi) "VSS")
            sarPlaceMos(cv nil sprintf(nil "MN_NHN2_%d" bi) list(19.0 yC-1.2) 0.5 1 "100n" "CLK_SAMPB" sprintf(nil "NHNm%d" bi) "VSS" "VSS")
            ; gLoN = NOR(BNk, CLK_SAMP)
            sarPlaceMos(cv t   sprintf(nil "MP_RLN1_%d" bi) list(20.5 yC) 0.5 1 "100n" bn         sprintf(nil "RLNm%d" bi) "VDD" "VDD")
            sarPlaceMos(cv t   sprintf(nil "MP_RLN2_%d" bi) list(22.0 yC) 0.5 1 "100n" "CLK_SAMP" gLoN sprintf(nil "RLNm%d" bi) "VDD")
            sarPlaceMos(cv nil sprintf(nil "MN_RLN1_%d" bi) list(20.5 yC-1.2) 0.5 1 "100n" bn         gLoN "VSS" "VSS")
            sarPlaceMos(cv nil sprintf(nil "MN_RLN2_%d" bi) list(22.0 yC-1.2) 0.5 1 "100n" "CLK_SAMP" gLoN "VSS" "VSS")
            ; Final ref drivers for N-side
            sarPlaceMos(cv t   sprintf(nil "MP_REFPN_%d" bi) list(23.75 yC) 2*wSw 1 "100n" gHiN nCapN "VREFP" "VDD")
            sarPlaceMos(cv nil sprintf(nil "MN_REFNN_%d" bi) list(23.75 yC-1.2) wSw 1 "100n" gLoN nCapN "VREFN" "VSS")
        )
    )
    results = cons(cons("cdac_8b" sarCheckAndSave(cv "cdac_8b")) results)
    sarMakeSymbol(libName "cdac_8b"
        '("BP7" "BP6" "BP5" "BP4" "BP3" "BP2" "BP1" "BP0" "BN7" "BN6" "BN5" "BN4" "BN3" "BN2" "BN1" "BN0" "CLK_SAMP" "CLK_SAMPB")
        '()
        '("VSAMP_P" "VSAMP_N" "VTOPP" "VTOPN" "VCM" "VREFP" "VREFN" "VDD" "VSS")
    )

    ; -------------------------------------------------------------------------
    ; 5. sar_logic_8b & ideal_dac_8b (Verilog-A views + symbols)
    ; -------------------------------------------------------------------------
    let((srcFile dstDir)
        foreach(vaName '("sar_logic_8b" "ideal_dac_8b")
            srcFile = sprintf(nil "%s/%s.va" vaDir vaName)
            dstDir = sprintf(nil "/home/work/vlsi_workspace/sar_adc_90nm/%s/veriloga" vaName)
            system(sprintf(nil "mkdir -p %s && cp -f %s %s/veriloga.va" dstDir srcFile dstDir))
        )
    )
    sarMakeSymbol(libName "sar_logic_8b"
        '("clk_samp" "outp" "outn" "vdd" "vss")
        '("clk_sampb" "cmp_clk" "eoc" "bp7" "bp6" "bp5" "bp4" "bp3" "bp2" "bp1" "bp0" "bn7" "bn6" "bn5" "bn4" "bn3" "bn2" "bn1" "bn0" "d7" "d6" "d5" "d4" "d3" "d2" "d1" "d0")
        '()
    )
    sarMakeSymbol(libName "ideal_dac_8b"
        '("eoc" "d7" "d6" "d5" "d4" "d3" "d2" "d1" "d0" "vss")
        '("vout")
        '()
    )

    ; -------------------------------------------------------------------------
    ; 6. sar_adc_top (Full differential 8-bit async SAR ADC)
    ; -------------------------------------------------------------------------
    cv = dbOpenCellViewByType(libName "sar_adc_top" "schematic" "schematic" "w")
    foreach(pair '(("VINP" "input") ("VINN" "input") ("CLK_SAMP" "input") ("VCM" "inputOutput") ("VREFP" "inputOutput") ("VREFN" "inputOutput") ("VDD" "inputOutput") ("VSS" "inputOutput") ("EOC" "output") ("CMP_CLK" "output"))
        sarAddPin(cv car(pair) cadr(pair) list(-3.0 0.0 + (length(cv~>terminals) * 0.35)))
    )
    for(bi 0 7
        sarAddPin(cv sprintf(nil "D%d" bi) "output" list(12.0 bi * 0.35))
    )

    let((iShp iShn iDac iCmp iLog)
        iShp = sarPlaceInst(cv libName "bootstrapped_sh" "symbol" "I_SH_P" list(0.0 6.0) "R0" nil)
        sarWirePin(cv iShp "CLK"  -0.25 0.0 "CLK_SAMP")
        sarWirePin(cv iShp "VIN"  -0.25 0.0 "VINP")
        sarWirePin(cv iShp "VOUT" -0.25 0.0 "VSAMP_P")
        sarWirePin(cv iShp "VDD"  -0.25 0.0 "VDD")
        sarWirePin(cv iShp "VSS"  -0.25 0.0 "VSS")

        iShn = sarPlaceInst(cv libName "bootstrapped_sh" "symbol" "I_SH_N" list(0.0 3.0) "R0" nil)
        sarWirePin(cv iShn "CLK"  -0.25 0.0 "CLK_SAMP")
        sarWirePin(cv iShn "VIN"  -0.25 0.0 "VINN")
        sarWirePin(cv iShn "VOUT" -0.25 0.0 "VSAMP_N")
        sarWirePin(cv iShn "VDD"  -0.25 0.0 "VDD")
        sarWirePin(cv iShn "VSS"  -0.25 0.0 "VSS")

        iDac = sarPlaceInst(cv libName "cdac_8b" "symbol" "I_CDAC" list(4.5 1.0) "R0" nil)
        sarWirePin(cv iDac "VSAMP_P"   -0.25 0.0 "VSAMP_P")
        sarWirePin(cv iDac "VSAMP_N"   -0.25 0.0 "VSAMP_N")
        sarWirePin(cv iDac "VTOPP"     -0.25 0.0 "VTOPP")
        sarWirePin(cv iDac "VTOPN"     -0.25 0.0 "VTOPN")
        sarWirePin(cv iDac "VCM"       -0.25 0.0 "VCM")
        sarWirePin(cv iDac "VREFP"     -0.25 0.0 "VREFP")
        sarWirePin(cv iDac "VREFN"     -0.25 0.0 "VREFN")
        sarWirePin(cv iDac "CLK_SAMP"  -0.25 0.0 "CLK_SAMP")
        sarWirePin(cv iDac "CLK_SAMPB" -0.25 0.0 "CLK_SAMPB")
        sarWirePin(cv iDac "VDD"       -0.25 0.0 "VDD")
        sarWirePin(cv iDac "VSS"       -0.25 0.0 "VSS")
        for(bi 0 7
            sarWirePin(cv iDac sprintf(nil "BP%d" bi) -0.25 0.0 sprintf(nil "BP%d" bi))
            sarWirePin(cv iDac sprintf(nil "BN%d" bi) -0.25 0.0 sprintf(nil "BN%d" bi))
        )

        iCmp = sarPlaceInst(cv libName "strongarm_comp" "symbol" "I_COMP" list(8.5 6.0) "R0" nil)
        ; Note: VTOPN - VTOPP = (VINP - VINN) - (V_BP - V_BN), so connect VINP<-VTOPN, VINN<-VTOPP!
        sarWirePin(cv iCmp "VINP" -0.25 0.0 "VTOPN")
        sarWirePin(cv iCmp "VINN" -0.25 0.0 "VTOPP")
        sarWirePin(cv iCmp "CLK"  -0.25 0.0 "CMP_CLK")
        sarWirePin(cv iCmp "OUTP"  0.25 0.0 "CMP_OUTP")
        sarWirePin(cv iCmp "OUTN"  0.25 0.0 "CMP_OUTN")
        sarWirePin(cv iCmp "VDD"  -0.25 0.0 "VDD")
        sarWirePin(cv iCmp "VSS"  -0.25 0.0 "VSS")

        iLog = sarPlaceInst(cv libName "sar_logic_8b" "symbol" "I_SAR_LOGIC" list(8.5 -3.0) "R0" nil)
        sarWirePin(cv iLog "clk_samp"  -0.25 0.0 "CLK_SAMP")
        sarWirePin(cv iLog "outp"      -0.25 0.0 "CMP_OUTP")
        sarWirePin(cv iLog "outn"      -0.25 0.0 "CMP_OUTN")
        sarWirePin(cv iLog "vdd"       -0.25 0.0 "VDD")
        sarWirePin(cv iLog "vss"       -0.25 0.0 "VSS")
        sarWirePin(cv iLog "clk_sampb"  0.25 0.0 "CLK_SAMPB")
        sarWirePin(cv iLog "cmp_clk"    0.25 0.0 "CMP_CLK")
        sarWirePin(cv iLog "eoc"        0.25 0.0 "EOC")
        for(bi 0 7
            sarWirePin(cv iLog sprintf(nil "bp%d" bi) 0.25 0.0 sprintf(nil "BP%d" bi))
            sarWirePin(cv iLog sprintf(nil "bn%d" bi) 0.25 0.0 sprintf(nil "BN%d" bi))
            sarWirePin(cv iLog sprintf(nil "d%d" bi)  0.25 0.0 sprintf(nil "D%d" bi))
        )
    )
    results = cons(cons("sar_adc_top" sarCheckAndSave(cv "sar_adc_top")) results)
    sarMakeSymbol(libName "sar_adc_top"
        '("VINP" "VINN" "CLK_SAMP")
        '("EOC" "CMP_CLK" "D7" "D6" "D5" "D4" "D3" "D2" "D1" "D0")
        '("VCM" "VREFP" "VREFN" "VDD" "VSS")
    )

    ; -------------------------------------------------------------------------
    ; 7. tb_sar_adc_top (Coherent sinusoidal testbench + ideal_dac_8b)
    ; -------------------------------------------------------------------------
    cv = dbOpenCellViewByType(libName "tb_sar_adc_top" "schematic" "schematic" "w")
    let((iAdc iIdac iVdd iVrefp iVcm iGnd iClk iSinp iSinn)
        iAdc = sarPlaceInst(cv libName "sar_adc_top" "symbol" "I_DUT" list(4.0 2.0) "R0" nil)
        sarWirePin(cv iAdc "VINP"     -0.25 0.0 "VINP")
        sarWirePin(cv iAdc "VINN"     -0.25 0.0 "VINN")
        sarWirePin(cv iAdc "CLK_SAMP" -0.25 0.0 "CLK_SAMP")
        sarWirePin(cv iAdc "VCM"      -0.25 0.0 "VCM")
        sarWirePin(cv iAdc "VREFP"    -0.25 0.0 "VREFP")
        sarWirePin(cv iAdc "VREFN"    -0.25 0.0 "VREFN")
        sarWirePin(cv iAdc "VDD"      -0.25 0.0 "VDD")
        sarWirePin(cv iAdc "VSS"      -0.25 0.0 "gnd!")
        sarWirePin(cv iAdc "EOC"       0.25 0.0 "EOC")
        sarWirePin(cv iAdc "CMP_CLK"   0.25 0.0 "CMP_CLK")
        for(bi 0 7
            sarWirePin(cv iAdc sprintf(nil "D%d" bi) 0.25 0.0 sprintf(nil "D%d" bi))
        )

        iIdac = sarPlaceInst(cv libName "ideal_dac_8b" "symbol" "I_IDAC" list(8.5 2.0) "R0" nil)
        sarWirePin(cv iIdac "eoc"  -0.25 0.0 "EOC")
        sarWirePin(cv iIdac "vss"  -0.25 0.0 "gnd!")
        sarWirePin(cv iIdac "vout"  0.25 0.0 "VOUT_IDEAL")
        for(bi 0 7
            sarWirePin(cv iIdac sprintf(nil "d%d" bi) -0.25 0.0 sprintf(nil "D%d" bi))
        )

        iVdd = sarPlaceInst(cv "analogLib" "vdc" "symbol" "V_VDD" list(-2.0 6.0) "R0" '(("vdc" "1.2")))
        sarWirePin(cv iVdd "PLUS"  0.0  0.125 "VDD")
        sarWirePin(cv iVdd "MINUS" 0.0 -0.125 "gnd!")

        iVrefp = sarPlaceInst(cv "analogLib" "vdc" "symbol" "V_REFP" list(-0.5 6.0) "R0" '(("vdc" "1.2")))
        sarWirePin(cv iVrefp "PLUS"  0.0  0.125 "VREFP")
        sarWirePin(cv iVrefp "MINUS" 0.0 -0.125 "gnd!")

        iVcm = sarPlaceInst(cv "analogLib" "vdc" "symbol" "V_CM" list(1.0 6.0) "R0" '(("vdc" "0.6")))
        sarWirePin(cv iVcm "PLUS"  0.0  0.125 "VCM")
        sarWirePin(cv iVcm "MINUS" 0.0 -0.125 "gnd!")

        iVrefn = sarPlaceInst(cv "analogLib" "vdc" "symbol" "V_REFN" list(2.5 6.0) "R0" '(("vdc" "0")))
        sarWirePin(cv iVrefn "PLUS"  0.0  0.125 "VREFN")
        sarWirePin(cv iVrefn "MINUS" 0.0 -0.125 "gnd!")

        iClk = sarPlaceInst(cv "analogLib" "vpulse" "symbol" "V_CLK" list(-2.0 3.5) "R0"
            '(("v1" "0") ("v2" "1.2") ("td" "0") ("tr" "50p") ("tf" "50p") ("pw" "25n") ("per" "100n")))
        sarWirePin(cv iClk "PLUS"  0.0  0.125 "CLK_SAMP")
        sarWirePin(cv iClk "MINUS" 0.0 -0.125 "gnd!")

        ; Coherent sine: fs = 10 MS/s, N = 128, M = 19 -> fin = 1.484375 MHz
        iSinp = sarPlaceInst(cv "analogLib" "vsin" "symbol" "V_INP" list(-0.5 3.5) "R0"
            '(("vdc" "0.6") ("va" "0.58") ("freq" "1.484375M")))
        sarWirePin(cv iSinp "PLUS"  0.0  0.125 "VINP")
        sarWirePin(cv iSinp "MINUS" 0.0 -0.125 "gnd!")

        iSinn = sarPlaceInst(cv "analogLib" "vsin" "symbol" "V_INN" list(1.0 3.5) "R0"
            '(("vdc" "0.6") ("va" "-0.58") ("freq" "1.484375M")))
        sarWirePin(cv iSinn "PLUS"  0.0  0.125 "VINN")
        sarWirePin(cv iSinn "MINUS" 0.0 -0.125 "gnd!")

        iGnd = sarPlaceInst(cv "analogLib" "gnd" "symbol" "I_GND" list(-2.0 1.0) "R0" nil)
    )
    results = cons(cons("tb_sar_adc_top" sarCheckAndSave(cv "tb_sar_adc_top")) results)

    logOut = outfile("/home/work/vlsi_workspace/sch_check_summary.txt" "w")
    foreach(r reverse(results)
        fprintf(logOut "%-20s errors=%d warnings=%d\n" car(r) cadr(r) caddr(r))
    )
    close(logOut)
    printf("=== ALL_SCHEMATICS_DONE ===\n")
    exit()
)
