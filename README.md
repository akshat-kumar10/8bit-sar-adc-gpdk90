# 8-Bit, 10 MS/s, 1.2 V Asynchronous SAR ADC in Cadence Virtuoso (`gpdk090`)

An end-to-end mixed-signal VLSI design, simulation, procedural layout, physical verification (Diva DRC/LVS and geometry-based RC extraction), and characterization project implemented in **Cadence Virtuoso IC617** and **Spectre 15.1.0 (MMSIM151)** using **GPDK090 v4.6** (`1.2 V` core supply, `2.4 Vpp` differential input range).

---

## Executive Summary & Final Sign-Off Table

| Specification / Metric | Target | Pre-Layout (NN, 27°C, 1.2 V) | Post-Layout + RC (`t_dac = 2.2 ns`) | Post-Layout + RC (`t_dac = 6.0 ns`) | Status |
| --- | --- | --- | --- | --- | --- |
| **Resolution / Rate** | 8-bit, 10 MS/s | 8-bit, 10 MS/s | 8-bit, 10 MS/s | 8-bit, 10 MS/s | **PASS** |
| **Supply / Differential FS** | 1.2 V / 2.4 Vpp | 1.2 V / 2.4 Vpp | 1.2 V / 2.4 Vpp | 1.2 V / 2.4 Vpp | **PASS** |
| **Schematic Check (`schCheck`)** | 0 errors | **0 errors, 0 warnings** (refactored views) | — | — | **PASS** |
| **S/H Nyquist SFDR (`4.61 MHz`)** | > 60 dB | **76.52 dB** (SNDR 76.51 dB) | — | — | **PASS** |
| **Comparator Delay (`±0.5 LSB`)** | < bit cycle | **112 ps** (`104 ps` @ 1 LSB) | **136 ps** (+24 ps) | **136 ps** (+24 ps) | **PASS** |
| **Comparator Offset (`N = 200` MC)** | Characterized | μ = +1.45 mV, 1σ = 9.83 mV, 3σ = 29.48 mV | — | — | **DONE** |
| **ADC Coherent ENOB (`1.484 MHz`)** | ≥ 7.3 bits | **7.95 bits** | 6.37 bits *(RC settling)* | **7.86 bits** (−0.09 bits) | **PASS** |
| **ADC SNDR / SFDR / THD** | — | **49.59 dB / 59.23 dB / −58.21 dB** | 40.14 / 52.10 / −47.77 dB | **49.07 dB / 57.37 dB / −59.12 dB** | **PASS** |
| **Static DNL / INL (768-pt ramp)** | < ±0.5 LSB | **+0.33/−0.01 LSB / +0.18/−0.17 LSB** | — | — | **PASS** |
| **Average Power** | Report | **119.02 µW** | 143.20 µW | **148.08 µW** (+24.4%) | **DONE** |
| **Walden FoM** | Report | **48.3 fJ/conv-step** | 172.6 fJ/conv-step | **63.8 fJ/conv-step** | **DONE** |
| **PVT Corners ENOB (`NN / SS / FF`)** | ≥ 7.3 bits | **7.95 / 7.62 / 7.89 bits** | — | — | **PASS** |
| **Diva DRC (`strongarm_comp`, `cdac_array_8b`)** | 0 errors | — | **0 / 0 errors** | **0 / 0 errors** | **PASS** |
| **Diva LVS (`strongarm_comp`, `cdac_array_8b`)** | Clean | — | **Clean (0 unmatched)** | **Clean (0 unmatched)** | **PASS** |

*Note:* All numbers above come directly from Spectre/OCEAN simulation exports and `results/data/*.json` / `*.csv`. Full post-layout RC extraction of `bootstrapped_sh` and `cdac_8b` switch matrix is `Pending` (not yet laid out).

---

## Architecture Overview

```text
VINP ──► [Bootstrapped S/H (P)] ──┐
                                  ▼
                         [8-Bit Differential CDAC] ──► VTOPP ──► [StrongARM Comp] ──► OUTP/OUTN
                         (256 Cu × 20 fF / side)   ──► VTOPN ──►  (ABBA Layout)            │
                                  ▲                                                        ▼
VINN ──► [Bootstrapped S/H (N)] ──┘                                              [Async SAR Logic (VA)]
                                  ▲                                              (Self-timed CMP_CLK)
                                  └───────────── BP[7:0], BN[7:0] ◄────────────────────────┘
                                                                                           │
                                                                                      D[7:0], EOC ──► [Ideal DAC (VA)]
```

- **Bootstrapped S/H (`bootstrapped_sh`):** Abo–Gray / Dessouky–Kaiser constant-$V_{GS}$ NMOS switch (`C_boot = 501.7 fF`, `MN_SW = 16 µm / 100 nm`) achieving **76.52 dB SFDR** at near-Nyquist (`4.609 MHz`) driving the full `5.12 pF` CDAC load.
- **StrongARM Comparator (`strongarm_comp`):** Dynamic latched comparator (`M_IN1/2 = 8 µm / 200 nm` for lower $V_{th}$ mismatch) with 4 PMOS reset switches; **112 ps** pre-layout / **136 ps** post-layout clock-to-Q delay at `±0.5 LSB` (`±4.69 mV`).
- **Differential 8-Bit CDAC (`cdac_8b` + `cdac_array_8b`):** Complementary bottom-plate sampling architecture (`256 Cu = 5.12 pF` per side, `Cu = 20.03 fF`, `4.28 × 4.28 µm` MIMCAP), maintaining a constant `0.60 V` common-mode voltage at the comparator inputs throughout all 8 bit trials.
- **Asynchronous SAR Logic (`sar_logic_8b.va`):** Self-timed Verilog-A controller using comparator completion detection (`OUTP`/`OUTN` falling below `0.35 × VDD`) to trigger comparator reset and the next bit trial without an internal high-frequency clock.
- **Verification Flow:** Transistor-level `gpdk090` analog blocks (`bootstrapped_sh`, `strongarm_comp`, `cdac_8b`/`cdac_array_8b`) co-simulated in Spectre with Verilog-A behavioral `sar_logic_8b.va` and `ideal_dac_8b.va`.

---

## Circuit Schematics & Layout

All Virtuoso IC617 cellviews are generated procedurally by the SKILL scripts in `scripts/schematics/` and `scripts/layout/` using continuous Manhattan wiring, mirrored differential topology, and `NLPLabel` custom symbols (`0` errors, `0` warnings across refactored views), and exported directly from Virtuoso via `hiExportImage`.

| Library / Cellview | View | Verification Status | Exported Image |
| --- | --- | --- | --- |
| `sar_adc_90nm/sar_adc_top` | `schematic` | `schCheck`: 0 errors, 0 warnings | `docs/images/01_sar_adc_top_schematic.png` |
| `sar_adc_90nm/bootstrapped_sh` | `schematic` | `schCheck`: 0 errors, 0 warnings | `docs/images/02_bootstrapped_sh_schematic.png` |
| `sar_adc_90nm/strongarm_comp` | `schematic` | `schCheck`: 0 errors, 0 warnings; LVS Clean | `docs/images/03_strongarm_comp_schematic.png` |
| `sar_adc_90nm/cdac_array_8b` | `schematic` | `schCheck`: 0 errors, 0 warnings; LVS Clean | `docs/images/04_cdac_array_8b_schematic.png` |
| `sar_adc_90nm/strongarm_comp` | `layout` | Diva DRC 0 errors, LVS Clean (10/10 nets, 7/7 terms) | `docs/images/05_strongarm_comp_layout.png` |
| `sar_adc_90nm/cdac_array_8b` | `layout` | Diva DRC 0 errors, LVS Clean (10/10 nets, 10/10 terms) | `docs/images/06_cdac_array_8b_layout.png` |

### Top-Level 8-Bit Asynchronous SAR ADC Schematic (`sar_adc_top`)
![Top-Level 8-Bit Asynchronous SAR ADC Schematic](docs/images/01_sar_adc_top_schematic.png)

### Bootstrapped Sample-and-Hold Switch Schematic (`bootstrapped_sh`)
![Bootstrapped Sample-and-Hold Switch Schematic](docs/images/02_bootstrapped_sh_schematic.png)

### Dynamic StrongARM Latch Comparator Schematic (`strongarm_comp`)
![Dynamic StrongARM Latch Comparator Schematic](docs/images/03_strongarm_comp_schematic.png)

### 8-Bit Binary-Weighted MIMCAP Array Schematic (`cdac_array_8b`)
![8-Bit Binary-Weighted MIMCAP Array Schematic](docs/images/04_cdac_array_8b_schematic.png)

### StrongARM Comparator Silicon Layout (`strongarm_comp` — ABBA-BAAB, DRC 0, LVS Clean)
![StrongARM Comparator Common-Centroid Silicon Layout](docs/images/05_strongarm_comp_layout.png)

### 16×16 Common-Centroid CDAC Array Layout (`cdac_array_8b` — Dummy Ring, DRC 0, LVS Clean)
![16x16 Common-Centroid CDAC MIMCAP Array Layout](docs/images/06_cdac_array_8b_layout.png)

---

## Simulation Results & Coherent FFT

### Full 8-Bit SAR ADC Coherent FFT — Pre-Layout vs. Post-Layout (NN, 27°C, 1.20 V)
![Pre-Layout NN Coherent FFT (7.95 bits ENOB, 49.59 dB SNDR)](results/plots/adc_prelayout_nn_fft.png)
![Post-Layout + RC Coherent FFT before Settling Tuning (t_dac = 2.2 ns, 6.37 bits ENOB)](results/plots/adc_postlayout_fft.png)
![Post-Layout + RC Optimized Coherent FFT (t_dac = 6.0 ns, 7.86 bits ENOB)](results/plots/adc_postlayout_opt_fft.png)

### PVT Corner Coherent FFTs & Summary (`NN`, `SS`, `FF`)
![Pre-Layout SS Corner FFT (125°C, 1.08 V, 7.62 bits ENOB)](results/plots/adc_prelayout_ss_fft.png)
![Pre-Layout FF Corner FFT (-40°C, 1.32 V, 7.89 bits ENOB)](results/plots/adc_prelayout_ff_fft.png)
![PVT Corner Comparison Summary (ENOB, Power, Walden FoM)](results/plots/adc_pvt_corners.png)

### Bootstrapped S/H Nyquist Linearity & Static INL/DNL
![Bootstrapped S/H Nyquist Linearity FFT (76.52 dB SFDR at 4.61 MHz)](results/plots/sh_linearity_fft.png)
![Static DNL and INL from 768-Point Differential Ramp](results/plots/adc_inl_dnl.png)

### StrongARM Comparator Sensitivity, Monte Carlo Offset & Post-Layout Delta
![StrongARM Comparator Differential Step Sensitivity](results/plots/comparator_sensitivity.png)
![StrongARM Comparator Input-Referred Offset Histogram (N = 200 Monte Carlo)](results/plots/comparator_mc_offset.png)
![StrongARM Comparator Pre- vs. Post-Layout Regeneration (+0.5 LSB)](results/plots/comp_pre_vs_post.png)

---

## Repository Structure & Reproducibility

```text
├── README.md                              # Executive summary, sign-off table, plots & structure
├── DESIGN_REPORT.md                       # Sizing equations, matching strategy & DRC/LVS/PEX report
├── docs/
│   ├── ENV_DISCOVERY.md                   # Tool versions, PDK paths, devices & verification decks
│   └── images/                            # Exported Virtuoso schematic & layout PNG captures
├── scripts/
│   ├── discover_env.sh                    # Headless environment discovery
│   ├── inspect_pdk.sh / inspect_gpdk090.il# PDK cell & PCell parameter probing
│   ├── schematics/                        # SKILL schematic/symbol builders + Verilog-A models
│   │   ├── build_library_and_va.il
│   │   ├── build_schematics.il
│   │   ├── refactor_sar_adc_schematics.il # Manhattan-wired schematics + NLPLabel symbols
│   │   ├── refactor_bsh.il                # Refactored bootstrapped_sh schematic (0/0 schCheck)
│   │   ├── check_bsh.il / check_sar_shorts.il
│   │   ├── sar_logic_8b.va                # Asynchronous SAR controller (Verilog-A)
│   │   └── ideal_dac_8b.va                # Ideal reconstruction DAC for FFT testbench (Verilog-A)
│   ├── sim/                               # Spectre netlists, OCEAN exporters & Python analyzer
│   │   ├── sim_sh.scs
│   │   ├── sim_comp_step.scs / sim_comp_mc.scs / sim_comp_post_p05.scs
│   │   ├── sim_adc_top.scs / sim_adc_ramp.scs / sim_adc_postlayout.scs
│   │   ├── export_*.ocn / run_*.sh
│   │   └── analyze_sar.py                 # Coherent FFT, SNDR/SFDR/ENOB/FoM, INL/DNL & plotting
│   ├── layout/                            # Procedural SKILL layout generators
│   │   ├── inspect_pcell_geom.il
│   │   ├── layout_strongarm.il            # ABBA-BAAB diff pair + dummies + guard rings
│   │   └── layout_cdac_array.il           # 16×16 common-centroid MIMCAP + dummy ring
│   └── verify/                            # Automated Diva DRC/EXT/LVS & geometry RC extraction
│       ├── run_diva_drc_ext.il
│       ├── run_diva_lvs.il
│       ├── run_lvs_sa.il / run_lvs_cdac.il
│       └── extract_rc_from_layout.il
└── results/
    ├── data/                              # Raw CSV waveforms, JSON metrics, DRC/LVS/PEX reports
    └── plots/                             # Matplotlib PNG figures (FFT, INL/DNL, MC, PVT)
```

### Prerequisites & Running Locally
- **Proprietary PDK Notice:** `gpdk090` (v4.6) model cards, OpenAccess libraries, and Diva rule decks are **not redistributed** in this repository. Point `include` statements in `scripts/sim/*.scs` and rule paths in `scripts/verify/*.il` to your local `gpdk090_v4.6` installation, and export `CDS_LIC_FILE` / `LM_LICENSE_FILE` in your shell before running `scripts/sim/run_*.sh`.
- **Re-running Analysis & Plots (no EDA license required):** All exported CSVs are included under `results/data/`. Run `python scripts/sim/analyze_sar.py` (NumPy, SciPy, Matplotlib) to regenerate metrics and FFT/INL/DNL figures.
- **Rebuilding Schematics & Layouts in Virtuoso IC617:** Run `scripts/schematics/build_library_and_va.il`, `scripts/schematics/build_schematics.il`, followed by `scripts/schematics/refactor_sar_adc_schematics.il` and `scripts/schematics/refactor_bsh.il` in headless Virtuoso (`virtuoso -nograph -replay <script.il>`).

---

## Resume Highlights

- **Designed and verified an 8-bit, 10 MS/s, 1.2 V asynchronous SAR ADC in `gpdk090` (Cadence Virtuoso IC617 / Spectre 15.1)** using automated SKILL schematic generation (`0` `schCheck` errors and `0` warnings across refactored views), achieving **7.95 bits ENOB / 49.59 dB SNDR / 59.23 dB SFDR** at **119.0 µW** (**48.3 fJ/conv-step** Walden FoM) and **7.62–7.95 bits ENOB across PVT corners (`NN`/`SS`/`FF`)**.
- **Engineered a constant-$V_{GS}$ bootstrapped S/H switch (`76.52 dB SFDR` at `4.61 MHz` Nyquist)** and a **dynamic StrongARM comparator (`112 ps` regeneration at `±0.5 LSB`)**, characterizing input-referred mismatch via a **200-run Spectre Monte Carlo sweep** (`μ = +1.45 mV`, `1σ = 9.83 mV`, `3σ = 29.48 mV`) and static linearity via a **768-point ramp** (`DNL +0.33/−0.01 LSB`, `INL +0.18/−0.17 LSB`).
- **Built procedural SKILL silicon layouts** featuring an **ABBA-BAAB common-centroid StrongARM differential pair** with field-oxide dummy poly fingers and guard rings, plus a **16×16 2D common-centroid MIMCAP CDAC array** (`256 × 20 fF`) with an etch-matching dummy ring — achieving **0 Diva DRC errors and LVS Clean** (`100%` device, net, and terminal match) on both macros.
- **Closed the post-layout feedback loop** by extracting interconnect RC from Diva-extracted geometries using `gpdk090_9l.ict` stack parameters, diagnosing an MSB settling bottleneck (`R_B7 = 315.7 Ω` dropping ENOB from `7.95 → 6.37 bits`), and tuning async CDAC settle timing (`t_dac: 2.2 → 6.0 ns`) to recover **7.86 bits ENOB / 49.07 dB SNDR / 63.8 fJ/conv-step** at the full `10 MS/s` rate.
