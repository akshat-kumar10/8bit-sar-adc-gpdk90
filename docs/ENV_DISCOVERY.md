# Environment Discovery (`eda-vm`)

Discovered via SSH (`ssh eda-vm`) on `work-eda`.

## Host & Execution Environment
- **Host:** `work-eda` (`Linux 2.6.32-431.el6.x86_64 x86_64`)
- **User / Home:** `work` (`/home/work`)
- **Workspace on VM:** `/home/work/vlsi_workspace` (`~/vlsi_workspace`)
- **Headless Runner:** `~/vlsi_workspace/run_headless.sh <script.il> <logfile.log>`
  - Sets `CDS=/opt/IC617/`, `OA_HOME=/opt/IC617/oa_v22.50.036/`, `MMSIM_ROOT=/opt/MMSIM151`, `CDS_AUTO_64BIT="ALL"`, `CDS_Netlisting_Mode=Analog`
  - Executes `/opt/IC617/tools/dfII/bin/virtuoso -nograph -replay "$1" -log "${2:-virtuoso_batch.log}"`
- **Line Endings:** Always convert pushed `.sh`, `.il`, `.ocn`, `.va`, `.scs` files to Unix `LF` (`tr -d '\r'` / `sed -i 's/\r$//'`).
- **VM Python:** `/usr/bin/python` (2.6.6 — used only if needed; plotting/FFT analysis runs locally on Windows with Python + NumPy 2.2.6 / SciPy 1.16.3 / Matplotlib 3.10.6).

## Installed EDA Tools
| Tool | Path / Version | Status |
| --- | --- | --- |
| Cadence Virtuoso | `/opt/IC617/tools/dfII/bin/virtuoso` (IC617) | Available & licensed |
| Cadence OCEAN | `/opt/IC617/tools/dfII/bin/ocean` | Available |
| Cadence Spectre | `/opt/MMSIM151/tools/bin/spectre` (MMSIM 15.1) | Available & licensed |
| Cadence Diva DRC/EXT/LVS | Built into `/opt/IC617` (`ivVerify`, `LVS`, SKILL `ivDRC`/`ivExtract`/`ivLVS`) | Available with official `gpdk090` decks |
| Stream Out (`strmout`) | `/opt/IC617/tools/dfII/bin/strmout` | Available |
| Mentor Calibre | `/opt/calibre2015/aoi_cal_2015.2_36.27/bin/calibre` (`v2015.2_36.27`) | Installed (configure license in shell env), **no pre-built `gpdk090` SVRF decks present** |
| Cadence Assura | Not installed under `/opt` | Rule decks present in `gpdk090_v4.6/assura/`, executable missing |
| Cadence PVS / QRC | Not installed under `/opt` | `qrcTechFile` present in `gpdk090_v4.6/assura/rcx/`, executable missing |

## PDK & Libraries
- **Root `cds.lib`:** `/home/work/cds.lib` (soft-included by `~/vlsi_workspace/cds.lib`)
- **`gpdk090` Library:** `/home/work/gpdk090_v4.6/libs.oa22/gpdk090` (GPDK090 **v4.6**, Build 10-FEB-2011)
- **`gpdk045` Library:** `/home/work/gpdk045_v_5_0/gpdk045` (not used for this 90 nm project)
- **`analogLib`:** Included via `SOFTINCLUDE /opt/IC617/share/cdssetup/cds.lib`
- **Spectre Models:** `/home/work/gpdk090_v4.6/models/spectre/gpdk090.scs`
  - Top-level corner sections: **`NN`** (typical — note: `NN`, not `TT`), **`SS`**, **`FF`**, **`SF`**, **`FS`**, plus `*_highPerf`.
  - Built-in Monte Carlo mismatch statistics in `gpdk090_mos.scs` (`section stat_mis`: `pvt_mc`, `pu0_mc`, `pltw_mc`) and `gpdk090_capacitor.scs` (`section stat_mis`: `pc_mc`, ~0.2% σ for 5 µm × 5 µm).

## Key `gpdk090` Devices & Parameters
| Cell | Symbol Terms | Layout Terms | Model | Key Params | Notes |
| --- | --- | --- | --- | --- | --- |
| `nmos1v` | `S G B D` | `S D G B` | `gpdk090_nmos1v` | `w`, `l` (min 100n), `fw`, `fingers`, `m` | `simM = m * fingers`, `simW = fw` |
| `pmos1v` | `S G B D` | `S D G B` | `gpdk090_pmos1v` | `w`, `l` (min 100n), `fw`, `fingers`, `m` | `simM = m * fingers`, `simW = fw` |
| `nmos1v_hvt` / `pmos1v_hvt` | `S G B D` | `S D G B` | `gpdk090_nmos1v_hvt` / `pmos1v_hvt` | same | Available if needed |
| `mimcap` | `PLUS MINUS` | `MINUS PLUS` | `gpdk090_mimcap` | `w`, `l`, `c`, `m`, `area`, `perim` | `PLUS` = `CapMetal`, `MINUS` = `Metal2`; `ca = 1 fF/µm²`, `cf = 0.1 fF/µm`. For `C_u = 20 fF`: `w = l = 4.28u` (20.03 fF) or `4.275u` (19.99 fF). |
| `resnsppoly` | — | — | `gpdk090_resnsppoly` | `r`, `segW`, `segL`, `segments` | Poly resistor |

## Key Layers, LayerMap & Via Definitions
- **LayerMap:** `/home/work/gpdk090_v4.6/libs.oa22/gpdk090/gpdk090.layermap`
- **Active/FEOL:** `Oxide` (2), `Nwell` (6), `Poly` (10), `Nimp` (12), `Pimp` (14), `Cont` (20)
- **BEOL:** `Metal1` (30), `Via1` (32), `Metal2` (34), `Via2` (36), `Metal3` (38), `Via3` (40), `Metal4` (42), `Via4` (44), `Metal5` (46), `Via5` (48), `Metal6` (50), `CapMetal` (97), `Capdum` (96)
- **Via Defs:** `M1_PO`, `M1_DIFF`, `M1_PSUB`, `M1_NWELL`, `M1_NIMP`, `M1_PIMP`, `M2_M1`, `M3_M2`, `M4_M3`, `M5_M4`, `M6_M5` (plus `*v` and `*c` variants)

## Verification Rule Decks
- **Diva (Primary executable verification flow inside IC617):**
  - DRC: `/home/work/gpdk090_v4.6/diva/divaDRC.rul`
  - EXT: `/home/work/gpdk090_v4.6/diva/divaEXT.rul` (device extraction for MOS, `MIMCAP`, resistors, diodes, BJTs; **no built-in `measureParasitic` interconnect RC rules**)
  - LVS: `/home/work/gpdk090_v4.6/diva/divaLVS.rul` (`parallelMOS`, `parallelMIMCAP`, `compareMIMCAP`)
- **Interconnect Parasitic Data (for PEX augmentation):**
  - `/home/work/gpdk090_v4.6/fireIce/qx/gpdk090_9l.ict`
  - `/home/work/gpdk090_v4.6/soce/gpdk090.basic.CapTbl`
  - `/home/work/gpdk090_v4.6/soce/gpdk090.extended.CapTbl`
- **Documentation:**
  - `/home/work/gpdk090_v4.6/docs/gpdk090_DRM.pdf`
  - `/home/work/gpdk090_v4.6/docs/gpdk090_pdk_referenceManual.pdf`

## SKILL Headless Gotchas Discovered
1. `gpdk090/libInit.il` runs lazily on first `ddGetObj("gpdk090")` and clobbers short global variable names like `fp`. Always call `ddGetObj("gpdk090")` first and use unique prefixed local variable names inside `let(...)`.
2. Always end every `.il` script with `exit()`.
3. `gpdk090.scs` typical section is named `NN` (not `TT`).
