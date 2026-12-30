; inspect_pcell_geom.il - Measure exact PCell bboxes and terminal shapes for layout generation
let((lib cv inst outP)
    ddGetObj("gpdk090")
    cv = dbOpenCellViewByType("sar_adc_90nm" "temp_geom_probe" "layout" "maskLayout" "w")
    outP = outfile("/home/work/vlsi_workspace/pcell_geom.txt" "w")

    ; Probe mimcap w=4.28u l=4.28u
    let((mCap cInst)
        mCap = dbOpenCellViewByType("gpdk090" "mimcap" "layout" "" "r")
        cInst = dbCreateParamInst(cv mCap "C0" list(0.0 0.0) "R0" 1
            list(list("w" "float" 4.28e-6) list("l" "float" 4.28e-6)))
        fprintf(outP "MIMCAP 4.28u x 4.28u BBOX = %L\n" cInst~>bBox)
        foreach(tm cInst~>master~>terminals
            fprintf(outP "  TERM %s:\n" tm~>name)
            foreach(pn tm~>pins
                fprintf(outP "    LAYER=%L BBOX=%L\n" pn~>fig~>lpp pn~>fig~>bBox)
            )
        )
        foreach(sh cInst~>master~>shapes
            fprintf(outP "  SHAPE LPP=%L BBOX=%L\n" sh~>lpp sh~>bBox)
        )
    )

    ; Probe nmos1v fw=2u l=200n fingers=1
    let((mNmos nInst)
        mNmos = dbOpenCellViewByType("gpdk090" "nmos1v" "layout" "" "r")
        nInst = dbCreateParamInst(cv mNmos "MN0" list(20.0 0.0) "R0" 1
            list(list("fw" "float" 2.0e-6) list("l" "float" 0.2e-6) list("fingers" "float" 1.0)
                 list("connectGates" "string" "None") list("connectSD" "string" "None")))
        fprintf(outP "\nNMOS1V fw=2u l=200n f=1 BBOX = %L\n" nInst~>master~>bBox)
        foreach(tm nInst~>master~>terminals
            fprintf(outP "  TERM %s:\n" tm~>name)
            foreach(pn tm~>pins
                fprintf(outP "    LAYER=%L BBOX=%L\n" pn~>fig~>lpp pn~>fig~>bBox)
            )
        )
        foreach(sh nInst~>master~>shapes
            when(member(car(sh~>lpp) '("Oxide" "Poly" "Metal1" "Nimp" "Cont"))
                fprintf(outP "  SHAPE LPP=%L BBOX=%L\n" sh~>lpp sh~>bBox)
            )
        )
    )

    ; Probe nmos1v fw=2u l=200n fingers=4 (to check interdigitated pitch)
    let((mNmos nInst)
        mNmos = dbOpenCellViewByType("gpdk090" "nmos1v" "layout" "" "r")
        nInst = dbCreateParamInst(cv mNmos "MN4" list(40.0 0.0) "R0" 1
            list(list("fw" "float" 2.0e-6) list("l" "float" 0.2e-6) list("fingers" "float" 4.0)
                 list("connectGates" "string" "None") list("connectSD" "string" "None")))
        fprintf(outP "\nNMOS1V fw=2u l=200n f=4 BBOX = %L\n" nInst~>master~>bBox)
        foreach(sh nInst~>master~>shapes
            when(member(car(sh~>lpp) '("Oxide" "Poly" "Metal1" "Nimp"))
                fprintf(outP "  SHAPE LPP=%L BBOX=%L\n" sh~>lpp sh~>bBox)
            )
        )
    )

    ; Probe pmos1v fw=2u l=100n fingers=1
    let((mPmos pInst)
        mPmos = dbOpenCellViewByType("gpdk090" "pmos1v" "layout" "" "r")
        pInst = dbCreateParamInst(cv mPmos "MP0" list(60.0 0.0) "R0" 1
            list(list("fw" "float" 2.0e-6) list("l" "float" 0.1e-6) list("fingers" "float" 1.0)))
        fprintf(outP "\nPMOS1V fw=2u l=100n f=1 BBOX = %L\n" pInst~>master~>bBox)
        foreach(tm pInst~>master~>terminals
            fprintf(outP "  TERM %s:\n" tm~>name)
            foreach(pn tm~>pins
                fprintf(outP "    LAYER=%L BBOX=%L\n" pn~>fig~>lpp pn~>fig~>bBox)
            )
        )
        foreach(sh pInst~>master~>shapes
            when(member(car(sh~>lpp) '("Oxide" "Poly" "Metal1" "Pimp" "Nwell"))
                fprintf(outP "  SHAPE LPP=%L BBOX=%L\n" sh~>lpp sh~>bBox)
            )
        )
    )

    close(outP)
    dbClose(cv)
    ddDeleteObj(ddGetObj("sar_adc_90nm" "temp_geom_probe"))
    printf("=== INSPECT_PCELL_GEOM_DONE ===\n")
    exit()
)
