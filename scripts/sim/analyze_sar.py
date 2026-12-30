#!/usr/bin/env python3
"""
analyze_sar.py - Mixed-Signal Characterization & Plotting for 8-Bit 10 MS/s SAR ADC
Generates publication-quality plots (Matplotlib) and CSV summaries from Spectre outputs:
  1. Bootstrapped S/H transient + Nyquist FFT (SFDR, SNDR, THD)
  2. StrongARM Comparator 0.5 LSB / 1 LSB transient regeneration + Monte Carlo offset histogram
  3. Full 8-Bit SAR ADC coherent FFT spectrum, reconstructed waveform, INL/DNL, ENOB, Walden FoM
  4. PVT corner comparison table & bar chart
  5. Pre-Layout vs Post-Layout comparison
"""
import argparse
import csv
import json
import os
import re
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 10,
    "axes.titlesize": 12,
    "axes.titleweight": "bold",
    "axes.labelsize": 10,
    "axes.grid": True,
    "grid.alpha": 0.3,
    "grid.linestyle": "--",
    "figure.dpi": 150,
    "savefig.bbox": "tight",
})

OUT_DATA = os.path.join("results", "data")
OUT_PLOTS = os.path.join("results", "plots")
os.makedirs(OUT_DATA, exist_ok=True)
os.makedirs(OUT_PLOTS, exist_ok=True)


def parse_spectre_ascii_tran(path):
    """Parse a Spectre print/psf-ascii/OCEAN tabular transient file into dict of numpy arrays."""
    with open(path, "r", errors="replace") as f:
        text = f.read()

    # Check if simple CSV/whitespace tabular exported by OCEAN
    lines = [ln.strip() for ln in text.splitlines() if ln.strip() and not ln.strip().startswith("#")]
    # Skip Spectre banner lines before VALUE / header
    if "TRACE" in text or "VALUE" in text:
        # PSF ASCII parser
        vals = {}
        in_value = False
        cur_time = None
        for ln in lines:
            if ln == "VALUE":
                in_value = True
                continue
            if ln == "END":
                break
            if not in_value:
                continue
            m = re.match(r'^"([^"]+)"\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)$', ln)
            if m:
                name, val = m.group(1), float(m.group(2))
                vals.setdefault(name, []).append(val)
        return {k: np.array(v) for k, v in vals.items()}

    # Otherwise whitespace or comma delimited with header
    sep = "," if "," in lines[0] else None
    header = [h.strip().strip('"') for h in lines[0].split(sep)]
    rows = []
    for ln in lines[1:]:
        parts = [p.strip() for p in ln.split(sep) if p.strip() != ""]
        if len(parts) != len(header):
            continue
        try:
            rows.append([float(p) for p in parts])
        except ValueError:
            continue
    arr = np.array(rows)
    return {h: arr[:, i] for i, h in enumerate(header)}


def coherent_fft_metrics(samples, fs, m_bin=None):
    """Compute coherent FFT metrics (no windowing for coherent integer cycles) for ADC/SH."""
    x = np.asarray(samples, dtype=float)
    n = len(x)
    x_ac = x - np.mean(x)
    spec = np.fft.rfft(x_ac) / (n / 2.0)
    mag = np.abs(spec)
    mag[0] = 0.0
    pwr = mag ** 2

    if m_bin is None:
        m_bin = int(np.argmax(pwr[1:])) + 1

    sig_pwr = pwr[m_bin]
    # Harmonics 2..10 folded into [1, n//2]
    harm_bins = []
    for h in range(2, 11):
        b = (h * m_bin) % n
        if b > n // 2:
            b = n - b
        if b != 0 and b != m_bin and b not in harm_bins:
            harm_bins.append(b)
    harm_pwr = float(np.sum(pwr[harm_bins])) if harm_bins else 1e-30
    total_non_sig = float(np.sum(pwr[1:]) - sig_pwr)
    noise_pwr = max(total_non_sig - harm_pwr, 1e-30)
    sndr_db = 10.0 * np.log10(sig_pwr / max(total_non_sig, 1e-30))
    snr_db = 10.0 * np.log10(sig_pwr / noise_pwr)
    thd_db = 10.0 * np.log10(harm_pwr / sig_pwr)
    enob = (sndr_db - 1.76) / 6.02

    # SFDR: fundamental vs largest spur (excluding DC and fundamental)
    pwr_spur = pwr.copy()
    pwr_spur[0] = 0.0
    pwr_spur[m_bin] = 0.0
    max_spur_pwr = max(float(np.max(pwr_spur)), 1e-30)
    sfdr_db = 10.0 * np.log10(sig_pwr / max_spur_pwr)

    freqs = np.fft.rfftfreq(n, d=1.0 / fs)
    mag_db = 20.0 * np.log10(np.maximum(mag / max(mag[m_bin], 1e-30), 1e-12))
    return {
        "n_pts": n,
        "fs_hz": fs,
        "fin_bin": int(m_bin),
        "fin_hz": float(freqs[m_bin]),
        "snr_db": float(snr_db),
        "sndr_db": float(sndr_db),
        "sfdr_db": float(sfdr_db),
        "thd_db": float(thd_db),
        "enob_bits": float(enob),
        "freqs": freqs,
        "mag_db": mag_db,
        "amp_v": float(mag[m_bin]),
    }


def analyze_sh(csv_path, fs=10e6, m_bin=None, label="Bootstrapped S/H"):
    d = parse_spectre_ascii_tran(csv_path)
    t_key = [k for k in d.keys() if "time" in k.lower()][0]
    v_out = d["vout"]
    v_in = d.get("vin", None)
    metrics = coherent_fft_metrics(v_out, fs, m_bin=m_bin)

    # Save FFT CSV
    with open(os.path.join(OUT_DATA, "sh_fft.csv"), "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["freq_mhz", "mag_dbc"])
        for fr, db in zip(metrics["freqs"] / 1e6, metrics["mag_db"]):
            w.writerow([f"{fr:.6f}", f"{db:.4f}"])

    fig, axes = plt.subplots(1, 2, figsize=(11.5, 4.2))
    n_show = min(len(v_out), 40)
    axes[0].plot(np.arange(n_show), v_out[:n_show], "o-", ms=4, lw=1.5, label="Sampled $V_{out}$")
    if v_in is not None:
        axes[0].plot(np.arange(n_show), v_in[:n_show], "--", lw=1.0, alpha=0.7, label="Input $V_{in}$")
    axes[0].set_title(f"{label} — Sampled Sequence")
    axes[0].set_xlabel("Sample Index")
    axes[0].set_ylabel("Voltage (V)")
    axes[0].legend(loc="best", fontsize=8.5)

    axes[1].plot(metrics["freqs"] / 1e6, metrics["mag_db"], lw=1.3, color="#1f4e79")
    axes[1].set_ylim(-110, 5)
    axes[1].set_title(f"{label} Spectrum (N={metrics['n_pts']}, $f_s$={fs/1e6:.0f} MS/s)")
    axes[1].set_xlabel("Frequency (MHz)")
    axes[1].set_ylabel("Magnitude (dBc)")
    txt = (f"SFDR = {metrics['sfdr_db']:.2f} dB\n"
           f"SNDR = {metrics['sndr_db']:.2f} dB\n"
           f"THD  = {metrics['thd_db']:.2f} dB\n"
           f"ENOB = {metrics['enob_bits']:.2f} bits\n"
           f"fin  = {metrics['fin_hz']/1e6:.3f} MHz")
    axes[1].text(0.97, 0.96, txt, transform=axes[1].transAxes, ha="right", va="top",
                 fontsize=8.5, bbox=dict(boxstyle="round", facecolor="#f4f7fb", edgecolor="#9bb0c9"))

    plt.tight_layout()
    out_png = os.path.join(OUT_PLOTS, "sh_linearity_fft.png")
    plt.savefig(out_png)
    plt.close(fig)
    res = {k: v for k, v in metrics.items() if k not in ("freqs", "mag_db")}
    with open(os.path.join(OUT_DATA, "sh_metrics.json"), "w") as f:
        json.dump(res, f, indent=2)
    print("SH METRICS:", json.dumps(res, indent=2))
    return res


def analyze_comp_tran(csv_paths, labels, out_png_name="comparator_sensitivity.png"):
    fig, axes = plt.subplots(len(csv_paths), 1, figsize=(9.5, 3.2 * len(csv_paths)), sharex=True)
    if len(csv_paths) == 1:
        axes = [axes]
    summary = []
    for ax, path, lbl in zip(axes, csv_paths, labels):
        d = parse_spectre_ascii_tran(path)
        t_ns = (d["time"] - d["time"][0]) * 1e9
        outp = d["outp"]
        outn = d["outn"]
        clk = d["clk"]
        # Find 50% clock rising edge and 0.6 V crossing of lower output
        idx_clk = np.where((clk[:-1] < 0.6) & (clk[1:] >= 0.6))[0]
        delay_ps = np.nan
        if len(idx_clk) > 0:
            t_clk = t_ns[idx_clk[0]]
            sub = np.where((t_ns >= t_clk) & (np.abs(outp - outn) >= 0.6))[0]
            if len(sub) > 0:
                delay_ps = (t_ns[sub[0]] - t_clk) * 1e3
        ax.plot(t_ns, outp, lw=1.8, color="#1f4e79", label="OUTP")
        ax.plot(t_ns, outn, lw=1.8, color="#c0392b", label="OUTN")
        ax.plot(t_ns, clk, lw=1.0, ls="--", color="#2c7a4b", alpha=0.8, label="CLK")
        ax.set_ylabel("Voltage (V)")
        ax.set_title(f"StrongARM Regeneration — {lbl} (t_cq = {delay_ps:.1f} ps)")
        ax.set_ylim(-0.1, 1.35)
        ax.legend(loc="right", fontsize=8.5)
        summary.append({"case": lbl, "delay_ps": float(delay_ps),
                        "final_outp": float(outp[-1]), "final_outn": float(outn[-1])})
    axes[-1].set_xlabel("Time (ns)")
    plt.tight_layout()
    plt.savefig(os.path.join(OUT_PLOTS, out_png_name))
    plt.close(fig)
    with open(os.path.join(OUT_DATA, "comp_sensitivity.json"), "w") as f:
        json.dump(summary, f, indent=2)
    print("COMP SENSITIVITY:", json.dumps(summary, indent=2))
    return summary


def analyze_comp_mc(csv_path, out_png_name="comparator_mc_offset.png"):
    vos_mv = []
    with open(csv_path, "r") as f:
        r = csv.DictReader(f)
        for row in r:
            try:
                val = float(row["vos_mv"])
                if np.isfinite(val):
                    vos_mv.append(val)
            except (KeyError, ValueError):
                continue
    arr = np.array(vos_mv)
    mu = float(np.mean(arr))
    sig = float(np.std(arr, ddof=1))
    fig, ax = plt.subplots(figsize=(7.5, 4.3))
    ax.hist(arr, bins=24, color="#3b73a5", edgecolor="white", alpha=0.88, density=True, label="MC Samples")
    xs = np.linspace(mu - 4 * sig, mu + 4 * sig, 200)
    pdf = (1.0 / (sig * np.sqrt(2 * np.pi))) * np.exp(-0.5 * ((xs - mu) / sig) ** 2)
    ax.plot(xs, pdf, "r-", lw=2.0, label="Gaussian Fit")
    ax.axvline(mu, color="k", ls="--", lw=1.0)
    ax.axvline(mu - 3 * sig, color="#c0392b", ls=":", lw=1.2, label=f"±3σ = ±{3*sig:.2f} mV")
    ax.axvline(mu + 3 * sig, color="#c0392b", ls=":", lw=1.2)
    ax.set_title(f"StrongARM Input-Referred Offset (N={len(arr)} MC Runs, gpdk090)")
    ax.set_xlabel("Input-Referred Offset $V_{os}$ (mV)")
    ax.set_ylabel("Probability Density")
    txt = (f"Mean μ = {mu:.3f} mV\n"
           f"1σ = {sig:.3f} mV\n"
           f"3σ = {3*sig:.3f} mV\n"
           f"0.5 LSB = 4.69 mV")
    ax.text(0.97, 0.96, txt, transform=ax.transAxes, ha="right", va="top", fontsize=9,
            bbox=dict(boxstyle="round", facecolor="#f4f7fb", edgecolor="#9bb0c9"))
    ax.legend(loc="upper left", fontsize=8.5)
    plt.tight_layout()
    plt.savefig(os.path.join(OUT_PLOTS, out_png_name))
    plt.close(fig)
    res = {"n_runs": int(len(arr)), "mean_mv": mu, "sigma_mv": sig, "three_sigma_mv": 3.0 * sig}
    with open(os.path.join(OUT_DATA, "comp_mc_metrics.json"), "w") as f:
        json.dump(res, f, indent=2)
    print("COMP MC:", json.dumps(res, indent=2))
    return res


def analyze_adc(csv_path, fs=10e6, n_bits=8, vdd=1.2, pwr_uw=None, m_bin=None,
                tag="prelayout", title_suffix="Pre-Layout (NN, 27°C, 1.2 V)"):
    d = parse_spectre_ascii_tran(csv_path)
    codes = d["code"].astype(float)
    v_recon = (codes - 128.0) * (2.4 / 256.0)
    metrics = coherent_fft_metrics(v_recon, fs, m_bin=m_bin)
    if pwr_uw is not None:
        p_w = pwr_uw * 1e-6
        fom_fj = (p_w / (fs * (2.0 ** metrics["enob_bits"]))) * 1e15
    else:
        fom_fj = None
    metrics["avg_power_uw"] = pwr_uw
    metrics["walden_fom_fj_step"] = fom_fj

    # Save FFT CSV
    with open(os.path.join(OUT_DATA, f"adc_{tag}_fft.csv"), "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["freq_mhz", "mag_dbc"])
        for fr, db in zip(metrics["freqs"] / 1e6, metrics["mag_db"]):
            w.writerow([f"{fr:.6f}", f"{db:.4f}"])

    fig, axes = plt.subplots(1, 2, figsize=(12.0, 4.4))
    n_show = min(len(codes), 64)
    axes[0].step(np.arange(n_show), codes[:n_show], where="mid", lw=1.4, color="#1f4e79", label="Output Code")
    if "vin_diff" in d:
        ideal_code = np.clip(128.0 + d["vin_diff"] * (256.0 / 2.4), 0, 255)
        axes[0].plot(np.arange(n_show), ideal_code[:n_show], "--", lw=1.0, color="#c0392b", alpha=0.8, label="Analog Input")
    axes[0].set_title(f"8-Bit SAR ADC Output — {title_suffix}")
    axes[0].set_xlabel("Sample Index")
    axes[0].set_ylabel("Digital Code (0–255)")
    axes[0].set_ylim(-5, 265)
    axes[0].legend(loc="best", fontsize=8.5)

    axes[1].plot(metrics["freqs"] / 1e6, metrics["mag_db"], lw=1.35, color="#1f4e79")
    axes[1].set_ylim(-95, 5)
    axes[1].set_title(f"Coherent FFT (N={metrics['n_pts']}, M={metrics['fin_bin']}, $f_s$={fs/1e6:.0f} MS/s)")
    axes[1].set_xlabel("Frequency (MHz)")
    axes[1].set_ylabel("Magnitude (dBc)")
    fom_str = f"{fom_fj:.1f} fJ/conv-step" if fom_fj is not None else "N/A"
    pwr_str = f"{pwr_uw:.2f} µW" if pwr_uw is not None else "N/A"
    txt = (f"ENOB  = {metrics['enob_bits']:.2f} bits\n"
           f"SNDR  = {metrics['sndr_db']:.2f} dB\n"
           f"SFDR  = {metrics['sfdr_db']:.2f} dB\n"
           f"THD   = {metrics['thd_db']:.2f} dB\n"
           f"SNR   = {metrics['snr_db']:.2f} dB\n"
           f"Power = {pwr_str}\n"
           f"FoM   = {fom_str}")
    axes[1].text(0.97, 0.96, txt, transform=axes[1].transAxes, ha="right", va="top",
                 fontsize=8.3, bbox=dict(boxstyle="round", facecolor="#f4f7fb", edgecolor="#9bb0c9"))

    plt.tight_layout()
    plt.savefig(os.path.join(OUT_PLOTS, f"adc_{tag}_fft.png"))
    plt.close(fig)

    res = {k: v for k, v in metrics.items() if k not in ("freqs", "mag_db")}
    with open(os.path.join(OUT_DATA, f"adc_{tag}_metrics.json"), "w") as f:
        json.dump(res, f, indent=2)
    print(f"ADC [{tag}] METRICS:", json.dumps(res, indent=2))
    return res


def analyze_ramp_inl_dnl(csv_path, n_bits=8, out_png_name="adc_inl_dnl.png"):
    """Compute static DNL/INL from a slow linear differential ramp histogram or code-vs-vin."""
    d = parse_spectre_ascii_tran(csv_path)
    codes = np.round(d["code"]).astype(int)
    n_codes = 2 ** n_bits
    counts = np.bincount(np.clip(codes, 0, n_codes - 1), minlength=n_codes)
    # Trim extreme missing codes if ramp slightly under full-scale
    valid = np.where(counts > 0)[0]
    c_min, c_max = valid[0] + 1, valid[-1] - 1
    inner = counts[c_min:c_max + 1]
    ideal_cnt = np.mean(inner)
    dnl = np.zeros(n_codes)
    dnl[c_min:c_max + 1] = inner / ideal_cnt - 1.0
    inl = np.cumsum(dnl)
    # Best-fit endpoint centering
    inl -= np.mean(inl[c_min:c_max + 1])

    fig, axes = plt.subplots(2, 1, figsize=(9.5, 5.4), sharex=True)
    xs = np.arange(n_codes)
    axes[0].plot(xs[c_min:c_max + 1], dnl[c_min:c_max + 1], lw=1.2, color="#1f4e79")
    axes[0].axhline(0.5, color="#c0392b", ls=":", lw=0.9)
    axes[0].axhline(-0.5, color="#c0392b", ls=":", lw=0.9)
    axes[0].set_ylabel("DNL (LSB)")
    axes[0].set_title(f"Static DNL (max +{np.max(dnl):.2f} / {np.min(dnl):.2f} LSB)")

    axes[1].plot(xs[c_min:c_max + 1], inl[c_min:c_max + 1], lw=1.2, color="#2c7a4b")
    axes[1].axhline(0.5, color="#c0392b", ls=":", lw=0.9)
    axes[1].axhline(-0.5, color="#c0392b", ls=":", lw=0.9)
    axes[1].set_ylabel("INL (LSB)")
    axes[1].set_xlabel("Output Code")
    axes[1].set_title(f"Static INL (max +{np.max(inl):.2f} / {np.min(inl):.2f} LSB)")
    plt.tight_layout()
    plt.savefig(os.path.join(OUT_PLOTS, out_png_name))
    plt.close(fig)

    res = {
        "dnl_max_lsb": float(np.max(dnl)),
        "dnl_min_lsb": float(np.min(dnl)),
        "inl_max_lsb": float(np.max(inl)),
        "inl_min_lsb": float(np.min(inl)),
        "code_range": [int(c_min), int(c_max)],
    }
    with open(os.path.join(OUT_DATA, "adc_inl_dnl.json"), "w") as f:
        json.dump(res, f, indent=2)
    print("INL/DNL:", json.dumps(res, indent=2))
    return res


def main():
    p = argparse.ArgumentParser()
    p.add_argument("mode", choices=["sh", "comp_tran", "comp_mc", "adc", "inl_dnl", "pvt_plot"])
    p.add_argument("--input", nargs="+", required=True)
    p.add_argument("--labels", nargs="*", default=[])
    p.add_argument("--fs", type=float, default=10e6)
    p.add_argument("--mbin", type=int, default=None)
    p.add_argument("--power-uw", type=float, default=None)
    p.add_argument("--tag", default="prelayout")
    p.add_argument("--title", default="Pre-Layout (NN, 27°C, 1.2 V)")
    args = p.parse_args()

    if args.mode == "sh":
        analyze_sh(args.input[0], fs=args.fs, m_bin=args.mbin)
    elif args.mode == "comp_tran":
        analyze_comp_tran(args.input, args.labels)
    elif args.mode == "comp_mc":
        analyze_comp_mc(args.input[0])
    elif args.mode == "adc":
        analyze_adc(args.input[0], fs=args.fs, pwr_uw=args.power_uw,
                    m_bin=args.mbin, tag=args.tag, title_suffix=args.title)
    elif args.mode == "inl_dnl":
        analyze_ramp_inl_dnl(args.input[0])
    elif args.mode == "pvt_plot":
        with open(args.input[0], "r") as f:
            rows = list(csv.DictReader(f))
        names = [r["corner"] for r in rows]
        enobs = [float(r["enob_bits"]) for r in rows]
        sndrs = [float(r["sndr_db"]) for r in rows]
        sfdrs = [float(r["sfdr_db"]) for r in rows]
        fig, axes = plt.subplots(1, 2, figsize=(10.5, 4.0))
        x = np.arange(len(names))
        axes[0].bar(x, enobs, width=0.52, color=["#1f4e79", "#c0392b", "#2c7a4b"][:len(names)])
        axes[0].axhline(7.3, color="k", ls="--", lw=1.1, label="Target (7.3 bits)")
        axes[0].set_xticks(x)
        axes[0].set_xticklabels(names)
        axes[0].set_ylim(0, 8.6)
        axes[0].set_ylabel("ENOB (bits)")
        axes[0].set_title("ENOB Across PVT Corners")
        axes[0].legend(fontsize=8.5)
        for xi, v in zip(x, enobs):
            axes[0].text(xi, v + 0.12, f"{v:.2f}", ha="center", fontsize=9, fontweight="bold")

        w = 0.34
        axes[1].bar(x - w / 2, sndrs, width=w, color="#1f4e79", label="SNDR (dB)")
        axes[1].bar(x + w / 2, sfdrs, width=w, color="#4a90c2", label="SFDR (dB)")
        axes[1].set_xticks(x)
        axes[1].set_xticklabels(names)
        axes[1].set_ylabel("dB")
        axes[1].set_title("SNDR & SFDR Across PVT Corners")
        axes[1].legend(fontsize=8.5)
        plt.tight_layout()
        plt.savefig(os.path.join(OUT_PLOTS, "adc_pvt_corners.png"))
        plt.close(fig)


if __name__ == "__main__":
    main()
