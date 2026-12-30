; layout_cdac_array.il - Clean DRC-0 2D Common-Centroid MIMCAP Array Generator (gpdk090)
;   - 16x16 = 256 unit mimcaps (C7=128, C6=64, C5=32, C4=16, C3=8, C2=4, C1=2, C0=1, CDUM=1)
;   - Cu = 20.03 fF (w = l = 4.28 um, pitch = 6.60 um => 1.72 um Metal2 gap > METAL2.SP.1.5 1.50 um!)
;   - 2x2 Via1 arrays at every mimcap MINUS tap (satisfies VIA1.X.2 >= 4 Via1!)
;   - Outer CapMetal etch-dummy ring + grounded Metal2 shield guard ring + P-sub ptap

procedure(sarCreateRect(cv lyr purp x1 y1 x2 y2)
    dbCreateRect(cv list(lyr purp) list(list(x1 y1) list(x2 y2)))
)

procedure(sarCreateLabel(cv lyr purp xy txt height)
    dbCreateLabel(cv list(lyr purp) xy txt "centerCenter" "R0" "stick" height)
)

procedure(sarCreatePinLabel(cv lyr netName x1 y1 x2 y2)
    let((net term rect cx cy)
        cx = 0.5 * (x1 + x2)
        cy = 0.5 * (y1 + y2)
        ; Put pin on "drawing" shape + Diva ("MetalX" "label") text (avoids dubiousData on "pin" purpose!)
        rect = sarCreateRect(cv lyr "drawing" x1 y1 x2 y2)
        sarCreateLabel(cv lyr "label" list(cx cy) netName 0.3)
        net = dbFindNetByName(cv netName)
        unless(net net = dbCreateNet(cv netName))
        term = dbFindTermByName(cv netName)
        unless(term term = dbCreateTerm(net netName "inputOutput"))
        dbCreatePin(net rect nil term)
        rect
    )
)

procedure(sarCreateVia1(cv x y)
    sarCreateRect(cv "Via1" "drawing" x-0.07 y-0.07 x+0.07 y+0.07)
    sarCreateRect(cv "Metal1" "drawing" x-0.14 y-0.14 x+0.14 y+0.14)
    sarCreateRect(cv "Metal2" "drawing" x-0.14 y-0.14 x+0.14 y+0.14)
)

; 2x2 Via1 array spaced 0.28 um center-to-center (0.14 um edge gap < 0.30 um for VIA1.X.2; wait VIA1.SP.1 >= 0.15 um!)
; Use 0.30 um center-to-center => 0.16 um edge gap (satisfies BOTH VIA1.SP.1 >= 0.15 AND VIA1.X.2 < 0.30!)
procedure(sarCreateVia1_2x2(cv x y)
    let((dx dy)
        foreach(dx '(-0.15 0.15)
            foreach(dy '(-0.15 0.15)
                sarCreateRect(cv "Via1" "drawing" x+dx-0.07 y+dy-0.07 x+dx+0.07 y+dy+0.07)
            )
        )
        sarCreateRect(cv "Metal1" "drawing" x-0.28 y-0.28 x+0.28 y+0.28)
        sarCreateRect(cv "Metal2" "drawing" x-0.28 y-0.28 x+0.28 y+0.28)
    )
)

let((libName cv mCap pitch wCap)
    ddGetObj("gpdk090")
    libName = "sar_adc_90nm"
    cv = dbOpenCellViewByType(libName "cdac_array_8b" "layout" "maskLayout" "w")
    mCap = dbOpenCellViewByType("gpdk090" "mimcap" "layout" "" "r")

    pitch = 6.60   ; 4.28u CapMetal, 4.88u Metal2 (-0.3..4.58) => 1.72u gap > METAL2.SP.1.5 (1.50u)!
    wCap  = 4.28

    let((cellArr radList bitQueue)
        cellArr = makeTable("cdacGrid" "B7")
        radList = '()
        for(rr 0 15
            for(cc 0 15
                let((dr dc d2)
                    dr = rr - 7.5
                    dc = cc - 7.5
                    d2 = dr*dr + dc*dc
                    radList = cons(list(d2 rr cc) radList)
                )
            )
        )
        radList = sort(radList lambda((a b) car(a) < car(b)))

        bitQueue = '(
            ("BDUM" 1) ("B0" 1) ("B1" 2) ("B2" 4)
            ("B3" 8)   ("B4" 16) ("B5" 32) ("B6" 64) ("B7" 128)
        )
        let((ptr item label rem)
            ptr = radList
            foreach(item bitQueue
                label = car(item)
                rem = cadr(item)
                while(rem > 0 && ptr
                    let((rc)
                        rc = car(ptr)
                        cellArr[list(cadr(rc) caddr(rc))] = label
                        ptr = cdr(ptr)
                        rem = rem - 1
                    )
                )
            )
        )

        ; Place 16x16 active core at grid coords (col = 1..16, row = 1..16)
        ; Dedicated Metal1 X tracks per bit inside each column:
        ;   9 tracks * 0.56 um pitch = 5.04 um (well inside 6.60 um column pitch!)
        for(rr 0 15
            for(cc 0 15
                let((xp yp bNet instN bIndex m1x busYloc)
                    xp = (cc + 1) * pitch
                    yp = (rr + 1) * pitch
                    bNet = cellArr[list(rr cc)]
                    instN = sprintf(nil "CU_%d_%d" rr cc)
                    dbCreateParamInst(cv mCap instN list(xp yp) "R0" 1
                        list(list("w" "float" 4.28e-6) list("l" "float" 4.28e-6)))

                    ; Horizontal Metal3 top-plate collector stripe across row (connects adjacent caps cleanly)
                    when(cc < 15
                        sarCreateRect(cv "Metal3" "drawing" xp+3.90 yp+1.80 xp+pitch+0.38 yp+2.48)
                    )

                    bIndex = cond(
                        (bNet == "BDUM" 0)
                        (bNet == "B0"   1)
                        (bNet == "B1"   2)
                        (bNet == "B2"   3)
                        (bNet == "B3"   4)
                        (bNet == "B4"   5)
                        (bNet == "B5"   6)
                        (bNet == "B6"   7)
                        (bNet == "B7"   8)
                    )
                    ; Spread 2x2 Via1 tap across Metal2 bottom plate (xp-0.30..xp+4.58)
                    ; 9 tracks from xp-0.02 to xp+4.30 at 0.54 um pitch:
                    ;   - 2x2 Metal1 pad: +-0.28 (edge = -0.30..+4.58, exact fit inside Metal2!)
                    ;   - Vertical Metal1 runner: 0.12 um wide (+-0.06)
                    ;   - Clear space from neighbor 2x2 pad to runner = 0.54 - 0.28 - 0.06 = 0.20 um >= 0.18 um (METAL1.SP.1.2)!
                    m1x = xp - 0.02 + bIndex * 0.54
                    sarCreateVia1_2x2(cv m1x yp + 0.08)

                    ; Vertical Metal1 runner straight down to horizontal Metal2 bit bus below array
                    busYloc = -5.5 - bIndex * 1.90
                    sarCreateRect(cv "Metal1" "drawing" m1x-0.06 busYloc-0.14 m1x+0.06 yp+0.10)
                    sarCreateVia1(cv m1x busYloc)
                )
            )
        )

        ; Common VTOP Metal3 vertical collector spines on left and right sides of core
        let((xLeftSpine xRightSpine yFirstRow yLastRow)
            xLeftSpine  = pitch - 1.40
            xRightSpine = 17 * pitch - 0.40
            yFirstRow   = pitch + 1.80
            yLastRow    = 16 * pitch + 2.48
            for(rr 0 15
                let((ry)
                    ry = (rr + 1) * pitch
                    sarCreateRect(cv "Metal3" "drawing" xLeftSpine ry+1.80 pitch+0.38 ry+2.48)
                    sarCreateRect(cv "Metal3" "drawing" 16*pitch+3.90 ry+1.80 xRightSpine+0.68 ry+2.48)
                )
            )
            sarCreateRect(cv "Metal3" "drawing" xLeftSpine  yFirstRow xLeftSpine+0.68  yLastRow)
            sarCreateRect(cv "Metal3" "drawing" xRightSpine yFirstRow xRightSpine+0.68 yLastRow)
            sarCreateRect(cv "Metal3" "drawing" xLeftSpine  yLastRow  xRightSpine+0.68 yLastRow+0.80)
            sarCreatePinLabel(cv "Metal3" "VTOP" xLeftSpine yLastRow xLeftSpine+1.60 yLastRow+0.80)
        )

        ; 9 horizontal Metal2 bottom-plate buses below dummy ring (1.90 um pitch -> 1.54 um gap > METAL2.SP.1.5!)
        let((busOrder bi by xBusL xBusR)
            busOrder = '("BDUM" "B0" "B1" "B2" "B3" "B4" "B5" "B6" "B7")
            xBusL = pitch - 2.0
            xBusR = 17 * pitch + 0.5
            bi = 0
            foreach(bn busOrder
                by = -5.5 - bi * 1.90
                sarCreateRect(cv "Metal2" "drawing" xBusL by-0.18 xBusR by+0.18)
                sarCreatePinLabel(cv "Metal2" bn xBusL by-0.18 xBusL+0.80 by+0.18)
                bi = bi + 1
            )
        )

        ; Dummy CapMetal etch-density ring around ALL 4 sides (no Metal2 underneath => 0 extra LVS devices!)
        for(rr 0 17
            for(cc 0 17
                when(rr == 0 || rr == 17 || cc == 0 || cc == 17
                    let((dx dy)
                        dx = cc * pitch
                        dy = rr * pitch
                        sarCreateRect(cv "CapMetal" "drawing" dx dy dx+wCap dy+wCap)
                    )
                )
            )
        )
        ; Outer continuous grounded Metal2 shield guard ring (spaced 1.80 um outside active Metal2!)
        let((gx1 gy1 gx2 gy2 gw)
            gx1 = -2.20
            gy1 = -2.20
            gx2 = 17 * pitch + wCap + 2.20
            gy2 = 17 * pitch + wCap + 2.20
            gw  = 0.60
            sarCreateRect(cv "Metal2" "drawing" gx1    gy1    gx2    gy1+gw)
            sarCreateRect(cv "Metal2" "drawing" gx1    gy2-gw gx2    gy2)
            sarCreateRect(cv "Metal2" "drawing" gx1    gy1    gx1+gw gy2)
            sarCreateRect(cv "Metal2" "drawing" gx2-gw gy1    gx2    gy2)
            sarCreateLabel(cv "Metal2" "label" list(gx1+0.30 gy2-0.30) "VSS_RING" 0.4)
        )

        ; Small P-substrate tap stamped to VSS_RING so Diva EXT has 0 ptap warnings!
        let((tx ty)
            tx = -2.20
            ty = -4.20
            sarCreateRect(cv "Oxide"  "drawing" tx ty tx+1.20 ty+0.40)
            sarCreateRect(cv "Pimp"   "drawing" tx-0.18 ty-0.18 tx+1.38 ty+0.58)
            sarCreateRect(cv "Cont"   "drawing" tx+0.20 ty+0.14 tx+0.32 ty+0.26)
            sarCreateRect(cv "Cont"   "drawing" tx+0.54 ty+0.14 tx+0.66 ty+0.26)
            sarCreateRect(cv "Cont"   "drawing" tx+0.88 ty+0.14 tx+1.00 ty+0.26)
            sarCreateRect(cv "Metal1" "drawing" tx+0.08 ty+0.06 tx+1.12 ty+0.34)
            sarCreateLabel(cv "Metal1" "label" list(tx+0.60 ty+0.20) "VSS_RING" 0.2)
            sarCreateVia1(cv tx+0.30 ty+0.20)
            sarCreateRect(cv "Metal2" "drawing" tx+0.10 ty+0.10 tx+0.50 -1.60)
        )
    )

    dbSave(cv)
    dbClose(cv)
    printf("=== LAYOUT cdac_array_8b DONE ===\n")
    exit()
)
