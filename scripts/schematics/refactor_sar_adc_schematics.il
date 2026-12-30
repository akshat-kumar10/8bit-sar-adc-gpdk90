; refactor_sar_adc_schematics.il - Textbook-Wired Schematics & NLPLabel Symbols for sar_adc_90nm
; Upgrades ALL custom symbols (grid-snapped 0.0625 + NLPLabel [@instanceName]) and ALL schematics
; (getPinXY + continuous Manhattan wiring + "MY"/"R0" mirrored StrongARM latch + continuous rails).
; Strictly preserves exact pin names, device sizes, and LVS netlists (strongarm_comp, cdac_array_8b).
; Strictly NO inline ; comments/separators!

procedure(getPinXY(inst termName)
    let((term pin fig box pt)
        term = dbFindTermByName(inst~>master termName)
        pin  = car(term~>pins)
        fig  = pin~>fig
        box  = fig~>bBox
        pt   = list((caar(box) + caadr(box)) / 2.0 (cadar(box) + cadadr(box)) / 2.0)
        dbTransformPoint(pt inst~>transform)
    )
)

procedure(saWire(cv pts)
    schCreateWire(cv "draw" "full" pts 0.0625 0.0625 0.0)
)

procedure(saWireLbl(cv p1 p2 netName lblPt)
    let((wl wo)
        wl = saWire(cv list(p1 p2))
        wo = car(wl)
        when(wo && netName
            schCreateWireLabel(cv wo lblPt netName "lowerCenter" "R0" "stick" 0.05 nil)
        )
        wl
    )
)

procedure(saPlace(cv lib cell view name xy rot props)
    let((m inst)
        m = dbOpenCellViewByType(lib cell view "" "r")
        when(m
            inst = dbCreateInst(cv m name xy rot)
            foreach(kv props
                dbReplaceProp(inst car(kv) (if (length(kv) >= 3) caddr(kv) "string") cadr(kv))
            )
        )
        inst
    )
)

procedure(saPin(cv pinName dir xy rot)
    let((pm)
        pm = cond(
            (dir == "input"  dbOpenCellViewByType("basic" "ipin"  "symbol" "" "r"))
            (dir == "output" dbOpenCellViewByType("basic" "opin"  "symbol" "" "r"))
            (t               dbOpenCellViewByType("basic" "iopin" "symbol" "" "r"))
        )
        schCreatePin(cv pm pinName dir nil xy rot)
    )
)

procedure(saMos(cv isPmos name xy rot fw fingers lStr)
    saPlace(cv "gpdk090" (if isPmos "pmos1v" "nmos1v") "symbol" name xy rot
        list(list("fw" sprintf(nil "%gu" fw))
             list("fingers" sprintf(nil "%d" fingers))
             list("w" sprintf(nil "%gu" fw * fingers))
             list("l" lStr)
             list("m" "1")))
)

procedure(saMim(cv name xy wUm lUm mVal)
    let((areaStr perimStr cVal cStr)
        areaStr  = sprintf(nil "%.4fp" wUm * lUm)
        perimStr = sprintf(nil "%.4fu" 2.0 * (wUm + lUm))
        cVal     = wUm * lUm * 1.0 + 2.0 * (wUm + lUm) * 0.1
        cStr     = sprintf(nil "%.4ff" cVal)
        saPlace(cv "gpdk090" "mimcap" "symbol" name xy "R0"
            list(list("w" sprintf(nil "%.4fu" wUm))
                 list("l" sprintf(nil "%.4fu" lUm))
                 list("area" areaStr)
                 list("perim" perimStr)
                 list("c" cStr)
                 list("m" sprintf(nil "%d" mVal))))
    )
)

; Grid-snapped custom symbol builder with NLPLabel [@instanceName] & static title
procedure(saMakeSymbol(libName cellName inPins outPins ioPins)
    let((symCv allLeft allRight maxN h w y idx p pinFig termObj instLbl partLbl)
        symCv = dbOpenCellViewByType(libName cellName "symbol" "schematicSymbol" "w")
        allLeft = append(inPins ioPins)
        allRight = outPins
        maxN = max(length(allLeft) length(allRight))
        if(maxN < 2 then maxN = 2)
        h = 0.25 * (maxN + 1)
        w = 2.0

        dbCreateRect(symCv list("device" "drawing") list(list(0.0 0.0) list(w h)))
        dbCreateRect(symCv list("instance" "drawing") list(list(-0.25 -0.125) list(w + 0.25 h + 0.125)))
        partLbl = dbCreateLabel(symCv list("text" "drawing") list(w/2.0 h+0.125) cellName "centerCenter" "R0" "stick" 0.0625)
        partLbl~>labelType = "normalLabel"
        instLbl = dbCreateLabel(symCv list("annotate" "drawing7") list(w/2.0 -0.125) "[@instanceName]" "centerCenter" "R0" "stick" 0.0625)
        instLbl~>labelType = "NLPLabel"

        idx = 1
        foreach(p allLeft
            y = h - 0.25 * idx
            let((dir)
                dir = if(member(p ioPins) "inputOutput" "input")
                dbCreateLine(symCv list("device" "drawing") list(list(-0.25 y) list(0.0 y)))
                pinFig = dbCreateRect(symCv list("pin" "drawing") list(list(-0.275 y-0.025) list(-0.225 y+0.025)))
                dbCreateLabel(symCv list("pin" "drawing") list(0.0625 y) p "centerLeft" "R0" "stick" 0.045)
                termObj = dbCreateTerm(dbCreateNet(symCv p) p dir)
                dbCreatePin(termObj~>net pinFig nil termObj)
            )
            idx = idx + 1
        )
        idx = 1
        foreach(p allRight
            y = h - 0.25 * idx
            dbCreateLine(symCv list("device" "drawing") list(list(w y) list(w+0.25 y)))
            pinFig = dbCreateRect(symCv list("pin" "drawing") list(list(w+0.225 y-0.025) list(w+0.275 y+0.025)))
            dbCreateLabel(symCv list("pin" "drawing") list(w-0.0625 y) p "centerRight" "R0" "stick" 0.045)
            termObj = dbCreateTerm(dbCreateNet(symCv p) p "output")
            dbCreatePin(termObj~>net pinFig nil termObj)
            idx = idx + 1
        )
        dbSave(symCv)
        dbClose(symCv)
    )
)

procedure(saAudit(cv label outF)
    let((res inst it nNil)
        res = schCheck(cv)
        dbSave(cv)
        nNil = 0
        foreach(inst cv~>instances
            unless(inst~>libName == "basic"
                foreach(it inst~>instTerms
                    unless(it~>net nNil = nNil + 1)
                )
            )
        )
        fprintf(outF "%-22s errors=%d warnings=%d nilTerms=%d nets=%d terms=%d\n"
            label car(res) cadr(res) nNil length(cv~>nets) length(cv~>terminals))
        dbClose(cv)
    )
)

ddGetObj("gpdk090")
let((libName outF cv)
    libName = "sar_adc_90nm"
    outF = outfile("/home/work/vlsi_workspace/sar_refactor_audit.txt" "w")

    ; 1. Upgrade ALL custom symbols with NLPLabel [@instanceName] & exact 0.0625 grid pins
    saMakeSymbol(libName "bootstrapped_sh" '("CLK") '() '("VIN" "VOUT" "VDD" "VSS"))
    saMakeSymbol(libName "strongarm_comp"  '("VINP" "VINN" "CLK") '("OUTP" "OUTN") '("VDD" "VSS"))
    saMakeSymbol(libName "cdac_array_8b"   '() '() '("VTOP" "B7" "B6" "B5" "B4" "B3" "B2" "B1" "B0" "BDUM"))
    saMakeSymbol(libName "cdac_8b"
        '("BP7" "BP6" "BP5" "BP4" "BP3" "BP2" "BP1" "BP0" "BN7" "BN6" "BN5" "BN4" "BN3" "BN2" "BN1" "BN0" "CLK_SAMP" "CLK_SAMPB")
        '() '("VSAMP_P" "VSAMP_N" "VTOPP" "VTOPN" "VCM" "VREFP" "VREFN" "VDD" "VSS"))
    saMakeSymbol(libName "sar_logic_8b"
        '("clk_samp" "outp" "outn" "vdd" "vss")
        '("clk_sampb" "cmp_clk" "eoc" "bp7" "bp6" "bp5" "bp4" "bp3" "bp2" "bp1" "bp0" "bn7" "bn6" "bn5" "bn4" "bn3" "bn2" "bn1" "bn0" "d7" "d6" "d5" "d4" "d3" "d2" "d1" "d0")
        '())
    saMakeSymbol(libName "ideal_dac_8b"
        '("eoc" "d7" "d6" "d5" "d4" "d3" "d2" "d1" "d0" "vss") '("vout") '())
    saMakeSymbol(libName "sar_adc_top"
        '("VINP" "VINN" "CLK_SAMP")
        '("EOC" "CMP_CLK" "D7" "D6" "D5" "D4" "D3" "D2" "D1" "D0")
        '("VCM" "VREFP" "VREFN" "VDD" "VSS"))

    ; 2. Textbook mirrored strongarm_comp schematic (0 stub-and-label islands!)
    cv = dbOpenCellViewByType(libName "strongarm_comp" "schematic" "schematic" "w")
    let((mTail mIn1 mIn2 mN1 mN2 mP1 mP2 mR1 mR2 mR3 mR4 yVdd yVss yClk)
        yVdd =  4.00
        yVss = -1.75
        yClk =  3.375

        mTail = saMos(cv nil "M_TAIL" list(-0.25 -0.875) "R0" 2.0 2 "100n")
        ; Differential input pair: left="R0" (gate faces LEFT), right="MY" (gate faces RIGHT)
        mIn1  = saMos(cv nil "M_IN1"  list(-1.50  0.25)  "R0" 2.0 4 "200n")
        mIn2  = saMos(cv nil "M_IN2"  list( 1.50  0.25)  "MY" 2.0 4 "200n")
        ; Cross-coupled NMOS/PMOS latch: gates face INWARD ("MY" left, "R0" right)!
        mN1   = saMos(cv nil "M_N1"   list(-1.00  1.50)  "MY" 1.0 2 "100n")
        mN2   = saMos(cv nil "M_N2"   list( 1.00  1.50)  "R0" 1.0 2 "100n")
        mP1   = saMos(cv t   "M_P1"   list(-1.00  2.75)  "MY" 2.0 2 "100n")
        mP2   = saMos(cv t   "M_P2"   list( 1.00  2.75)  "R0" 2.0 2 "100n")
        ; 4 PMOS reset switches along outer top edge
        mR1   = saMos(cv t   "M_R1"   list(-3.25  2.75)  "R0" 1.0 1 "100n")
        mR2   = saMos(cv t   "M_R2"   list( 3.25  2.75)  "MY" 1.0 1 "100n")
        mR3   = saMos(cv t   "M_R3"   list(-2.25  2.75)  "R0" 1.0 1 "100n")
        mR4   = saMos(cv t   "M_R4"   list( 2.25  2.75)  "MY" 1.0 1 "100n")

        ; Continuous VDD (top) & VSS (bottom) rails trimmed cleanly to rightmost drops!
        saWire(cv list(list(-4.25 yVdd) list(3.00 yVdd)))
        saPin(cv "VDD" "inputOutput" list(-4.25 yVdd) "R0")
        foreach(mm (list mR1 mR3 mP1 mP2 mR4 mR2)
            saWire(cv list(getPinXY(mm "S") list(car(getPinXY(mm "S")) yVdd)))
        )
        saWire(cv list(getPinXY(mP1 "B") list(-1.625 cadr(getPinXY(mP1 "B"))) list(-1.625 yVdd)))
        saWire(cv list(getPinXY(mP2 "B") list( 1.625 cadr(getPinXY(mP2 "B"))) list( 1.625 yVdd)))
        saWire(cv list(getPinXY(mR1 "B") list(-2.75 cadr(getPinXY(mR1 "B"))) list(-2.75 yVdd)))
        saWire(cv list(getPinXY(mR2 "B") list( 2.75 cadr(getPinXY(mR2 "B"))) list( 2.75 yVdd)))
        saWire(cv list(getPinXY(mR3 "B") list(-1.875 cadr(getPinXY(mR3 "B"))) list(-1.875 yVdd)))
        saWire(cv list(getPinXY(mR4 "B") list( 1.875 cadr(getPinXY(mR4 "B"))) list( 1.875 yVdd)))

        saWire(cv list(list(-4.25 yVss) list(1.75 yVss)))
        saPin(cv "VSS" "inputOutput" list(-4.25 yVss) "R0")
        saWire(cv list(getPinXY(mTail "S") list(car(getPinXY(mTail "S")) yVss)))
        saWire(cv list(getPinXY(mTail "B") list(0.25 cadr(getPinXY(mTail "B"))) list(0.25 yVss)))
        saWire(cv list(getPinXY(mIn1 "B") list(-0.75 cadr(getPinXY(mIn1 "B"))) list(-0.75 yVss)))
        saWire(cv list(getPinXY(mIn2 "B") list( 0.75 cadr(getPinXY(mIn2 "B"))) list( 0.75 yVss)))
        saWire(cv list(getPinXY(mN1 "B")  list(-1.75 cadr(getPinXY(mN1 "B")))  list(-1.75 yVss)))
        saWire(cv list(getPinXY(mN2 "B")  list( 1.75 cadr(getPinXY(mN2 "B")))  list( 1.75 yVss)))

        ; TAIL node (M_TAIL.D <-> M_IN1.S <-> M_IN2.S)
        saWireLbl(cv getPinXY(mIn1 "S") getPinXY(mIn2 "S") "TAIL" list(0.0 0.0625))
        saWire(cv list(getPinXY(mTail "D") list(car(getPinXY(mTail "D")) cadr(getPinXY(mIn1 "S")))))

        ; DI_N (left) & DI_P (right) continuous trunks
        saWireLbl(cv getPinXY(mIn1 "D") getPinXY(mN1 "S") "DI_N" list(-1.25 0.875))
        saWire(cv list(getPinXY(mR1 "D") list(-3.00 0.875) list(-1.25 0.875)))
        saWireLbl(cv getPinXY(mIn2 "D") getPinXY(mN2 "S") "DI_P" list( 1.25 0.875))
        saWire(cv list(getPinXY(mR2 "D") list( 3.00 0.875) list( 1.25 0.875)))

        ; OUTN (left trunk) & OUTP (right trunk) continuous + cross-coupled latch gates!
        saWireLbl(cv getPinXY(mP1 "D") getPinXY(mN1 "D") "OUTN" list(-1.25 2.125))
        saWire(cv list(getPinXY(mR3 "D") list(-2.00 2.125) list(-1.25 2.125)))
        saWire(cv list(list(-1.25 2.125) list(-4.25 2.125)))
        saPin(cv "OUTN" "output" list(-4.25 2.125) "R0")

        saWireLbl(cv getPinXY(mP2 "D") getPinXY(mN2 "D") "OUTP" list( 1.25 2.125))
        saWire(cv list(getPinXY(mR4 "D") list( 2.00 2.125) list( 1.25 2.125)))
        saWire(cv list(list( 1.25 2.125) list( 4.25 2.125)))
        saPin(cv "OUTP" "output" list( 4.25 2.125) "R0")

        ; Cross-coupled latch gates (continuous Manhattan inside center!)
        saWire(cv list(getPinXY(mP1 "G") list(-0.625 cadr(getPinXY(mP1 "G"))) list(-0.625 cadr(getPinXY(mN1 "G"))) getPinXY(mN1 "G")))
        saWire(cv list(getPinXY(mP2 "G") list( 0.625 cadr(getPinXY(mP2 "G"))) list( 0.625 cadr(getPinXY(mN2 "G"))) getPinXY(mN2 "G")))
        saWire(cv list(list(-1.25 1.875) list( 0.625 1.875)))
        saWire(cv list(list( 1.25 2.375) list(-0.625 2.375)))

        ; Inputs VINP, VINN, CLK
        saWire(cv list(list(-4.25 cadr(getPinXY(mIn1 "G"))) getPinXY(mIn1 "G")))
        saPin(cv "VINP" "input" list(-4.25 cadr(getPinXY(mIn1 "G"))) "R0")
        saWire(cv list(list( 4.25 cadr(getPinXY(mIn2 "G"))) getPinXY(mIn2 "G")))
        saPin(cv "VINN" "input" list( 4.25 cadr(getPinXY(mIn2 "G"))) "R0")

        ; Continuous CLK bus feeding M_R1, M_R3, M_R4, M_R2 & down left side to M_TAIL.G
        saWire(cv list(list(-4.25 yClk) list(car(getPinXY(mR2 "G")) yClk)))
        saPin(cv "CLK" "input" list(-4.25 yClk) "R0")
        foreach(mm (list mR1 mR3 mR4 mR2)
            saWire(cv list(getPinXY(mm "G") list(car(getPinXY(mm "G")) yClk)))
        )
        saWire(cv list(list(-3.75 yClk) list(-3.75 cadr(getPinXY(mTail "G"))) getPinXY(mTail "G")))
    )
    saAudit(cv "strongarm_comp" outF)

    ; 3. Clean continuously-wired cdac_array_8b (VTOP horizontal bus + B0..B7/BDUM pins)
    cv = dbOpenCellViewByType(libName "cdac_array_8b" "schematic" "schematic" "w")
    let((mList idx xC cInst bNet pTop pBot)
        mList = '(1 2 4 8 16 32 64 128)
        idx = 0
        saWire(cv list(list(-1.00 1.00) list(8.50 1.00)))
        saPin(cv "VTOP" "inputOutput" list(-1.00 1.00) "R0")
        foreach(mVal mList
            bNet = sprintf(nil "B%d" idx)
            xC = 0.50 + idx * 1.00
            cInst = saMim(cv sprintf(nil "C%d" idx) list(xC 0.50) 4.28 4.28 mVal)
            pTop = getPinXY(cInst "PLUS")
            pBot = getPinXY(cInst "MINUS")
            saWire(cv list(pTop list(car(pTop) 1.00)))
            saWire(cv list(pBot list(car(pBot) -0.50)))
            saPin(cv bNet "inputOutput" list(car(pBot) -0.50) "R0")
            idx = idx + 1
        )
        cInst = saMim(cv "CDUM" list(8.50 0.50) 4.28 4.28 1)
        saWire(cv list(getPinXY(cInst "PLUS") list(8.50 1.00)))
        saWire(cv list(getPinXY(cInst "MINUS") list(8.50 -0.50)))
        saPin(cv "BDUM" "inputOutput" list(8.50 -0.50) "R0")
    )
    saAudit(cv "cdac_array_8b" outF)

    ; 4. Clean continuously-wired sar_adc_top (left-to-right dataflow, real Manhattan buses!)
    cv = dbOpenCellViewByType(libName "sar_adc_top" "schematic" "schematic" "w")
    let((iShp iShn iDac iCmp iLog xIdx yVdd yVss yClkS yClkSb yVcm yVrp yVrn p1 p2 yBus)
        yVdd   =  8.00
        yVss   = -3.00
        yVcm   =  7.50
        yVrp   =  7.00
        yVrn   =  6.50
        yClkS  =  6.00
        yClkSb = -2.50

        iShp = saPlace(cv libName "bootstrapped_sh" "symbol" "I_SH_P"      list( 0.0  3.50) "R0" nil)
        iShn = saPlace(cv libName "bootstrapped_sh" "symbol" "I_SH_N"      list( 0.0  1.50) "R0" nil)
        iDac = saPlace(cv libName "cdac_8b"         "symbol" "I_CDAC"      list( 4.5 -2.00) "R0" nil)
        iCmp = saPlace(cv libName "strongarm_comp"  "symbol" "I_COMP"      list( 8.5  3.25) "R0" nil)
        iLog = saPlace(cv libName "sar_logic_8b"    "symbol" "I_SAR_LOGIC" list(12.5 -2.00) "R0" nil)

        ; Global horizontal buses (top)
        saWire(cv list(list(-3.0 yVdd) list(11.75 yVdd)))
        saPin(cv "VDD" "inputOutput" list(-3.0 yVdd) "R0")
        saWire(cv list(list(-3.0 yVcm) list(3.00 yVcm)))
        saPin(cv "VCM" "inputOutput" list(-3.0 yVcm) "R0")
        saWire(cv list(list(-3.0 yVrp) list(3.125 yVrp)))
        saPin(cv "VREFP" "inputOutput" list(-3.0 yVrp) "R0")
        saWire(cv list(list(-3.0 yVrn) list(3.25 yVrn)))
        saPin(cv "VREFN" "inputOutput" list(-3.0 yVrn) "R0")
        saWire(cv list(list(-3.0 yClkS) list(11.875 yClkS)))
        saPin(cv "CLK_SAMP" "input" list(-3.0 yClkS) "R0")

        ; Global bottom VSS & CLK_SAMPB buses
        saWire(cv list(list(-3.0 yVss) list(12.00 yVss)))
        saPin(cv "VSS" "inputOutput" list(-3.0 yVss) "R0")

        ; Wire VDD/VSS to all blocks via clean vertical tracks (zero crossing into symbol body!)
        saWire(cv list(getPinXY(iShp "VDD") list(-0.75 cadr(getPinXY(iShp "VDD"))) list(-0.75 yVdd)))
        saWire(cv list(getPinXY(iShn "VDD") list(-0.875 cadr(getPinXY(iShn "VDD"))) list(-0.875 yVdd)))
        saWire(cv list(getPinXY(iDac "VDD") list(3.625 cadr(getPinXY(iDac "VDD"))) list(3.625 yVdd)))
        saWire(cv list(getPinXY(iCmp "VDD") list(7.75 cadr(getPinXY(iCmp "VDD"))) list(7.75 yVdd)))
        saWire(cv list(getPinXY(iLog "vdd") list(11.75 cadr(getPinXY(iLog "vdd"))) list(11.75 yVdd)))

        saWire(cv list(getPinXY(iShp "VSS") list(-1.00 cadr(getPinXY(iShp "VSS"))) list(-1.00 yVss)))
        saWire(cv list(getPinXY(iShn "VSS") list(-1.125 cadr(getPinXY(iShn "VSS"))) list(-1.125 yVss)))
        saWire(cv list(getPinXY(iDac "VSS") list(3.75 cadr(getPinXY(iDac "VSS"))) list(3.75 yVss)))
        saWire(cv list(getPinXY(iCmp "VSS") list(7.875 cadr(getPinXY(iCmp "VSS"))) list(7.875 yVss)))
        saWire(cv list(getPinXY(iLog "vss") list(12.00 cadr(getPinXY(iLog "vss"))) list(12.00 yVss)))

        ; Wire VCM / VREFP / VREFN into I_CDAC (distinct x-tracks 3.00 / 3.125 / 3.25!)
        saWire(cv list(getPinXY(iDac "VCM")   list(3.00 cadr(getPinXY(iDac "VCM"))) list(3.00 yVcm)))
        saWire(cv list(getPinXY(iDac "VREFP") list(3.125 cadr(getPinXY(iDac "VREFP"))) list(3.125 yVrp)))
        saWire(cv list(getPinXY(iDac "VREFN") list(3.25 cadr(getPinXY(iDac "VREFN"))) list(3.25 yVrn)))

        ; Wire CLK_SAMP
        saWire(cv list(getPinXY(iShp "CLK") list(-1.25 cadr(getPinXY(iShp "CLK"))) list(-1.25 yClkS)))
        saWire(cv list(getPinXY(iShn "CLK") list(-1.375 cadr(getPinXY(iShn "CLK"))) list(-1.375 yClkS)))
        saWire(cv list(getPinXY(iDac "CLK_SAMP") list(3.375 cadr(getPinXY(iDac "CLK_SAMP"))) list(3.375 yClkS)))
        saWire(cv list(getPinXY(iLog "clk_samp") list(11.875 cadr(getPinXY(iLog "clk_samp"))) list(11.875 yClkS)))

        ; VINP / VINN -> I_SH_P / I_SH_N
        saWire(cv list(list(-3.0 cadr(getPinXY(iShp "VIN"))) getPinXY(iShp "VIN")))
        saPin(cv "VINP" "input" list(-3.0 cadr(getPinXY(iShp "VIN"))) "R0")
        saWire(cv list(list(-3.0 cadr(getPinXY(iShn "VIN"))) getPinXY(iShn "VIN")))
        saPin(cv "VINN" "input" list(-3.0 cadr(getPinXY(iShn "VIN"))) "R0")

        ; VSAMP_P / VSAMP_N: I_SH_P/N.VOUT -> I_CDAC.VSAMP_P/N (left-channel bus!)
        saWireLbl(cv getPinXY(iShp "VOUT") list(-1.50 cadr(getPinXY(iShp "VOUT"))) "VSAMP_P" list(-1.50 cadr(getPinXY(iShp "VOUT"))))
        saWire(cv list(list(-1.50 cadr(getPinXY(iShp "VOUT"))) list(-1.50 cadr(getPinXY(iDac "VSAMP_P"))) getPinXY(iDac "VSAMP_P")))
        saWireLbl(cv getPinXY(iShn "VOUT") list(-1.625 cadr(getPinXY(iShn "VOUT"))) "VSAMP_N" list(-1.625 cadr(getPinXY(iShn "VOUT"))))
        saWire(cv list(list(-1.625 cadr(getPinXY(iShn "VOUT"))) list(-1.625 cadr(getPinXY(iDac "VSAMP_N"))) getPinXY(iDac "VSAMP_N")))

        ; VTOPP / VTOPN: I_CDAC -> I_COMP (crossed per differential polarity: VINP<-VTOPN, VINN<-VTOPP!)
        saWireLbl(cv getPinXY(iDac "VTOPN") list(2.75 cadr(getPinXY(iDac "VTOPN"))) "VTOPN" list(2.75 cadr(getPinXY(iDac "VTOPN"))))
        saWire(cv list(list(2.75 cadr(getPinXY(iDac "VTOPN"))) list(2.75 5.25) list(7.375 5.25) list(7.375 cadr(getPinXY(iCmp "VINP"))) getPinXY(iCmp "VINP")))
        saWireLbl(cv getPinXY(iDac "VTOPP") list(2.625 cadr(getPinXY(iDac "VTOPP"))) "VTOPP" list(2.625 cadr(getPinXY(iDac "VTOPP"))))
        saWire(cv list(list(2.625 cadr(getPinXY(iDac "VTOPP"))) list(2.625 5.50) list(7.25 5.50) list(7.25 cadr(getPinXY(iCmp "VINN"))) getPinXY(iCmp "VINN")))

        ; Direct straight horizontal zero-crossing wires from I_COMP to I_SAR_LOGIC!
        saWireLbl(cv getPinXY(iCmp "OUTP") getPinXY(iLog "outp") "CMP_OUTP" list(11.375 cadr(getPinXY(iCmp "OUTP"))))
        saWireLbl(cv getPinXY(iCmp "OUTN") getPinXY(iLog "outn") "CMP_OUTN" list(11.375 cadr(getPinXY(iCmp "OUTN"))))

        ; CMP_CLK, CLK_SAMPB, EOC
        saWireLbl(cv getPinXY(iLog "cmp_clk") list(15.25 cadr(getPinXY(iLog "cmp_clk"))) "CMP_CLK" list(15.0 cadr(getPinXY(iLog "cmp_clk"))))
        saWire(cv list(list(15.25 cadr(getPinXY(iLog "cmp_clk"))) list(15.25 5.75) list(7.50 5.75) list(7.50 cadr(getPinXY(iCmp "CLK"))) getPinXY(iCmp "CLK")))
        saWire(cv list(list(15.25 cadr(getPinXY(iLog "cmp_clk"))) list(16.00 cadr(getPinXY(iLog "cmp_clk")))))
        saPin(cv "CMP_CLK" "output" list(16.00 cadr(getPinXY(iLog "cmp_clk"))) "R0")

        ; CLK_SAMPB routed OUTSIDE BP/BN at x=18.25 -> ZERO crossing with D0..D7 or BP/BN!
        saWireLbl(cv getPinXY(iLog "clk_sampb") list(18.25 cadr(getPinXY(iLog "clk_sampb"))) "CLK_SAMPB" list(15.25 cadr(getPinXY(iLog "clk_sampb"))))
        saWire(cv list(list(18.25 cadr(getPinXY(iLog "clk_sampb"))) list(18.25 yClkSb) list(2.875 yClkSb) list(2.875 cadr(getPinXY(iDac "CLK_SAMPB"))) getPinXY(iDac "CLK_SAMPB")))

        saWire(cv list(getPinXY(iLog "eoc") list(18.50 cadr(getPinXY(iLog "eoc")))))
        saPin(cv "EOC" "output" list(18.50 cadr(getPinXY(iLog "eoc"))) "R0")

        ; D0..D7 straight out to x=15.125 pins (strictly LEFT of BP/BN/CLK_SAMPB!)
        for(bi 0 7
            p1 = getPinXY(iLog sprintf(nil "d%d" bi))
            saWire(cv list(p1 list(15.125 cadr(p1))))
            saPin(cv sprintf(nil "D%d" bi) "output" list(15.125 cadr(p1)) "R0")
        )

        ; BP0..BP7 and BN0..BN7 feedback channels (routed around RIGHT side x>=16.00 -> ZERO crossings with D0..D7!)
        xIdx = 0
        for(bi 0 7
            p1 = getPinXY(iLog sprintf(nil "bp%d" bi))
            p2 = getPinXY(iDac sprintf(nil "BP%d" bi))
            yBus = -3.375 - xIdx * 0.125
            saWireLbl(cv p1 list(16.00 + xIdx * 0.125 cadr(p1)) sprintf(nil "BP%d" bi) list(15.125 cadr(p1)))
            saWire(cv list(list(16.00 + xIdx * 0.125 cadr(p1)) list(16.00 + xIdx * 0.125 yBus) list(2.375 - xIdx * 0.125 yBus) list(2.375 - xIdx * 0.125 cadr(p2)) p2))
            xIdx = xIdx + 1
        )
        for(bi 0 7
            p1 = getPinXY(iLog sprintf(nil "bn%d" bi))
            p2 = getPinXY(iDac sprintf(nil "BN%d" bi))
            yBus = -4.50 - bi * 0.125
            saWireLbl(cv p1 list(17.125 + bi * 0.125 cadr(p1)) sprintf(nil "BN%d" bi) list(15.125 cadr(p1)))
            saWire(cv list(list(17.125 + bi * 0.125 cadr(p1)) list(17.125 + bi * 0.125 yBus) list(1.25 - bi * 0.125 yBus) list(1.25 - bi * 0.125 cadr(p2)) p2))
        )
    )
    saAudit(cv "sar_adc_top" outF)

    ; 5. Clean continuously-wired tb_sar_adc_top (getPinXY + continuous gnd! bus)
    cv = dbOpenCellViewByType(libName "tb_sar_adc_top" "schematic" "schematic" "w")
    let((iAdc iIdac iVdd iVrefp iVcm iVrefn iClk iSinp iSinn iGnd yGnd p1 p2)
        yGnd = -2.00
        iAdc  = saPlace(cv libName "sar_adc_top"  "symbol" "I_DUT"  list(3.50 1.00) "R0" nil)
        iIdac = saPlace(cv libName "ideal_dac_8b" "symbol" "I_IDAC" list(8.50 1.25) "R0" nil)

        ; All 7 voltage sources in ONE horizontal row (y=1.50, distinct x!) -> ZERO PLUS/MINUS collisions!
        iVdd   = saPlace(cv "analogLib" "vdc"    "symbol" "V_VDD"  list(-6.50 1.50) "R0" '(("vdc" "1.2")))
        iVrefp = saPlace(cv "analogLib" "vdc"    "symbol" "V_REFP" list(-5.50 1.50) "R0" '(("vdc" "1.2")))
        iVcm   = saPlace(cv "analogLib" "vdc"    "symbol" "V_CM"   list(-4.50 1.50) "R0" '(("vdc" "0.6")))
        iVrefn = saPlace(cv "analogLib" "vdc"    "symbol" "V_REFN" list(-3.50 1.50) "R0" '(("vdc" "0")))
        iClk   = saPlace(cv "analogLib" "vpulse" "symbol" "V_CLK"  list(-2.50 1.50) "R0"
            '(("v1" "0") ("v2" "1.2") ("td" "0") ("tr" "50p") ("tf" "50p") ("pw" "25n") ("per" "100n")))
        iSinp  = saPlace(cv "analogLib" "vsin"   "symbol" "V_INP"  list(-1.50 1.50) "R0"
            '(("vdc" "0.6") ("va" "0.58") ("freq" "1.484375M")))
        iSinn  = saPlace(cv "analogLib" "vsin"   "symbol" "V_INN"  list(-0.50 1.50) "R0"
            '(("vdc" "0.6") ("va" "-0.58") ("freq" "1.484375M")))
        iGnd   = saPlace(cv "analogLib" "gnd"    "symbol" "I_GND"  list(-6.50 yGnd) "R0" nil)

        ; Continuous ground bus ending cleanly at I_IDAC.vss drop
        saWire(cv list(list(-6.50 yGnd) list(car(getPinXY(iIdac "vss"))-0.25 yGnd)))
        foreach(ss (list iVdd iVrefp iVcm iVrefn iClk iSinp iSinn)
            saWire(cv list(getPinXY(ss "MINUS") list(car(getPinXY(ss "MINUS")) yGnd)))
        )
        saWire(cv list(getPinXY(iAdc "VSS") list(2.00 cadr(getPinXY(iAdc "VSS"))) list(2.00 yGnd)))
        saWire(cv list(getPinXY(iIdac "vss") list(car(getPinXY(iIdac "vss"))-0.25 cadr(getPinXY(iIdac "vss"))) list(car(getPinXY(iIdac "vss"))-0.25 yGnd)))

        ; Supply/ref/clock/input Manhattan connections into I_DUT (outer-to-inner exact pin order -> ZERO crossings!)
        saWire(cv list(getPinXY(iVdd "PLUS")   list(-6.50 5.50) list(2.875 5.50) list(2.875 cadr(getPinXY(iAdc "VDD"))) getPinXY(iAdc "VDD")))
        saWire(cv list(getPinXY(iVrefp "PLUS") list(-5.50 5.25) list(2.625 5.25) list(2.625 cadr(getPinXY(iAdc "VREFP"))) getPinXY(iAdc "VREFP")))
        saWire(cv list(getPinXY(iVcm "PLUS")   list(-4.50 5.00) list(2.50  5.00) list(2.50  cadr(getPinXY(iAdc "VCM"))) getPinXY(iAdc "VCM")))
        saWire(cv list(getPinXY(iVrefn "PLUS") list(-3.50 4.75) list(2.75  4.75) list(2.75  cadr(getPinXY(iAdc "VREFN"))) getPinXY(iAdc "VREFN")))
        saWire(cv list(getPinXY(iClk "PLUS")   list(-2.50 4.50) list(2.375 4.50) list(2.375 cadr(getPinXY(iAdc "CLK_SAMP"))) getPinXY(iAdc "CLK_SAMP")))
        saWire(cv list(getPinXY(iSinp "PLUS")  list(-1.50 4.25) list(2.125 4.25) list(2.125 cadr(getPinXY(iAdc "VINP"))) getPinXY(iAdc "VINP")))
        saWire(cv list(getPinXY(iSinn "PLUS")  list(-0.50 4.00) list(2.25  4.00) list(2.25  cadr(getPinXY(iAdc "VINN"))) getPinXY(iAdc "VINN")))

        ; EOC & D0..D7 straight horizontal zero-crossing bus from I_DUT -> I_IDAC!
        saWireLbl(cv getPinXY(iAdc "EOC") list(8.00 cadr(getPinXY(iAdc "EOC"))) "EOC" list(6.50 cadr(getPinXY(iAdc "EOC"))))
        saWire(cv list(list(8.00 cadr(getPinXY(iAdc "EOC"))) list(8.00 cadr(getPinXY(iIdac "eoc"))) getPinXY(iIdac "eoc")))
        for(bi 0 7
            p1 = getPinXY(iAdc sprintf(nil "D%d" bi))
            p2 = getPinXY(iIdac sprintf(nil "d%d" bi))
            saWireLbl(cv p1 p2 sprintf(nil "D%d" bi) list(7.00 cadr(p1)))
        )
        ; VOUT_IDEAL & CMP_CLK output pins (0 floating output warnings!)
        saWireLbl(cv getPinXY(iIdac "vout") list(11.75 cadr(getPinXY(iIdac "vout"))) "VOUT_IDEAL" list(11.25 cadr(getPinXY(iIdac "vout"))))
        saPin(cv "VOUT_IDEAL" "output" list(11.75 cadr(getPinXY(iIdac "vout"))) "R0")
        saWire(cv list(getPinXY(iAdc "CMP_CLK") list(7.00 cadr(getPinXY(iAdc "CMP_CLK"))) list(7.00 4.25) list(11.75 4.25)))
        saPin(cv "CMP_CLK" "output" list(11.75 4.25) "R0")
    )
    saAudit(cv "tb_sar_adc_top" outF)

    close(outF)
    printf("=== SAR_ADC REFACTOR DONE ===\n")
    exit()
)
