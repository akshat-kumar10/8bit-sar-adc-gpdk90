; build_library_and_va.il - Create sar_adc_90nm library and inspect analogLib pins
let((myLib myPath myOut myCell myCv myTerm myFig myBbox myCxy)
    ; Trigger gpdk090 load cleanly first
    ddGetObj("gpdk090")

    myPath = "/home/work/vlsi_workspace/sar_adc_90nm"
    unless(ddGetObj("sar_adc_90nm")
        myLib = ddCreateLib("sar_adc_90nm" myPath)
        techBindTechFile(myLib "gpdk090")
        printf("=== CREATED LIB sar_adc_90nm ===\n")
    )
    myLib = ddGetObj("sar_adc_90nm")
    printf("=== LIB sar_adc_90nm path=%s ===\n" myLib~>readPath)

    ; Dump symbol pin coords for gpdk090 & analogLib cells so schematic wiring is exact
    myOut = outfile("/home/work/vlsi_workspace/pin_coords.txt" "w")
    foreach(pair '(("gpdk090" "nmos1v") ("gpdk090" "pmos1v") ("gpdk090" "mimcap") ("analogLib" "vdc") ("analogLib" "vsin") ("analogLib" "vpulse") ("analogLib" "gnd") ("analogLib" "cap") ("analogLib" "res") ("analogLib" "vcvs"))
        myCell = car(pair)
        myCv = dbOpenCellViewByType(myCell cadr(pair) "symbol" "" "r")
        when(myCv
            fprintf(myOut "SYM %s/%s:\n" myCell cadr(pair))
            foreach(myTerm myCv~>terminals
                myFig = car(myTerm~>pins)~>fig
                when(myFig
                    myBbox = myFig~>bBox
                    myCxy = list(0.5*(caar(myBbox)+caadr(myBbox)) 0.5*(cadar(myBbox)+cadadr(myBbox)))
                    fprintf(myOut "  PIN %s = %L\n" myTerm~>name myCxy)
                )
            )
            fprintf(myOut "  BBOX = %L\n" myCv~>bBox)
            dbClose(myCv)
        )
    )
    close(myOut)
    printf("=== BUILD_LIB_DONE ===\n")
    exit()
)
