# Design & Verification Report: 8-Bit, 10 MS/s, 1.2 V Asynchronous SAR ADC (`gpdk090`)

## 1. Architecture & System Specifications

The ADC is a fully differential, bottom-plate-sampled **8-bit asynchronous successive-approximation-register (SAR) ADC** targeting **10 MS/s** from a **1.2 V** core supply in **Cadence GPDK090 v4.6** (`90 nm`, 1.2 V standard-threshold CMOS + MIM capacitors).

| Parameter | Value / Formula |
| --- | --- |
| Supply Voltage ($V_{DD}$) | `1.20 V` (`1.08 V` SS / `1.32 V` FF) |
| Reference Voltages ($V_{REFP}, V_{REFN}, V_{CM}$) | `1.20 V`, `0.00 V`, `0.60 V` |
| Differential Full-Scale Range ($V_{FS,diff}$) | $2(V_{REFP} - V_{REFN}) = 2.40\text{ V}_{pp}$ ($\pm 1.20\text{ V}$) |
| Ideal Quantization Step ($\text{LSB}_{diff}$) | $V_{FS,diff} / 2^8 = 9.375\text{ mV}$ (`0.5 LSB = 4.6875 mV`) |
| Ideal 8-Bit SQNR | $6.02 \times 8 + 1.76 = 49.92\text{ dB}$ |
| Sampling Rate ($f_s$) / Period ($T_s$) | `10 MS/s` / `100 ns` (`25 ns` track + `75 ns` async convert) |
| Unit Capacitor ($C_u$) | `20.03 fF` (`mimcap`, `w = l = 4.28 µm`) |
| Total CDAC Capacitance (per side) | $256 C_u = 5.128\text{ pF}$ (`10.26 pF` differential) |

### Thermal Noise ($kT/C$) Margin Check
For differential sampling across $C_{tot} = 5.12\text{ pF}$ per side at $T = 300\text{ K}$:
$$v_{n,rms} = \sqrt{\frac{2 k T}{C_{tot}}} = \sqrt{\frac{2 (1.38 \times 10^{-23})(300)}{5.12 \times 10^{-12}}} \approx 40.2\ \mu\text{V}_{rms}$$
This is **> 67× smaller** than the quantization noise floor ($\text{LSB}/\sqrt{12} = 2.71\text{ mV}_{rms}$), giving ample margin for linearity and capacitive matching without thermal-noise degradation.

---

## 2. Circuit Design & Sizing Tables

### 2.1 Bootstrapped Sample-and-Hold (`bootstrapped_sh`)
Implements a **Dessouky–Kaiser / Abo–Gray** constant-$V_{GS}$ NMOS switch using all `1.2 V` thin-oxide devices with well-tied charging PMOS devices (`B = VT`) and cascode drain shielding (`M5_SHLD`) to prevent gate-oxide overstress during `VG = VIN + VDD` bootstrapping.

| Instance | Cell | W / L (`m` × `fw` × `fingers`) | Role |
| --- | --- | --- | --- |
| `MN_SW` | `nmos1v` | `16.0 µm / 100 nm` (`4 × 4.0 µm`) | Main sampling switch ($R_{on} < 40\,\Omega$) |
| `C_BOOT` | `mimcap` | `22.2 µm × 22.2 µm` (`501.7 fF`) | Floating bootstrap charge-pump capacitor |
| `M1_CHG` | `pmos1v` | `2.0 µm / 100 nm` | Charges `VT` to `VDD` during hold (`B = VT`) |
| `M2_BRST` | `nmos1v` | `2.0 µm / 100 nm` | Resets `VB` to `VSS` during hold |
| `M3_VBIN` | `nmos1v` | `2.0 µm / 100 nm` | Tracks `VB = VIN` during sampling |
| `M4_PASS` | `pmos1v` | `4.0 µm / 100 nm` (`2 × 2.0 µm`) | Connects `VT` to `VG` (`B = VT`, $V_{SG} = V_{DD}$) |
| `M5_SHLD` / `M6_PD` | `nmos1v` | `2.0 µm / 100 nm` each | Cascode shield & `VG` pull-down |
| `M9_NGON` / `M10_NGOFF` | `nmos1v` / `pmos1v` | `2.0 µm / 100 nm`, `0.3 µm / 200 nm` | Self-timed `M4_PASS` gate control |
| `M_KICK` | `nmos1v` | `1.0 µm / 100 nm` | Startup kick transistor (self-disables above $V_{DD}$) |
| `MP_INV` / `MN_INV` | `pmos1v` / `nmos1v` | `1.0 µm / 100 nm`, `0.5 µm / 100 nm` | Local clock inverter (`CLK → CLKB`) |

*Verified tracking:* In Spectre (`sh_samples.csv`), $V_G - V_{IN}$ remained flat at **`1.065–1.084 V`** across the full `0.058–1.148 V` rail-to-rail swing.

### 2.2 Dynamic StrongARM Latch Comparator (`strongarm_comp`)
| Instance | Cell | W / L (`m` × `fw` × `fingers`) | Role |
| --- | --- | --- | --- |
| `M_TAIL` | `nmos1v` | `4.0 µm / 100 nm` (`2 × 2.0 µm`) | Clocked tail current switch |
| `M_IN1`, `M_IN2` | `nmos1v` | `8.0 µm / 200 nm` (`4 × 2.0 µm`) | Differential input pair (longer $L$ reduces $V_{th}$ mismatch) |
| `M_N1`, `M_N2` | `nmos1v` | `2.0 µm / 100 nm` (`2 × 1.0 µm`) | Cross-coupled NMOS regeneration pair |
| `M_P1`, `M_P2` | `pmos1v` | `4.0 µm / 100 nm` (`2 × 2.0 µm`) | Cross-coupled PMOS regeneration pair |
| `M_R1`–`M_R4` | `pmos1v` | `1.0 µm / 100 nm` each | Precharge/reset switches for `DI_N`, `DI_P`, `OUTN`, `OUTP` |

### 2.3 Differential 8-Bit Binary-Weighted CDAC (`cdac_8b` + `cdac_array_8b`)
Uses `gpdk090/mimcap` with official capacitance density $c_a = 1.0\text{ fF}/\mu\text{m}^2$ and fringe $c_f = 0.1\text{ fF}/\mu\text{m}$:
$$C_u = 1.0(4.28)^2 + 0.1(4 \times 4.28) = 18.3184 + 1.7120 = 20.03\text{ fF}$$

Complementary bottom-plate switching (`BP[k] = D[k]`, `BN[k] = ~D[k]`) keeps the comparator input common-mode **strictly constant at `0.60 V`**:
$$V_{TOPP} = 0.6 + V_{BP,avg} - V_{INP}, \quad V_{TOPN} = 0.6 + V_{BN,avg} - V_{INN}$$
$$V_{TOPN} - V_{TOPP} = (V_{INP} - V_{INN}) - \frac{1.2}{256}(2\cdot\text{CODE} - 256)$$

`C7`–`C0` multipliers are `128, 64, 32, 16, 8, 4, 2, 1` plus `CDUM = 1` (tied to `VREFN` on P-side, `VREFP` on N-side), totaling exactly **256 unit caps per side**.

### 2.4 Asynchronous Control Logic (`sar_logic_8b.va`) & Schematic Check Summary
Compiled natively into `sar_adc_90nm/sar_logic_8b/veriloga/veriloga.va`. Completion detection monitors `OUTP` and `OUTN` crossing `0.35 × VDD` falling, eliminating any high-frequency internal clock.

From `results/data/sch_check_summary.txt` (initial build):
```text
bootstrapped_sh      errors=0 warnings=0
strongarm_comp       errors=0 warnings=0
cdac_array_8b        errors=0 warnings=0
cdac_8b              errors=0 warnings=0
sar_adc_top          errors=0 warnings=0
tb_sar_adc_top       errors=0 warnings=4   (unloaded observation pins CMP_CLK, VOUT_IDEAL)
```

After refactoring to continuous Manhattan wiring and `NLPLabel` custom symbols (`scripts/schematics/refactor_sar_adc_schematics.il`, `scripts/schematics/refactor_bsh.il`), `bootstrapped_sh`, `strongarm_comp`, `cdac_array_8b`, `sar_adc_top`, and `tb_sar_adc_top` all pass `schCheck` with **`errors=0 warnings=0`**, and Diva LVS regression confirms `The net-lists match.` (`0` unmatched instances/nets/terminals) on both `strongarm_comp` and `cdac_array_8b`.

---

## 3. Pre-Layout Simulation Methodology & Results

### 3.1 Bootstrapped S/H Nyquist Linearity (`sim_sh.scs`)
- **Conditions:** `fs = 10 MS/s`, `N = 128` coherent points, `M = 59` (`fin = 4.609375 MHz`), `V_in = 0.60 V ± 0.55 V`, `C_L = 5.12 pF`.
- **Results (`results/data/sh_metrics.json`):** **SFDR = 76.52 dB**, **SNDR = 76.51 dB**, **THD = −76.51 dB**, **ENOB = 12.42 bits**.

### 3.2 StrongARM Comparator Sensitivity & 200-Run Monte Carlo Mismatch
- **Sensitivity (`sim_comp_step.scs`, `V_CM = 0.60 V`):**
  - `+0.5 LSB (+4.69 mV)`: `t_cq = 112.0 ps`, `OUTP → 1.2 V`, `OUTN → 0 V`
  - `-0.5 LSB (-4.69 mV)`: `t_cq = 112.0 ps`, `OUTP → 0 V`, `OUTN → 1.2 V`
  - `+1.0 LSB (+9.38 mV)`: `t_cq = 104.0 ps`, `OUTP → 1.2 V`, `OUTN → 0 V`
- **Monte Carlo Offset (`sim_comp_mc.scs`, `N = 200`, `gpdk090` mismatch models):**
  - Linear differential ramp `-30 mV → +30 mV` across 120 clock cycles (`0.5 mV/cycle` resolution).
  - Extracted (`results/data/comp_mc_metrics.json`): **μ = +1.448 mV**, **1σ = 9.827 mV**, **3σ = 29.482 mV**.
  - *Engineering Tradeoff:* With `M_IN1/2` area `W·L = 1.6 µm²`, raw `3σ` offset corresponds to ~3.1 LSB. In an 8-bit SAR ADC, a constant input-referred comparator offset shifts the transfer curve linearly (zero impact on dynamic ENOB/SFDR/SNDR or DNL/INL, only DC offset). To bring raw `3σ` below `0.5 LSB (4.69 mV)` without digital foreground offset calibration, input-pair area would need to increase by `(29.5 / 4.69)² ≈ 40×` (or apply standard capacitor-bank / auxiliary-pair calibration at negligible power overhead).

### 3.3 Full 8-Bit SAR ADC Coherent FFT & PVT Corners
Coherent sampling: `fs = 10 MS/s`, `N = 128`, `M = 19` (`fin = 1.484375 MHz`), amplitude = `0.95 × (VDD / 2)` per side. Note that `gpdk090.scs` names its typical corner section **`NN`**.

| Corner | Temp | VDD | ENOB (bits) | SNDR (dB) | SFDR (dB) | THD (dB) | Power (µW) | Walden FoM (fJ/conv-step) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **NN** | 27°C | 1.20 V | **7.95** | **49.59** | **59.23** | **−58.21** | **119.02** | **48.3** |
| **SS** | 125°C | 1.08 V | **7.62** | **47.66** | **53.81** | **−52.89** | **104.58** | **53.0** |
| **FF** | -40°C | 1.32 V | **7.89** | **49.25** | **56.70** | **−53.99** | **130.50** | **55.0** |

$$\text{FoM}_W = \frac{P_{avg}}{f_s \cdot 2^{\text{ENOB}}}$$

### 3.4 Static Ramp Linearity (INL / DNL)
Using a 768-sample linear differential ramp (`-1.20 V → +1.20 V`, ~3 hits/code, `sim_adc_ramp.scs`):
- **DNL:** `+0.33 / -0.01 LSB` (zero missing codes across codes 1–253)
- **INL:** `+0.18 / -0.17 LSB`
- *Note:* The four evenly spaced `+0.33 LSB` spikes correspond to finite-sample histogram quantization (`767 / 253 ≈ 3.03` hits/code) rather than capacitive mismatch.

---

## 4. Procedural Silicon Layout & Matching Strategy

Both key analog macros were generated 100% procedurally via Cadence SKILL and saved as `layout` cellviews in `sar_adc_90nm`:

### 4.1 `strongarm_comp` (`scripts/layout/layout_strongarm.il`)
- **Common-Centroid ABBA-BAAB Differential Input Pair:** `[DUM_L] A1 B1 B2 A2 | A3 B3 B4 A4 [DUM_R]` (`8` active fingers × `2.0 µm / 200 nm`, pitch `0.72 µm`), canceling first-order and second-order oxide/doping/stress gradients.
- **Dummy Poly Fingers:** Identical `200 nm` poly fingers placed over field oxide on both outer edges and tied to `VSS` — matching lithography/etch microloading without adding extra LVS devices.
- **Orthogonal Routing Discipline:** `Metal1` strictly for local vertical S/D straps and gate pads; `Metal2` strictly for horizontal inter-device buses (`VINP`, `VINN`, `TAIL`, `DI_N`, `DI_P`, `OUTN`, `OUTP`, `CLK_P`); `Metal3` strictly for vertical trunk jumpers.
- **Guard Rings & Well Taps:** Continuous P-substrate guard ring (`Pimp` + `Oxide` + `Cont` + `Metal1`, tied to `VSS`) enclosing NMOS devices; unified N-well with continuous N+ well-tap bar tied to `VDD` enclosing all PMOS devices.

### 4.2 `cdac_array_8b` (`scripts/layout/layout_cdac_array.il`)
- **2D Common-Centroid 16×16 Matrix:** All 256 active unit `mimcap` cells (`4.28 × 4.28 µm`, pitch `6.60 µm` giving `1.72 µm` Metal2 spacing > `METAL2.SP.1.5`) arranged radially outward from center `(7.5, 7.5)`:
  - Center: `CDUM` (1), `B0` (1) → `B1` (2) → `B2` (4) → `B3` (8) → `B4` (16) → `B5` (32) → `B6` (64) → Outer halo: `B7` (128).
- **Via Redundancy:** `2×2` `Via1` arrays (`0.30 µm` center pitch) at every unit-cap `Metal2 → Metal1` tap to satisfy `VIA1.X.2`.
- **Etch-Dummy Ring & Shield:** Perimeter ring of `4.28 × 4.28 µm` `CapMetal` dummy squares (without underlying `Metal2`, so zero extra LVS devices) surrounded by a continuous grounded `Metal2` shield guard ring (`VSS_RING`) with a stamped P-sub `ptap`.

---

## 5. Physical Verification & Post-Layout Parasitic Analysis

### 5.1 Tool Note (`eda-vm`)
Cadence Assura, PVS, and QRC executables are not installed on `eda-vm` (though `gpdk090_v4.6/assura/` and `fireIce/qx/gpdk090_9l.ict` are present). Official **Cadence Diva** (`ivDRC`, `ivExtract`, `ivLVS`) inside Virtuoso IC617 was executed headlessly against `/home/work/gpdk090_v4.6/diva/{divaDRC,divaEXT,divaLVS}.rul`. Because `divaEXT.rul` performs device extraction only (no built-in `measureParasitic` interconnect rules), real interconnect RC parasitics were extracted from the Diva `extracted` cellviews via `scripts/verify/extract_rc_from_layout.il` using the **official `gpdk090_9l.ict` / `gpdk090.basic.CapTbl` parameters** (`M1: 0.08 Ω/sq`, `M2/M3: 0.06 Ω/sq`).

### 5.2 DRC & LVS Sign-Off Summary
- **`strongarm_comp`:**
  - Diva DRC (`results/data/drc_strongarm_comp.txt`): **`TOTAL_ERRORS=0` (`CLEAN: 0 DRC ERRORS!`)** — iterated cleanly from `99 → 67 → 20 → 14 → 5 → 2 → 0`.
  - Diva LVS (`results/data/lvs_strongarm_comp.txt`): **`The net-lists match.`** (`22` layout = `11` schematic transistors, `10/10` nets, `7/7` terminals, `0` unmatched, `0` rewired, `0` size errors, `0` terminal type errors).
- **`cdac_array_8b`:**
  - Diva DRC (`results/data/drc_cdac_array_8b.txt`): **`TOTAL_ERRORS=0` (`CLEAN: 0 DRC ERRORS!`)** — iterated cleanly from `1258 → 597 → 0`.
  - Diva LVS (`results/data/lvs_cdac_array_8b.txt`): **`The net-lists match.`** (`256` layout = `9` schematic `mimcap` units, `10/10` nets, `10/10` terminals, `0` unmatched, `0` rewired, `0` size errors, `0` terminal type errors).

### 5.3 Extracted Interconnect RC (`pex_rc_*.csv`)
- **`strongarm_comp`:** `VINP = 1.01 fF / 2.3 Ω`, `VINN = 0.95 fF / 2.2 Ω`, `OUTP = 2.62 fF / 6.2 Ω`, `OUTN = 2.67 fF / 6.4 Ω`, `CLK = 2.98 fF / 5.3 Ω`, `DI_N = 2.63 fF / 6.6 Ω`, `DI_P = 2.31 fF / 5.7 Ω`, `TAIL = 2.99 fF / 7.1 Ω`. (Differential input & output parasitic mismatch is **0.055 fF**.)
- **`cdac_array_8b`:** `VTOP = 341.2 fF / 23.8 Ω`, `B7 = 373.6 fF / 315.7 Ω`, `B6 = 218.3 fF / 204.0 Ω`, `B5 = 141.0 fF / 148.6 Ω`, `B4 = 81.6 fF / 92.7 Ω`, `B3 = 51.4 fF / 64.1 Ω`, `B2 = 39.0 fF / 53.4 Ω`, `B1 = 25.4 fF / 38.0 Ω`, `B0 = 16.1 fF / 26.9 Ω`, `BDUM = 15.9 fF / 26.6 Ω`.

### 5.4 Pre-Layout vs. Post-Layout Delta & Settling Optimization
| Metric | Pre-Layout (`t_dac=2.2 ns`) | Post-Layout (`t_dac=2.2 ns`) | Post-Layout (`t_dac=6.0 ns`) | Delta (Pre → Opt Post) |
| --- | --- | --- | --- | --- |
| Comparator `t_cq` (+0.5 LSB) | `112.0 ps` | `136.0 ps` | `136.0 ps` | **+24.0 ps (+21.4%)** |
| ADC ENOB | **7.95 bits** | 6.37 bits | **7.86 bits** | **−0.09 bits** |
| ADC SNDR | **49.59 dB** | 40.14 dB | **49.07 dB** | **−0.52 dB** |
| ADC SFDR | **59.23 dB** | 52.10 dB | **57.37 dB** | **−1.86 dB** |
| ADC THD | **−58.21 dB** | −47.77 dB | **−59.12 dB** | **−0.91 dB** |
| Average Power | **119.02 µW** | 143.20 µW | **148.08 µW** | **+29.06 µW (+24.4%)** |
| Walden FoM | **48.3 fJ/conv-step** | 172.6 fJ/conv-step | **63.8 fJ/conv-step** | **+15.5 fJ/conv-step** |

**Key Post-Layout Insight:** The narrow (`0.12 µm`) `Metal1` vertical drop runners for MSB `B7` (`128 × 20 fF = 2.56 pF`) introduced `R_B7 = 315.7 Ω`, extending the MSB settling time constant from `~0.38 ns` to `~1.19 ns`. At `t_dac = 2.2 ns`, only `1.85 τ` elapsed before comparator latching, degrading ENOB to `6.37 bits`. Because the 10 MS/s conversion window allows `75 ns` for 8 asynchronous cycles, increasing `t_dac` to `6.0 ns` (> `5 τ`, total conversion `~52.8 ns < 75 ns`) restored **7.86 bits ENOB** with zero throughput penalty. In a tapeout revision, moving the `B7` bus drops to wider `Metal2`/`Metal3` straps (`≥ 0.4 µm`) would cut `R_B7` by `> 4×`, restoring `t_dac ≈ 2.2 ns` and enabling `> 20 MS/s` operation.
