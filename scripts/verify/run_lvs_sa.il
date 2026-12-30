; run_lvs_sa.il - Headless Diva LVS for sar_adc_90nm/strongarm_comp
ddGetObj("gpdk090")
system("mkdir -p /home/work/vlsi_workspace/sar_project/verify/lvs_strongarm_comp")
ivLVS(
    "/home/work/vlsi_workspace/sar_project/verify/lvs_strongarm_comp"
    "sar_adc_90nm" "strongarm_comp" "extracted" t
    "sar_adc_90nm" "strongarm_comp" "schematic" t
    t nil t nil "" t 0 t ""
    "/home/work/gpdk090_v4.6/diva/divaLVS.rul"
    "" "" nil
)
printf("=== LVS_SA_DONE ===\n")
exit()
