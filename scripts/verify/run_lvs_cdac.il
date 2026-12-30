; run_lvs_cdac.il - Headless Diva LVS for sar_adc_90nm/cdac_array_8b
ddGetObj("gpdk090")
system("mkdir -p /home/work/vlsi_workspace/sar_project/verify/lvs_cdac_array_8b")
ivLVS(
    "/home/work/vlsi_workspace/sar_project/verify/lvs_cdac_array_8b"
    "sar_adc_90nm" "cdac_array_8b" "extracted" t
    "sar_adc_90nm" "cdac_array_8b" "schematic" t
    t nil t nil "" t 0 t ""
    "/home/work/gpdk090_v4.6/diva/divaLVS.rul"
    "" "" nil
)
printf("=== LVS_CDAC_DONE ===\n")
exit()
