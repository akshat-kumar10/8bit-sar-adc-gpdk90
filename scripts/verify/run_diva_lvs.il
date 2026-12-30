; run_diva_lvs.il - Headless Diva LVS comparison runner for gpdk090
; Uses exact IC617 ivLVS positional arglist (synchronous: runInBg = nil)

procedure(sarRunLvs(libName cellName lvsRule)
    let((runDir lvsOk siOut)
        runDir = sprintf(nil "/home/work/vlsi_workspace/sar_project/verify/lvs_%s" cellName)
        system(sprintf(nil "mkdir -p %s" runDir))
        printf("Running ivLVS on %s/%s ...\n" libName cellName)
        ; (runDir layoutLib layoutCell layoutView netlistLayout schLib schCell schView netlistSch
        ;  deviceFixing noRewire termCorr useFileCorr corrFile xref jobPriority rulesFromUnix
        ;  rulesLibName rulesFilePath machine switches runInBg)
        lvsOk = ivLVS(
            runDir
            libName cellName "extracted" t
            libName cellName "schematic" t
            t       ; deviceFixing
            nil     ; noRewire
            t       ; termCorr
            nil     ; useFileCorr
            ""      ; corrFile
            t       ; xref
            0       ; jobPriority
            t       ; rulesFromUnix
            ""      ; rulesLibName
            lvsRule ; rulesFilePath
            ""      ; machine (local)
            ""      ; switches
            nil     ; runInBg (synchronous!)
        )
        printf("ivLVS(%s) returned %L\n" cellName lvsOk)
    )
)

let((lvsRule)
    ddGetObj("gpdk090")
    lvsRule = "/home/work/gpdk090_v4.6/diva/divaLVS.rul"
    sarRunLvs("sar_adc_90nm" "strongarm_comp" lvsRule)
    sarRunLvs("sar_adc_90nm" "cdac_array_8b"  lvsRule)
    printf("=== DIVA_LVS_ALL_DONE ===\n")
    exit()
)
