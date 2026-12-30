ddGetObj("gpdk090")
let((cv inst it)
    foreach(cName '("sar_adc_top" "tb_sar_adc_top")
        cv = dbOpenCellViewByType("sar_adc_90nm" cName "schematic" "" "r")
        when(cv
            printf("=== %s ===\n" cName)
            foreach(inst cv~>instances
                unless(inst~>libName == "basic"
                    printf("  %s:", inst~>name)
                    foreach(it inst~>instTerms
                        when(rexMatchp("^(D|CMP|VREF|VDD)" it~>name) || (it~>net && rexMatchp("^net" it~>net~>name))
                            printf(" %s=%s" it~>name (if it~>net it~>net~>name "NIL"))
                        )
                    )
                    printf("\n")
                )
            )
            dbClose(cv)
        )
    )
    exit()
)
