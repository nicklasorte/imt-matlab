DRAFT//PRE-DECISIONAL

# Graphics that explain the 2.7 GHz IMT AAS EIRP simulation

Companion to the 2.7 GHz IMT AAS EIRP heatmap working paper. November 30, 2026.

## Purpose

The working paper's Figures 1 through 5 show what the model produces: beam cuts, one snapshot, a percentile heatmap, and gain distributions. A reader who hasn't built an AAS model still has to take the middle of the simulation on faith: where the UEs land, why some beams hit the −10° limit, how three beams become one snapshot, and how 2,000 snapshots become a heatmap pixel. This paper proposes 10 graphics that fill that gap, in the order a reader meets the steps. Each idea includes a built example, so the team can judge the real graphic rather than a description of it.

Each idea names its draft headline (the takeaway the graphic must show), its chart type, the repo code or output that supplies the data, the build effort, and where it goes in the working paper. Every EIRP is in dBm/MHz, and power uses the two tiers assumed by analogy to 47 CFR Part 27: 65 dBm/MHz (rural tier, the baseline) and 62.15 dBm/MHz (non-rural tier). Numbers marked "(derived)" come from the working paper's Tables 2 and 9.

## How the examples were built

The examples are in `docs/figures/2p7ghz_graphics/`. `make_graphics.py` draws all 10 and writes the PNG files to `png/` and a `graphics_numbers.json` file. It reads `graphics_data.py`, which `examples/exportBand2p7GraphicsData.m` writes from MATLAB runs at the rev 34 settings (rural tier, urban macro, three UEs, 2,000 snapshots, seed 34). Run the export first when the model changes, then the Python script:

```matlab
addpath('matlab'); exportBand2p7GraphicsData
```

```bash
python docs/figures/2p7ghz_graphics/make_graphics.py
```

The data come from a reduced 3° × 2° grid, so the maps look coarser than the working paper's 2° × 1° maps. Ideas 4, 5, 6, 8, 9, and 10 use MATLAB output. Idea 2 draws a new set of 6,000 area-uniform UE positions in Python, because the runner doesn't store UE positions. Ideas 1, 3, and 7 are geometry and arithmetic, with asserts against the derived values. The examples are Python figures for review. The final figures for the working paper should be rebuilt in base MATLAB (see the last design rule).

## Design rules for all 10

- Lead with a headline that states the takeaway, not a topic label.
- Show one highlighted mark in the accent color and everything else in gray. Label marks directly instead of using a legend.
- State the frame on every angle axis: global (elevation from the horizon) or panel (elevation from the panel boresight, 6° below the horizon).
- Give the source line ("NTIA analysis with imt-matlab, 2026") and the DRAFT//PRE-DECISIONAL marking on every figure.
- Generate every number on a figure from the run outputs (`summary.json` or `figure_numbers.json`), not by hand.
- Build in base MATLAB in the style of `examples/makeBand2p7WorkingPaperFigures.m`, so the figures regenerate with the paper.

## The 10 ideas

### 1. Simulation pipeline diagram

- **Headline:** "Each snapshot drops three UEs, steers three beams, and adds their power; 2,000 snapshots make the heatmap."
- **Chart:** Left-to-right flow diagram with seven boxes: place UEs, compute angles, clamp steering, build composite gain, scale to per-beam EIRP, sum three beams, update the per-cell histogram. A loop arrow returns from the last box to the first, labeled "× 2,000 snapshots," and an exit arrow leads to percentile maps.
- **Data and code:** No run data. Box labels follow the call graph in Appendix A of the working paper (`imtAasSampleUePositions`, `imtAasUeToBeamAngles`, `imtAasApplyBeamLimits`, `imtAasCompositeGain`, `imtAasEirpGrid`, `imtAasSectorEirpGridFromBeams`, `update_eirp_histograms`). Show the step names, not the function names, in the main figure.
- **Effort:** Low. Draw once in a diagram tool or with MATLAB `annotation` calls.
- **Placement:** Start of "Monte Carlo simulation parameters," before step 1. It becomes the map for the six steps.

![Example graphic for idea 1: the simulation pipeline.](figures/2p7ghz_graphics/png/idea01_pipeline.png){width=6.3in}

### 2. Sector plan view: where the UEs land

- **Headline:** "UEs fill the 120° sector evenly by area, so most of them are far from the base station."
- **Chart:** Two panels, top-down view, in meters. Left: one snapshot's three UEs in the sector wedge (±60°, 35 m to 400 m), with a line from the base station to each UE. Right: the UE positions from all 2,000 snapshots (6,000 points) as small gray dots, with rings at 100 m, 200 m, 300 m, and 400 m.
- **Data and code:** `imtAasSampleUePositions` with the urban sector from `imtAasSingleSectorParams`, seed 34. The right panel needs the UE positions saved per draw; the runner doesn't store them, so call the sampler directly in a loop.
- **Effort:** Low.
- **Placement:** Step 1, "UE randomization."

![Example graphic for idea 2: the sector plan view.](figures/2p7ghz_graphics/png/idea02_plan_view.png){width=6.3in}

### 3. Side view: why close UEs hit the −10° limit

- **Headline:** "Below about 105 m of ground range, the beam can't point low enough, so about 6% of UEs are served by the lower edge of the beam."
- **Chart:** Elevation profile, ground range on the x-axis (0 m to 400 m), height on the y-axis, not to scale vertically. The base station sits at 20 m with the panel face drawn 6° down. Rays go to UEs at 60 m, 150 m, and 380 m (the Figure 3 demonstration ranges). Shade the ground from 35 m to 104.9 m where the −10° limit applies, and label the share of UEs inside it, 6.2% (derived).
- **Data and code:** Geometry only (heights, radius, 35 m minimum distance, limits from `imtAasSingleSectorParams`). Compute the shaded range and share in the script from the same formulas as Table 2.
- **Effort:** Low.
- **Placement:** Step 2, beside Table 2. It turns the table into a picture.

![Example graphic for idea 3: the side view of the −10° limit.](figures/2p7ghz_graphics/png/idea03_side_view.png){width=6.3in}

### 4. Steering-angle distribution

- **Headline:** "Steering azimuth spreads evenly across ±60°, while 7.7% of beams pile into the lowest elevation bin at the −10° limit."
- **Chart:** Two histograms over all beams from 2,000 snapshots. Azimuth from −60° to 60° in 2° bins. Elevation from −10° to −2° in 1° bins, with the bar at −10° highlighted and labeled with its share.
- **Data and code:** The runner's pointing histogram (`opts.computePointingHistogram = true`, already on in rev 34) and `plotR23AasPointingHistogram`. The lowest bin (7.7%) holds both the clamped beams (6.2%, derived) and UEs whose natural angle is between −10° and −9°, so it should run a little above 6.2%.
- **Effort:** Low. The plot function exists; restyle it.
- **Placement:** Step 2, after the side view.

![Example graphic for idea 4: steering-angle distributions.](figures/2p7ghz_graphics/png/idea04_steering_histograms.png){width=6.3in}

### 5. How the antenna pattern is built

- **Headline:** "The composite beam is the element pattern plus the array factor; the sub-array factor sets where the grating lobe sits."
- **Chart:** Vertical cut at azimuth 0°, global frame, for a beam steered to −2°. Three lines in dB on one axis: the element pattern (gray), the array factor including the sub-array factor (gray, dashed), and the composite gain (accent). Label the main beam, the 30.5° grating lobe, and the sub-array nulls directly.
- **Data and code:** `imtAasElementPattern` and `imtAasArrayFactor` on the 4 × 8 geometry from `aasGeometryPreset('itu_2p7ghz_4x8')`; their sum in dB matches `imtAasCompositeGain`. Separating the sub-array factor from the full array factor would need a small helper, so draw it as an optional fourth line.
- **Effort:** Medium.
- **Placement:** Step 3, before Figure 2. Figure 2 then reads as the result of this build-up.

![Example graphic for idea 5: the antenna pattern build-up.](figures/2p7ghz_graphics/png/idea05_pattern_buildup.png){width=6.3in}

### 6. Panel frame versus global frame

- **Headline:** "In the global frame the median beam sits about 6° lower than in the panel frame, because the panel is tilted down 6°."
- **Chart:** Two heatmaps side by side, same color scale, of the 50th-percentile EIRP in dBm/MHz. Left: panel frame, with the horizon marked 6° above the panel boresight. Right: global frame, where 0° is the horizon and the strongest row sits below it. The tilt shifts the pattern and bends the null stripes into arcs.
- **Data and code:** Two runs of `runBand2p7MacroBaseline` (or the runner) with `outputFrame = 'panel'` and `'global'`, same seed. `imt_aas_mechanical_tilt_transform` does the rotation.
- **Effort:** Medium. One added run at 2,000 snapshots.
- **Placement:** Step 6, after Figure 3, or in "Considerations for downstream radar analyses."

![Example graphic for idea 6: panel frame versus global frame.](figures/2p7ghz_graphics/png/idea06_panel_vs_global.png){width=6.3in}

### 7. Power ledger

- **Headline:** "65 dBm/MHz at the sector becomes 60.23 dBm/MHz per beam, and the antenna supplies 26.22 dB of it."
- **Chart:** Waterfall in dB from left to right: conducted power per sub-array per polarization, 20.72 dBm/MHz; plus 10·log10(64) for 64 sub-array ports, 18.06 dB, to reach total conducted power, 38.78 dBm/MHz; plus peak gain, 26.22 dBi, to reach the sector peak EIRP, 65 dBm/MHz; minus 10·log10(3), 4.77 dB, to reach the per-beam peak EIRP, 60.23 dBm/MHz (all derived). A second, gray row shows the non-rural tier, 2.85 dB lower at each step.
- **Data and code:** Table 9 of the working paper; compute each bar in the script from `imtBandPowerTier` and the geometry gain, and assert that the bars close to the run's `summary.json`.
- **Effort:** Low.
- **Placement:** Step 4, "Per-beam EIRP," beside Table 9.

![Example graphic for idea 7: the power ledger.](figures/2p7ghz_graphics/png/idea07_power_ledger.png){width=6.3in}

### 8. From snapshots to a stable heatmap

- **Headline:** "The average cell's median moves 0.22 dB between 1,000 and 2,000 snapshots, but the worst cell still moves 1.6 dB."
- **Chart:** Small multiples of the 50th-percentile EIRP heatmap (dBm/MHz, panel frame, same color scale) after 10, 100, 500, and 2,000 snapshots. Below them, a line chart of the average and largest per-cell change in the 50th percentile between successive checkpoints (20 to 2,000 snapshots), in dB, on a log axis.
- **Data and code:** Four runs with the same seed and `numMc` of 10, 100, 500, and 2,000. Chunking is bit-exact (`test_runtime_scaling_controls`), so the shorter runs are prefixes of the longest. The example uses separate runs at each snapshot count on the reduced grid.
- **Effort:** Medium. Several runs.
- **Placement:** Step 6, "EIRP distribution and percentile heatmap." It answers "why 2,000?"

![Example graphic for idea 8: snapshots to a stable heatmap.](figures/2p7ghz_graphics/png/idea08_convergence.png){width=6.3in}

### 9. One heatmap pixel is a CDF

- **Headline:** "Each pixel of the heatmap is one point on a distribution; the 50th and 95th percentile maps read different points of the same curves."
- **Chart:** Left: the 50th-percentile EIRP heatmap with three marked cells, panel boresight (0°, 0°), a main-lobe cell at the sector edge (45°, 0°), and an upper-sidelobe cell (0°, +30°). Right: the three EIRP distributions in dBm/MHz (5th to 95th percentile), with the 50th and 95th percentiles marked on each curve and a dotted line at the 65 dBm/MHz sector peak.
- **Data and code:** `eirp_cdf_at_angle` on the run's `stats`, which `runBand2p7MacroBaseline` already uses for its CDF panels. The 45° cell is on the 3° example grid; the 50th-percentile map peaks near ±45°.
- **Effort:** Low.
- **Placement:** Step 6, after Figure 3. It explains how to read every percentile map in the paper.

![Example graphic for idea 9: one heatmap pixel is a CDF.](figures/2p7ghz_graphics/png/idea09_pixel_is_a_cdf.png){width=6.3in}

### 10. Narrowband versus band-integrated EIRP

- **Headline:** "A narrowband receiver can see 4.77 dB more EIRP per MHz at a beam center than the band-integrated heatmap shows."
- **Chart:** Two heatmaps on one color scale in dBm/MHz: the band-integrated maximum EIRP and the per-subband (1 MHz) envelope. A third panel shows their difference in dB. The example uses one snapshot with three fixed UEs, where the difference is 10·log10(3) = 4.77 dB (derived) at every beam-center cell. A map of the maximum over all 2,000 snapshots does not show a clean 4.77 dB, so the final figure should use a single snapshot.
- **Data and code:** `runBand2p7MacroBaseline` with `subbandMHz = 1`, which turns on `opts.subband` (`imtAasSubbandEnvelope`). The 2,000-snapshot run reports 4.7712 dB as `out.subband.deltaVsBandIntegrated_dB`; the example calls `imtAasSectorEirpGridFromBeams` with and without the sector power split for the one-snapshot maps.
- **Effort:** Low once the run exists.
- **Placement:** "Narrowband EIRP" section, after Equation 3.

![Example graphic for idea 10: narrowband versus band-integrated EIRP.](figures/2p7ghz_graphics/png/idea10_narrowband.png){width=6.3in}

## Suggested order of work

| Priority | Idea | Why first |
| --- | --- | --- |
| 1 | 1. Pipeline diagram | Frames every later figure; no run needed |
| 2 | 3. Side view | Explains the −10° limit, the least intuitive step |
| 3 | 9. Pixel is a CDF | Teaches how to read every heatmap in the paper |
| 4 | 7. Power ledger | Ties the dBm/MHz numbers together |
| 5 | 2. Sector plan view | Shows the UE model in one glance |
| 6 | 4. Steering-angle distribution | Confirms the 6.2% clamp share from a run |
| 7 | 10. Narrowband versus band-integrated | Needs the run-36 configuration |
| 8 | 6. Panel versus global frame | Needs a global-frame run; key for radar analyses |
| 9 | 5. Pattern build-up | Needs a small helper to separate the sub-array factor |
| 10 | 8. Snapshots to stable heatmap | Several runs; supports the choice of 2,000 |

: Table 1: Suggested order of work

Ideas 1, 3, and 7 need no Monte Carlo run. Ideas 2, 4, and 9 can use the rev 34 run. Ideas 6, 8, and 10 need added runs. All 10 examples are built; see "How the examples were built."

## Open questions

1. Should Figures 1 through 5 keep their current numbers, with the new graphics numbered after them, or should the paper renumber in reading order?
2. Idea 6 adds a global-frame run. Should the downstream radar analysis get its percentile table in the global frame from the start?
3. Idea 8 sets a convergence criterion. The example shows a 1.6 dB worst-cell change from 1,000 to 2,000 snapshots. What largest per-cell change, in dB, counts as converged for this study?
