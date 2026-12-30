#!/usr/bin/env bash
set +e
echo "=== HOST ==="
hostname
uname -a
whoami
pwd
echo "=== WORKSPACE ==="
ls -la ~/vlsi_workspace
echo "=== run_headless.sh ==="
cat ~/vlsi_workspace/run_headless.sh 2>/dev/null || echo "NOT FOUND"
echo "=== cds.lib ==="
cat ~/vlsi_workspace/cds.lib 2>/dev/null || echo "NOT FOUND"
echo "=== ENV ==="
env | grep -iE 'cadence|spectre|virtuoso|pdk|gpdk|assura|calibre|pvs|qrc|lic|cds|mentor|mgc|path' | sort
echo "=== SHELL RC ==="
ls -la ~/.bashrc ~/.cshrc ~/.profile ~/vlsi_workspace/.cdsinit ~/vlsi_workspace/.cdsenv 2>/dev/null
echo "=== TOOLS IN PATH ==="
for t in virtuoso spectre ocean assura calibre pvs qrc strmout strmin xrun ncsim amsdesigner; do
  p=$(which $t 2>/dev/null)
  if [ -n "$p" ]; then echo "$t: $p"; else echo "$t: NOT IN PATH"; fi
done
echo "=== SEARCH TOOLS ON DISK ==="
ls -d /opt/* /tools/* /eda/* /cadence/* /usr/local/cadence/* /home/*/cadence/* /home/*/* 2>/dev/null | head -n 80
echo "=== SEARCH GPDK090 ==="
find ~ /opt /tools /eda /cadence /usr/local -maxdepth 5 -iname "*gpdk090*" 2>/dev/null | head -n 80
echo "=== SEARCH VERIFICATION BINARIES ==="
find /opt /tools /eda /cadence /usr/local -maxdepth 5 \( -name "assura" -o -name "calibre" -o -name "pvs" -o -name "qrc" -o -name "strmout" -o -name "virtuoso" -o -name "spectre" \) -type f -o -type l 2>/dev/null | head -n 80
