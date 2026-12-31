# Plan: red team the code in parts

**Status:** DRAFT // PRE-DECISIONAL. Written 2026-12-30 against commit
`fc6fa4c`. An independent reviewer red teamed this plan the same day, and its 9
major and 11 minor findings are addressed here. Wave 1 has run, and
its fixes are merged; see `reviews/red-team/2026-12-30-wave-1-summary.md`. Wave 2
has run on commit `43345df`, and its fixes are merged (`879d946`); see
`reviews/red-team/2026-12-30-wave-2-summary.md`. Wave 3 has run on `879d946`;
see `reviews/red-team/2026-12-31-wave-3-summary.md`.

**Goal:** Check every MATLAB file in the repo once, in pieces small enough for
one reviewer to run and break. Each piece has its own prompt.

**Out of scope:** Fixing findings, new features, and the items under "Scope" in
`CLAUDE.md` (path loss, receivers, multi-site aggregation, and so on).

## Summary

- **14 parts:** 12 cover the code, one covers the papers and docs, and the last
  one rebuilds the main result from scratch without the repo's code.
- **Full coverage:** The parts own all 131 source files and all 84 test
  files. Each file has one owner. The main runner is split by line.
- **Four waves:** Wave 1 covers the code that can change published numbers.
- **One approval per wave:** Reviewers only write reports. The owner approves
  the fixes after each wave.

## Why in parts

Each earlier review covered either the whole repo or one new feature. The
whole-repo reviews left gaps that they listed themselves: external beams and
codebooks, the 3GPP tables, and reviewer calibration. Splitting the code gives each area a
reviewer who has room to run it, and puts those gaps in a named part.

## Order

| Wave | Parts | Start when |
|---|---|---|
| 1 | 1, 3, 4, 5 | The owner approves this plan |
| 2 | 2, 6, 7, 8, 9 | Wave 1 fixes are merged |
| 3 | 10, 11, 12, 13 | Wave 2 fixes are merged |
| 4 | 14 | Wave 3 fixes are merged, and all outputs are regenerated |

Parts in the same wave don't depend on each other, so they can run at the same
time. All reviewers in a wave use the same commit.
If they share one copy of MATLAB, run their MATLAB jobs one after another. Part 11
needs about 15 runs of the full suite, so give it its own time.

## How to run a wave

1. Record the commit, and run `run_all_tests` once from a fresh clone. The
   last full MATLAB run, on 2026-12-30 at `1b6aab3`, had 84 tests: 82 pass, 0
   fail, and 2 skip (pycraf). Stop if the count differs without a known reason.
1. Collect the outside sources first: the two ITU documents for part 3, and
   TS 38.211, 38.213, 38.214, and 38.331 for part 8.
1. For parts 1, 3, and 5, calibrate first:
   - Make a scratch copy without the `.git` folder. Plant three errors that the
     part's tests don't catch, so that the copy checks the reviewer and not the
     test suite.
   - Delete this section, and every other mention of calibration, from the copy's
     version of this plan.
   - Give a separate reviewer the part's prompt, with the repo link replaced by
     the folder's path. Tell it to use only that folder and to record the commit
     as "not available."
   - Record how many errors it finds. Don't show the copy to the real reviewer.
1. Start one new reviewer for each part, and paste the part's prompt. Don't add
   chat history, expected answers, or opinions about the code.
1. Open the evidence for each finding, and confirm it before accepting it. Merge
   duplicates across parts.
1. Give the owner the verdicts, the findings by severity, and what didn't run.
   Ask which findings to fix.
1. For each approved fix, commit a failing test, then fix the code, then run the
   full suite. Fix the runner in one branch, because several parts share it.
1. After the fixes, list every golden, figure, and paper number that moved, and
   explain each change. Refreeze a golden only with the owner's approval, never to
   make a test pass. Rerun `examples/makeBand2p7WorkingPaperFigures.m` if the
   2.7 GHz results moved, and update the paper.
1. Before part 14, save one reference run for each band: 2,000 draws, with every
   cell's percentiles, minimum, maximum, and mean.
1. Update the status table at the end of this file.

Use a different model family, or a person, for at least part 14. Reviewers from
the same family as the author can share its blind spots.

## Parts at a glance

| Part | Area | Wave | Source files | Test files | New finding IDs |
|---|---|---|---|---|---|
| [1](#part-1) | Antenna gain and peak search | 1 | 12 | 10 | RT-101 to RT-199 |
| [2](#part-2) | M.2101 reference pattern and R23 extended pattern | 2 | 8 | 5 | RT-201 to RT-299 |
| [3](#part-3) | Power, bands, and presets | 1 | 13 + runner lines | 15 | RT-301 to RT-399 |
| [4](#part-4) | UE drops and beam sums | 1 | 7 | 8 | RT-401 to RT-499 |
| [5](#part-5) | Monte Carlo loop and statistics | 1 | 8 + runner lines | 9 | RT-501 to RT-599 |
| [6](#part-6) | Inputs and option handling | 2 | runner lines | 3 | RT-602 to RT-699 |
| [7](#part-7) | Layering, PRB weighting, and variable UE count | 2 | 2 + runner lines | 5 | RT-701 to RT-799 |
| [8](#part-8) | SSB, activity, EPRE, and sub-band outputs | 2 | 8 + runner lines | 10 | RT-801 to RT-899 |
| [9](#part-9) | External beams, codebooks, and pattern comparison | 2 | 12 + runner lines | 6 | RT-901 to RT-999 |
| [10](#part-10) | Older Monte Carlo runner and single-sector model | 3 | 22 | 8 | RT-1001 to RT-1099 |
| [11](#part-11) | Tests, goldens, and reports | 3 | 7 | 3 | RT-1101 to RT-1199 |
| [12](#part-12) | Figures, examples, and entry scripts | 3 | 31 | 2 | RT-1201 to RT-1299 |
| [13](#part-13) | Paper, docs, and modeling choices | 3 | none | none | RT-1301 to RT-1399 |
| [14](#part-14) | End-to-end check from the outside | 4 | none | none | RT-1401 to RT-1499 |

Part 12 also covers two Python files. Part 13 covers the papers, plans, and other docs.

### Who owns each runner line

`runR23AasEirpCdfGrid.m` is 4,039 lines, so its parts are split by line. Line numbers are for commit `43345df`, the start of wave 2.

| Lines | Part |
|---|---|
| 1-1040 | 6 |
| 1041-1050 | 3 |
| 1051-1107 | 6 |
| 1108-1213 | 5 |
| 1214-1249 | 7 |
| 1250-1283 | 8 |
| 1284-1292 | 7 |
| 1293-1317 | 5 |
| 1318-1430 | 7 |
| 1431-1446 | 9 |
| 1447-1449 | 5 |
| 1450-1468 | 8 |
| 1469-1773 | 5 |
| 1774-1863 | 8 |
| 1864-2023 | 3 |
| 2024-2055 | 5 |
| 2056-2319 | 8 |
| 2320-2434 | 7 |
| 2435-2537 | 8 |
| 2538-2566 | 7 |
| 2567-2580 | 5 |
| 2581-2619 | 6 |
| 2620-2832 | 3 |
| 2833-2935 | 6 |
| 2936-3179 | 3 |
| 3180-3268 | 6 |
| 3269-3285 | 7 |
| 3286-3406 | 8 |
| 3407-3551 | 9 |
| 3552-3707 | 6 |
| 3708-3722 | 5 |
| 3723-3918 | 6 |
| 3919-3932 | 7 |
| 3933-4026 | 6 |
| 4027-4039 | 5 |

## Shared rules

Every prompt tells the reviewer to follow these rules.

**Independence**

- Read only this section and your own part of this plan.
- Don't read `reviews/red-team/` until your own review is finished. Then open
  only the earlier findings listed for your part, and mark each one Fixed, Open,
  Regressed, or No longer applies.
- Read `CLAUDE.md` for conventions and scope. Treat its statements about results
  as claims to test, not as facts. Part 14 reads it last.

**Evidence**

- Run the code. Reading it isn't a check.
- Work out each expected value by hand or from an outside source. Don't take it
  from the repo's code or tests.
- Use MATLAB R2025b if you can. If you use GNU Octave or a Python port, say so in
  each finding. Never present that output as MATLAB output.
- If something can't run, list it under "Not run" with the reason. Don't estimate
  what it would have shown.

**Scope**

- Report on the files your part owns. You can read and call any other file. If
  you find a problem in another part, list it under "For other parts."
- Work in a scratch copy, and leave the repo unchanged except for your report.
- If other work is using the same MATLAB, run one job at a time, and stop only
  the jobs you started.
- This repo is public. Keep local paths, names, and nonpublic values out of the
  report. If the owner gives you a document, cite it by title and table, and don't
  copy its text.

**Test strength**

- Plant 5 to 10 errors in your part's source files, one at a time, in a scratch
  copy. Good choices are a flipped sign, a dropped `10*log10`, or an index off by
  one. Confirm that each edit was applied exactly once, and that it changes a
  result. Run the part's tests, and report each error they miss as a finding.
  Parts 13 and 14 skip this step.

**Before you report a finding**

- Try to prove it wrong. Look for a guard, a caller, or a documented choice that
  already covers it. Mark it CONFIRMED (you reproduced it) or PLAUSIBLE (you
  didn't). Drop it if it's refuted, and count how many you dropped.
- Zero findings is an acceptable result.

**Severity**

| Level | Meaning |
|---|---|
| Critical | The main result is wrong |
| Major | A number or code path is wrong, but the main result might survive |
| Minor | Clarity, hygiene, or robustness |

**Report sections, in order**

1. Date, commit, reviewer, tool used (MATLAB, Octave, or Python), and verdict:
   ship, ship with fixes, or don't ship
1. Summary, in two or three sentences
1. Pass conditions, each marked yes, no, or not run
1. Findings, most severe first. For each one: location, evidence (expected and
   actual), failure scenario, and suggested fix
1. Earlier findings and their status
1. Planted errors: caught and missed
1. Not run
1. For other parts
1. Number of findings refuted

<a id="part-1"></a>

## Part 1: Antenna gain and peak search

Every number in the repo passes through this gain. An error here moves every heatmap.

**Source files:** `imtAasElementPattern`, `imtAasArrayFactor`, `imtAasCompositeGain`, `imtAasGainPrep`, `imtAasGainFromPrep`, `imtAasBeamGridPrep`, `imtAasPeakCoarseGrid`, `imtAasPatternPeakSearch`, `imtAasEirpGrid`, `imtAasNormalizeGrid`, `imtAasDefaultParams`, `imt_aas_mechanical_tilt_transform`

**Tests:** `test_imtAasElementPattern`, `test_imtAasArrayFactor`, `test_imtAasCompositeGain`, `test_gain_prep`, `test_imtAasEirpGrid`, `test_imtAasNormalizeGrid`, `test_imtAasDefaultParams`, `test_imt_aas_mechanical_tilt_transform`, `test_r23_ground_truth_antenna_geometry`, `test_r23_grid_rotation_symmetry`

**Earlier findings to re-check:** RT-13, RT-25, RT-34, RT-43, V-01, V-02, V-04

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 1 of the imt-matlab
repo: Antenna gain and peak search.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 1" in docs/PLAN_red_team_by_part.md, and
follow them. Part 1 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. The fast path (imtAasGainPrep + imtAasGainFromPrep) equals the direct sum in imtAasArrayFactor for any array, tilt, and steering.
2. imtAasPatternPeakSearch misses the true pattern peak by no more than 1e-4 dB.
3. The EIRP in a direction doesn't depend on which other directions are evaluated.
4. Global azimuth and elevation, mechanical tilt, and sub-array tilt are applied once each and with the right sign.

Do these checks:
1. Write your own gain function from ITU-R M.2101 and the R23 sub-array definition, without reading the code first. Compare it with the repo on 200 random cases (array size, spacing, tilt, rho, k, steering).
2. Compare the peak search with a dense search that refines around every local maximum. Include steering at the azimuth and elevation limits, narrow arrays (1 x 6), and tilted panels.
3. Check az = ±180, el = ±90, exact nulls, a 1 x 1 array, and single-point grids.
4. Look for an error that the fast path and the direct sum share. Their agreement can't find it, so only your own function can.

Pass conditions, each yes or no:
- Maximum gain difference from your own function is 1e-6 dB or less, outside exact nulls.
- Peak search miss is 1e-4 dB or less for the R23 8 x 16, CTIA 1 x 6, and ITU 4 x 8 arrays, and for random arrays up to 16 x 16. Larger arrays aren't characterized.
- The same direction gives the same EIRP within 1e-4 dB on a single point, a 1° grid, and a 5° grid.

After your own review, re-check earlier findings RT-13, RT-25, RT-34, RT-43, V-01, V-02, V-04.

Number new findings from RT-101. Write the report to
reviews/red-team/<date>-part-01.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-2"></a>

## Part 2: M.2101 reference pattern and R23 extended pattern

This is the only code checked against an outside implementation (pycraf). That check has to be real.

**Source files:** `imt2020_single_element_pattern`, `imt2020_composite_pattern`, `imt2020_composite_pattern_extended`, `imt_aas_bs_eirp`, `imt_r23_aas_defaults`, `imt_r23_aas_eirp_grid`, `demo_r23_aas_eirp_grid`, `verify_output_frame_flatness`

**Tests:** `test_against_pycraf`, `test_against_pycraf_strict`, `test_imt2020_pycraf_frozen_reference`, `test_r23_aas_defaults`, `test_r23_extended_aas_eirp`

**Earlier findings to re-check:** RT-14, RT-19, RT-40, RT-47

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 2 of the imt-matlab
repo: M.2101 reference pattern and R23 extended pattern.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 2" in docs/PLAN_red_team_by_part.md, and
follow them. Part 2 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. The two M.2101 functions match pycraf within 1e-6 dB for any valid parameters.
2. The frozen reference file came from pycraf 2.1.0 and never skips.
3. The R23 extended pattern never exceeds its stated peak gain in any direction.
4. The extended pattern and the imtAas* pattern in part 1 agree when they're given the same array.

Do these checks:
1. Install pycraf and regenerate the reference yourself. Compare on new parameters that the frozen file doesn't cover.
2. Compare this family with the imtAas* family on the same array and steering. Explain any difference above 1e-6 dB.
3. Check the tilt sign convention (θ_i = -elev_i) from first principles.
4. Check the extended pattern for steering far below the horizon and for grating lobes.

Pass conditions, each yes or no:
- pycraf difference is 1e-6 dB or less on at least 50 new parameter sets.
- No extended-pattern value is more than 1e-4 dB above the stated peak over a 0.25° sphere for 100 random steerings.
- Every difference between the two families is explained by a documented choice.

After your own review, re-check earlier findings RT-14, RT-19, RT-40, RT-47.

Number new findings from RT-201. Write the report to
reviews/red-team/<date>-part-02.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-3"></a>

## Part 3: Power, bands, and presets

The power number is the one most likely to be challenged. Two earlier reviews found override bugs here.

**Source files:** `imtBandName`, `imtBandPowerTier`, `imtBandDefaultParams`, `imtBandSetChannelBandwidth`, `imtBandPowerNote`, `aasGeometryPreset`, `r23DefaultParams`, `r23ToImtAasParams`, `r23ScenarioPreset`, `r23PowerSemanticsSelfCheck`, `imtAasModelLabel`, `imtAasAssumptionsTable`, `validate_r23_params`

**Runner lines:** 1041-1050, 1864-2023, 2620-2832, 2936-3179

**Tests:** `test_imtBandDefaultParams`, `test_runR23AasEirpCdfGrid_band2p7`, `test_runR23AasEirpCdfGrid_band2p7_overrides`, `test_band4p9`, `test_aasGeometryPreset`, `test_r23DefaultParams`, `test_r23ToImtAasParams`, `test_r23ScenarioPreset`, `test_r23PowerSemanticsSelfCheck`, `test_r23_power_semantics`, `test_r23_eirp_power_normalization`, `test_r23_parameterized_run`, `test_micro_laydown`, `test_imtAasAssumptionsTable`, `test_redteam_20261230`

**Earlier findings to re-check:** RT-01 to RT-08, C-01 to C-07

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 3 of the imt-matlab
repo: Power, bands, and presets.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 3" in docs/PLAN_red_team_by_part.md, and
follow them. Part 3 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. In the 2.7 GHz and 4.9 GHz bands, the antenna gain stays fixed and conducted power is EIRP minus gain. At 65 dBm/MHz that is 85 - 26.2227 = 58.7773 dBm over 100 MHz.
2. The tiers are 65, 62.15, 62.28, and 59.27 dBm/MHz at 2.7 GHz, and 65 and 68 dBm/MHz at 4.9 GHz.
3. Every power override either gives a run whose power, labels, and metadata agree, or stops with an error.
4. With no band option, the 7 GHz run is unchanged: 78.3 dBm sector EIRP.

Do these checks:
1. Build a full matrix of the ways to set power: band, tier, geometry preset, scenario preset, nested parameters, flat EIRP, and flat conducted power. Run every pair and check the result by hand.
2. For each band run, check that conducted power plus gain equals sector EIRP, or that the metadata reports the difference. A 7 GHz run with no band doesn't report it; that's a known limit from RT-07, so report whether it can mislead a reader instead of filing it as new.
3. Trace every number in the presets to a public source. The documents are Annex 4.4 to ITU-R WP 5D Doc. 5D/716 (Table 9, and Table 5-1 for the 2-3 GHz rows), Annex 4.4 to Doc. 5D/989 (Tables 11 and 18), and 47 CFR 27.50. If you can't open one, ask the owner for it, and list the numbers you didn't check.
4. Check that no text calls the study power a Part 27 or ITU limit.

Pass conditions, each yes or no:
- No pair of settings gives a run whose label and power disagree.
- Every preset number has a source, or is marked as a study assumption.
- counts, sum_lin_mW, min_dBm, max_dBm, and percentileMaps.values are isequal with band absent and band '7ghz'.

After your own review, re-check earlier findings RT-01 to RT-08, C-01 to C-07.

Number new findings from RT-301. Write the report to
reviews/red-team/<date>-part-03.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-4"></a>

## Part 4: UE drops and beam sums

This code decides where the beams point, which sets the shape of the heatmap. No earlier review targeted it.

**Source files:** `imtAasSingleSectorParams`, `imtAasSampleUePositions`, `imtAasUeToBeamAngles`, `imtAasApplyBeamLimits`, `imtAasGenerateBeamSet`, `imtAasSectorEirpGridFromBeams`, `imtAasCreateDefaultSectorEirpGrid`

**Tests:** `test_imtAasSingleSectorParams`, `test_imtAasSampleUePositions`, `test_imtAasUeToBeamAngles`, `test_imtAasApplyBeamLimits`, `test_imtAasGenerateBeamSet`, `test_imtAasSectorEirpGridFromBeams`, `test_imtAasBeamAngles`, `test_elevation_clamp`

**Earlier findings to re-check:** none

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 4 of the imt-matlab
repo: UE drops and beam sums.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 4" in docs/PLAN_red_team_by_part.md, and
follow them. Part 4 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. UEs are uniform in area between the minimum range and the cell radius, and uniform in azimuth across the sector.
2. Beam angles are the correct angles from the base station to the UE antenna.
3. Steering is clamped to the coverage limits (0° to -10° elevation by default), and the clamp is reported.
4. Beams add as power (linear mW), and N equal beams share the sector EIRP.

Do these checks:
1. Draw 1e6 UEs. Compare the range and azimuth distributions with the exact formulas.
2. Work out by hand the share of UEs that the elevation clamp moves, for each band and environment. Compare it with the code. Report whether the clamp creates a visible stack of beams at -10°.
3. Check the two elevation frames (horizon and panel). Find any place where a limit defined in one frame is applied in the other.
4. Check UEs at the minimum range, at the sector edge, and taller than the base station.

Pass conditions, each yes or no:
- Maximum gap between the sampled and exact range CDFs is 0.002 or less at 1e6 draws.
- The clamped share matches the hand calculation within 0.2 percentage points.
- N identical beams equal one full-power beam, cell by cell, within 1e-9 dB. (Don't compare with the sector EIRP itself: a grid that misses the beam's peak reads below it.)

Number new findings from RT-401. Write the report to
reviews/red-team/<date>-part-04.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-5"></a>

## Part 5: Monte Carlo loop and statistics

This turns beams into the percentiles that the paper reports.

**Source files:** `update_eirp_histograms`, `eirp_percentile_maps`, `eirp_cdf_at_angle`, `eirp_exceedance_maps`, `export_eirp_percentile_table`, `imtAasPointingHistogram`, `ParForWaitbarCreateMH_time`, `ParForWaitbarProgressMH_time`

**Runner lines:** 1108-1213, 1293-1317, 1447-1449, 1469-1773, 2024-2055, 2567-2580, 3708-3722, 4027-4039

**Tests:** `test_runR23AasEirpCdfGrid`, `test_update_eirp_histograms`, `test_eirp_percentile_maps`, `test_eirp_cdf_at_angle`, `test_export_eirp_percentile_table`, `test_output_frame`, `test_gain_heatmap`, `test_pointing_histogram`, `test_pointing_weighted_map`

**Earlier findings to re-check:** RT-12, RT-21, RT-23, RT-24, RT-30, RT-36, RT-37, RT-42, RT-46, V-03

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 5 of the imt-matlab
repo: Monte Carlo loop and statistics.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 5" in docs/PLAN_red_team_by_part.md, and
follow them. Part 5 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. Counts in every cell add up to the number of draws.
2. A run in chunks gives the same bits as a run in one piece.
3. Percentiles are within one histogram bin of the exact nearest-rank values.
4. Averages are taken in linear power, not in dB.
5. A seeded run is reproducible and restores the caller's random number state.

Do these checks:
1. Collect every draw on a small grid. Compute the exact nearest-rank percentiles (not interpolated ones, such as prctile), mean, minimum, and maximum, and compare them with the streaming results.
2. Check percentiles 0, 0.01, 99.99, and 100 with 1, 20, and 1000 draws. State the smallest draw count that supports the tail percentiles the paper uses.
3. Put values exactly on bin edges, at the first and last edge, and outside the range.
4. Compare outputFrame 'global' and 'panel' at the same physical directions.
5. Run the progress window interactively once, if you can. It hasn't been tested interactively since the speedup.

Pass conditions, each yes or no:
- Every percentile is within one bin width of the exact nearest-rank value.
- Chunked and unchunked runs have isequal counts, sum_lin_mW, min_dBm, max_dBm, and percentileMaps.values.
- The mean differs from the exact mean by 1e-9 dB or less.

After your own review, re-check earlier findings RT-12, RT-21, RT-23, RT-24, RT-30, RT-36, RT-37, RT-42, RT-46, V-03.

Number new findings from RT-501. Write the report to
reviews/red-team/<date>-part-05.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-6"></a>

## Part 6: Inputs and option handling

A wrong option that's silently ignored gives a believable result for the wrong case.

**Runner lines:** 1-1040, 1051-1107, 2581-2619, 2833-2935, 3180-3268, 3552-3707, 3723-3918, 3933-4026

**Tests:** `test_runtime_scaling_controls`, `test_redteam_20261201`, `test_redteam_20261202`

**Earlier findings to re-check:** RT-16, RT-33, RT-39

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 6 of the imt-matlab
repo: Inputs and option handling.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 6" in docs/PLAN_red_team_by_part.md, and
follow them. Part 6 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. A misspelled option, at any level, stops the run.
2. A value of the wrong type, size, or range stops the run.
3. Every documented option does what the help text says.
4. Every default in the help text is the default in the code.

Do these checks:
1. List every option that the code reads, and compare the list with the help text and with knownFlatOptionNames.
2. Write a script that tries each option with NaN, Inf, a negative value, text, a vector, and a misspelled name. Record error, warning, or silent. Try empty ([]) too: it means "use the default," so check that it gives the default run.
3. Pass the same setting two ways with different values (flat option and nested parameter). Check which one wins, and whether the help text says so.
4. Check that metadata records the values the run used, not the values that were asked for.

Pass conditions, each yes or no:
- No bad value runs silently. An empty value isn't bad; it gives the default run.
- Help text, code, and allow-list have the same option names and defaults.

After your own review, re-check earlier findings RT-16, RT-33, RT-39.

Number new findings from RT-602 (wave 1 used RT-601). Write the report to
reviews/red-team/<date>-part-06.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-7"></a>

## Part 7: Layering, PRB weighting, and variable UE count

These options change the CDF on purpose, so an error looks like a result.

**Source files:** `imtAasExpandUeLayers`, `imtAasPrbWeights`

**Runner lines:** 1214-1249, 1284-1292, 1318-1430, 2320-2434, 2538-2566, 3269-3285, 3919-3932

**Tests:** `test_imtAasExpandUeLayers`, `test_runR23AasEirpCdfGrid_layering`, `test_imtAasPrbWeights`, `test_runR23AasEirpCdfGrid_prbWeighting`, `test_variable_ue_count`

**Earlier findings to re-check:** RT-17, RT-26, RT-38

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 7 of the imt-matlab
repo: Layering, PRB weighting, and variable UE count.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 7" in docs/PLAN_red_team_by_part.md, and
follow them. Part 7 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. With the options off, results are byte-identical to a run without them.
2. Total power is conserved: the beams always sum to the sector EIRP.
3. Rank 1 with zero spread equals layering off.
4. The Poisson UE count is a Poisson count clipped to the stated limits.

Do these checks:
1. Turn on all pairs, and all three together. Check total power on every draw.
2. Check the UE count and rank distributions against exact values with 1e5 draws. Report how far clipping moves the mean.
3. Try more UEs than the layer cap, zero shares, and a very large spread.
4. Check the diagnostics against values you compute from the beams, not from the repo's own sums.

Pass conditions, each yes or no:
- Beam powers sum to the sector EIRP within 1e-9 dB on every draw.
- With the options off, counts, sum_lin_mW, min_dBm, max_dBm, and percentileMaps.values are isequal for a fixed seed.
- Each reported diagnostic matches your own calculation within 1e-9.

After your own review, re-check earlier findings RT-17, RT-26, RT-38.

Number new findings from RT-701. Write the report to
reviews/red-team/<date>-part-07.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-8"></a>

## Part 8: SSB, activity, EPRE, and sub-band outputs

These outputs rest on 3GPP tables that no review has checked against the specification.

**Source files:** `imtAasDlFrameTimeBudget`, `imtAasTimeWeightedGrid`, `imtAasSsbOption`, `imtAasActivityMixtureQuantile`, `imtAasActivityFrameConsistency`, `imtAasEpreOffsets`, `imtAasApplyEpreEnvelope`, `imtAasSubbandEnvelope`

**Runner lines:** 1250-1283, 1450-1468, 1774-1863, 2056-2319, 2435-2537, 3286-3406

**Tests:** `test_imtAasDlFrameTimeBudget`, `test_imtAasTimeWeightedGrid`, `test_imtAasSsbOption`, `test_runR23AasEirpCdfGrid_ssb`, `test_imtAasEpreOffsets`, `test_runR23AasEirpCdfGrid_epre`, `test_imtAasSubbandEnvelope`, `test_runR23AasEirpCdfGrid_subband`, `test_activity_weighted_cdf`, `test_activity_frame_consistency`

**Earlier findings to re-check:** RT-18, RT-27, RT-28, RT-32, RT-35, RT-41

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 8 of the imt-matlab
repo: SSB, activity, EPRE, and sub-band outputs.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 8" in docs/PLAN_red_team_by_part.md, and
follow them. Part 8 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. The power offsets match TS 38.214 V19.2.0, Clause 4.1, Tables 4.1-1, 4.1-2, and 4.1-2A.
2. The time shares for sweep, traffic, and idle are each between 0 and 1 and add up to 1.
3. The activity-weighted percentiles are the exact quantiles of the mixture.
4. None of these options changes the main traffic results.

Do these checks:
1. Open TS 38.214 V19.2.0 and check every table value and clause number in the code. Check the citations to TS 38.211, 38.213, and 38.331 too. If you can't open one, ask the owner for it. Don't check from memory.
2. Count the downlink symbols by hand for one frame pattern, and compare with imtAasDlFrameTimeBudget.
3. Compute the mixture percentiles by brute force on a small grid.
4. Check the sub-band peak: sector EIRP minus 10 log10 of the bandwidth. Check that the text says when it stops being valid.

Pass conditions, each yes or no:
- Every table value matches the specification.
- The hand count matches the symbol budget exactly.
- Mixture percentiles are within one bin of brute-force nearest-rank values.
- The traffic counts, sum_lin_mW, min_dBm, max_dBm, and percentileMaps.values are isequal with each option on and off.

After your own review, re-check earlier findings RT-18, RT-27, RT-28, RT-32, RT-35, RT-41.

Number new findings from RT-801. Write the report to
reviews/red-team/<date>-part-08.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-9"></a>

## Part 9: External beams, codebooks, and pattern comparison

An outside heatmap or beam set will come in through this code. Earlier reviews listed these paths as not run.

**Source files:** `imtAasLoadExternalBeamset`, `imtAasExternalBeamGain`, `imtAasExternalBeamSelect`, `imtAasResolveExternalBeamset`, `imtAasResolveBeamCodebook`, `imt_aas_dft_codebook`, `imt_aas_codebook_select`, `imtAasLoadReferenceCutCsv`, `imtAasComparePatternCut`, `imtAasPatternCuts`, `imtAasExportEirpGridCsv`, `comparePercentileMaps`

**Runner lines:** 1431-1446, 3407-3551

**Tests:** `test_external_beamset`, `test_imtAasExternalBeamGainFrame`, `test_imt_aas_codebook`, `test_imtAasReferenceComparison`, `test_imtAasValidationExport`, `test_comparePercentileMaps`

**Earlier findings to re-check:** V-02

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 9 of the imt-matlab
repo: External beams, codebooks, and pattern comparison.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 9" in docs/PLAN_red_team_by_part.md, and
follow them. Part 9 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. External patterns are read in the right axis order and the right frame, and are tilted once.
2. The selected beam has the highest gain toward the UE.
3. The DFT codebook follows the TS 38.214 Type I construction, generalized to this array size. The code says it isn't a standardized PMI table lookup.
4. comparePercentileMaps reports A minus B, and stops when the grids differ.

Do these checks:
1. Make a synthetic beam set from the analytic pattern, load it as an external file, and compare the two runs. Use a pattern that isn't symmetric in azimuth or elevation.
2. Try a reversed axis, axis lengths that don't match the data, NaN in the data, missing metadata, and swapped axes. Metadata is optional, so a file without it should load.
3. Compare 'nearest' and 'exhaustive' codebook selection for 1000 directions.
4. Compare two percentile maps with a known 3 dB offset, a one-row grid shift, and different units. Check that a shift or unit mismatch isn't reported as a power difference.

Pass conditions, each yes or no:
- The synthetic beam set reproduces the analytic gain within the interpolation error you calculate.
- A reversed axis, a wrong length, and NaN data each stop with an error. A swap of two equal-length axes can't be detected from the file; report whether the help text warns about it.
- The known 3 dB offset is reported as 3 dB with the documented sign.

After your own review, re-check earlier findings V-02.

Number new findings from RT-901. Write the report to
reviews/red-team/<date>-part-09.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-10"></a>

## Part 10: Older Monte Carlo runner and single-sector model

Three code families model the same sector. If they disagree, one of them is wrong.

**Source files:** `run_imt_aas_eirp_monte_carlo`, `sample_aas_beam_direction`, `estimate_aas_mc_memory`, `profile_aas_monte_carlo_runtime`, `get_default_bs`, `get_r23_aas_params`, `generate_single_sector_layout`, `sample_ue_positions_in_sector`, `compute_beam_angles_bs_to_ue`, `clamp_beam_to_r23_coverage`, `compute_element_pattern`, `compute_subarray_factor`, `compute_array_factor`, `compute_bs_gain_toward_grid`, `compute_eirp_grid`, `run_monte_carlo_snapshots`, `compute_cdf_per_grid_point`, `run_single_sector_eirp_demo`, `estimate_r23_mvp_cube_memory`, `plot_or_export_results`, `demo_aas_monte_carlo_eirp`, `demo_export_eirp_percentile_table`

**Tests:** `test_aas_monte_carlo_eirp`, `test_ue_sector_sampler`, `test_single_sector_eirp_mvp`, `test_r23_mvp_acceptance_contract`, `test_r23_monte_carlo_and_cdf`, `test_r23_mvp_runtime_memory_guardrails`, `test_r23_streaming_vs_full_cube_equivalence`, `test_r23_mvp_antenna_primitives`

**Earlier findings to re-check:** RT-15, RT-22

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 10 of the imt-matlab
repo: Older Monte Carlo runner and single-sector model.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 10" in docs/PLAN_red_team_by_part.md, and
follow them. Part 10 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. The single-sector model and the main runner give the same EIRP for the same beams.
2. The older runner splits power across beams correctly.
3. The memory estimates are at least as large as the arrays they name.

Do these checks:
1. Give all three families the same array, power, and beam directions. Compare them cell by cell.
2. Compare the UE samplers in the three families: minimum range, radius, heights, and distribution.
3. List any function here that nothing uses. Recommend keep, merge, or delete.

Pass conditions, each yes or no:
- The single-sector model and the main runner agree within 1e-6 dB on the same beams.
- Every difference from the older runner is documented, or is a finding.

After your own review, re-check earlier findings RT-15, RT-22.

Number new findings from RT-1001. Write the report to
reviews/red-team/<date>-part-10.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-11"></a>

## Part 11: Tests, goldens, and reports

The other parts trust the test suite. This part checks whether it deserves that.

**Source files:** `run_all_tests`, `r23GoldenReferenceScenario`, `freezeR23GoldenReference`, `verifyR23GoldenReference`, `exportR23ValidationSnapshot`, `compareR23ScenarioMetadata`, `generate_r23_mvp_readiness_report`

**Tests:** `test_r23_golden_reference`, `test_freezeR23GoldenReference`, `test_r23_validation_artifacts`

**Earlier findings to re-check:** RT-20, RT-29

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 11 of the imt-matlab
repo: Tests, goldens, and reports.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 11" in docs/PLAN_red_team_by_part.md, and
follow them. Part 11 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. The suite fails when a result changes.
2. The golden files catch a real change in EIRP.
3. A skipped test is never reported as a pass.
4. The files in reports/ describe the current code.

Do these checks:
1. Plant 15 errors, spread over the source files of parts 1 to 10, one at a time in a scratch copy. Run the suite on each, and list every error that it misses.
2. The golden check allows 0.51 dB on percentiles and 1e-6 dB on the observed maximum. Find the largest error in the percentile results that still passes every golden check.
3. Look for tests that compare the code with itself, or whose expected value came from the code.
4. Check reports/ for stale lists and counts. For example, compare untested_functions.txt with the tests that exist now.

Pass conditions, each yes or no:
- At least 14 of 15 planted errors are caught. Each miss is a finding.
- Every golden can be regenerated from the current code.
- Every stale report is listed.

After your own review, re-check earlier findings RT-20, RT-29.

Number new findings from RT-1101. Write the report to
reviews/red-team/<date>-part-11.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-12"></a>

## Part 12: Figures, examples, and entry scripts

Readers see the figures, not the code.

**Source files:** `plotR23AasEirpCdfGrid`, `plotR23AasGainHeatmap`, `plotR23AasPointingHeatmap`, `plotR23AasPointingHistogram`, `plotR23AasPointingWeightedMap`, `plotImtAasEirpGrid`, `plotImtAasPatternCuts`, `plotImtAasReferenceComparison`, `plotImtAasSectorEirpGrid`, `imtAasHeatmapStyle`, `plot_eirp_heatmap_steps`, `imt_setup_paths`, `imt_fix_entry_scripts`, `init_run_imt_matlab_rev4`, `init_run_itm_matlab_rev1`, `init_run_itm_matlab_rev3`, `makeBand2p7WorkingPaperFigures`, `exportBand2p7GraphicsData`, `runAasBeamDrivenEirp`, `runAasEirpGridExample`, `runAasEirpValidationExport`, `runAasGeometryPresetExample`, `runAasReferenceValidation`, `runAasUeDrivenSectorEirpGrid`, `runBand2p7EirpCdfGridExample`, `runBand2p7MacroBaseline`, `runBand4p9EirpCdfGridExample`, `runR23AasEirpCdfGridExample`, `runR23AasMorphologyHeatmaps`, `runR23ScenarioPresetExample`, `runSingleSectorEirpDemoExample`

**Other files:** `docs/figures/2p7ghz_graphics/graphics_data.py`, `docs/figures/2p7ghz_graphics/make_graphics.py`

**Tests:** `test_imtAasHeatmapStyle`, `test_entry_script_setup`

**Earlier findings to re-check:** RT-10, RT-11, RT-45

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 12 of the imt-matlab
repo: Figures, examples, and entry scripts.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 12" in docs/PLAN_red_team_by_part.md, and
follow them. Part 12 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. Azimuth and elevation are on the right axes, with the right sign and units.
2. Every example runs from a fresh clone.
3. Entry scripts have no path that works on only one computer.

Do these checks:
1. Plot a map with one hot cell at a known off-center direction. Check where it shows up in every plot function.
2. Run each script in examples/ at a small size. For the entry scripts, check the active settings by reading them, because they clear the workspace and use files outside the repo.
3. Find the figure that a non-technical reader is most likely to misread.

Pass conditions, each yes or no:
- The hot cell is in the right place in every plot.
- Every example finishes, or the reason it can't is documented.

After your own review, re-check earlier findings RT-10, RT-11, RT-45.

Number new findings from RT-1201. Write the report to
reviews/red-team/<date>-part-12.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-13"></a>

## Part 13: Paper, docs, and modeling choices

An outside party will attack the paper and its assumptions before the code.

**Other files:** `docs/2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md`, `docs/2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.docx`, `docs/2p7GHz_Working_Paper_Graphics_Ideas.md`, `docs/2p7GHz_Working_Paper_Graphics_Ideas.docx`, `docs/PLAN_2p7GHz_band_option.md`, `docs/PLAN_4p9GHz_band_option.md`, `README.md`, `CLAUDE.md`, `IMPLEMENTATION_REPORT.md`

**Earlier findings to re-check:** RT-09, RT-31, RT-44

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 13 of the imt-matlab
repo: Paper, docs, and modeling choices.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 13" in docs/PLAN_red_team_by_part.md, and
follow them. Part 13 lists the files you own.

Claims to test. Assume each is false until you've shown otherwise:
1. Every number in the 2.7 GHz paper matches a saved run or a source.
2. Each Word file says the same thing as its Markdown file.
3. README.md, CLAUDE.md, and IMPLEMENTATION_REPORT.md describe what the code does now.
4. The paper states every modeling choice that moves the result, and says which way it moves.

Do these checks:
1. Compare every number in the paper with figure_numbers.json, graphics_numbers.json, or its source.
2. Compare the text, tables, and figures of each Word file with its Markdown file.
3. Check each "exactly," "never," and "byte-identical" in the docs against the code.
4. Test the choices most likely to be challenged: holding every beam at full EIRP at wide angles (no scan loss), three equal beams, full power all the time, one sector, 65 dBm/MHz, and 2,000 draws. Change one at a time, and report how far the 50th and 95th percentiles move.
5. Write the strongest public technical rebuttal to the paper, and say which parts of the paper survive it.

Pass conditions, each yes or no:
- No paper number is off by more than its rounding.
- Each Word and Markdown pair has no difference in numbers or claims.
- Every choice that moves a percentile by more than 1 dB is stated in the paper.

After your own review, re-check earlier findings RT-09, RT-31, RT-44.

Number new findings from RT-1301. Write the report to
reviews/red-team/<date>-part-13.md. Don't change any other file in the repo.
Don't commit or push.
```

<a id="part-14"></a>

## Part 14: End-to-end check from the outside

Parts 1 to 13 check pieces. This part checks that the pieces fit together, with a model that uses no repo code.

**Earlier findings to re-check:** none

**Prompt:**

```text
You are an independent red team reviewer. Try to break part 14 of the imt-matlab
repo: End-to-end check from the outside.

Repo: https://github.com/nicklasorte/imt-matlab, branch main. Record the commit.
First read "Shared rules" and "Part 14" in docs/PLAN_red_team_by_part.md, and
follow them. You own no files; you check the final results.

Claims to test. Assume each is false until you've shown otherwise:
1. The published 2.7 GHz results follow from the stated inputs.
2. The three baselines (7 GHz, 2.7 GHz, and 4.9 GHz) are right from inputs to percentiles.

Do these checks:
1. Write a complete model in Python from the paper's text and the public sources: UE drops, beam angles, clamps, gain, power split, sum, and percentiles. Don't open CLAUDE.md or any .m file until it's finished. This overrides the shared rule about reading CLAUDE.md first. The paper doesn't give the draw order: each snapshot draws the azimuths of all UEs, then the ranges of all UEs.
2. Compare cell by cell with the per-cell reference runs that the owner gives you, one for each band. Then compare with the band2p7_urban_small_grid_v1 and r23_urban_baseline_small_grid_v1 goldens, which hold only 20 snapshots, and with docs/figures/2p7ghz/figure_numbers.json.
3. Reproduce MATLAB's draws if you can: NumPy's RandomState(seed).random_sample gives the same draws as MATLAB's rng(seed,'twister') and rand for a nonzero seed. Confirm the first three values in MATLAB before you rely on it. If they don't match, compare distributions instead.
4. List every input that the paper's text doesn't give, so that a reader couldn't repeat the work.
5. Change the two assumptions that matter most, and report how far the 50th and 95th percentiles move.

Pass conditions, each yes or no:
- With matching draws, the maximum EIRP agrees within 1e-3 dB and percentiles agree within one bin.
- Without matching draws, percentiles from the 2,000-draw reference runs agree within the sampling error that you calculate. Don't compare the 20-snapshot goldens this way.
- Every missing input is listed.

Number new findings from RT-1401. Write the report to
reviews/red-team/<date>-part-14.md. Don't change any other file in the repo.
Don't commit or push.
```

## Done when

- All 14 reports are in `reviews/red-team/`.
- No critical or major finding is open without a recorded decision by the owner.
- `run_all_tests` has 0 failures, and the test count hasn't gone down.
- Part 14 passes on the final commit.
- The goldens, figures, and paper all come from the final code.

## Risks

- **Findings between parts:** A bug can sit where two parts meet. The "For other
  parts" section and part 14 are there to catch it.
- **Line numbers move:** After a fix to the runner, find its sections by their
  `% ----` headings, and update the line table before the next wave.
- **A clean report from a weak reviewer:** Calibration and planted errors show how
  much a clean result is worth.

## Decisions for the owner

1. **Which model runs part 14?** Decided 2026-12-31: the owner does an outside check by hand. The cell-by-cell comparison still needs a separate model and the reference runs. Original recommendation: a different model family from the
   one that wrote the code.
1. **Fix after each wave, or after all 14 parts?** Recommendation: after each
   wave, so that later parts review corrected code.

## Status

| Part | Report | Findings (critical / major / minor) | Fixed in |
|---|---|---|---|
| 1 | `reviews/red-team/2026-12-30-part-01.md` | 0 / 0 / 5 | `77d2273`, `1b6aab3` |
| 2 | `reviews/red-team/2026-12-30-part-02.md` | 0 / 1 / 8 | `879d946` |
| 3 | `reviews/red-team/2026-12-30-part-03.md` | 0 / 5 / 4 | `77d2273`, `1b6aab3` |
| 4 | `reviews/red-team/2026-12-30-part-04.md` | 0 / 2 / 4 | `77d2273`, `1b6aab3` |
| 5 | `reviews/red-team/2026-12-30-part-05.md` | 0 / 1 / 5 | `77d2273`, `1b6aab3` |
| 6 | `reviews/red-team/2026-12-30-part-06.md` | 0 / 8 / 9 | `879d946` |
| 7 | `reviews/red-team/2026-12-30-part-07.md` | 0 / 1 / 8 | `879d946` |
| 8 | `reviews/red-team/2026-12-30-part-08.md` | 0 / 5 / 8 | `879d946` |
| 9 | `reviews/red-team/2026-12-30-part-09.md` | 0 / 4 / 9 | `879d946` |
| 10 | `reviews/red-team/2026-12-31-part-10.md` | 0 / 4 / 8 | Fixed |
| 11 | `reviews/red-team/2026-12-31-part-11.md` | 0 / 1 / 8 | Fixed |
| 12 | `reviews/red-team/2026-12-31-part-12.md` | 0 / 6 / 7 | Fixed, except RT-1203 (needs a full run) |
| 13 | `reviews/red-team/2026-12-31-part-13.md` | 0 / 4 / 5 | Fixed, except the sensitivity table (runs on hold) |
| 14 | Not started. The owner is the reviewer: `docs/CHECKLIST_part_14_outside_check.md` | | |
