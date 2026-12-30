#!/usr/bin/env bash
set -e
export MMSIM_ROOT=/opt/MMSIM151
# Configure CDS_LIC_FILE and LM_LICENSE_FILE in your shell environment before running.
export CDS_AUTO_64BIT="ALL"
export OA_HOME=/opt/IC617/oa_v22.50.036/
export CDS=/opt/IC617/
export PATH=$MMSIM_ROOT/tools/bin:$MMSIM_ROOT/tools/spectre/bin:$CDS/tools/bin:$CDS/tools/dfII/bin:$PATH
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/opt/IC617/tools/lib:/opt/IC617/tools/lib64

echo "=== 1. Regenerate strongarm_comp + Final Diva DRC/EXT/LVS ==="
cd ~/vlsi_workspace
./run_headless.sh layout_strongarm.il layout_strongarm.log
./run_headless.sh run_diva_drc_ext.il run_diva_drc_ext.log
./run_headless.sh run_lvs_sa.il run_lvs_sa.log

echo "=== DRC & LVS SUMMARY ==="
cat ~/vlsi_workspace/sar_project/verify/drc_strongarm_comp.txt
cat ~/vlsi_workspace/sar_project/verify/drc_cdac_array_8b.txt

cd ~/vlsi_workspace/sar_project/sim
echo "=== 2. Post-Layout StrongARM +0.5 LSB Sensitivity ==="
spectre sim_comp_post_p05.scs -raw comp_post_p05.raw +log comp_post_p05.log

echo "=== 3. Post-Layout 8-Bit SAR ADC Coherent FFT ==="
spectre sim_adc_postlayout.scs -raw adc_postlayout.raw +log adc_postlayout.log

echo "=== 4. Static Ramp INL/DNL (768 samples) ==="
spectre sim_adc_ramp.scs -raw adc_ramp.raw +log adc_ramp.log

echo "=== 5. Export Post-Layout & Ramp CSVs via OCEAN ==="
ocean -nograph -restore export_postlayout.ocn -log export_postlayout.log
ocean -nograph -restore export_ramp.ocn -log export_ramp.log

echo "=== FINAL SIGNOFF RUN COMPLETE ==="
cat adc_postlayout_power.txt
wc -l adc_ramp_samples.csv adc_postlayout_samples.csv comp_post_p05.csv
