; layout_strongarm.il - Clean DRC-0 & LVS-Clean StrongARM Comparator Layout (gpdk090)
; Strict orthogonal layer discipline:
;   - Metal1: local vertical S/D contacts & local gate tap pads ONLY (zero crossings!)
;   - Metal2: horizontal inter-device buses (VINP, VINN, TAIL, DI_N, DI_P, OUTN, OUTP, CLK_TOP)
;   - Metal3: vertical trunk routing bridging between rows (zero shorts!)
; Features:
;   - Common-centroid ABBA-BAAB differential input pair: [DUM_L] A1 B1 B2 A2 | A3 B3 B4 A4 [DUM_R]
;   - Field-oxide dummy poly fingers on both edges (matched etch, 0 extra LVS devices!)
;   - Continuous P-substrate guard ring (VSS) & N-well tap strip (VDD)

procedure(saRect(cv lyr purp x1 y1 x2 y2)
    dbCreateRect(cv list(lyr purp) list(list(x1 y1) list(x2 y2)))
)

procedure(saLabel(cv lyr purp xy txt h)
    dbCreateLabel(cv list(lyr purp) xy txt "centerCenter" "R0" "stick" h)
)

procedure(saPin(cv lyr netName dir x1 y1 x2 y2)
    let((net term rect cx cy)
        cx = 0.5 * (x1 + x2)
        cy = 0.5 * (y1 + y2)
        rect = saRect(cv lyr "drawing" x1 y1 x2 y2)
        saLabel(cv lyr "label" list(cx cy) netName 0.16)
        net = dbFindNetByName(cv netName)
        unless(net net = dbCreateNet(cv netName))
        term = dbFindTermByName(cv netName)
        unless(term term = dbCreateTerm(net netName dir))
        dbCreatePin(net rect nil term)
        rect
    )
)

procedure(saCont(cv x y)
    saRect(cv "Cont" "drawing" x-0.06 y-0.06 x+0.06 y+0.06)
)

procedure(saVia1(cv x y)
    saRect(cv "Via1" "drawing" x-0.07 y-0.07 x+0.07 y+0.07)
    saRect(cv "Metal1" "drawing" x-0.15 y-0.15 x+0.15 y+0.15)
    saRect(cv "Metal2" "drawing" x-0.15 y-0.15 x+0.15 y+0.15)
)

procedure(saVia2(cv x y)
    saRect(cv "Via2" "drawing" x-0.07 y-0.07 x+0.07 y+0.07)
    saRect(cv "Metal2" "drawing" x-0.15 y-0.15 x+0.15 y+0.15)
    saRect(cv "Metal3" "drawing" x-0.15 y-0.15 x+0.15 y+0.15)
)

procedure(saVia12(cv x y)
    saVia1(cv x y)
    saVia2(cv x y)
)

procedure(saVLine(cv lyr x y1 y2 w)
    saRect(cv lyr "drawing" x - 0.5*w min(y1 y2) x + 0.5*w max(y1 y2))
)

procedure(saHLine(cv lyr y x1 x2 w)
    saRect(cv lyr "drawing" min(x1 x2) y - 0.5*w max(x1 x2) y + 0.5*w)
)

procedure(saContRowX(cv x1 x2 y)
    let((xc)
        xc = x1
        while(xc <= x2 + 0.001
            saCont(cv xc y)
            xc = xc + 0.34
        )
    )
)

procedure(saContColY(cv x y1 y2)
    let((yc)
        yc = y1
        while(yc <= y2 + 0.001
            saCont(cv x yc)
            yc = yc + 0.34
        )
    )
)

; Build shared-diffusion multi-finger MOS strip with clean spacing (pitch >= 0.64 um!)
procedure(saBuildStrip(cv isPmos y0 wOx lPoly nFingers pitch xStart)
    let((sdW xEnd gateXs stripXs gx)
        sdW = pitch - lPoly
        xEnd = xStart + nFingers * pitch + sdW
        saRect(cv "Oxide" "drawing" xStart y0 xEnd y0 + wOx)
        if(isPmos then
            saRect(cv "Pimp"  "drawing" xStart - 0.20 y0 - 0.22 xEnd + 0.20 y0 + wOx + 0.22)
            saRect(cv "Nwell" "drawing" xStart - 0.45 y0 - 0.45 xEnd + 0.45 y0 + wOx + 0.45)
        else
            saRect(cv "Nimp"  "drawing" xStart - 0.20 y0 - 0.22 xEnd + 0.20 y0 + wOx + 0.22)
        )
        gateXs = '()
        stripXs = list(xStart + 0.5 * sdW)
        for(k 0 nFingers - 1
            gx = xStart + sdW + k * pitch
            saRect(cv "Poly" "drawing" gx y0 - 0.24 gx + lPoly y0 + wOx + 0.24)
            gateXs = cons(gx + 0.5 * lPoly gateXs)
            stripXs = cons(gx + lPoly + 0.5 * sdW stripXs)
        )
        let((sList cx)
            sList = reverse(stripXs)
            foreach(cx sList
                saVLine(cv "Metal1" cx y0 + 0.04 y0 + wOx - 0.04 0.16)
                saContColY(cv cx y0 + 0.18 y0 + wOx - 0.18)
            )
            list(reverse(gateXs) sList xStart xEnd)
        )
    )
)

; Tap poly gate directly to Metal2 via a tiny isolated local Metal1 pad (NO horizontal Metal1!)
procedure(saGateToM2(cv gx yPoly yTap isTop)
    let((y1 y2)
        if(isTop then
            y1 = yPoly
            y2 = yTap + 0.12
        else
            y1 = yTap - 0.12
            y2 = yPoly
        )
        saRect(cv "Poly" "drawing" gx - 0.11 y1 gx + 0.11 y2)
        saCont(cv gx yTap)
        saVia1(cv gx yTap)
    )
)

let((libName cv pitch lIn wIn yTail yIn yNLat yPLat
     yVssRail yClkLow yTailBus yVinp yVinn yDinBus yDipBus yOutnBus yOutpBus yClkTop yVddRail
     resTail resIn rN1 rN2 rR1 rR3 rP1 rP2 rR4 rR2)
    ddGetObj("gpdk090")
    libName = "sar_adc_90nm"
    cv = dbOpenCellViewByType(libName "strongarm_comp" "layout" "maskLayout" "w")

    ; Generous pitch (0.72u) gives plenty of space for 0.28u Via1/Via2 pads (0.44u gap >> 0.15u)!
    pitch = 0.72
    lIn   = 0.20
    wIn   = 2.00

    ; Clean vertical floorplan (zero congestion, zero Metal1 crossings!)
    yVssRail = -2.20
    yClkLow  = -0.95
    yTail    =  0.00   ; [0.00, 2.00]
    yTailBus =  2.75   ; Metal2
    yVinp    =  3.35   ; Metal2
    yIn      =  4.30   ; [4.30, 6.30]
    yVinn    =  7.25   ; Metal2
    yDinBus  =  7.90   ; Metal2
    yDipBus  =  8.50   ; Metal2
    yNLat    =  9.40   ; [9.40, 10.40]
    yOutnBus = 11.40   ; Metal2
    yOutpBus = 12.05   ; Metal2
    yPLat    = 13.40   ; [13.40, 15.40]
    yClkTop  = 16.45   ; Metal2
    yVddRail = 17.30   ; Metal1/Metal2

    ; =========================================================================
    ; 1. COMMON-CENTROID ABBA-BAAB DIFFERENTIAL INPUT PAIR (M_IN1=A, M_IN2=B)
    ;    Width: 8*0.72 + 0.52 = 6.28 um (x = 0.00 .. 6.28, center = 3.14)
    ;    Strips (0..8): DI_N, TAIL, DI_P, TAIL, DI_N, TAIL, DI_P, TAIL, DI_N
    ;    Gates  (0..7): A1(VINP) B1(VINN) B2(VINN) A2(VINP) | A3(VINP) B3(VINN) B4(VINN) A4(VINP)
    ; =========================================================================
    resIn = saBuildStrip(cv nil yIn wIn lIn 8 pitch 0.00)
    let((gXs sXs xL xR dumL dumR)
        gXs  = car(resIn)
        sXs  = cadr(resIn)
        xL   = caddr(resIn)
        xR   = cadddr(resIn)

        ; Matched dummy poly fingers on outer edges (over field oxide -> 0 extra LVS devices!)
        dumL = xL - 0.50
        dumR = xR + 0.50
        saRect(cv "Poly" "drawing" dumL-0.10 yIn-0.24 dumL+0.10 yIn+wIn+0.24)
        saRect(cv "Poly" "drawing" dumR-0.10 yIn-0.24 dumR+0.10 yIn+wIn+0.24)
        saGateToM2(cv dumL yIn-0.24 2.75 nil)
        saGateToM2(cv dumR yIn-0.24 2.75 nil)
        saVia2(cv dumL 2.75)
        saVia2(cv dumR 2.75)
        saVLine(cv "Metal3" dumL yVssRail 2.75 0.18)
        saVLine(cv "Metal3" dumR yVssRail 2.75 0.18)
        saVia2(cv dumL yVssRail)
        saVia2(cv dumR yVssRail)
        saVia1(cv dumL yVssRail)
        saVia1(cv dumR yVssRail)

        ; Horizontal Metal2 gate buses (VINP below, VINN above)
        saHLine(cv "Metal2" yVinp -2.80 nth(7 gXs)+0.16 0.22)
        saHLine(cv "Metal2" yVinn -2.80 nth(6 gXs)+0.16 0.22)
        foreach(gIdx '(0 3 4 7) saGateToM2(cv nth(gIdx gXs) yIn-0.24 yVinp nil))
        foreach(gIdx '(1 2 5 6) saGateToM2(cv nth(gIdx gXs) yIn+wIn+0.24 yVinn t))
        saPin(cv "Metal2" "VINP" "input" -3.30 yVinp-0.14 -2.50 yVinp+0.14)
        saPin(cv "Metal2" "VINN" "input" -3.30 yVinn-0.14 -2.50 yVinn+0.14)

        ; Diffusion connections via Metal2 -> Metal3 vertical jumps (ZERO Metal1 crossings!)
        saHLine(cv "Metal2" yTailBus nth(1 sXs)-0.16 nth(7 sXs)+0.16 0.22)
        foreach(si '(1 3 5 7)
            let((sx)
                sx = nth(si sXs)
                saVia1(cv sx yIn+0.22)
                saVia2(cv sx yIn+0.22)
                saVLine(cv "Metal3" sx yTailBus yIn+0.22 0.18)
                saVia2(cv sx yTailBus)
            )
        )
        saHLine(cv "Metal2" yDinBus -1.80 nth(8 sXs)+0.16 0.22)
        foreach(si '(0 4 8)
            let((sx)
                sx = nth(si sXs)
                saVia1(cv sx yIn+wIn-0.22)
                saVia2(cv sx yIn+wIn-0.22)
                saVLine(cv "Metal3" sx yIn+wIn-0.22 yDinBus 0.18)
                saVia2(cv sx yDinBus)
            )
        )
        saHLine(cv "Metal2" yDipBus nth(2 sXs)-0.16 10.50 0.22)
        foreach(si '(2 6)
            let((sx)
                sx = nth(si sXs)
                saVia1(cv sx yIn+wIn-0.22)
                saVia2(cv sx yIn+wIn-0.22)
                saVLine(cv "Metal3" sx yIn+wIn-0.22 yDipBus 0.18)
                saVia2(cv sx yDipBus)
            )
        )
    )

    ; =========================================================================
    ; 2. TAIL SWITCH (M_TAIL: 2 fingers x 2u, l=100n) centered at x = 3.14
    ; =========================================================================
    resTail = saBuildStrip(cv nil yTail 2.00 0.10 2 0.72 2.11)
    let((gXs sXs)
        gXs = car(resTail)
        sXs = cadr(resTail)
        ; TAIL drain (strip 1) up to yTailBus via Metal3
        saVia12(cv nth(1 sXs) yTail+1.78)
        saVLine(cv "Metal3" nth(1 sXs) yTail+1.78 yTailBus 0.18)
        saVia2(cv nth(1 sXs) yTailBus)
        ; VSS sources (strips 0, 2) straight down on Metal1 to bottom VSS rail (no crossings!)
        saVLine(cv "Metal1" nth(0 sXs) yVssRail yTail+0.10 0.18)
        saVLine(cv "Metal1" nth(2 sXs) yVssRail yTail+0.10 0.18)
        ; CLK gates -> Metal2 yClkLow -> Metal3 spine on far left (x = -2.20, INSIDE guard ring? NO, OUTSIDE!)
        saHLine(cv "Metal2" yClkLow -2.60 nth(1 gXs)+0.16 0.22)
        foreach(gx gXs saGateToM2(cv gx yTail-0.24 yClkLow nil))
        saVia2(cv -2.40 yClkLow)
        saVLine(cv "Metal3" -2.40 yClkLow yPLat - 0.90 0.22)
        saVia2(cv -2.40 yPLat - 0.90)
        saPin(cv "Metal3" "CLK" "input" -3.30 yClkLow-0.14 -2.25 yClkLow+0.14)
        saHLine(cv "Metal3" yClkLow -3.30 -2.35 0.22)
    )

    ; =========================================================================
    ; 3. CROSS-COUPLED NMOS LATCH (M_N1 left, M_N2 right: pitch = 0.90 => half-pitch 0.45 -> 0.15u Metal3 gap!)
    ;    Note: rR1=-2.20, rR3=-0.95, rP1=0.65, rP2=4.55, rR4=7.40, rR2=8.95 -> all Oxide gaps >= 0.21u!
    rN1 = saBuildStrip(cv nil yNLat 1.00 0.10 2 0.90 0.65)
    rN2 = saBuildStrip(cv nil yNLat 1.00 0.10 2 0.90 4.80)
    let((sx)
        ; M_N1 sources (0, 2) -> DI_N bus (Metal3)
        foreach(si '(0 2)
            sx = nth(si cadr(rN1))
            saVia12(cv sx yNLat+0.24)
            saVLine(cv "Metal3" sx yDinBus yNLat+0.24 0.18)
            saVia2(cv sx yDinBus)
        )
        ; M_N2 sources (0, 2) -> DI_P bus (Metal3)
        foreach(si '(0 2)
            sx = nth(si cadr(rN2))
            saVia12(cv sx yNLat+0.24)
            saVLine(cv "Metal3" sx yDipBus yNLat+0.24 0.18)
            saVia2(cv sx yDipBus)
        )
        ; M_N1 drain (1) -> OUTN bus (Metal3)
        sx = nth(1 cadr(rN1))
        saVia12(cv sx yNLat+0.78)
        saVLine(cv "Metal3" sx yNLat+0.78 yOutnBus 0.18)
        saVia2(cv sx yOutnBus)
        ; M_N2 drain (1) -> OUTP bus (Metal3)
        sx = nth(1 cadr(rN2))
        saVia12(cv sx yNLat+0.78)
        saVLine(cv "Metal3" sx yNLat+0.78 yOutpBus 0.18)
        saVia2(cv sx yOutpBus)
        ; M_N1 gates -> OUTP bus (Metal3)
        foreach(gx car(rN1)
            saGateToM2(cv gx yNLat+1.24 yNLat+1.55 t)
            saVia2(cv gx yNLat+1.55)
            saVLine(cv "Metal3" gx yNLat+1.55 yOutpBus 0.18)
            saVia2(cv gx yOutpBus)
        )
        ; M_N2 gates -> OUTN bus (Metal3)
        foreach(gx car(rN2)
            saGateToM2(cv gx yNLat+1.24 yNLat+1.55 t)
            saVia2(cv gx yNLat+1.55)
            saVLine(cv "Metal3" gx yNLat+1.55 yOutnBus 0.18)
            saVia2(cv gx yOutnBus)
        )
    )

    ; Horizontal Metal2 OUTN & OUTP buses (terminate cleanly OUTSIDE right guard ring at x = 9.00)
    saHLine(cv "Metal2" yOutnBus 0.10 11.00 0.22)
    saHLine(cv "Metal2" yOutpBus 0.10 11.00 0.22)
    saPin(cv "Metal2" "OUTN" "output" 10.30 yOutnBus-0.14 11.10 yOutnBus+0.14)
    saPin(cv "Metal2" "OUTP" "output" 10.30 yOutpBus-0.14 11.10 yOutpBus+0.14)

    ; =========================================================================
    ; 4. PMOS LATCH (M_P1, M_P2) & RESET SWITCHES (M_R1..4) in unified N-well
    ;    P1/P2 stacked directly over N1/N2 with pitch = 0.90; R1..4 spaced >= 0.21u clear!
    ; =========================================================================
    rR1 = saBuildStrip(cv t yPLat 1.00 0.10 1 0.72 -2.55)
    rR3 = saBuildStrip(cv t yPLat 1.00 0.10 1 0.72 -0.95)
    rP1 = saBuildStrip(cv t yPLat 2.00 0.10 2 0.90  0.65)
    rP2 = saBuildStrip(cv t yPLat 2.00 0.10 2 0.90  4.80)
    rR4 = saBuildStrip(cv t yPLat 1.00 0.10 1 0.72  7.70)
    rR2 = saBuildStrip(cv t yPLat 1.00 0.10 1 0.72  9.30)

    ; VDD rail on Metal1 (top)
    saHLine(cv "Metal1" yVddRail -3.00 11.10 0.40)
    saPin(cv "Metal1" "VDD" "inputOutput" 10.30 yVddRail-0.20 11.10 yVddRail+0.20)

    ; PMOS sources straight up to VDD rail on Metal1
    saVLine(cv "Metal1" car(cadr(rR1)) yPLat+0.90 yVddRail 0.16)
    saVLine(cv "Metal1" car(cadr(rR3)) yPLat+0.90 yVddRail 0.16)
    saVLine(cv "Metal1" car(cadr(rR4)) yPLat+0.90 yVddRail 0.16)
    saVLine(cv "Metal1" car(cadr(rR2)) yPLat+0.90 yVddRail 0.16)
    foreach(si '(0 2)
        saVLine(cv "Metal1" nth(si cadr(rP1)) yPLat+1.90 yVddRail 0.16)
        saVLine(cv "Metal1" nth(si cadr(rP2)) yPLat+1.90 yVddRail 0.16)
    )

    ; Reset switch CLK gates go UP via Metal3? No, use Metal2 at yClkTop — WAIT: avoid crossing Metal1 VDD straps!
    ; Route CLK gates DOWN below yPLat to yClkTop? No, put yClkTop at yPLat-0.90 (BELOW PMOS, ABOVE yOutpBus)!
    let((yClkP)
        yClkP = yPLat - 0.90
        saHLine(cv "Metal2" yClkP -2.60 car(car(rR2))+0.20 0.22)
        saVia2(cv -2.40 yClkP)
        foreach(rObj list(rR1 rR3 rR4 rR2)
            saGateToM2(cv car(car(rObj)) yPLat-0.24 yClkP nil)
        )
    )
    ; Note: adjust left Metal3 CLK spine stop to yClkP (yPLat - 0.70) — wait also keep clean from yOutnBus/yOutpBus!
    ; Actually x = -2.40 is LEFT of yOutnBus/yOutpBus (which start at 0.10!), so ZERO crossing!

    ; PMOS latch gates (M_P1 -> OUTP, M_P2 -> OUTN) on Metal3 directly down to yOutpBus / yOutnBus
    ; Use yTap = yPLat - 1.05? Wait: keep distinct from yClkP (yPLat - 0.70)!
    ; Connect M_P1/P2 gates at yPLat - 1.10? Easier: tap M_P1/P2 gates at yPLat + 2.35? No, below is clear if we jump yClkP with Metal3!
    ; Put M_P1/P2 gate taps at yPLat - 0.35 on Poly -> Metal1 -> Via1 -> Via2 -> Metal3 straight down to yOutpBus/yOutnBus!
    foreach(gx car(rP1)
        saGateToM2(cv gx yPLat-0.24 yPLat-0.38 nil)
        saVia2(cv gx yPLat-0.38)
        saVLine(cv "Metal3" gx yOutpBus yPLat-0.38 0.18)
        saVia2(cv gx yOutpBus)
    )
    foreach(gx car(rP2)
        saGateToM2(cv gx yPLat-0.24 yPLat-0.38 nil)
        saVia2(cv gx yPLat-0.38)
        saVLine(cv "Metal3" gx yOutnBus yPLat-0.38 0.18)
        saVia2(cv gx yOutnBus)
    )

    ; PMOS drains (all on Metal3 straight down — ZERO crossing with yClkP Metal2!)
    let((sx)
        ; M_R3 & M_P1 -> OUTN
        sx = cadr(cadr(rR3))
        saVia12(cv sx yPLat+0.24)
        saVLine(cv "Metal3" sx yOutnBus yPLat+0.24 0.18)
        saVia2(cv sx yOutnBus)
        sx = nth(1 cadr(rP1))
        saVia12(cv sx yPLat+0.24)
        saVLine(cv "Metal3" sx yOutnBus yPLat+0.24 0.18)
        saVia2(cv sx yOutnBus)
        ; M_R4 & M_P2 -> OUTP
        sx = cadr(cadr(rR4))
        saVia12(cv sx yPLat+0.24)
        saVLine(cv "Metal3" sx yOutpBus yPLat+0.24 0.18)
        saVia2(cv sx yOutpBus)
        sx = nth(1 cadr(rP2))
        saVia12(cv sx yPLat+0.24)
        saVLine(cv "Metal3" sx yOutpBus yPLat+0.24 0.18)
        saVia2(cv sx yOutpBus)
        ; M_R1 -> DI_N (far left Metal3 down to yDinBus)
        sx = cadr(cadr(rR1))
        saVia12(cv sx yPLat+0.24)
        saVLine(cv "Metal3" sx yDinBus yPLat+0.24 0.18)
        saVia2(cv sx yDinBus)
        ; M_R2 -> DI_P (far right Metal3 down to yDipBus)
        sx = cadr(cadr(rR2))
        saVia12(cv sx yPLat+0.24)
        saVLine(cv "Metal3" sx yDipBus yPLat+0.24 0.18)
        saVia2(cv sx yDipBus)
    )

    ; Unified Nwell + VDD N+ well tap bar (spanned over ALL PMOS devices + top rail)
    saRect(cv "Nwell" "drawing" -3.05 yPLat-0.50 11.15 yVddRail+0.60)
    saRect(cv "Oxide" "drawing" -2.65 yVddRail-0.14 10.75 yVddRail+0.14)
    saRect(cv "Nimp"  "drawing" -2.85 yVddRail-0.30 10.95 yVddRail+0.30)
    saContRowX(cv -2.35 10.45 yVddRail)

    ; =========================================================================
    ; 5. P-SUBSTRATE GUARD RING (VSS) — BOTTOM + LEFT + RIGHT (CLEAR OF ALL PINS!)
    ;    Metal2 input/output pins cross cleanly OVER Metal1 guard ring (zero short!)
    ; =========================================================================
    let((gx1 gy1 gx2 gy2 gw)
        gx1 = -1.75
        gy1 = -2.35
        gx2 =  8.40
        gy2 = 10.85
        gw  =  0.30
        ; Bottom rail
        saRect(cv "Oxide"  "drawing" gx1 gy1 gx2 gy1+gw)
        saRect(cv "Pimp"   "drawing" gx1-0.18 gy1-0.18 gx2+0.18 gy1+gw+0.18)
        saRect(cv "Metal1" "drawing" gx1 gy1 gx2 gy1+gw)
        saContRowX(cv gx1+0.20 gx2-0.20 gy1+0.15)
        ; Left vertical P-sub guard ring (Metal1 ONLY — Metal2 VINP/VINN/CLK cross cleanly above!)
        saRect(cv "Oxide"  "drawing" gx1 gy1 gx1+gw gy2)
        saRect(cv "Pimp"   "drawing" gx1-0.18 gy1-0.18 gx1+gw+0.18 gy2+0.18)
        saRect(cv "Metal1" "drawing" gx1 gy1 gx1+gw gy2)
        saContColY(cv gx1+0.15 gy1+0.50 gy2-0.20)
        ; Right vertical P-sub guard ring (Metal1 ONLY — Metal2 OUTN/OUTP cross cleanly above!)
        saRect(cv "Oxide"  "drawing" gx2-gw gy1 gx2 gy2)
        saRect(cv "Pimp"   "drawing" gx2-gw-0.18 gy1-0.18 gx2+0.18 gy2+0.18)
        saRect(cv "Metal1" "drawing" gx2-gw gy1 gx2 gy2)
        saContColY(cv gx2-0.15 gy1+0.50 gy2-0.20)

        saPin(cv "Metal1" "VSS" "inputOutput" 10.30 gy1 11.10 gy1+gw)
        saHLine(cv "Metal1" gy1+0.15 gx2 11.10 gw)
    )

    dbSave(cv)
    dbClose(cv)
    printf("=== LAYOUT strongarm_comp DONE ===\n")
    exit()
)
