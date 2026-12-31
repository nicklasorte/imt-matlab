"""Build the 20 example graphics for the 2.7 GHz ideas paper.

Data: reduced-grid MATLAB runs (rev 34 settings, 3 x 2 deg grid, 2,000 snapshots,
seed 34) transcribed as hex; geometry and power-ledger numbers are computed here.
"""
import json, textwrap
import numpy as np
import matplotlib as mpl
mpl.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
from matplotlib.patches import FancyBboxPatch, Wedge, Circle, Polygon
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import graphics_data as D
H = S = C = D   # one data module, written by examples/exportBand2p7GraphicsData.m

TEXT, ACC, ACC2, CTX, GRID, PANEL = "#163353", "#5674C4", "#6E4F92", "#8A8D91", "#E6E6E6", "#E8E9EA"
CMAP = LinearSegmentedColormap.from_list("ntia", ["#E4E9F6", "#B4C2E6", "#7F96D3", "#3F5FA8", "#163353"])
mpl.rcParams.update({
    "font.family": "serif", "font.serif": ["Liberation Serif", "Times New Roman", "DejaVu Serif"],
    "text.color": TEXT, "axes.labelcolor": TEXT, "xtick.color": TEXT, "ytick.color": TEXT,
    "axes.edgecolor": CTX, "axes.linewidth": 0.8, "font.size": 9.5, "axes.titlesize": 10,
    "axes.titleweight": "bold", "axes.titlelocation": "left", "savefig.facecolor": "white",
})
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "png")
os.makedirs(OUT, exist_ok=True)
NUMS = {}

AZ = np.arange(-90, 91, 3); EL = np.arange(-30, 31, 2)
AZc = np.arange(-90, 91, 6); ELc = np.arange(-30, 31, 4)

def dec(s, scale=2, off=20, shape=(61, 31)):
    v = np.array([int(s[i:i + 2], 16) for i in range(0, len(s), 2)]) / scale - off
    return v.reshape(shape, order="F")

P50 = dec(H.P50PANEL); P50G = dec(H.P50GLOBAL)
S1B = dec(S.S1BAND); S1D = dec(S.S1DIFF, 20, 0)
SM = {n: dec(getattr(H, f"SM{n}"), shape=(31, 16)) for n in (10, 100, 500)}
SM[2000] = P50[::2, ::2]   # the 2,000-snapshot map is the panel map subsampled (matched a separate MATLAB print exactly)

def page(headline, sub, source, size=(7.5, 5.2)):
    fig = plt.figure(figsize=size, dpi=200); H = size[1]; fig._H = H
    fig.text(0.03, 1 - 0.08 / H, "DRAFT//PRE-DECISIONAL", fontsize=8, fontweight="bold", va="top")
    fig.text(0.97, 1 - 0.08 / H, "Example graphic", fontsize=8, va="top", ha="right", color=CTX)
    hl = textwrap.fill(headline, 76); assert hl.count("\n") <= 1, hl
    fig.text(0.03, 1 - 0.32 / H, hl, fontsize=12.5, fontweight="bold", va="top", linespacing=1.1)
    sb = textwrap.fill(sub, 118); assert sb.count("\n") == 0, sb
    fig.text(0.03, 1 - 0.92 / H, sb, fontsize=9, va="top")
    src = textwrap.fill(source, 130); assert src.count("\n") <= 1, src
    fig.text(0.03, 0.08 / H, src, fontsize=7.8, va="bottom", linespacing=1.15)
    return fig

def RECT(fig, l, w, top=1.55, bot=0.95):
    """Axes rectangle: left and width in figure fractions, top and bottom margins in inches."""
    H = fig._H
    return [l, bot / H, w, (H - top - bot) / H]

def save(fig, name):
    fig.savefig(f"{OUT}/{name}.png", dpi=200); plt.close(fig)

def heat(ax, Z, az, el, vmin, vmax, cmap=CMAP):
    m = ax.pcolormesh(az, el, Z.T, cmap=cmap, vmin=vmin, vmax=vmax, shading="nearest", rasterized=True)
    ax.set_xlim(az[0] - (az[1]-az[0])/2, az[-1] + (az[1]-az[0])/2); ax.set_ylim(el[0] - (el[1]-el[0])/2, el[-1] + (el[1]-el[0])/2)
    return m

SRC = "Source: NTIA analysis with imt-matlab, 2026."
MINUS = lambda x: f"{x:.1f}".replace("-", "−")
RUNNOTE = " Data: MATLAB run on a 3° × 2° grid, rev 34 settings, 2,000 snapshots, seed 34."

# ---------------------------------------------------------------- 1 pipeline
def fig1():
    fig = page("Each snapshot drops three UEs, steers three beams, and adds their power; 2,000 snapshots make the heatmap.",
               "The seven steps of one Monte Carlo snapshot, repeated 2,000 times",
               SRC + " No run data; step names follow the call graph in Appendix A of the working paper.", size=(7.5, 4.4))
    ax = fig.add_axes(RECT(fig, 0.02, 0.96, top=1.15, bot=0.5)); ax.set_xlim(0, 104); ax.set_ylim(0, 62); ax.axis("off")
    steps = [("Place UEs", "Three UEs, uniform by area, 35 m to 400 m, within ±60° of the sector center"),
             ("Compute angles", "Azimuth and elevation from the base station to each UE"),
             ("Clamp steering", "Limit beam elevation to −10° to 0° and azimuth to ±60°"),
             ("Build beam gain", "Element pattern plus array factor, 6° mechanical downtilt"),
             ("Scale per beam", "65 dBm/1 MHz sector peak minus 4.77 dB = 60.23 dBm/1 MHz per beam"),
             ("Sum three beams", "Add the three beams in linear power on the azimuth–elevation grid"),
             ("Update counts", "Add one count to a 0.1 dB bin in every grid cell")]
    w, h, gap = 19, 22, 6; xs = [6, 31, 56, 81]
    pos = [(xs[i], 39) for i in range(4)] + [(xs[i], 11) for i in range(3)]
    for i, ((x, y), (t, d)) in enumerate(zip(pos, steps)):
        ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=1.2", fc=PANEL, ec=CTX, lw=0.8))
        ax.add_patch(Circle((x + 2.4, y + h - 2.6), 1.9, fc=TEXT, ec="none"))
        ax.text(x + 2.4, y + h - 2.6, str(i + 1), color="white", ha="center", va="center", fontsize=8.5, fontweight="bold")
        ax.text(x + 5, y + h - 2.6, textwrap.fill(t, 15), fontsize=9, fontweight="bold", va="center", linespacing=1.0)
        ax.text(x + 1.4, y + h - 8.2, textwrap.fill(d, 25), fontsize=7.9, va="top", linespacing=1.12)
    kw = dict(arrowprops=dict(arrowstyle="-|>", color=TEXT, lw=1.0), annotation_clip=False)
    for i in range(3):
        ax.annotate("", xy=(xs[i + 1], 50), xytext=(xs[i] + w, 50), **kw)
    for i in range(2):
        ax.annotate("", xy=(xs[i + 1], 22), xytext=(xs[i] + w, 22), **kw)
    ax.plot([xs[3] + w / 2, xs[3] + w / 2, xs[0] + w / 2], [39, 36, 36], color=TEXT, lw=1.0)
    ax.annotate("", xy=(xs[0] + w / 2, 33), xytext=(xs[0] + w / 2, 36), **kw)
    # loop arrow (accent) from step 7 back to step 1
    ax.plot([xs[2] + w / 2, xs[2] + w / 2, 2.2, 2.2], [11, 3.5, 3.5, 50], color=ACC, lw=2.0)
    ax.annotate("", xy=(xs[0], 50), xytext=(2.2, 50), arrowprops=dict(arrowstyle="-|>", color=ACC, lw=2.0))
    ax.text(26, 5.0, "Repeat × 2,000 snapshots", color=ACC, fontweight="bold", fontsize=10, va="bottom")
    # exit
    x8 = xs[3]
    ax.add_patch(FancyBboxPatch((x8, 11), w, h, boxstyle="round,pad=0,rounding_size=1.2", fc="white", ec=TEXT, lw=1.2))
    ax.annotate("", xy=(x8, 22), xytext=(xs[2] + w, 22), **kw)
    ax.text(x8 + w / 2, 22, textwrap.fill("Percentile maps: 5th, 50th, 95th, 99th", 17), ha="center", va="center", fontsize=9, fontweight="bold")
    save(fig, "idea01_pipeline")

# ---------------------------------------------------------------- 2 plan view
def fig2():
    rng = np.random.default_rng(34)
    n = 6000; rmin, rmax = 35.0, 400.0
    r = np.sqrt(rmin**2 + rng.random(n) * (rmax**2 - rmin**2)); az = rng.uniform(-60, 60, n)
    derived = (rmax**2 - 200**2) / (rmax**2 - rmin**2) * 100
    sample = (r > 200).mean() * 100
    NUMS["idea2"] = dict(share_beyond_200m_derived=derived, share_beyond_200m_sample=sample, n=n)
    fig = page("UEs fill the 120° sector evenly by area, so about three of four land more than 200 m from the base station.",
               "Top-down view of one sector, boresight up; distances in meters",
               SRC + " Left: the demonstration snapshot (Figure 3 of the working paper). Right: 6,000 draws from the sampler's "
               "area-uniform distribution, generated for this graphic.", size=(7.5, 4.5))
    axs = [fig.add_axes(RECT(fig, 0.06, 0.39, top=1.65, bot=0.8)), fig.add_axes(RECT(fig, 0.58, 0.39, top=1.65, bot=0.8))]
    th = np.linspace(-60, 60, 100)
    for k, ax in enumerate(axs):
        ax.set_aspect("equal"); ax.set_xlim(-360, 360); ax.set_ylim(-20, 420)
        wedge = np.vstack([np.c_[rmin * np.sin(np.radians(th)), rmin * np.cos(np.radians(th))],
                           np.c_[rmax * np.sin(np.radians(th[::-1])), rmax * np.cos(np.radians(th[::-1]))]])
        ax.add_patch(Polygon(wedge, closed=True, fc=PANEL, ec=CTX, lw=0.8))
        for rr in (100, 200, 300, 400):
            t2 = np.linspace(-60, 60, 80)
            ax.plot(rr * np.sin(np.radians(t2)), rr * np.cos(np.radians(t2)), color="white", lw=0.8, zorder=2)
            ax.text(rr * np.sin(np.radians(62)) + 4, rr * np.cos(np.radians(62)), f"{rr} m", fontsize=7.8, color=CTX, va="center")
        ax.plot(0, 0, marker="^", color=TEXT, ms=7, zorder=5)
        for s in (-1, 1):
            ax.plot([0, s * rmax * np.sin(np.radians(60))], [0, rmax * np.cos(np.radians(60))], color=CTX, lw=0.6, ls="--")
        ax.set_xticks([-300, -200, -100, 0, 100, 200, 300]); ax.set_yticks([0, 100, 200, 300, 400])
        ax.tick_params(labelsize=7.8); ax.grid(False)
        for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    ax = axs[0]
    ue = [(60, -35), (150, 8), (380, 44)]
    for i, (rr, aa) in enumerate(ue):
        x, y = rr * np.sin(np.radians(aa)), rr * np.cos(np.radians(aa))
        ax.plot([0, x], [0, y], color=ACC, lw=1.2, zorder=3); ax.plot(x, y, "o", color=ACC, ms=6, zorder=4)
        ax.text(x + (-12 if i != 1 else 12), y + 8, f"UE {i+1}: {rr} m, {aa}°".replace("-", "−"), fontsize=8, color=ACC, fontweight="bold", ha=("right" if i != 1 else "left"), bbox=dict(fc="white", ec="none", alpha=0.8, pad=1))
    ax.set_title("One snapshot: three UEs\n", fontsize=9)
    ax = axs[1]
    ax.plot(r * np.sin(np.radians(az)), r * np.cos(np.radians(az)), ".", color=CTX, ms=1.6, alpha=0.5, zorder=3, rasterized=True)
    ax.set_title(f"6,000 UE draws: {derived:.1f}% beyond 200 m (derived),\n{sample:.1f}% in these draws", fontsize=9)
    save(fig, "idea02_plan_view")

# ---------------------------------------------------------------- 3 side view
def fig3():
    hbs, hue, rmin, rmax = 20.0, 1.5, 35.0, 400.0
    dh = hbs - hue; rclamp = dh / np.tan(np.radians(10)); share = (rclamp**2 - rmin**2) / (rmax**2 - rmin**2) * 100
    NUMS["idea3"] = dict(clamp_range_m=rclamp, clamp_share_pct=share)
    assert abs(rclamp - 104.9) < 0.05 and abs(share - 6.2) < 0.05
    fig = page(f"Below {rclamp:.1f} m of ground range the beam cannot point low enough; {share:.1f}% of UEs sit in that zone.",
               "Side view of one sector; vertical scale exaggerated; elevation angles measured from the horizon",
               SRC + " Geometry only: base station 20 m, UE 1.5 m, 35 m minimum distance, 400 m cell radius, −10° steering limit. Percentage is derived.", size=(7.5, 4.9))
    ax = fig.add_axes(RECT(fig, 0.07, 0.90, top=1.3, bot=1.0)); ax.set_xlim(-15, 415); ax.set_ylim(-1.5, 24)
    ax.axhline(0, color=CTX, lw=1.5); ax.axvspan(rmin, rclamp, color=ACC, alpha=0.16, lw=0)
    ax.axvspan(0, rmin, color=PANEL, lw=0); ax.text(rmin / 2, 2.5, "No UEs\nunder 35 m", ha="center", fontsize=7.2, color=CTX)
    ax.plot([0, 0], [0, hbs], color=TEXT, lw=3); ax.plot(0, hbs, "s", color=TEXT, ms=7)
    ax.text(6, hbs + 1.8, "Base station, 20 m", fontsize=8.5, fontweight="bold")
    ax.plot([0, rclamp + 40], [hbs, hbs - (rclamp + 40) * np.tan(np.radians(10)) * 0 - 0], alpha=0)  # placeholder
    # beam-center at the -10 deg limit (drawn through its true end points)
    ax.plot([0, rclamp], [hbs, hue], color=ACC, lw=2, ls="--")
    for rr in (60, 150, 380):
        ax.plot([0, rr], [hbs, hue], color=CTX, lw=0.9)
        ax.plot(rr, hue, "o", color=TEXT if rr != 60 else ACC, ms=6, zorder=5)
    calls = [("Dashed line: beam center at the −10° steering limit, reached at 104.9 m", ACC, "bold"),
             (f"UE at 60 m needs {MINUS(-np.degrees(np.arctan(dh/60)))}°, so the beam stops at −10.0°", ACC, "bold"),
             (f"UE at 150 m needs {MINUS(-np.degrees(np.arctan(dh/150)))}°", TEXT, "normal"),
             (f"UE at 380 m needs {MINUS(-np.degrees(np.arctan(dh/380)))}°", TEXT, "normal")]
    for k, (t, c, w_) in enumerate(calls):
        ax.text(150, 23.2 - 1.7 * k, t, fontsize=8.3, color=c, fontweight=w_, va="center")
    ax.text((rmin + rclamp) / 2, -1.1, f"{share:.1f}% of UEs (derived)", ha="center", fontsize=8.3, color=ACC, fontweight="bold", va="bottom")
    ax.set_xlabel("Ground range from the base station (m)"); ax.set_ylabel("Height (m)")
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea03_side_view")

# ---------------------------------------------------------------- 4 steering histograms
def fig4():
    az_counts = np.array(D.AZ_COUNTS)
    el_counts = np.array(D.EL_COUNTS)      # bins [-10,-9) ... [-3,-2)
    assert az_counts.sum() == 6000 and el_counts.sum() == 6000
    p10 = el_counts[0] / 6000 * 100
    NUMS["idea4"] = dict(lowest_bin_pct=p10)
    fig = page(f"Steering azimuth spreads evenly across ±60°, while {p10:.1f}% of beams pile into the lowest elevation bin at the −10° limit.",
               "Steering angles of all 6,000 beams (3 per snapshot, 2,000 snapshots), sector frame",
               SRC + " Data: runner pointing histogram, seed 34. The lowest bin holds both clamped beams (6.2% of UEs, derived) and UEs whose natural angle is between −10° and −9°.")
    a1 = fig.add_axes(RECT(fig, 0.09, 0.39, top=1.65, bot=1.0)); a2 = fig.add_axes(RECT(fig, 0.59, 0.37, top=1.65, bot=1.0))
    edges = np.arange(-60, 61, 2)
    a1.bar(edges[:-1], az_counts / 6000 * 100, width=2, align="edge", color=CTX, ec="white", lw=0.4)
    a1.set_xlabel("Steering azimuth (°)"); a1.set_ylabel("Share of beams per 2° bin (%)"); a1.set_xlim(-60, 60); a1.set_ylim(0, 3)
    a1.set_title("Azimuth: roughly flat", fontsize=9.5, pad=6)
    a1.axhline(100 / 60, color=TEXT, lw=0.8, ls=":"); a1.text(-58, 2.7, "Dotted line: uniform, 1.67%", ha="left", fontsize=8)
    el_edges = np.arange(-10, -2, 1)
    cols = [ACC] + [CTX] * 7
    a2.bar(el_edges, el_counts / 6000 * 100, width=1, align="edge", color=cols, ec="white", lw=0.6)
    a2.set_xlabel("Steering elevation (°)"); a2.set_ylabel("Share of beams per 1° bin (%)"); a2.set_xlim(-11, 0)
    a2.set_ylim(0, 42); a2.set_title("Elevation: piles up at −10°", fontsize=9.5, pad=6)
    a2.text(-9.45, el_counts[0] / 60 + 1.5, f"{p10:.1f}%", color=ACC, fontweight="bold", fontsize=9, ha="center")
    a2.text(-9.8, 24, "Clamp\nbin", color=ACC, fontsize=8.3, fontweight="bold", ha="left", va="bottom")
    a2.text(-3.5, el_counts[6] / 60 + 1.5, f"{el_counts[6]/60:.0f}%", fontsize=8.3, ha="center", color=TEXT)
    for a in (a1, a2):
        for sp in ("top", "right"): a.spines[sp].set_visible(False)
    save(fig, "idea04_steering_histograms")

# ---------------------------------------------------------------- 5 pattern build-up
def fig5():
    el = np.arange(-40, 40.5, 0.5)
    E, A, Cm = (np.array(x.split(), float) for x in (C.EL_DB, C.AF_DB, C.CMP_DB))
    assert len(E) == len(el)
    ipk = int(np.argmax(Cm)); m = el > 12; ig = np.where(m)[0][int(np.argmax(Cm[m]))]
    off = el[ig] - el[ipk]; rel = Cm[ig] - Cm[ipk]
    lo_m = el < -12; il = np.where(lo_m)[0][int(np.argmax(Cm[lo_m]))]          # the lobe below the beam (RT-1209)
    offl = el[ipk] - el[il]; rell = Cm[il] - Cm[ipk]
    NUMS["idea5"] = dict(lower_lobe_el=float(el[il]), lower_lobe_offset=float(offl), lower_lobe_rel_dB=float(rell), peak_dBi=float(Cm[ipk]), peak_el=float(el[ipk]), grating_el=float(el[ig]), grating_offset=float(off), grating_rel_dB=float(rel))
    fig = page(f"The composite beam is the element pattern plus the array factor; the array factor puts grating lobes about {off:.0f}° above and {offl:.0f}° below the main beam.",
               "Vertical cut at azimuth 0° for a beam steered to −2° elevation, sector frame; gain in dBi",
               SRC + " Data: imtAasElementPattern, imtAasArrayFactor, and imtAasCompositeGain on the 4 × 8 geometry; the two parts add to the composite within rounding. Cut resolution 0.5°.", size=(7.5, 5.0))
    ax = fig.add_axes(RECT(fig, 0.08, 0.72, top=1.35, bot=1.0)); lo = -25
    ax.plot(el, np.maximum(E, lo), color=CTX, lw=1.4); ax.plot(el, np.maximum(A, lo), color=CTX, lw=1.2, ls="--")
    ax.plot(el, np.maximum(Cm, lo), color=ACC, lw=2.2)
    ax.set_xlim(-40, 40); ax.set_ylim(lo, 30); ax.set_xlabel("Elevation from the horizon (°)"); ax.set_ylabel("Gain (dBi)")
    ax.axhline(0, color=GRID, lw=0.8, zorder=0)
    ax.annotate(f"Main beam\n{Cm[ipk]:.1f} dBi at {MINUS(el[ipk])}°", xy=(el[ipk], Cm[ipk]), xytext=(5, 27), fontsize=8.5, color=ACC, fontweight="bold",
                arrowprops=dict(arrowstyle="-", color=ACC, lw=0.9), va="center")
    ax.annotate(f"Grating lobe\n{off:.1f}° above the main beam, {abs(rel):.1f} dB lower", xy=(el[ig], Cm[ig]), xytext=(17, 21), fontsize=8.5, color=ACC,
                fontweight="bold", arrowprops=dict(arrowstyle="-", color=ACC, lw=0.9), va="center")
    ax.annotate(f"Grating lobe\n{offl:.1f}° below, {abs(rell):.1f} dB lower", xy=(el[il], Cm[il]), xytext=(-37, 23), fontsize=8.5, color=ACC,
                fontweight="bold", arrowprops=dict(arrowstyle="-", color=ACC, lw=0.9), va="center")
    ax.text(41, 6.5, "Element pattern\n(gray, solid)", fontsize=8.3, color=TEXT, va="center", clip_on=False)
    ax.text(41, -13, "Array factor, with\nsub-array factor\n(gray, dashed)", fontsize=8.3, color=TEXT, va="center", clip_on=False)
    ax.text(41, -3, "Composite\n(blue)", fontsize=8.3, color=ACC, fontweight="bold", va="center", clip_on=False)
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea05_pattern_buildup")

# ---------------------------------------------------------------- 6 panel vs global
def fig6():
    vmin, vmax = 10, 55
    sel = np.abs(AZ) <= 60
    peak_p = EL[np.argmax(P50[sel].mean(axis=0))]; peak_g = EL[np.argmax(P50G[sel].mean(axis=0))]
    NUMS["idea6"] = dict(panel_p50_max=float(P50.max()), global_p50_max=float(P50G.max()), strongest_row_el_panel=int(peak_p), strongest_row_el_global=int(peak_g))
    assert -8 <= peak_g - peak_p <= -4, (peak_p, peak_g)
    fig = page(f"In the global frame the median beam sits about {abs(peak_g - peak_p):.0f}° lower than in the panel frame, because the panel is tilted down 6°.",
               "Median (50th percentile) EIRP over 2,000 snapshots, dBm/1 MHz, same color scale",
               SRC + RUNNOTE + " Colors clip below 10 dBm/1 MHz. Strongest row: azimuth ±60° average.", size=(7.5, 5.0))
    a1 = fig.add_axes(RECT(fig, 0.08, 0.37, top=1.6, bot=1.0)); a2 = fig.add_axes(RECT(fig, 0.53, 0.37, top=1.6, bot=1.0)); cax = fig.add_axes(RECT(fig, 0.925, 0.015, top=1.6, bot=1.0))
    m = heat(a1, P50, AZ, EL, vmin, vmax); heat(a2, P50G, AZ, EL, vmin, vmax)
    a1.set_title("Panel frame (0° = panel boresight)", fontsize=9.2, pad=6); a2.set_title("Global frame (0° = horizon)", fontsize=9.2, pad=6)
    a1.set_xlabel("Azimuth (°)"); a2.set_xlabel("Azimuth (°)"); a1.set_ylabel("Elevation (°)")
    bb = dict(fc="white", ec="none", alpha=0.85, pad=1)
    a1.axhline(6, color=ACC, lw=1.4, ls="--"); a1.text(-86, 8.2, "Horizon at azimuth 0°", color=ACC, fontsize=8, fontweight="bold", bbox=bb)
    a2.axhline(0, color=ACC, lw=1.4, ls="--"); a2.text(-86, 2.2, "Horizon", color=ACC, fontsize=8, fontweight="bold", bbox=bb)
    cb = fig.colorbar(m, cax=cax); cb.set_label("dBm/1 MHz", fontsize=8.5); cb.ax.tick_params(labelsize=8)
    save(fig, "idea06_panel_vs_global")

# ---------------------------------------------------------------- 7 power ledger
def fig7():
    gain = 26.2227123; ports = 10 * np.log10(64); split = 10 * np.log10(3)
    rural_sector = 65.0; nonrural_sector = 10 * np.log10(1640) + 30
    def ledger(sec):
        cond = sec - gain; sub = cond - ports; beam = sec - split
        return [sub, cond, sec, beam]
    R = ledger(rural_sector); N = ledger(nonrural_sector)
    NUMS["idea7"] = dict(rural=R, nonrural=N, gain=gain, ports=ports, split=split)
    assert [round(x, 2) for x in R] == [20.72, 38.78, 65.0, 60.23], R
    assert [round(x, 2) for x in N] == [17.86, 35.93, 62.15, 57.38], N
    fig = page("65 dBm/1 MHz at the sector becomes 60.23 dBm/1 MHz per beam, and the antenna supplies 26.22 dB of it.",
               "Power ledger for the rural tier (blue and gray bars); gray diamonds mark the non-rural tier at each level, dBm/1 MHz",
               SRC + " Computed from the working paper's Table 9 values: 64 sub-array ports, 26.22 dBi peak gain, three beams per sector. All values derived.")
    ax = fig.add_axes(RECT(fig, 0.08, 0.89, top=1.4, bot=1.05))
    labels = ["Per sub-array\nper polarization", "Add 64 ports\n(+18.06 dB)", "Add antenna gain\n(+26.22 dB)", "Split across\n3 beams (−4.77 dB)"]
    bots = [0, R[0], R[1], R[3]]; tops = [R[0], R[1], R[2], R[2]]
    cols = [CTX, CTX, ACC, CTX]
    for i in range(4):
        ax.bar(i, tops[i] - bots[i], bottom=bots[i], width=0.55, color=cols[i])
    ax.plot([-0.3, 3.3], [R[3], R[3]], alpha=0)
    # connectors and value labels
    ax.text(0, R[0] + 1.2, f"{R[0]:.2f}", ha="center", fontsize=9, fontweight="bold")
    ax.text(1, R[1] + 1.2, f"{R[1]:.2f}", ha="center", fontsize=9, fontweight="bold")
    ax.text(2, R[2] + 1.2, f"{R[2]:.2f}", ha="center", fontsize=9, fontweight="bold", color=ACC)
    ax.text(3, R[2] + 1.2, "65.00 − 4.77", ha="center", fontsize=8.3)
    ax.text(3, R[3] - 3.2, f"{R[3]:.2f}", ha="center", fontsize=9, fontweight="bold", color="white", va="top")
    for i, v in enumerate(N):
        ax.plot(i, v, "D", color="white", mec=TEXT, ms=6, mew=1.0, zorder=5)
    ax.text(3.42, N[3], f"{N[3]:.2f}", va="center", fontsize=8.3); ax.text(2.42, N[2], f"{N[2]:.2f}", va="center", fontsize=8.3)
    ax.text(1.42, N[1], f"{N[1]:.2f}", va="center", fontsize=8.3); ax.text(0.42, N[0], f"{N[0]:.2f}", va="center", fontsize=8.3)
    ax.set_xticks(range(4)); ax.set_xticklabels(labels, fontsize=8.5); ax.set_ylabel("EIRP or conducted power (dBm/1 MHz)")
    ax.set_xlim(-0.6, 3.8); ax.set_ylim(0, 75)
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    ax.text(-0.55, 70, "Diamonds: non-rural tier, 62.15 dBm/1 MHz at the sector", fontsize=8.3, va="center")
    save(fig, "idea07_power_ledger")

# ---------------------------------------------------------------- 8 convergence
def fig8():
    ns = [20, 50, 100, 200, 500, 1000, 2000]
    mx = list(D.CONV_MAX); mn = list(D.CONV_MEAN)
    NUMS["idea8"] = dict(checkpoints=ns, max_change=mx, mean_change=mn)
    fig = page("The average cell's median moves 0.22 dB between 1,000 and 2,000 snapshots, but the worst cell still moves 1.6 dB.",
               "Median EIRP map after 10 to 2,000 snapshots (top, dBm/1 MHz); change since the previous checkpoint (bottom)",
               SRC + " Data: separate runs with seed 34 at each snapshot count, 3° × 2° grid (maps shown at 6° × 4°). Change is the absolute difference in the 50th-percentile map, dBm/1 MHz.", size=(7.5, 6.0))
    axs = [fig.add_axes([0.07 + 0.225 * i, 1 - 2.95 / 6.0, 0.19, 1.3 / 6.0]) for i in range(4)]
    for ax, n in zip(axs, (10, 100, 500, 2000)):
        m = heat(ax, SM[n], AZc, ELc, 10, 55); ax.set_title(f"{n:,} snapshots", fontsize=9)
        ax.tick_params(labelsize=7.5)
        if n != 10: ax.set_yticklabels([])
        ax.set_xticks([-60, 0, 60])
    axs[0].set_ylabel("Elevation (°)", fontsize=8.5); fig.text(0.5, 1 - 3.3 / 6.0, "Azimuth (°), panel frame", ha="center", fontsize=8.5)
    ax = fig.add_axes([0.10, 1.05 / 6.0, 0.72, 1.7 / 6.0])
    ax.plot(ns, mx, "-o", color=CTX, lw=1.4, ms=4); ax.plot(ns, mn, "-o", color=ACC, lw=2.2, ms=5)
    ax.set_xscale("log"); ax.set_xticks(ns); ax.set_xticklabels([f"{n:,}" for n in ns], fontsize=8)
    ax.set_xlim(14, 2000); ax.set_ylim(0, 13); ax.spines["right"].set_visible(False); ax.set_xlabel("Snapshots at the later checkpoint"); ax.set_ylabel("Change (dB)")
    ax.minorticks_off()
    ax.text(2100, mx[-1], "Largest cell: 1.6 dB", fontsize=8.3, va="center", color=TEXT)
    ax.text(2100, mn[-1], "Average cell: 0.22 dB", fontsize=8.3, color=ACC, fontweight="bold", va="center")
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea08_convergence")

# ---------------------------------------------------------------- 9 pixel is a CDF
def fig9():
    p = np.arange(5, 100, 5)
    q = D.CDF_Q
    cells = {"A": (0, 0), "B": (45, 0), "C": (0, 30)}
    for k, (a, e) in cells.items():   # cross-check the heatmap against the CDF median
        assert abs(P50[list(AZ).index(a), list(EL).index(e)] - q[k][9]) <= 0.6, k
    NUMS["idea9"] = {k: dict(cell=cells[k], p50=q[k][9], p95=q[k][18]) for k in q}
    fig = page("Each heatmap pixel is one point on a distribution: the 50th and 95th percentile maps read different points on the same curves.",
               f"Left: median EIRP map (dBm/1 MHz). Right: distribution of EIRP over 2,000 snapshots at three cells, panel frame",
               SRC + RUNNOTE + " Curves show the 5th to 95th percentiles in 5% steps.")
    a1 = fig.add_axes(RECT(fig, 0.08, 0.37, top=1.5, bot=1.0)); a2 = fig.add_axes(RECT(fig, 0.60, 0.36, top=1.5, bot=1.0)); cax = fig.add_axes(RECT(fig, 0.46, 0.012, top=1.5, bot=1.0))
    m = heat(a1, P50, AZ, EL, 10, 55); a1.set_xlabel("Azimuth (°)"); a1.set_ylabel("Elevation (°)")
    for k, (a, e) in cells.items():
        col = ACC if k == "B" else TEXT
        a1.plot(a, e, "o", mfc="none", mec=col, mew=1.8, ms=9); a1.text(a + 5, e + 3.5, k, color=col, fontweight="bold", fontsize=9.5, bbox=dict(fc="white", ec="none", alpha=0.85, pad=1))
    cb = fig.colorbar(m, cax=cax); cb.ax.tick_params(labelsize=7.5)
    for k, st in (("A", dict(color=CTX, lw=1.3, ls="-")), ("C", dict(color=CTX, lw=1.3, ls="--")), ("B", dict(color=ACC, lw=2.3, ls="-"))):
        a2.plot(q[k], p / 100, **st)
        a2.plot([q[k][9], q[k][18]], [0.5, 0.95], "o", color=(ACC if k == "B" else TEXT), ms=5, zorder=5)
    a2.axvline(65, color=TEXT, lw=0.9, ls=":"); a2.text(65.6, 0.45, "65 dBm/1 MHz sector peak", ha="left", fontsize=8, rotation=90, va="center")
    a2.axhline(0.5, color=GRID, lw=0.8, zorder=0); a2.axhline(0.95, color=GRID, lw=0.8, zorder=0)
    a2.text(22.4, 0.485, "50th", fontsize=8, color=CTX, va="top"); a2.text(24, 0.965, "95th", fontsize=8, color=CTX)
    a2.text(46.3, 0.10, "A: (0°, 0°)", fontsize=8.5, ha="left", va="center", color=TEXT)
    a2.text(44.0, 0.835, f"B: (45°, 0°)\n50th: {q['B'][9]}\n95th: {q['B'][18]}", fontsize=8.5, color=ACC, fontweight="bold", ha="left", va="center")
    a2.text(37.6, 0.70, "C: (0°, +30°)", fontsize=8.5, ha="right", va="center")
    a2.set_xlim(22, 68); a2.set_ylim(0, 1); a2.set_xlabel("EIRP (dBm/1 MHz)"); a2.set_ylabel("Probability EIRP is at or below value", fontsize=9)
    for sp in ("top", "right"): a2.spines[sp].set_visible(False)
    save(fig, "idea09_pixel_is_a_cdf")

# ---------------------------------------------------------------- 10 narrowband
def fig10():
    band = S1B; sub = S1B + S1D
    NUMS["idea10"] = dict(snapshot_band_max=float(band.max()), snapshot_sub_max=float(sub.max()), diff_max=float(S1D.max()), run_delta_dB=4.7712, nominal_dB=10 * np.log10(3))
    fig = page("With each beam in its own 1 MHz slice, a narrowband receiver sees 4.77 dB more EIRP per MHz at a beam center than the band-integrated map shows.",
               "One snapshot, three UEs, panel frame, dBm/1 MHz; difference shown where band-integrated EIRP is 45 or more",
               SRC + " Data: imtAasSectorEirpGridFromBeams with and without the sector power split, 3° × 2° grid. 4.77 dB = 10·log10(3) (derived); the 2,000-snapshot run reports 4.7712 dB.", size=(7.5, 5.6))
    a = [fig.add_axes(RECT(fig, 0.07 + 0.31 * i, 0.25, top=1.85, bot=1.45)) for i in range(3)]; cax1 = fig.add_axes([0.07, 0.62 / 5.6, 0.56, 0.1 / 5.6])
    m1 = heat(a[0], band, AZ, EL, 20, 65); heat(a[1], sub, AZ, EL, 20, 65)
    Dm = np.where(band >= 45, S1D, np.nan)
    cm3 = LinearSegmentedColormap.from_list("acc", ["#FFFFFF", ACC]).copy(); cm3.set_bad(PANEL)
    m3 = heat(a[2], np.ma.masked_invalid(Dm), AZ, EL, 0, 5, cmap=cm3)
    t = ["Band-integrated\n(three beams share 100 MHz)", "Narrowband worst case\n(one beam, full density)", "Difference (dB)\n"]
    for ax, tt in zip(a, t): ax.set_title(tt, fontsize=8.8); ax.set_xlabel("Azimuth (°)", fontsize=8.5); ax.tick_params(labelsize=7.8)
    a[0].set_ylabel("Elevation (°)", fontsize=8.5); a[1].set_yticklabels([]); a[2].set_yticklabels([])
    cb = fig.colorbar(m1, cax=cax1, orientation="horizontal"); cb.ax.tick_params(labelsize=7.8); cb.set_label("dBm/1 MHz", fontsize=8, labelpad=1)
    cax3 = fig.add_axes([0.69, 0.62 / 5.6, 0.25, 0.1 / 5.6]); cb3 = fig.colorbar(m3, cax=cax3, orientation="horizontal"); cb3.ax.tick_params(labelsize=7.8); cb3.set_label("dB", fontsize=8, labelpad=1)
    save(fig, "idea10_narrowband")

# ================================================================ ideas 11-20
P05s, P95s, P99s = (dec(getattr(D, n), shape=(31, 16)) for n in ("SMP05", "SMP95", "SMP99"))
P50s = SM[2000]
SUBNOTE = " Maps shown at 6° × 4°."

# ---------------------------------------------------------------- 11 percentile ladder
def fig11():
    maps = [("5th", P05s), ("50th", P50s), ("95th", P95s), ("99th", P99s)]
    pk = {n: float(M.max()) for n, M in maps}
    NUMS["idea11"] = pk
    rise = pk["99th"] - pk["50th"]
    fig = page(f"Moving from the 50th to the 99th percentile raises the map's peak by {rise:.0f} dB, to {pk['99th']:.0f} dBm/1 MHz, still under the 65 dBm/1 MHz cap.",
               "Percentile maps of EIRP over 2,000 snapshots, panel frame, dBm/1 MHz, one color scale",
               SRC + RUNNOTE + SUBNOTE, size=(7.5, 4.3))
    axs = [fig.add_axes(RECT(fig, 0.07 + 0.215 * i, 0.19, top=1.55, bot=1.05)) for i in range(4)]
    cax = fig.add_axes([0.93, 1.05 / 4.3, 0.012, (4.3 - 2.6) / 4.3])
    for i, (ax, (n, M)) in enumerate(zip(axs, maps)):
        m = heat(ax, M, AZc, ELc, 10, 65)
        ax.set_title(f"{n} percentile", color=ACC if n == "99th" else TEXT)
        ax.text(0.03, 0.04, f"Peak {pk[n]:.0f}", transform=ax.transAxes, fontsize=8.3, fontweight="bold",
                color=TEXT, bbox=dict(fc="white", ec="none", alpha=0.85, pad=1.5))
        ax.set_xticks([-60, 0, 60]); ax.tick_params(labelsize=8)
        if i: ax.set_yticklabels([])
        else: ax.set_ylabel("Elevation (°)")
    fig.text(0.5, 0.62 / 4.3, "Azimuth (°)", ha="center", fontsize=9)
    cb = fig.colorbar(m, cax=cax); cb.ax.tick_params(labelsize=7.8); cb.set_label("dBm/1 MHz", fontsize=8)
    save(fig, "idea11_percentile_ladder")

# ---------------------------------------------------------------- 12 elevation cut with band
def fig12():
    c = D.CUTEL; e = EL
    j0 = list(e).index(0)
    spread = c["0"]["p95"][j0] - c["0"]["p5"][j0]
    NUMS["idea12"] = {"spread_el0_az0": round(spread, 1), "p50_el0_az0": c["0"]["p50"][j0]}
    fig = page(f"At boresight the middle 90% of snapshots spans {spread:.0f} dB; the strongest sidelobes sit 12 dB to 16 dB below the median peak.",
               "EIRP versus elevation at two azimuths: median line and 5th-95th percentile band, panel frame, dBm/1 MHz",
               SRC + RUNNOTE)
    for k, (key, l) in enumerate((("0", 0.08), ("45", 0.55))):
        ax = fig.add_axes(RECT(fig, l, 0.40, top=1.6, bot=0.95))
        col = ACC if key == "0" else CTX
        ax.fill_between(e, c[key]["p5"], c[key]["p95"], color=col, alpha=0.22, lw=0)
        ax.plot(e, c[key]["p50"], color=col if key == "0" else TEXT, lw=2.2 if key == "0" else 1.6)
        ax.axhline(65, color=TEXT, ls=":", lw=0.9)
        ax.text(-29, 63.5, "65 dBm/1 MHz sector peak", fontsize=8, va="top")
        ax.set_title(f"Azimuth {key}°" + (" (boresight)" if key == "0" else " (inside the sector)"))
        ax.set_xlim(-30, 30); ax.set_ylim(-5, 70); ax.set_xlabel("Elevation, panel frame (°)")
        if k == 0:
            ax.set_ylabel("EIRP (dBm/1 MHz)")
            ax.annotate("", xy=(0, c["0"]["p95"][j0]), xytext=(0, c["0"]["p5"][j0]),
                        arrowprops=dict(arrowstyle="<->", color=TEXT, lw=1))
            ax.text(1.5, 51, f"5th to 95th:\n{spread:.0f} dB", fontsize=8.5, fontweight="bold", color=TEXT)
            ax.text(12, 38, "Median", fontsize=8.5, color=ACC, fontweight="bold")
            ax.text(14, 6, "Shaded: 5th-95th\npercentile", fontsize=8, color=TEXT)
        for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea12_elevation_cut")

# ---------------------------------------------------------------- 13 azimuth cut
def fig13():
    c = D.CUTAZ; a = AZ
    flat = np.array(c["p95"])[(a >= -50) & (a <= 50)]
    drop = np.mean(flat) - c["p95"][0]
    NUMS["idea13"] = {"p95_flat_mean": round(float(np.mean(flat)), 1), "p95_at_90": c["p95"][0], "drop": round(float(drop), 1)}
    fig = page(f"The 95th percentile stays near {np.mean(flat):.0f} dBm/1 MHz across ±50° of azimuth and falls {drop:.0f} dB by ±90°, outside the sector.",
               "EIRP versus azimuth at elevation 0° (panel frame): 50th and 95th percentiles over 2,000 snapshots, dBm/1 MHz",
               SRC + RUNNOTE + " Steering is limited to ±60° of azimuth.")
    ax = fig.add_axes(RECT(fig, 0.09, 0.80, top=1.6, bot=0.95))
    ax.axvspan(-60, 60, color=PANEL, lw=0, zorder=0)
    ax.text(0, 66.5, "Sector: beams steer within ±60°", ha="center", fontsize=8.5, color=TEXT)
    ax.plot(a, c["p95"], color=ACC, lw=2.3); ax.plot(a, c["p50"], color=CTX, lw=1.6)
    ax.text(70, c["p95"][a.tolist().index(69)] + 1.2, "95th percentile", color=ACC, fontweight="bold", fontsize=9)
    ax.text(66, 34, "50th percentile", color=TEXT, fontsize=9)
    ax.set_xlim(-90, 90); ax.set_ylim(30, 70); ax.set_xticks(range(-90, 91, 30))
    ax.set_xlabel("Azimuth, panel frame (°)"); ax.set_ylabel("EIRP (dBm/1 MHz)")
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea13_azimuth_cut")

# ---------------------------------------------------------------- 14 exceedance map
def fig14():
    P = dec(D.EXC55, 250, 0, (31, 16))
    i, j = np.unravel_index(P.argmax(), P.shape)
    share = float((P > 0.1).mean() * 100)
    NUMS["idea14"] = {"max_prob": round(float(P.max()), 3), "at": [int(AZc[i]), int(ELc[j])], "share_cells_over_10pct": round(share, 1)}
    fig = page(f"EIRP tops 55 dBm/1 MHz in at most {P.max()*100:.0f}% of snapshots at any cell shown, and in more than 10% of snapshots at only {share:.0f}% of the cells shown.",
               "Probability that EIRP exceeds 55 dBm/1 MHz, per direction, over 2,000 snapshots, panel frame",
               SRC + RUNNOTE + SUBNOTE + " 55 dBm/1 MHz is an example threshold, not a protection criterion.")
    ax = fig.add_axes(RECT(fig, 0.09, 0.74, top=1.6, bot=0.95)); cax = fig.add_axes(RECT(fig, 0.86, 0.015, top=1.6, bot=0.95))
    cm = LinearSegmentedColormap.from_list("p", ["#FFFFFF", "#B4C2E6", "#3F5FA8", "#163353"])
    m = heat(ax, P * 100, AZc, ELc, 0, 50, cmap=cm)
    ax.contour(AZc, ELc, (P * 100).T, levels=[10], colors=[TEXT], linewidths=1.0)
    ax.plot(AZc[i], ELc[j], "o", mfc="none", mec=ACC, mew=2, ms=10)
    ax.text(AZc[i] - 4, ELc[j] + 6, f"Highest: {P.max()*100:.0f}%\n({MINUS(AZc[i])[:-2]}°, {MINUS(ELc[j])[:-2]}°)", fontsize=8.5, fontweight="bold", color=TEXT,
            ha="right", bbox=dict(fc="white", ec="none", alpha=0.9, pad=1.5))
    ax.axhline(6, color=TEXT, lw=0.8, ls=":"); ax.text(-88, 11, "Dotted: horizon at azimuth 0°", fontsize=8, color=TEXT)   # RT-1208
    ax.text(62, 9, "Line: 10%", fontsize=8.5, color=TEXT, bbox=dict(fc="white", ec="none", alpha=0.9, pad=1.5))
    ax.set_xlabel("Azimuth (°)"); ax.set_ylabel("Elevation, panel frame (°)")
    cb = fig.colorbar(m, cax=cax); cb.ax.tick_params(labelsize=7.8); cb.set_label("Snapshots over 55 dBm/1 MHz (%)", fontsize=8)
    save(fig, "idea14_exceedance_map")

# ---------------------------------------------------------------- 15 mean vs median
def fig15():
    M = dec(D.MEANDIFF, 20, 0, (31, 16))
    med = float(np.median(M)); j = list(ELc).index(2); row = M[:, j]
    NUMS["idea15"] = {"median_gap_db": round(med, 1), "row_el2_range": [float(row.min()), float(row.max())]}
    fig = page(f"The average power sits about {med:.0f} dB above the median in a typical direction, so which statistic the paper reports matters.",
               "Linear-power mean minus median of EIRP over 2,000 snapshots, dB, panel frame",
               SRC + RUNNOTE + SUBNOTE + " Colors clip at 12.75 dB. The mean is the correct average power; the median is a percentile.")
    ax = fig.add_axes(RECT(fig, 0.09, 0.52, top=1.6, bot=0.95)); cax = fig.add_axes(RECT(fig, 0.625, 0.013, top=1.6, bot=0.95))
    cm = LinearSegmentedColormap.from_list("d", ["#FFFFFF", "#B4C2E6", "#3F5FA8", "#163353"])
    m = heat(ax, M, AZc, ELc, 0, 12.75, cmap=cm)
    ax.set_xlabel("Azimuth (°)"); ax.set_ylabel("Elevation (°)"); ax.set_title("Mean minus median (dB)")
    cb = fig.colorbar(m, cax=cax); cb.ax.tick_params(labelsize=7.8)
    a2 = fig.add_axes(RECT(fig, 0.75, 0.21, top=1.6, bot=0.95))
    a2.hist(M.ravel(), bins=np.arange(0, 13.5, 1), color=CTX, ec="white", orientation="horizontal")
    a2.axhline(med, color=ACC, lw=2); a2.text(a2.get_xlim()[1] * 0.98, 11.2, f"Median gap\n{med:.1f} dB (line)", ha="right", fontsize=8.5, color=ACC, fontweight="bold")
    a2.set_ylim(0, 13); a2.set_xlabel("Directions (count)"); a2.set_ylabel("Mean minus median (dB)"); a2.set_title("All 496 directions")
    for sp in ("top", "right"): a2.spines[sp].set_visible(False)
    save(fig, "idea15_mean_vs_median")

# ---------------------------------------------------------------- 16 urban vs suburban
def fig16():
    u = np.array(D.EL10_URB) / 60; s = np.array(D.EL10_SUB) / 60
    NUMS["idea16"] = {"clamp_bin_urban": round(u[0], 2), "clamp_bin_suburban": round(s[0], 2)}
    fig = page(f"Suburban cells (25 m, 800 m) put {s[0]:.1f}% of beams in the −10° bin, against {u[0]:.1f}% for urban cells (20 m, 400 m).",
               "Steering elevation of all 6,000 beams in 2,000 snapshots, 1° bins, share of beams (%)",
               SRC + RUNNOTE + " Suburban run: same settings with the suburban height and radius.")
    edges = np.arange(-10, 0, 1)
    for k, (v, t, l) in enumerate(((u, "Urban: 20 m base station, 400 m radius", 0.08), (s, "Suburban: 25 m base station, 800 m radius", 0.55))):
        ax = fig.add_axes(RECT(fig, l, 0.40, top=1.6, bot=0.95))
        cols = [ACC] + [CTX] * 9
        ax.bar(edges, v, width=1, align="edge", color=cols, ec="white")
        ax.text(-9.5, v[0] + 1, f"{v[0]:.1f}%", ha="center", fontsize=9, color=ACC, fontweight="bold")
        ax.set_title(t, fontsize=9.5); ax.set_xlim(-10.5, 0.5); ax.set_ylim(0, 45)
        ax.set_xlabel("Steering elevation (°)")
        if k == 0: ax.set_ylabel("Share of beams (%)")
        else: ax.set_yticklabels([])
        for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    fig.text(0.08, 1.75 / 5.2 + 0.0, "", fontsize=1)
    save(fig, "idea16_urban_vs_suburban")

# ---------------------------------------------------------------- 17 snapshot gallery
def fig17():
    snaps = [dec(getattr(D, f"SNAP{k}"), shape=(31, 16)) for k in (1, 2, 3)]
    fig = page("No single snapshot looks like the heatmap: each shows three beams, and the median blends 2,000 of them.",
               "Band-integrated EIRP of three random snapshots and the 50th-percentile map, panel frame, dBm/1 MHz, one color scale",
               SRC + RUNNOTE + SUBNOTE + " Snapshots drawn with seed 34 outside the runner.", size=(7.5, 4.3))
    axs = [fig.add_axes(RECT(fig, 0.07 + 0.215 * i, 0.19, top=1.55, bot=1.05)) for i in range(4)]
    cax = fig.add_axes([0.93, 1.05 / 4.3, 0.012, (4.3 - 2.6) / 4.3])
    for i, ax in enumerate(axs):
        Z = snaps[i] if i < 3 else P50s
        m = heat(ax, Z, AZc, ELc, 10, 65)
        ax.set_title(f"Snapshot {i + 1}" if i < 3 else "Median of 2,000", color=ACC if i == 3 else TEXT)
        ax.set_xticks([-60, 0, 60]); ax.tick_params(labelsize=8)
        if i: ax.set_yticklabels([])
        else: ax.set_ylabel("Elevation (°)")
    fig.text(0.5, 0.62 / 4.3, "Azimuth (°)", ha="center", fontsize=9)
    cb = fig.colorbar(m, cax=cax); cb.ax.tick_params(labelsize=7.8); cb.set_label("dBm/1 MHz", fontsize=8)
    save(fig, "idea17_snapshot_gallery")

# ---------------------------------------------------------------- 18 per-snapshot peak
def fig18():
    e = np.array(D.PEAK_EDGES); c = np.array(D.PEAK_COUNTS)
    lo = c[e[:-1] == 60][0] / 20; hi = c[e[:-1] >= 63].sum() / 20
    NUMS["idea18"] = {"share_60_60p5": lo, "share_ge63": hi, "max_bin": [float(e[np.nonzero(c)[0][-1]]), float(e[np.nonzero(c)[0][-1] + 1])]}
    fig = page(f"The aggregate peak never passes 65 dBm/1 MHz: {lo:.0f}% of snapshots peak near one beam's 60.23 dBm/1 MHz, and {hi:.0f}% reach 63 or more.",
               "Highest EIRP on the grid in each of 2,000 snapshots (three beams combined), 0.5 dB bins, dBm/1 MHz",
               SRC + " Data: MATLAB loop of 2,000 snapshots, seed 34, 3° × 2° grid; the grid can miss the true peak by a fraction of a dB.")
    ax = fig.add_axes(RECT(fig, 0.09, 0.84, top=1.6, bot=0.95))
    col = [ACC if x == 60 else CTX for x in e[:-1]]
    ax.bar(e[:-1], c / 20, width=0.5, align="edge", color=col, ec="white")
    ax.axvline(65, color=TEXT, ls=":", lw=1); ax.text(64.9, 33, "65 dBm/1 MHz\nsector peak", ha="right", fontsize=8.5)
    ax.axvline(60.23, color=ACC, lw=0.8, ls="--")
    ax.text(60.6, 35, "One beam alone: 60.23 dBm/1 MHz (derived)", fontsize=8.5, color=ACC, fontweight="bold")
    ax.text(62.6, 14.5, "Beams overlap", fontsize=8.5, color=TEXT)
    ax.set_xlim(59.5, 66); ax.set_ylim(0, 40); ax.set_xlabel("Highest EIRP in the snapshot (dBm/1 MHz)"); ax.set_ylabel("Share of snapshots (%)")
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea18_snapshot_peak")

# ---------------------------------------------------------------- 19 above-horizon profile
def fig19():
    g = D.GPROF; e = EL
    j0 = list(e).index(0); j10 = list(e).index(10); jp = int(np.argmax(g["p95"]))
    d10 = g["p95"][jp] - g["p95"][j10]
    NUMS["idea19"] = {"p95_peak": g["p95"][jp], "peak_el": int(e[jp]), "p95_0": g["p95"][j0], "p95_10": g["p95"][j10], "drop_to_10": round(d10, 1)}
    fig = page(f"Ten degrees above the horizon, the worst-azimuth 95th percentile is {d10:.0f} dB below its peak at {MINUS(e[jp])[:-2]}°.",
               "Highest value over azimuth of the 50th and 95th percentile EIRP, per elevation, global frame, dBm/1 MHz",
               SRC + " Data: global-frame MATLAB run on a 3° × 2° grid, rev 34 settings, 2,000 snapshots, seed 34.")
    ax = fig.add_axes(RECT(fig, 0.09, 0.84, top=1.6, bot=0.95))
    ax.axvspan(0, 30, color=PANEL, lw=0, zorder=0); ax.text(15, 66.5, "Above the horizon", ha="center", fontsize=9, color=TEXT)
    ax.plot(e, g["p95"], color=ACC, lw=2.3); ax.plot(e, g["p50"], color=CTX, lw=1.6)
    ax.annotate("", xy=(10, g["p95"][j10]), xytext=(10, g["p95"][jp]), arrowprops=dict(arrowstyle="<->", color=TEXT, lw=1))
    ax.text(11, (g["p95"][j10] + g["p95"][jp]) / 2, f"{d10:.1f} dB", fontsize=9, fontweight="bold", va="center")
    ax.plot([e[jp], 10], [g["p95"][jp]] * 2, color=TEXT, lw=0.6, ls=":")
    ax.text(-29, g["p95"][0] + 2.0, "95th percentile", color=ACC, fontweight="bold", fontsize=9)
    ax.text(-29, 22, "50th percentile", color=TEXT, fontsize=9)
    ax.set_xlim(-30, 30); ax.set_ylim(10, 70); ax.set_xlabel("Elevation, global frame (°; 0° = horizon)"); ax.set_ylabel("EIRP (dBm/1 MHz)")
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea19_above_horizon")

# ---------------------------------------------------------------- 20 UE count
def fig20():
    u = D.UECUT; a = AZ; i0 = list(a).index(0)
    v = {n: (u[n]["p50"][i0], u[n]["p95"][i0]) for n in ("1", "3", "6")}
    NUMS["idea20"] = v
    fig = page(f"More UEs per sector spread the power: going from 1 to 6 UEs raises the boresight median {v['6'][0]-v['1'][0]:.1f} dB and lowers the 95th percentile {v['1'][1]-v['6'][1]:.1f} dB.",
               "EIRP versus azimuth at elevation 0° (panel frame) for 1, 3, and 6 UEs per sector, dBm/1 MHz",
               SRC + RUNNOTE + " Only numUesPerSector changes; 3 UEs is the ITU baseline.")
    for k, (key, l, t) in enumerate((("p50", 0.08, "50th percentile"), ("p95", 0.55, "95th percentile"))):
        ax = fig.add_axes(RECT(fig, l, 0.40, top=1.6, bot=0.95))
        for n, st in (("1", dict(color=CTX, lw=1.2, ls="--")), ("6", dict(color=CTX, lw=1.2)), ("3", dict(color=ACC, lw=2.3))):
            ax.plot(a, u[n][key], **st)
        ann = {"p50": {"6": ((-20, 61), -10), "3": ((5, 36), 20), "1": ((-60, 33), -25)},
               "p95": {"1": ((-12, 67), 0), "3": ((-30, 41), -5), "6": ((10, 45), 25)}}[key]
        for n, ((tx, ty), xp) in ann.items():
            yp = u[n][key][list(a).index(xp - xp % 3)]
            ax.annotate(f"{n} UE" + ("s" if n != "1" else "") + (" (baseline)" if n == "3" else ""), xy=(xp - xp % 3, yp), xytext=(tx, ty),
                        fontsize=8.5, color=ACC if n == "3" else TEXT, fontweight="bold" if n == "3" else "normal",
                        arrowprops=dict(arrowstyle="-", color=CTX, lw=0.7, shrinkA=1, shrinkB=1))
        ax.set_title(t); ax.set_xlim(-90, 90); ax.set_xticks(range(-90, 91, 45)); ax.set_ylim(30, 68)
        ax.set_xlabel("Azimuth, panel frame (°)")
        if k == 0: ax.set_ylabel("EIRP (dBm/1 MHz)")
        for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    save(fig, "idea20_ue_count")


for f in (fig1, fig2, fig3, fig4, fig5, fig6, fig7, fig8, fig9, fig10,
          fig11, fig12, fig13, fig14, fig15, fig16, fig17, fig18, fig19, fig20):
    f()
json.dump(NUMS, open(f"{OUT}/graphics_numbers.json", "w"), indent=2)
print("done", list(NUMS))
