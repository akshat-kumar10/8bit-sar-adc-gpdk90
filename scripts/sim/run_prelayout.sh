#!/usr/bin/env bash
set -e
export MMSIM_ROOT=/opt/MMSIM151
# Configure CDS_LIC_FILE and LM_LICENSE_FILE in your shell environment before running.
export CDS_AUTO_64BIT="ALL"
export OA_HOME=/opt/IC617/oa_v22.50.036/
export CDS=/opt/IC617/
export PATH=$MMSIM_ROOT/tools/bin:$MMSIM_ROOT/tools/spectre/bin:$CDS/tools/bin:$CDS/tools/dfII/bin:$PATH
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/opt/IC617/tools/lib:/opt/IC617/tools/lib64

SIMDIR=~/vlsi_workspace/sar_project/sim
cd $SIMDIR

echo "=== 1. Bootstrapped S/H Nyquist Coherent Sim ==="
spectre sim_sh.scs -raw sh.raw +log sh.log

echo "=== 2. StrongARM Comparator Sensitivity Sims ==="
sed 's/dvin=4.6875m/dvin=4.6875m/' sim_comp_step.scs > comp_p05.scs
sed 's/dvin=4.6875m/dvin=-4.6875m/' sim_comp_step.scs > comp_m05.scs
sed 's/dvin=4.6875m/dvin=9.375m/' sim_comp_step.scs > comp_p10.scs
spectre comp_p05.scs -raw comp_p05.raw +log comp_p05.log
spectre comp_m05.scs -raw comp_m05.raw +log comp_m05.log
spectre comp_p10.scs -raw comp_p10.raw +log comp_p10.log

echo "=== 3. Full 8-Bit SAR ADC Coherent FFT (NN, 27C, 1.2V) ==="
spectre sim_adc_top.scs -raw adc_nn.raw +log adc_nn.log

echo "=== 4. Export Waveforms via OCEAN ==="
ocean -nograph -restore export_sh.ocn -log export_sh.log
ocean -nograph -restore export_comp_and_adc.ocn -log export_comp_and_adc.log

echo "=== DONE ==="
cat adc_nn_power.txt
head -n 10 sh_samples.csv
head -n 10 adc_nn_samples.csv
