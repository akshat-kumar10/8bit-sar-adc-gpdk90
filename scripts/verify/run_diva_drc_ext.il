; run_diva_drc_ext.il - Headless Diva DRC & EXT runner for gpdk090

procedure(sarDumpDrcErrors(cv outPath label)
    let((outP errTbl total k)
        outP = outfile(outPath "w")
        errTbl = makeTable("drcErrTbl" 0)
        total = 0
        foreach(sh cv~>shapes
            when(sh~>lpp == '("marker" "error")
                let((msg)
                    msg = dbGetPropByName(sh "drcWhy")~>value
                    unless(msg msg = "UNKNOWN_DRC_ERROR")
                    errTbl[msg] = errTbl[msg] + 1
                    total = total + 1
                )
            )
        )
        fprintf(outP "=== DIVA DRC REPORT: %s ===\n" label)
        fprintf(outP "TOTAL_ERRORS=%d\n" total)
        foreach(k errTbl
            fprintf(outP "  [%4d] %s\n" errTbl[k] k)
        )
        when(total == 0
            fprintf(outP "  CLEAN: 0 DRC ERRORS!\n")
        )
        close(outP)
        printf("=== DRC %s: %d errors ===\n" label total)
        total
    )
)

procedure(sarRunDrcAndExt(libName cellName drcRule extRule)
    let((cv extCv drcOk extOk nErr outP devTbl)
        cv = dbOpenCellViewByType(libName cellName "layout" "maskLayout" "a")
        unless(cv
            error(sprintf(nil "Cannot open %s/%s/layout" libName cellName))
        )
        let((stale)
            stale = setof(s cv~>shapes s~>lpp == '("marker" "error") || s~>lpp == '("marker" "warning"))
            foreach(s stale dbDeleteObject(s))
        )
        dbSave(cv)

        printf("Running ivDRC on %s/%s ...\n" libName cellName)
        drcOk = ivDRC(
            ?cell cv
            ?rulesFromUnix t
            ?rulesFilePath drcRule
            ?full t
        )
        printf("ivDRC(%s) returned %L\n" cellName drcOk)
        nErr = sarDumpDrcErrors(cv sprintf(nil "/home/work/vlsi_workspace/sar_project/verify/drc_%s.txt" cellName) cellName)
        dbSave(cv)

        printf("Running ivExtract on %s/%s ...\n" libName cellName)
        extOk = ivExtract(
            ?cell cv
            ?rulesFromUnix t
            ?rulesFilePath extRule
            ?full t
        )
        printf("ivExtract(%s) returned %L\n" cellName extOk)
        dbClose(cv)

        extCv = dbOpenCellViewByType(libName cellName "extracted" "" "r")
        outP = outfile(sprintf(nil "/home/work/vlsi_workspace/sar_project/verify/ext_%s.txt" cellName) "w")
        fprintf(outP "=== DIVA EXTRACTED SUMMARY: %s ===\n" cellName)
        if(extCv then
            devTbl = makeTable("devTbl" 0)
            foreach(inst extCv~>instances
                let((key)
                    key = sprintf(nil "%s/%s" inst~>libName inst~>cellName)
                    devTbl[key] = devTbl[key] + 1
                )
            )
            fprintf(outP "TOTAL_INSTANCES=%d\n" length(extCv~>instances))
            fprintf(outP "TOTAL_NETS=%d\n" length(extCv~>nets))
            fprintf(outP "TERMINALS=%L\n" extCv~>terminals~>name)
            foreach(k devTbl
                fprintf(outP "  [%4d] %s\n" devTbl[k] k)
            )
            dbClose(extCv)
        else
            fprintf(outP "ERROR: extracted view not created!\n")
        )
        close(outP)
    )
)

let((drcRule extRule)
    ddGetObj("gpdk090")
    drcRule = "/home/work/gpdk090_v4.6/diva/divaDRC.rul"
    extRule = "/home/work/gpdk090_v4.6/diva/divaEXT.rul"
    sarRunDrcAndExt("sar_adc_90nm" "strongarm_comp" drcRule extRule)
    sarRunDrcAndExt("sar_adc_90nm" "cdac_array_8b"  drcRule extRule)
    printf("=== DIVA_DRC_EXT_ALL_DONE ===\n")
    exit()
)
