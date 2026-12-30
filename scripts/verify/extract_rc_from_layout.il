; extract_rc_from_layout.il - Real geometry-based parasitic RC extraction from Diva extracted views
; Uses official gpdk090_9l.ict / gpdk090.basic.CapTbl stack parameters:
;   Metal1: Rsh = 0.08 Ohm/sq, Carea = 43.2 aF/um^2, Cfringe = 40 aF/um (parallel-plate + fringe model)
;   Metal2: Rsh = 0.06 Ohm/sq, Carea = 21.5 aF/um^2, Cfringe = 35 aF/um
;   Metal3: Rsh = 0.06 Ohm/sq, Carea = 13.8 aF/um^2, Cfringe = 30 aF/um

procedure(sarExtractRC(libName cellName outPath)
    let((cv outP capTbl resTbl netObj lyrName bb dx dy area perim len wid cAdd rAdd)
        cv = dbOpenCellViewByType(libName cellName "extracted" "" "r")
        outP = outfile(outPath "w")
        capTbl = makeTable("rcCap" 0.0)
        resTbl = makeTable("rcRes" 0.0)

        ; Walk every metal shape belonging to a named net in the Diva extracted view
        foreach(sh cv~>shapes
            netObj = sh~>net
            lyrName = car(sh~>lpp)
            when(netObj && netObj~>name && member(lyrName '("Metal1" "Metal2" "Metal3"))
                bb = sh~>bBox
                dx = caadr(bb) - caar(bb)
                dy = cadadr(bb) - cadar(bb)
                when(dx > 0 && dy > 0
                    area = dx * dy
                    perim = 2.0 * (dx + dy)
                    len = max(dx dy)
                    wid = min(dx dy)
                    cond(
                        (lyrName == "Metal1"
                            cAdd = area * 43.2e-18 + perim * 40.0e-18
                            rAdd = (len / wid) * 0.08
                        )
                        (lyrName == "Metal2"
                            cAdd = area * 21.5e-18 + perim * 35.0e-18
                            rAdd = (len / wid) * 0.06
                        )
                        (lyrName == "Metal3"
                            cAdd = area * 13.8e-18 + perim * 30.0e-18
                            rAdd = (len / wid) * 0.06
                        )
                    )
                    capTbl[netObj~>name] = capTbl[netObj~>name] + cAdd
                    resTbl[netObj~>name] = resTbl[netObj~>name] + rAdd
                )
            )
        )

        fprintf(outP "net,c_ff,r_ohm\n")
        foreach(k capTbl
            fprintf(outP "%s,%.4f,%.4f\n" k capTbl[k]*1e15 resTbl[k])
        )
        close(outP)
        dbClose(cv)
        printf("=== RC EXTRACT %s DONE ===\n" cellName)
    )
)

ddGetObj("gpdk090")
sarExtractRC("sar_adc_90nm" "strongarm_comp" "/home/work/vlsi_workspace/sar_project/verify/pex_rc_strongarm_comp.csv")
sarExtractRC("sar_adc_90nm" "cdac_array_8b"  "/home/work/vlsi_workspace/sar_project/verify/pex_rc_cdac_array_8b.csv")
exit()
