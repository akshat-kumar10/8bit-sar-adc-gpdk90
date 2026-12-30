#!/usr/bin/env bash
set -e
export MMSIM_ROOT=/opt/MMSIM151
# Configure CDS_LIC_FILE and LM_LICENSE_FILE in your shell environment before running.
export CDS_AUTO_64BIT="ALL"
export OA_HOME=/opt/IC617/oa_v22.50.036/
export CDS=/opt/IC617/
export PATH=$MMSIM_ROOT/tools/bin:$MMSIM_ROOT/tools/spectre/bin:$CDS/tools/bin:$CDS/tools/dfII/bin:$PATH
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/opt/IC617/tools/lib:/opt/IC617/tools/lib64

cd ~/vlsi_workspace/sar_project/sim
sed 's/sar_logic_8b$/sar_logic_8b t_dac=6.0n/' sim_adc_postlayout.scs > sim_adc_post_opt.scs
spectre sim_adc_post_opt.scs -raw adc_post_opt.raw +log adc_post_opt.log
sed -e 's/adc_postlayout.raw/adc_post_opt.raw/' \
    -e 's/adc_postlayout_samples.csv/adc_post_opt_samples.csv/' \
    -e 's/adc_postlayout_power.txt/adc_post_opt_power.txt/' \
    export_postlayout.ocn > export_post_opt.ocn
ocean -nograph -restore export_post_opt.ocn -log export_post_opt.log
cat adc_post_opt_power.txt
head -n 6 adc_post_opt_samples.csv
