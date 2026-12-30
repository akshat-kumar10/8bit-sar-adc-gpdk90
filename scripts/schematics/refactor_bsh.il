; refactor_bsh.il - Textbook-wired Dessouky-Kaiser bootstrapped_sh schematic in sar_adc_90nm
; Continuous horizontal VDD/VSS rails, getPinXY + Manhattan wiring, 0 stub-and-label islands!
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
procedure(bsWire(cv pts) schCreateWire(cv "draw" "full" pts 0.0625 0.0625 0.0))
procedure(bsWireLbl(cv p1 p2 netName lblPt)
    let((wl wo)
        wl = bsWire(cv list(p1 p2))
        wo = car(wl)
        when(wo && netName schCreateWireLabel(cv wo lblPt netName "lowerCenter" "R0" "stick" 0.05 nil))
        wl
    )
)
procedure(bsPlace(cv lib cell view name xy rot props)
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
procedure(bsPin(cv pinName dir xy rot)
    let((pm)
        pm = cond(
            (dir == "input"  dbOpenCellViewByType("basic" "ipin"  "symbol" "" "r"))
            (t               dbOpenCellViewByType("basic" "iopin" "symbol" "" "r"))
        )
        schCreatePin(cv pm pinName dir nil xy rot)
    )
)
procedure(bsMos(cv isPmos name xy rot fw fingers lStr)
    bsPlace(cv "gpdk090" (if isPmos "pmos1v" "nmos1v") "symbol" name xy rot
        list(list("fw" sprintf(nil "%gu" fw))
             list("fingers" sprintf(nil "%d" fingers))
             list("w" sprintf(nil "%gu" fw * fingers))
             list("l" lStr)
             list("m" "1")))
)
procedure(bsMim(cv name xy wUm lUm)
    let((areaStr perimStr cVal cStr)
        areaStr  = sprintf(nil "%.4fp" wUm * lUm)
        perimStr = sprintf(nil "%.4fu" 2.0 * (wUm + lUm))
        cVal     = wUm * lUm * 1.0 + 2.0 * (wUm + lUm) * 0.1
        cStr     = sprintf(nil "%.4ff" cVal)
        bsPlace(cv "gpdk090" "mimcap" "symbol" name xy "R0"
            list(list("w" sprintf(nil "%.4fu" wUm))
                 list("l" sprintf(nil "%.4fu" lUm))
                 list("area" areaStr)
                 list("perim" perimStr)
                 list("c" cStr)
                 list("m" "1")))
    )
)

ddGetObj("gpdk090")
let((cv mpInv mnInv cBoot m1 m2 m3 m4 m5 m6 m9 m10 mKick mnSw
     yVdd yVss yVt yVb yVg yClkb yVin res)
    cv = dbOpenCellViewByType("sar_adc_90nm" "bootstrapped_sh" "schematic" "schematic" "w")
    yVdd  =  4.00
    yVt   =  3.25
    yVg   =  1.625
    yVb   =  0.25
    yVin  = -0.875
    yClkb = -1.25
    yVss  = -1.75

    ; Left-to-right textbook Dessouky-Kaiser bootstrapped switch!
    mpInv = bsMos(cv t   "MP_INV"    list(0.00  2.25) "R0" 1.0 1 "100n")
    mnInv = bsMos(cv nil "MN_INV"    list(0.00  0.50) "R0" 0.5 1 "100n")
    m1    = bsMos(cv t   "M1_CHG"    list(2.00  2.50) "R0" 2.0 1 "100n")
    cBoot = bsMim(cv     "C_BOOT"    list(3.25  2.25) 22.2 22.2)
    m2    = bsMos(cv nil "M2_BRST"   list(2.00 -0.25) "R0" 2.0 1 "100n")
    m3    = bsMos(cv nil "M3_VBIN"   list(3.75 -0.25) "R0" 2.0 1 "100n")
    m4    = bsMos(cv t   "M4_PASS"   list(5.75  2.50) "R0" 2.0 2 "100n")
    m5    = bsMos(cv nil "M5_SHLD"   list(5.75  0.875) "R0" 2.0 1 "100n")
    m6    = bsMos(cv nil "M6_PD"     list(5.75 -0.25) "R0" 2.0 1 "100n")
    m9    = bsMos(cv nil "M9_NGON"   list(8.00  0.875) "R0" 2.0 1 "100n")
    m10   = bsMos(cv t   "M10_NGOFF" list(8.00  2.50) "R0" 0.3 1 "200n")
    mKick = bsMos(cv nil "M_KICK"    list(9.75  2.50) "MX" 1.0 1 "100n")
    mnSw  = bsMos(cv nil "MN_SW"     list(11.50 0.875) "R0" 4.0 4 "100n")

    ; Continuous top VDD & bottom VSS rails (trimmed cleanly!)
    bsWire(cv list(list(-1.50 yVdd) list(10.00 yVdd)))
    bsPin(cv "VDD" "inputOutput" list(-1.50 yVdd) "R0")
    bsWire(cv list(list(-1.50 yVss) list(12.25 yVss)))
    bsPin(cv "VSS" "inputOutput" list(-1.50 yVss) "R0")

    ; Perimeter pins: CLK, VIN, VOUT
    bsWire(cv list(list(-1.50 1.375) list(-0.50 1.375)))
    bsPin(cv "CLK" "input" list(-1.50 1.375) "R0")
    bsWire(cv list(list(-0.50 2.25) getPinXY(mpInv "G")))
    bsWire(cv list(list(-0.50 0.50) getPinXY(mnInv "G")))
    bsWire(cv list(list(-0.50 2.25) list(-0.50 0.50)))
    ; CLK -> M_KICK.G (routed via top lane y=3.625)
    bsWire(cv list(list(-0.50 2.25) list(-0.50 3.625) list(9.25 3.625) list(9.25 cadr(getPinXY(mKick "G"))) getPinXY(mKick "G")))

    ; Clock inverter supplies & CLKB continuous bus
    bsWire(cv list(getPinXY(mpInv "S") list(0.25 yVdd)))
    bsWire(cv list(getPinXY(mpInv "B") list(0.50 cadr(getPinXY(mpInv "B"))) list(0.50 yVdd)))
    bsWire(cv list(getPinXY(mnInv "S") list(0.25 yVss)))
    bsWire(cv list(getPinXY(mnInv "B") list(0.50 cadr(getPinXY(mnInv "B"))) list(0.50 yVss)))
    bsWireLbl(cv getPinXY(mpInv "D") getPinXY(mnInv "D") "CLKB" list(0.25 1.375))
    bsWire(cv list(list(0.25 1.375) list(1.25 1.375) list(1.25 yClkb) list(5.25 yClkb)))
    bsWire(cv list(list(1.25 cadr(getPinXY(m2 "G"))) getPinXY(m2 "G")))
    bsWire(cv list(list(5.25 yClkb) list(5.25 cadr(getPinXY(m6 "G"))) getPinXY(m6 "G")))

    ; Continuous VT top-plate bus (starts at x=2.625 -> right at M1.D, CLEAR of M1.S!)
    bsWireLbl(cv list(2.625 yVt) list(8.75 yVt) "VT" list(4.50 yVt))
    ; M1.S jogs left at x=1.875 -> NEVER crosses VT! M1.B ties cleanly to M1.D trunk at x=2.625!
    bsWire(cv list(getPinXY(m1 "S") list(1.875 cadr(getPinXY(m1 "S"))) list(1.875 yVdd)))
    bsWire(cv list(getPinXY(m1 "D") list(2.625 cadr(getPinXY(m1 "D"))) list(2.625 yVt)))
    bsWire(cv list(getPinXY(m1 "B") list(2.625 cadr(getPinXY(m1 "B")))))
    bsWire(cv list(getPinXY(cBoot "PLUS") list(3.25 yVt)))
    bsWire(cv list(getPinXY(m4 "S") list(6.00 yVt)))
    bsWire(cv list(getPinXY(m4 "B") list(6.375 cadr(getPinXY(m4 "B"))) list(6.375 yVt)))
    bsWire(cv list(getPinXY(m10 "S") list(8.25 yVt)))
    bsWire(cv list(getPinXY(m10 "B") list(8.75 cadr(getPinXY(m10 "B"))) list(8.75 yVt)))

    ; Continuous VB bottom-plate bus (yVb=0.25): C_BOOT-, M2.D, M3.D, M9.S
    bsWireLbl(cv list(2.25 yVb) list(8.25 yVb) "VB" list(3.25 yVb))
    bsWire(cv list(getPinXY(cBoot "MINUS") list(3.25 yVb)))
    bsWire(cv list(getPinXY(m2 "D") list(2.25 yVb)))
    bsWire(cv list(getPinXY(m3 "D") list(4.00 yVb)))
    bsWire(cv list(getPinXY(m9 "S") list(8.25 yVb)))

    ; Continuous VG bootstrapped gate bus (yVg=1.50 -> CLEAR of NG=1.875, all clean T-junctions!)
    bsWireLbl(cv list(1.625 1.50) list(11.50 1.50) "VG" list(6.875 1.50))
    bsWire(cv list(getPinXY(m1 "G") list(1.625 cadr(getPinXY(m1 "G"))) list(1.625 1.50)))
    bsWire(cv list(getPinXY(m3 "G") list(3.50 cadr(getPinXY(m3 "G"))) list(3.50 1.50)))
    ; M4.D jogs to x=5.875, M5.D jogs to x=6.125 (no 4-way cross!)
    bsWire(cv list(getPinXY(m4 "D") list(5.875 cadr(getPinXY(m4 "D"))) list(5.875 1.50)))
    bsWire(cv list(getPinXY(m5 "D") list(6.125 cadr(getPinXY(m5 "D"))) list(6.125 1.50)))
    ; M10.G jogs to x=7.375, M9.G jogs to x=7.625 (no 4-way cross!)
    bsWire(cv list(getPinXY(m10 "G") list(7.375 cadr(getPinXY(m10 "G"))) list(7.375 1.50)))
    bsWire(cv list(getPinXY(m9  "G") list(7.625 cadr(getPinXY(m9  "G"))) list(7.625 1.50)))
    bsWire(cv list(getPinXY(mKick "D") list(10.00 1.50)))
    bsWire(cv list(getPinXY(mnSw "G") list(11.50 1.50)))

    ; NG bus (y=1.875): M4.G (5.25), M9.D (8.50), M10.D (8.25) - strictly clear of VG (y=1.50) and M5.G (x=4.875)!
    bsWireLbl(cv list(5.25 1.875) list(8.50 1.875) "NG" list(6.75 1.875))
    bsWire(cv list(getPinXY(m4 "G") list(5.25 cadr(getPinXY(m4 "G"))) list(5.25 1.875)))
    bsWire(cv list(getPinXY(m9 "D") list(8.50 cadr(getPinXY(m9 "D"))) list(8.50 1.875)))
    bsWire(cv list(getPinXY(m10 "D") list(8.25 1.875)))

    ; NINT: M5.S <-> M6.D; M5.G -> VDD; M_KICK.S -> VDD
    bsWireLbl(cv getPinXY(m5 "S") getPinXY(m6 "D") "NINT" list(6.25 0.375))
    bsWire(cv list(getPinXY(m5 "G") list(4.875 cadr(getPinXY(m5 "G"))) list(4.875 yVdd)))
    bsWire(cv list(getPinXY(mKick "S") list(10.00 yVdd)))

    ; All remaining NMOS sources & bulks -> VSS rail
    bsWire(cv list(getPinXY(m2 "S") list(2.25 yVss)))
    bsWire(cv list(getPinXY(m2 "B") list(2.625 cadr(getPinXY(m2 "B"))) list(2.625 yVss)))
    bsWire(cv list(getPinXY(m3 "B") list(4.375 cadr(getPinXY(m3 "B"))) list(4.375 yVss)))
    bsWire(cv list(getPinXY(m5 "B") list(6.50 cadr(getPinXY(m5 "B"))) list(6.50 cadr(getPinXY(m6 "B"))) list(6.50 yVss)))
    bsWire(cv list(getPinXY(m6 "S") list(6.00 yVss)))
    bsWire(cv list(getPinXY(m6 "B") list(6.50 cadr(getPinXY(m6 "B")))))
    bsWire(cv list(getPinXY(m9 "B") list(8.625 cadr(getPinXY(m9 "B"))) list(8.625 yVss)))
    bsWire(cv list(getPinXY(mKick "B") list(10.50 cadr(getPinXY(mKick "B"))) list(10.50 yVss)))
    bsWire(cv list(getPinXY(mnSw "B") list(12.25 cadr(getPinXY(mnSw "B"))) list(12.25 yVss)))

    ; VIN bus -> M3.S & MN_SW.S; VOUT -> MN_SW.D
    bsWire(cv list(list(-1.50 yVin) list(11.75 yVin)))
    bsPin(cv "VIN" "inputOutput" list(-1.50 yVin) "R0")
    bsWire(cv list(getPinXY(m3 "S") list(4.00 yVin)))
    bsWire(cv list(getPinXY(mnSw "S") list(11.75 yVin)))

    bsWire(cv list(getPinXY(mnSw "D") list(11.75 1.375) list(12.75 1.375)))
    bsPin(cv "VOUT" "inputOutput" list(12.75 1.375) "R0")

    res = schCheck(cv)
    printf("=== BOOTSTRAPPED_SH: errors=%d warnings=%d nets=%d terms=%d ===\n" car(res) cadr(res) length(cv~>nets) length(cv~>terminals))
    dbSave(cv)
    dbClose(cv)
    exit()
)
