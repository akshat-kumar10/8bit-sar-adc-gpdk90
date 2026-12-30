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

echo "=== 1. Run ADC NN (27C, 1.20V) ==="
spectre sim_adc_top.scs -raw adc_nn.raw +log adc_nn.log

echo "=== 2. Run ADC SS (125C, 1.08V) ==="
sed -e 's/section=NN/section=SS/' \
    -e 's/parameters vdd=1.2 /parameters vdd=1.08 /' \
    -e 's/temp=27/temp=125/' \
    sim_adc_top.scs > sim_adc_ss.scs
spectre sim_adc_ss.scs -raw adc_ss.raw +log adc_ss.log

echo "=== 3. Run ADC FF (-40C, 1.32V) ==="
sed -e 's/section=NN/section=FF/' \
    -e 's/parameters vdd=1.2 /parameters vdd=1.32 /' \
    -e 's/temp=27/temp=-40/' \
    sim_adc_top.scs > sim_adc_ff.scs
spectre sim_adc_ff.scs -raw adc_ff.raw +log adc_ff.log

echo "=== 4. Export PVT CSVs via OCEAN ==="
ocean -nograph -restore export_pvt.ocn -log export_pvt.log

echo "=== 5. Run StrongARM 200-run Monte Carlo Mismatch ==="
# Run clean PSF ASCII export for fast Python offset extraction
spectre sim_comp_mc.scs -raw comp_mc.raw +log comp_mc.log || true

echo "=== SUMMARY ==="
for c in nn ss ff; do
    echo "--- $c ---"
    cat adc_${c}_power.txt
    head -n 6 adc_${c}_samples.csv
done
ls -la comp_mc.raw/
