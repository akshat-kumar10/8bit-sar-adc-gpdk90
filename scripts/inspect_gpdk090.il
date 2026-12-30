; inspect_gpdk090.il - Query gpdk090 PCell parameters, tech layers, and vias
let((myLib myOut myCv myParams myCell myTf myHasSym myHasLay myHasSpec myCdf)
    myLib = ddGetObj("gpdk090")
    ; Trigger libInit.il before opening our output port so global vars don't collide
    myOut = outfile("/home/work/vlsi_workspace/gpdk090_info.txt" "w")
    fprintf(myOut "=== LIBRARY: %s ===\n" myLib~>name)
    foreach(cellName '("nmos1v" "pmos1v" "nmos1v_hvt" "pmos1v_hvt" "nmos1v_nat" "mimcap" "resnsppoly" "resnsnpoly" "ressppoly" "ndio" "pdio" "vpnp2" "nmoscap1v" "pmoscap1v")
        myCell = ddGetObj("gpdk090" cellName)
        if(myCell then
            myHasSym = ddGetObj("gpdk090" cellName "symbol") != nil
            myHasLay = ddGetObj("gpdk090" cellName "layout") != nil
            myHasSpec = ddGetObj("gpdk090" cellName "spectre") != nil
            fprintf(myOut "\nCELL: %s (symbol=%L layout=%L spectre=%L)\n" cellName myHasSym myHasLay myHasSpec)
            myCdf = cdfGetBaseCellCDF(myCell)
            when(myCdf
                fprintf(myOut "  CDF Params:\n")
                foreach(prm myCdf~>parameters
                    fprintf(myOut "    %s (%s) = %L\n" prm~>name prm~>paramType prm~>defValue)
                )
            )
            when(myHasLay
                myCv = dbOpenCellViewByType("gpdk090" cellName "layout" "" "r")
                when(myCv
                    fprintf(myOut "  PCell SuperMaster Params:\n")
                    when(myCv~>parameters~>value
                        foreach(pp myCv~>parameters~>value
                            fprintf(myOut "    %s (%s) = %L\n" pp~>name pp~>valueType pp~>value)
                        )
                    )
                    fprintf(myOut "  PCell Terminals: %L\n" myCv~>terminals~>name)
                    dbClose(myCv)
                )
            )
            when(myHasSym
                myCv = dbOpenCellViewByType("gpdk090" cellName "symbol" "" "r")
                when(myCv
                    fprintf(myOut "  Symbol Terminals: %L\n" myCv~>terminals~>name)
                    dbClose(myCv)
                )
            )
        )
    )
    myTf = techGetTechFile(myLib)
    fprintf(myOut "\n=== TECH FILE: %s ===\n" myTf~>libName)
    fprintf(myOut "MfgGrid: %L\n" techGetMfgGridResolution(myTf))
    fprintf(myOut "DBUPerUU (maskLayout): %L\n" myTf~>??)
    fprintf(myOut "=== KEY LAYERS ===\n")
    foreach(lyr myTf~>layers
        when(member(lyr~>name '("Oxide" "Poly" "Nimp" "Pimp" "Nwell" "Cont" "Metal1" "Via1" "Metal2" "Via2" "Metal3" "Via3" "Metal4" "Via4" "Metal5" "Via5" "Metal6" "CapMetal" "Capdum" "Resdum" "SiProt" "PWdummy" "Nburied" "Vtn" "Vtp" "text"))
            fprintf(myOut "  %s (num=%L)\n" lyr~>name lyr~>number)
        )
    )
    fprintf(myOut "=== VIA DEFS ===\n")
    foreach(vd myTf~>viaDefs
        fprintf(myOut "  %s (layer1=%L layer2=%L)\n" vd~>name vd~>layer1~>name vd~>layer2~>name)
    )
    fprintf(myOut "=== LPPs for Metal/Poly/Oxide/CapMetal ===\n")
    foreach(lpp myTf~>lpps
        when(member(lpp~>layerName '("Oxide" "Poly" "Metal1" "Metal2" "Metal3" "Metal4" "Metal5" "Metal6" "CapMetal" "Nwell" "Nimp" "Pimp" "Cont" "Via1" "Via2" "Via3" "Via4" "Via5"))
            fprintf(myOut "  %s / %s\n" lpp~>layerName lpp~>purpose)
        )
    )
    close(myOut)
    printf("=== INSPECT_GPDK090_DONE ===\n")
    exit()
)
