DRAFT//PRE-DECISIONAL

# Graphics that explain the 2.7 GHz IMT AAS EIRP simulation

Companion to the 2.7 GHz IMT AAS EIRP heatmap working paper. November 30, 2026.

> **The PNG files are out of date.** Their data was exported on November 30, 2026, before the peak normalization changed (red team RT-1203). EIRP values are up to 0.6 dB too high, and the idea 18 shares move the most. The labels were redrawn in dBm per 1 MHz on December 31, 2026, from the same data. Rerun the export and the Python script before you use a graphic or quote its headline.

## Purpose

The working paper's Figures 1 through 5 show what the model produces: beam cuts, one snapshot, a percentile heatmap, and gain distributions. A reader who hasn't built an AAS model still has to take the middle of the simulation on faith: where the UEs land, why some beams hit the −10° limit, how three beams become one snapshot, and how 2,000 snapshots become a heatmap pixel. This paper proposes 20 graphics. Ideas 1 through 10 fill that gap, in the order a reader meets the steps. Ideas 11 through 20 help a reader interpret the results: percentiles, cuts, exceedance, averages, and sensitivity to deployment and UE count. Each idea includes a built example, so the team can judge the real graphic rather than a description of it.

Each idea names its draft headline (the takeaway the graphic must show), its chart type, the repo code or output that supplies the data, the build effort, and where it goes in the working paper. Every EIRP is in dBm/MHz, and power uses the two tiers assumed by analogy to 47 CFR Part 27: 65 dBm/MHz (rural tier, the baseline) and 62.15 dBm/MHz (non-rural tier). Numbers marked "(derived)" come from the working paper's Tables 2 and 9.

## How the examples were built

The examples are in `docs/figures/2p7ghz_graphics/`. `make_graphics.py` draws all 20 and writes the PNG files to `png/` and a `graphics_numbers.json` file. It reads `graphics_data.py`, which `examples/exportBand2p7GraphicsData.m` writes from MATLAB runs at the rev 34 settings (rural tier, urban macro, three UEs, 2,000 snapshots, seed 34). Run the export first when the model changes, then the Python script:

```matlab
addpath('matlab', 'examples'); exportBand2p7GraphicsData
```

```bash
python docs/figures/2p7ghz_graphics/make_graphics.py
```

The data come from a reduced 3° × 2° grid, so the maps look coarser than the working paper's 2° × 1° maps. Ideas 4, 5, 6, 8, 9, 10, and 11 through 20 use MATLAB output. Idea 2 draws a new set of 6,000 area-uniform UE positions in Python, because the runner doesn't store UE positions. Ideas 1, 3, and 7 are geometry and arithmetic, with asserts against the derived values. The examples are Python figures for review. The final figures for the working paper should be rebuilt in base MATLAB (see the last design rule).

## Design rules for all 20

- Lead with a headline that states the takeaway, not a topic label.
- Show one highlighted mark in the accent color and everything else in gray. Label marks directly instead of using a legend.
- State the frame on every angle axis: global (elevation from the horizon) or panel (elevation from the panel boresight, 6° below the horizon).
- Give the source line ("NTIA analysis with imt-matlab, 2026") and the DRAFT//PRE-DECISIONAL marking on every figure.
- Generate every number on a figure from the run outputs (`summary.json` or `figure_numbers.json`), not by hand.
- Build in base MATLAB in the style of `examples/makeBand2p7WorkingPaperFigures.m`, so the figures regenerate with the paper.

## Ideas 1-10: how the simulation works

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
- **Chart:** Left: the 50th-percentile EIRP heatmap with three marked cells, panel boresight (0°, 0°), a main-lobe cell inside the sector (45°, 0°), and an upper-sidelobe cell (0°, +30°). Right: the three EIRP distributions in dBm/MHz (5th to 95th percentile), with the 50th and 95th percentiles marked on each curve and a dotted line at the 65 dBm/MHz sector peak.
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

## Ideas 11-20: how to read the results

### 11. Percentile ladder

- **Headline:** "Moving from the 50th to the 99th percentile raises the map's peak by 10 dB, to 63 dBm/MHz, still under the 65 dBm/MHz cap."
- **Chart:** Four small heatmaps on one color scale: the 5th, 50th, 95th, and 99th percentile EIRP maps in dBm/MHz, panel frame, each labeled with its peak. The 99th-percentile title is the accent.
- **Data and code:** `percentileMaps` from the runner with `percentiles = [5 50 95 99]`. The example maps are subsampled to 6° × 4°.
- **Effort:** Low.
- **Placement:** Step 6, beside Figure 3. It shows readers that the paper's percentile choice moves the answer by about 10 dB.

![Example graphic for idea 11: percentile ladder.](figures/2p7ghz_graphics/png/idea11_percentile_ladder.png){width=6.3in}

### 12. Elevation cut with a percentile band

- **Headline:** "At boresight the middle 90% of snapshots spans 17 dB; the strongest sidelobes sit 12 dB to 16 dB below the median peak."
- **Chart:** Two panels, EIRP in dBm/MHz against panel-frame elevation from −30° to 30°: azimuth 0° (accent) and azimuth 45° (gray). Each shows the median line and a shaded 5th-95th percentile band, with the 65 dBm/MHz sector peak dotted.
- **Data and code:** Columns of the 5th, 50th, and 95th percentile maps at azimuth 0° and 45°.
- **Effort:** Low.
- **Placement:** Step 6, after Figure 3, or in place of a table of percentiles at selected angles.

![Example graphic for idea 12: elevation cut with a percentile band.](figures/2p7ghz_graphics/png/idea12_elevation_cut.png){width=6.3in}

### 13. Azimuth cut at the horizon of the panel

- **Headline:** "The 95th percentile stays near 61 dBm/MHz across ±50° of azimuth and falls 13 dB by ±90°, outside the sector."
- **Chart:** One line chart, EIRP in dBm/MHz against azimuth from −90° to 90° at panel elevation 0°: the 95th percentile (accent) and the 50th (gray), with the ±60° steering range shaded.
- **Data and code:** Rows of the 50th and 95th percentile maps at elevation 0°.
- **Effort:** Low.
- **Placement:** Step 6, or "Considerations for downstream radar analyses," because it shows how fast EIRP falls behind the sector edge.

![Example graphic for idea 13: azimuth cut at the horizon of the panel.](figures/2p7ghz_graphics/png/idea13_azimuth_cut.png){width=6.3in}

### 14. Exceedance-probability map

- **Headline:** "EIRP tops 55 dBm/MHz in at most 43% of snapshots at any cell shown, and in more than 10% of snapshots at only 10% of the cells shown." The cells cover ±90° of azimuth and ±30° of elevation, so this isn't a share of all directions.
- **Chart:** Heatmap of the share of snapshots in which EIRP exceeds a threshold, panel frame, white at 0%, with a 10% contour and the highest cell circled. 55 dBm/MHz is an example threshold; the receiver analysis supplies the real one.
- **Data and code:** `eirp_exceedance_maps(stats, 55 + 20)` (the histogram is in dBm per 100 MHz).
- **Effort:** Low.
- **Placement:** "Considerations for downstream radar analyses." It translates the EIRP distribution into the probability language an interference analysis uses.

![Example graphic for idea 14: exceedance-probability map.](figures/2p7ghz_graphics/png/idea14_exceedance_map.png){width=6.3in}

### 15. Mean versus median

- **Headline:** "The average power sits about 6 dB above the median in a typical direction, so which statistic the paper reports matters."
- **Chart:** Heatmap of the linear-power mean minus the median, in dB, beside a horizontal histogram of that difference over all 496 directions, with the median gap marked.
- **Data and code:** Mean from `stats.sum_lin_mW / stats.numMc` (never an average of dBm values), median from the 50th-percentile map.
- **Effort:** Low.
- **Placement:** Step 6, as a note on statistics: aggregate-interference studies need the mean, and percentile maps aren't averages.

![Example graphic for idea 15: mean versus median.](figures/2p7ghz_graphics/png/idea15_mean_vs_median.png){width=6.3in}

### 16. Urban versus suburban steering

- **Headline:** "Suburban cells (25 m, 800 m) put 3.1% of beams in the −10° bin, against 7.7% for urban cells (20 m, 400 m)."
- **Chart:** Two steering-elevation histograms on one scale, 1° bins from −10° to 0°, with the −10° bin in the accent color.
- **Data and code:** Two runs with `environment = 'urban'` and `'suburban'`, pointing histogram on.
- **Effort:** Low.
- **Placement:** Step 2 or the deployment-parameters section, to show the effect of the Table 5-1 height and radius.

![Example graphic for idea 16: urban versus suburban steering.](figures/2p7ghz_graphics/png/idea16_urban_vs_suburban.png){width=6.3in}

### 17. Snapshot gallery

- **Headline:** "No single snapshot looks like the heatmap: each shows three beams, and the median blends 2,000 of them."
- **Chart:** Four small heatmaps on one color scale: three random snapshots of band-integrated EIRP and the 50th-percentile map (accent title).
- **Data and code:** `imtAasGenerateBeamSet` and `imtAasSectorEirpGridFromBeams` in a loop with seed 34, outside the runner.
- **Effort:** Low.
- **Placement:** Step 5, before Figure 3, as the bridge from one snapshot to the percentile map.

![Example graphic for idea 17: snapshot gallery.](figures/2p7ghz_graphics/png/idea17_snapshot_gallery.png){width=6.3in}

### 18. Per-snapshot peak versus the cap

- **Headline:** "The aggregate peak never passes 65 dBm/MHz: 36% of snapshots peak near one beam's 60.23 dBm/MHz, and 15% reach 63 or more."
- **Chart:** Histogram of the highest grid EIRP in each snapshot, 0.5 dB bins, with the one-beam level (60.23 dBm/MHz, derived) in the accent color and the 65 dBm/MHz sector peak dotted.
- **Data and code:** The same loop as idea 17, 2,000 snapshots. The 3° × 2° grid can miss the true peak by a fraction of a dB, so the final figure should use a finer grid.
- **Effort:** Low.
- **Placement:** Step 5 or the power self-check discussion. It shows the cap holding and how often beams overlap.

![Example graphic for idea 18: per-snapshot peak versus the cap.](figures/2p7ghz_graphics/png/idea18_snapshot_peak.png){width=6.3in}

### 19. Above-horizon profile

- **Headline:** "Ten degrees above the horizon, the worst-azimuth 95th percentile is 21 dB below its peak at −4°."
- **Chart:** Line chart against global elevation from −30° to 30°: the highest value over azimuth of the 95th percentile (accent) and the 50th (gray), with the region above the horizon shaded.
- **Data and code:** Maximum over azimuth of the global-frame percentile maps from the idea 6 run.
- **Effort:** Low once the global-frame run exists.
- **Placement:** "Considerations for downstream radar analyses." Airborne and elevated receivers see the upper half of this chart.

![Example graphic for idea 19: above-horizon profile.](figures/2p7ghz_graphics/png/idea19_above_horizon.png){width=6.3in}

### 20. UE-count sensitivity

- **Headline:** "More UEs per sector spread the power: going from 1 to 6 UEs raises the boresight median 5.4 dB and lowers the 95th percentile 3.8 dB."
- **Chart:** Two panels, EIRP in dBm/MHz against azimuth at panel elevation 0°: the 50th and 95th percentiles for 1, 3 (accent, the ITU baseline), and 6 UEs per sector.
- **Data and code:** Three runs with `numUesPerSector` of 1, 3, and 6; nothing else changes.
- **Effort:** Medium. Two added runs.
- **Placement:** A sensitivity section or appendix, presented alongside the 3-UE baseline, never instead of it.

![Example graphic for idea 20: uE-count sensitivity.](figures/2p7ghz_graphics/png/idea20_ue_count.png){width=6.3in}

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
| 11 | 14. Exceedance map | Speaks the downstream analysis's language |
| 12 | 15. Mean versus median | Prevents averaging the wrong statistic |
| 13 | 19. Above-horizon profile | Key for elevated and airborne receivers |
| 14 | 11. Percentile ladder | Shows what the percentile choice costs |
| 15 | 17. Snapshot gallery | Bridges idea 10's snapshot and the heatmap |
| 16 | 18. Per-snapshot peak | Shows the 65 dBm/MHz cap holding |
| 17 | 12. Elevation cut | Replaces tables of percentiles at selected angles |
| 18 | 13. Azimuth cut | Shows the fall-off behind the sector edge |
| 19 | 16. Urban versus suburban | Needs a suburban run |
| 20 | 20. UE-count sensitivity | Sensitivity only; needs two added runs |

: Table 1: Suggested order of work

Ideas 1, 3, and 7 need no Monte Carlo run. Ideas 2, 4, and 9 can use the rev 34 run. Ideas 6, 8, 10, 16, and 20 need added runs. All 20 examples are built; see "How the examples were built."

## Open questions

1. Should Figures 1 through 5 keep their current numbers, with the new graphics numbered after them, or should the paper renumber in reading order?
2. Idea 6 adds a global-frame run. Should the downstream radar analysis get its percentile table in the global frame from the start?
3. Idea 14 needs a real threshold. Which EIRP level, in dBm/MHz, should the exceedance map use for the radar analysis?
4. Idea 20 departs from the 3-UE ITU baseline. Should it go in the working paper or only in a sensitivity annex?
5. Idea 8 sets a convergence criterion. The example shows a 1.6 dB worst-cell change from 1,000 to 2,000 snapshots. What largest per-cell change, in dB, counts as converged for this study?
