#!/usr/bin/env bash
echo "=== gpdk090_v4.6/models ==="
find /home/work/gpdk090_v4.6/models -maxdepth 4 -type f | sort | head -n 60
echo "=== gpdk090_v4.6/assura ==="
find /home/work/gpdk090_v4.6/assura -maxdepth 4 | sort | head -n 60
echo "=== gpdk090_v4.6/diva ==="
ls -la /home/work/gpdk090_v4.6/diva
echo "=== gpdk090_v4.6/fireIce ==="
find /home/work/gpdk090_v4.6/fireIce -maxdepth 4 | sort | head -n 40
echo "=== gpdk090_v4.6/libs.oa22/gpdk090 cells ==="
ls /home/work/gpdk090_v4.6/libs.oa22/gpdk090 | sort
echo "=== Check binaries under /opt/IC617 and /opt/calibre2015 ==="
ls -la /opt/IC617/tools/dfII/bin/strmout /opt/IC617/tools/dfII/bin/ocean /opt/IC617/tools/dfII/bin/virtuoso /opt/IC617/tools/dfII/bin/si 2>/dev/null
ls -la /opt/MMSIM151/tools/bin/spectre 2>/dev/null
ls -la /opt/calibre2015/aoi_cal_2015.2_36.27/bin/calibre /opt/calibre2015/aoi_cal_2015.2_36.27/bin/calibredrv 2>/dev/null
find /opt -maxdepth 4 \( -iname "assura" -o -iname "qrc" -o -iname "pvs" -o -iname "v2lvs" \) 2>/dev/null
echo "=== Check gpdk090 spectre model sections ==="
head -n 80 /home/work/gpdk090_v4.6/models/spectre/gpdk090.scs 2>/dev/null
grep -E "^section |^include " /home/work/gpdk090_v4.6/models/spectre/gpdk090.scs 2>/dev/null | head -n 60
echo "=== Check any calibre rule files anywhere ==="
find /home/work -maxdepth 4 \( -iname "*.cal" -o -iname "*.drc" -o -iname "*.lvs" -o -iname "*.rul" -o -iname "*calibre*" \) 2>/dev/null | head -n 40
echo "=== Check existing /home/work/vlsi_workspace/all_vco_90 for model paths ==="
grep -rn "gpdk090" /home/work/vlsi_workspace/.cadence /home/disk/study_61/.cdsinit 2>/dev/null | head -n 20
