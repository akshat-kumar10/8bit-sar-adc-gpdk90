ddGetObj("gpdk090")
let((cv inst it)
    cv = dbOpenCellViewByType("sar_adc_90nm" "bootstrapped_sh" "schematic" "" "r")
    foreach(inst cv~>instances
        unless(inst~>libName == "basic"
            printf("  %-10s:", inst~>name)
            foreach(it inst~>instTerms
                printf(" %s=%s" it~>name (if it~>net it~>net~>name "NIL"))
            )
            printf("\n")
        )
    )
    dbClose(cv)
    exit()
)
