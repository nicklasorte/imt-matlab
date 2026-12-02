# Red team review (independent, Claude Fable 5.2): imt-matlab

- **Date:** 2026-12-02
- **Target:** imt-matlab@bebe7e0adb4e29c7c2b4909d0b19e4e63357ded7 (`main`)
- **Reviewer:** three Claude Fable 5.2 agents, each from a fresh clone and without access to the authoring conversation. One covered antenna math (a), one the runner and statistics (b), and one tests, numbers, and claims (c). The coordinator wrote the fixes under review, so it is not independent: it only merged the three reports, re-ran the evidence marked "coordinator re-ran", and dropped nothing.
- **Verdict:** ship with fixes. No critical finding. Default 7 GHz and 2.7 GHz runs, and the working paper's published numbers, hold up.
- **Prior reviews:** reviews/red-team/2026-11-30-band-2p7ghz.md, reviews/red-team/2026-12-01-full-repo.md

## Summary

Nothing tested produces a wrong number in a default run. The suite passes from a fresh clone, pycraf equivalence holds, no EIRP exceeds the sector peak across 200 random steerings, and independent NumPy code reproduces the paper's 2.7 GHz cut numbers and the refrozen 2.7 GHz golden.

The two major findings are in opt-in or user-error paths:

- **RT-32:** The `'frame'` activity-weighted CDF places the idle time at the SSB sweep level, so its "% of time" percentiles read high and disagree with the time-weighted average by a median of 6.2 dB.
- **RT-33:** Misspelled field names are still ignored silently in the nested parameters struct, the SSB time budget, and the other two runners.

The peak search added for RT-13 has a reach limit (RT-34): beyond about ±64° steering azimuth it under-finds the peak by up to 0.30 dB. Default samplers stop at ±60°.

## Prior findings

| ID | Finding | Status | Evidence |
|---|---|---|---|
| RT-01 | Rural Part 27 tier presented as a limit | Fixed at run time; stale wording in comments and the plan (RT-44) | Default `powerBasis` reads "Assumed by analogy to 47 CFR 27.50 rural-county tier ...". |
| RT-02 | Band vs nested-params mismatch | Fixed | Both directions raise `bandParamsMismatch`. |
| RT-03 | Sector EIRP silently reset | Fixed | Preset and nested overrides run at 72.28 dBm, `powerOverridden = 1`. |
| RT-04 | ITU density 10 dB low | Fixed | Tiers give 62.28 and 59.2697 dBm/MHz. |
| RT-05 | ITU run stamped with Part 27 basis | Fixed | Override gives `powerBasis = "User override ..."`. |
| RT-06 | Per-MHz check couldn't fail | Fixed (by reading) | T4 has the lower bound; the mutant wasn't rerun. |
| RT-07 | Conducted + gain ≠ EIRP on overrides | Fixed | 46.0573 + 26.2227 = 72.28; residual 0. |
| RT-08 | 85 dBm conducted-power implication | Fixed | `powerAssumptionNote` present (755 W). |
| RT-09 | Plan items not marked | Fixed | Plan has a delivered/deferred table. |
| RT-10 | R23 labels on 2.7 GHz outputs; skips as passes | Fixed | Notes start "2.7 GHz Extended AAS"; skips listed separately. |
| RT-11 | Hygiene | Partly open (RT-45) | No absolute user paths in the tree. Three files are CRLF; old paths remain in git history; the marked draft is public. |
| RT-12 | `eirp_cdf_at_angle` integer division | Fixed | Fractional CDF, endpoints 0 and 1, monotone in 117 cells; no arithmetic on `uint32` counts anywhere. |
| RT-13 | EIRP depended on the grid | Fixed for steering \|az\| ≤ 60°; residual beyond about 64° (RT-34) | Single point, 1°, 5°, and above-horizon grids agree to 0 dB for 30 steerings per band in three functions and in the runner. |
| RT-14 | Extended pattern normalized at steering | Fixed | Steering −30° / −45° / −67° peaks at 78.280 / 78.195 / 78.157 dBm. `ue_sector` sampler peaks at 78.2993 dBm. |
| RT-15 | `sum_mW` full power per beam | Fixed | Three coincident beams give 78.2991 dBm. |
| RT-16 | Unknown option names ignored | Fixed for flat options and five option structs; residual open (RT-33) | Eight misspellings error with `unknownOption`. |
| RT-17 | Layering identity for N > cap | Fixed | Byte-identical for N = 1 to 20 and a uniform 1 to 12 UE count. |
| RT-18 | Activity maps not monotone | Fixed; test gap in RT-41 | Brute-force mixture quantile: 0 real mismatches (two independent checks). |
| RT-19 | No M.2101 check without pycraf | Fixed | Three mutants fail the frozen-reference test; the frozen file regenerates from pycraf 2.1.0 with zero difference. |
| RT-20 | Heatmap test skipped on failures | Fixed | CLim mutant reports FAIL. |
| RT-21 | Out-of-range samples silent | Fixed | Warns and counts; bad edges error. |
| RT-22 | Non-integer draw counts | Fixed | Error in all three runners. |
| RT-23 | Exceedance edge rule, NaN thresholds | Fixed (by documentation) | NaN, Inf, empty error; the conservative rule is documented. |
| RT-24 | Off-grid and NaN angles | Fixed | Error. |
| RT-25 | camelCase parameter validation | Fixed there; snake_case extended pattern open (RT-40) | Nine bad values error through `imtAasEirpGrid`. |
| RT-26 | PRB zero weight, large spread | Fixed | Runs with finite sums. |
| RT-27 | Frame budget unvalidated | Partly fixed (RT-35) | Frame path errors; the legacy path and sub-struct values don't. |
| RT-28 | Subband delta used nominal N | Fixed | Rank 4: 8 beams, 9.031 dB. |
| RT-29 | `run_all_tests` exit status | Fixed | Exit 1 when failing with no output argument. |
| RT-30 | RNG not restored | Fixed; see RT-36 | Restored after seeded and erroring runs. |
| RT-31 | Cube size wording | Fixed | "~4.9 GiB (5.2 GB)". |

## Findings

### RT-32: The `'frame'` activity-weighted CDF assigns idle time to the SSB sweep level (major) — CONFIRMED

- **Location:** `matlab/runR23AasEirpCdfGrid.m:1933-1947`; note text at `:3016-3020`; `README.md:1355-1357`.
- **Evidence:** `numMc = 40`, `seed = 7`, az −60:10:60, el −30:5:10, frame model, `loadFactor = 0.2`: `alphaUe = 0.1407`, `alphaSweep = 0.0971`, `alphaIdle = 0.7621`. The CDF's 50th percentile equals the sweep level in 117 of 117 cells (coordinator re-ran), although the budget says nothing is radiated 76% of the time. The CDF's implied mean exceeds `timeWeighted.avg_dBm` by 0.01 to 9.46 dB (median 6.22).
- **Failure scenario:** An analyst quotes "EIRP exceeded 50% of the time" from this output. The error is conservative, but the README says the two outputs share one model. The option is off by default.
- **Suggested fix:** Use a three-part mixture (idle at −Inf or the off floor, sweep at the sweep level, traffic on its distribution), or state in the README and note that the off region is an upper bound.

### RT-33: Misspelled names are still ignored outside the flat options and five option structs (major) — CONFIRMED

- **Location:** `matlab/runR23AasEirpCdfGrid.m:2564`, `:3518-3538`; `matlab/imtAasTimeWeightedGrid.m:100-105`; `matlab/imtAasDlFrameTimeBudget.m:121,148`; `matlab/run_monte_carlo_snapshots.m:84`; `matlab/run_imt_aas_eirp_monte_carlo.m`.
- **Evidence:** Each ran with no error or warning:
  - Nested `bs.maxEirpPerSector_dbm = 60`: max EIRP 73.53 dBm (the 78.3 dBm default); the correct spelling gives 55.23 dBm (coordinator re-ran).
  - `sim.numSnapshot = 2` ran the default draw count.
  - `ssb.timeBudget.fram`, `ssb.timeBudget.loadfactor`, `frame.tdd.dlSlot`, `frame.ssb.periodMs`: defaults used.
  - `run_monte_carlo_snapshots` with `numSnapshot`, `sed`; `run_imt_aas_eirp_monte_carlo` with `numMC`, `binedges`: ignored.
- **Failure scenario:** A typo in the nested params, the documented way to set power and geometry, yields default results labeled as the scenario.
- **Suggested fix:** Check nested params against the `r23DefaultParams` / `imtBandDefaultParams` field set, check `ssb.timeBudget` and each frame sub-struct, and reuse `checkOptionNames` in the other two runners.

### RT-34: The peak search can't travel more than 3.55°, so it under-finds the peak by up to 0.30 dB beyond about ±64° steering azimuth (minor; major if a sector half-width above 64° is used) — CONFIRMED

- **Location:** `matlab/imtAasPatternPeakSearch.m:87` and header `:38` ("well below 1e-5 dB"); effect through `matlab/imtAasEirpGrid.m:72-75`.
- **Evidence:** 7 GHz, steering (90°, −6°): search 22.3429 dBi at (80.45°, −6.93°); a 0.05° grid finds 22.64 dBi near (76.8°, −7.3°), a 0.297 dB miss (coordinator re-ran). EIRP toward (0°, 20°) then differs by 0.297 dB between a single-point query and a grid that holds the peak. Sweep of 8,281 steerings per band (Python port, checked against MATLAB to 7e-11 dB):

  | Array | Worst miss, \|az\| ≤ 60° | Worst miss overall |
  |---|---|---|
  | 7 GHz 8×16 | 8.0e-5 dB | 0.297 dB at (90°, −6°) |
  | 2.7 GHz 4×8 | 1.2e-5 dB | 0.008 dB at (98°, 2°) |
  | `ctia_7ghz_1x6` | 3.9e-5 dB | 0.268 dB at (75°, 3°) |

  The snake_case extended search shows no miss. Larger custom arrays miss inside the envelope by up to 1.4e-3 dB.
- **Failure scenario:** `deployment.sectorHalfWidthDeg` above 64°, or a direct `imtAasEirpGrid` call with wide steering: off-peak EIRP reads up to 0.30 dB high and differs between grids. The runner path is inferred, not run.
- **Suggested fix:** Re-center each window until the best point is interior before shrinking, or finish with `fminsearch`. State the measured error bound in the header and in `CLAUDE.md`.

### RT-35: The legacy SSB time budget and frame sub-struct values are unvalidated (minor) — CONFIRMED

- **Location:** `matlab/imtAasTimeWeightedGrid.m:100-125`; `matlab/imtAasDlFrameTimeBudget.m:148,193`.
- **Evidence:** Legacy path (used when `opts.ssb` has no `timeBudget.frame`): `loadFactor = 3` gives `alphaUe = 2.079`; `loadFactor = −0.5` and `numSSB = −5` give a complex `avg_dBm`. Frame path: `ssb.L = −100` gives `alphaSweep = −0.674`; `ssb.period_ms = NaN` gives NaN; `trs.mapClass = 'bogus'` drops TRS silently.
- **Suggested fix:** Apply the RT-27 validators to the legacy fields, require nonnegative finite counts and periods, and validate `mapClass`.

### RT-36: A seeded run depends on the caller's RNG generator type (minor) — CONFIRMED

- **Location:** `matlab/runR23AasEirpCdfGrid.m:1104`; `matlab/run_imt_aas_eirp_monte_carlo.m:85`; `matlab/run_monte_carlo_snapshots.m:145`.
- **Evidence:** Same call and seed: mean EIRP 55.0337 dBm under `twister` and 54.9563 dBm under `philox` (coordinator re-ran). `test_r23_golden_reference` errors after `rng(0,'philox')`.
- **Failure scenario:** A session or worker with a non-default generator can't reproduce seeded figures; metadata doesn't record the generator.
- **Suggested fix:** `rng(seed, 'twister')`, and stamp the generator in metadata.

### RT-37: Percentile lookups go one order statistic high at floating-point boundaries (minor) — CONFIRMED

- **Location:** `matlab/eirp_percentile_maps.m:44-47`; `matlab/runR23AasEirpCdfGrid.m:1981-1985`.
- **Evidence:** 999 samples at 2.5 and 1 at 7.5: p99.9 returns 7.5 (should be 2.5). Default activity `p = 0.15000000000000002` with percentile 85 lands in the on region (28.5 dBm) where the comment promises the off floor. Integer percentiles on the plain maps are exact.
- **Suggested fix:** Compare in the count domain with a tolerance, and snap `Pon` within 1e-9 of 0.

### RT-38: `prbWeighting.weights` is ignored without `mode = 'fixed'`, and weighting is ignored with `splitSectorPower = false` (minor) — CONFIRMED

- **Location:** `matlab/imtAasPrbWeights.m:158`; `matlab/runR23AasEirpCdfGrid.m:1297-1301`.
- **Evidence:** `struct('weights', [10 1 1])` ran in random mode with spread 0.5 and no warning. Fixed weights with `splitSectorPower = false`: every beam at 78.30 dBm while `includesPrbWeighting = 1`.
- **Suggested fix:** Error on `weights` with a non-fixed mode, and on PRB weighting with `splitSectorPower = false`.

### RT-39: Several runner and camelCase inputs lack type or range checks (minor) — CONFIRMED

- **Location:** `matlab/runR23AasEirpCdfGrid.m:839,938,943,992-993`; `matlab/imtAasNormalizeGrid.m:25`; `matlab/imtAasEpreOffsets.m:166`.
- **Evidence:**
  - Char flags: `'clampElevation','false'` acts as true; `'activityWeightedCdf','no'` turns the option on.
  - `activityOffFloorDbm = NaN` or `+Inf` fills the map with NaN or Inf.
  - Observation elevation outside ±90° is accepted. In the panel frame, (0°, 95°) returns 27.10 dBm while the same direction written (180°, 85°) returns 22.73 dBm.
  - `epre.csirsPowerOffsetSsDb = 100` gives a 178.3 dBm envelope. `cellRadius_m = NaN` and `bsHeight_m = −5` run.
- **Suggested fix:** Require logical flags, a finite-or-−Inf floor, elevation within ±90°, and positive finite deployment values.

### RT-40: The snake_case extended pattern accepts out-of-range and NaN parameters, and peak normalization hides them (minor) — CONFIRMED

- **Location:** `matlab/imt2020_composite_pattern_extended.m:100-107,241`.
- **Evidence:** `rho = 1.5`, `rho = −1`, `rho = NaN`, `d_H = NaN`, `d_V = −2.1`, and a NaN sub-array tilt all return maps peaking near 78.3 dBm with no error; `max(..., eps)` discards the NaN.
- **Suggested fix:** Add the `validateattributes` set from `imtAasArrayFactor`, and extend the RT-25 test.

### RT-41: Gross errors in the activity-weighted quantile and the time-weighted average pass every test (minor) — CONFIRMED (two reviewers)

- **Location:** `matlab/test_activity_weighted_cdf.m:207-234`; `matlab/test_redteam_20261201.m` `check_RT18`; `matlab/test_imtAasTimeWeightedGrid.m`.
- **Evidence:** Three mutants survive all related tests:
  - `Pbelow = Pout` (was `Pout ./ p`): 1,923 of 3,211 values change, by up to 42.5 dB.
  - `isBelow = false`: removes the below-floor branch.
  - `Pbar = alphaSweep·S + T`: drops the `alphaUe` factor; also passes the golden.

  T8 trusts the code's own `cellRegion` labels. The shipped code is correct on these cases.
- **Suggested fix:** Compare with an independently computed mixture quantile for a floor inside the traffic range, and assert `avg_dBm` against the formula.

### RT-42: `eirp_exceedance_maps` has no known-answer test (minor) — CONFIRMED

- **Location:** `matlab/eirp_exceedance_maps.m:68`.
- **Evidence:** Changing `'last'` to `'first'` passes all three tests that call the function; thresholds [2 5 8] then return [0.9 0.9 0.9] instead of [0.8 0.5 0.2].
- **Failure scenario:** `exportBand2p7GraphicsData.m` uses this function for the 75 dBm exceedance graphic.
- **Suggested fix:** Add the known-answer assertion above.

### RT-43: The camelCase path the 2.7 GHz paper uses is guarded mainly by self-frozen goldens, and `rho < 1` is never exercised (minor) — CONFIRMED

- **Location:** `matlab/imtAasArrayFactor.m:143,177`; `matlab/aasGeometryPreset.m:229`; `artifacts/golden/*`.
- **Evidence:** A flipped steering-azimuth sign and a changed 2.7 GHz sub-array tilt (3° to 6°) pass every unit test and fail only the golden. Ignoring `rho` passes everything, including the golden. The frozen pycraf reference covers only the snake_case functions. The four goldens were refrozen from the code in this commit range.
- **Failure scenario:** A regression ships with a refreeze "to the new contract", and the 2.7 GHz heatmap is mirrored or uses the wrong tilt.
- **Suggested fix:** Assert an off-boresight peak location, literal values for every `itu_2p7ghz_4x8` field, preset equality with `imtBandDefaultParams`, and one `rho = 0.8` case. Consider freezing an independent reference for the 4×8 pattern.

### RT-44: Stale or overstated statements in the paper and docs (minor) — CONFIRMED

- **Working paper:** `docs/2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md:352` still gives the golden maximum as 64.10 dBm/MHz at commit `e9677fb`; the refrozen value is 62.69 (line 237 is right). Coordinator checked.
- **README:513-514 and :324-325:** "the peak is 78.3 dBm / 100 MHz for every beam". On a 2° grid, per-beam grid peaks range from 77.19 to 78.25 dBm.
- **Part 27 wording:** `matlab/aasGeometryPreset.m:82-83,216`, `matlab/r23ScenarioPreset.m:40`, `matlab/runR23AasEirpCdfGrid.m:95`, `matlab/r23GoldenReferenceScenario.m:36`, and `docs/PLAN_2p7GHz_band_option.md:47,249` still call 65 dBm/MHz "the Part 27 limit".
- **README:1373:** says `activeFraction` equals `timeWeighted.alphaUe`; the example gives 0.1407 and 0.1386 (legacy budget path).
- **CLAUDE.md:391:** the subband "identical with vs without `opts.prbWeighting`" claim fails for a zero share, because zero-share beams are dropped.
- **CLAUDE.md:507-508 and the peak-search header:** "never depends", "never exceeds", and "well below 1e-5 dB" don't hold beyond ±64° (RT-34); the measured in-envelope error is up to 8e-5 dB.

### RT-45: Hygiene (minor) — CONFIRMED

- `plot_eirp_heatmap_steps.m`, `init_run_itm_matlab_rev1.m`, and `init_run_itm_matlab_rev3.m` are entirely CRLF (coordinator checked).
- `test_redteam_20261201` calls `rng(5)` and `rng(12345)` without restoring the caller's state.
- `verifyR23GoldenReference.m` draws from the global stream for a temp-folder tag.
- The old user paths remain in five commits of git history, and the DRAFT//PRE-DECISIONAL paper is in a public repo. Both are the owner's call.

### RT-46: A failed run leaves its waitbar window open (minor) — CONFIRMED

- **Location:** `matlab/runR23AasEirpCdfGrid.m:1199,1408-1409`.
- **Evidence:** One figure remains after a run that errors in the loop.
- **Suggested fix:** Close it with `onCleanup`.

### RT-47: The live strict pycraf gate has never run with its new configuration, and it reports pycraf call errors as SKIP (minor) — PLAUSIBLE

- **Location:** `matlab/test_against_pycraf_strict.m:96-104,143-147,279-293`.
- **Evidence:** `defaultCfg` changed in this range, and every recorded run skips the test. A failure inside the pycraf call returns a skip unless `IMT_REQUIRE_PYCRAF=1`. Not reproduced. The frozen reference's first configuration is the same one and passes.
- **Suggested fix:** Run the gate once where pycraf is installed and record it; treat call errors after a successful import as failures.

## Pre-mortem: three likely reasons a federal reviewer rejects the 2.7 GHz EIRP results

1. **Power basis and per-beam peak normalization.** The baseline is 65 dBm/MHz by analogy to a rural tier of a rule that doesn't cover the band, on a panel the ITU sized for 72.28 dBm. Scan loss is neglected; at ±60° azimuth the element pattern alone costs about 5.3 dB. The code labels the assumption. The result survives only as an upper bound shown beside the non-rural or ITU tier, and the non-rural run hasn't been run.
2. **No independent validation, inside the repo, of the 4×8 sub-array pattern.** The pycraf gates cover the simple M.2101 path, which the paper doesn't use. The substance holds (an independent implementation reproduces the cut numbers and the golden), but the repo doesn't hold that evidence (RT-43).
3. **Statistical representativeness.** One sector, three equal-power UEs, steering clamped to −10° through 0°, full power in every snapshot, 2,000 snapshots. The code implements the ITU method as stated. The outputs that might answer a challenge here, activity weighting and exceedance, are the least tested (RT-32, RT-41, RT-42).

## Checks run

| Check | Result |
|---|---|
| `run_all_tests`, fresh clone, MATLAB R2025b, `matlab -batch` | 79 tests: 77 pass, 0 fail, 0 error, 2 skip (pycraf). Exit code 0. |
| MATLAB patterns vs live pycraf 2.1.0, three asymmetric configurations incl. poles and ±180° | Max difference 5e-11 dB |
| Line-for-line port vs pycraf, 300 random parameter sets | Composite 2.3e-7 dB |
| Frozen pycraf reference regenerated (two reviewers) | Zero difference |
| 200 random steerings, full-sphere 0.25° grid, camelCase and extended, both bands | EIRP never above the sector peak (worst −5.9e-5 dB) |
| 1° grid deficit, same steerings | At most 0.311 dB (7 GHz), 0.085 dB (2.7 GHz) |
| Fixed direction across single point, 1°, 5°, above-horizon grids; three functions and the runner | Spread 0 dB |
| camelCase vs snake_case extended, same grid | 1.9e-5 dB |
| Second source: `figure_numbers.json` cut numbers, two independent implementations | All match within 1e-4 |
| Second source: refrozen 2.7 GHz golden, NumPy port | 27 percentile values match; maximum within 1.7e-6 dB |
| Aggregator: counts total `numMc`, monotone maps, CDF endpoints, chunking with all options | Pass; bit-identical |
| Default-off options absent vs `[]` vs `enable = false`; band absent vs `'7ghz'` | Identical |
| Activity mixture quantile, brute force (two reviewers) | 0 real mismatches |
| About 130 bad-input cases | Error or warn, except RT-33, RT-35, RT-38, RT-39 |
| 2.7 GHz tiers, gain, heights, radii | 65, 62.1484, 62.28, 59.2697 dBm/MHz; 26.2227 dBi; 20 m / 400 m; 25 m / 800 m |
| 2.7 GHz source | 5D/716 not obtained. ECC Report 348 Annex 1 agrees on the antenna rows, 72.28 dBm, and the heights and radii; it lists the channel as 10 MHz only. |
| Mutation check, 39 mutants across two reviewers | 31 caught, 5 missed (RT-41, RT-42, RT-43), 3 equivalent |
| Tests rewritten since fe7af4c | Not weakened beyond the new contract, except T8 (RT-41) |
| Full 361 × 181 grid, `numMc = 2`, subband and gain on | 7.7 s; no NaN |
| Hygiene scan | No secrets or credentials |

## Not run

- **`test_against_pycraf_strict` inside MATLAB:** the Mac's Python can't run pycraf. Equivalence was checked across machines instead.
- **Annex 4.4 to Doc. 5D/716:** not public to the reviewers. It would confirm "10 or 20 MHz" first-hand.
- **Runner with `sectorHalfWidthDeg` above 64°:** would show RT-34 at runner level.
- **Largest grid at `numMc = 1e4`:** about 10 hours with all options on.
- **Independent reproduction of the 2,000-snapshot figure run and the three 7 GHz goldens.**
- **External beam-set and codebook paths with the peak search.**
- **TS 38.214 tables against the specification text.**
- **Reviewer calibration with planted errors.**

## Refuted

25 candidates dropped (7 antenna, 11 runner, 7 tests). They include: pycraf mismatch at exact nulls (both return −Inf); the six-candidate limit dropping a grating lobe (not reproduced in 8,281 steerings per band); extended family exceeding the peak at wide azimuth (not reproduced); integer division elsewhere (none); refrozen goldens hiding an error (the 2.7 GHz golden reproduces independently); the frozen reference not being real pycraf output (regenerates exactly).

## Disposition (fixes on branch `fix/rt-2026-12-02`)

Tests first: `test_redteam_20261202` (one isolated check per finding, hand-worked expected values, brute-force mixture quantiles computed independently of the runner) was committed before the fixes (`318a4c3`). On the unfixed code, 15 of its 18 checks failed with the values reported above. The three that passed are RT-41 to RT-43, which are about missing tests, not wrong code; they were proven by mutation instead (below). All 18 pass after the fixes.

| ID | Disposition |
|---|---|
| RT-32 | Fixed. The `'frame'` activity CDF is now an exact three-part mixture computed by the new `imtAasActivityMixtureQuantile`: `alphaIdle` at `activityOffFloorDbm` (default −Inf), `alphaSweep` at the per-cell sweep level, `alphaUe` on traffic. P50 at the default load is now the idle floor in every cell (was the sweep level). When the frame activity model is on, the SSB time-weighted grid uses the same frame budget, so `timeWeighted.alphaUe` equals `activeFraction`; an explicit legacy `ssb.timeBudget` is kept with a warning. `cellRegion` gains −2 for idle. |
| RT-33 | Fixed. Unknown nested-params fields error (`runR23AasEirpCdfGrid:unknownParamsField`, with a did-you-mean hint) against the union of the 7 GHz and 2.7 GHz default trees; `metadata` stays free-form. Unknown `ssb.timeBudget` fields, frame sub-struct fields, `run_monte_carlo_snapshots` `simConfig` fields, and `run_imt_aas_eirp_monte_carlo` `mcOpts` fields all error. |
| RT-34 | Fixed. At each window size the peak search re-centers and repeats until its best point stops moving (at most 60 repeats). Steering (90°, −6°) now finds 22.6401 dBi (was 22.3429; dense grid 22.6396). Sweep of 429 steerings per array, azimuth ±116°, elevation −40° to 20°: worst miss 1.9e-5 dB (R23 8×16), 2.0e-5 dB (CTIA 1×6), 3.8e-6 dB (2.7 GHz 4×8). Median cost 5 to 11 ms per beam. The header and `CLAUDE.md` state these measured bounds instead of "well below 1e-5 dB" and "never". |
| RT-35 | Fixed. Legacy time-budget fields are validated (counts nonnegative, periods positive, SCS in the 38.211 set, fractions in [0, 1]); frame sub-struct counts and periods are validated, and `trs.mapClass` must be `'sweep'` or `'ue'`. |
| RT-36 | Fixed. All three runners seed with `rng(seed, 'twister')`, and `metadata.rngGenerator = 'twister'`. Default-generator runs are unchanged. |
| RT-37 | Fixed. `eirp_percentile_maps` compares the CDF with a 1e-9 tolerance, and the legacy activity block snaps `Pon` within 1e-9 of 0 to the off atom. Integer percentiles on integer counts are unchanged. |
| RT-38 | Fixed. `weights` without a mode means `'fixed'`; `weights` with `'random'` errors; PRB weighting with `splitSectorPower = false` errors. |
| RT-39 | Fixed. Flags must be logical or 0/1 scalars; `activityOffFloorDbm` must be finite or −Inf; observation elevation outside ±90° errors in `imtAasCompositeGain` and the runner (external beam sets keep their documented gain floor); `csirsPowerOffsetSsDb` must be −3, 0, 3, or 6 dB (TS 38.331 `powerControlOffsetSS`); `deployment.cellRadius_m` and `bsHeight_m` must be finite and positive. |
| RT-40 | Fixed. The extended pattern validates `rho`, `d_H`, `d_V`, `subarray.d_V`, `subarray.downtiltDeg`, `peakGain_dBi`, and the mechanical tilt; `imt2020_composite_pattern` validates `d_H`, `d_V`, and `G_Emax`. |
| RT-41 | Fixed. `test_redteam_20261202` compares the legacy finite-floor and the frame activity maps with an independent brute-force mixture quantile, and checks `timeWeighted.avg_dBm` against its formula. `test_activity_weighted_cdf` T8 does the same for the frame model. |
| RT-42 | Fixed. Known-answer exceedance check: thresholds [2 5 8] on ten 1 dB bins give [0.8 0.5 0.2]. |
| RT-43 | Fixed. Unit checks for the steering-azimuth side (44.5 dB between +30° and −30°), the `rho = 0.8` gain at the steering direction (10·log10(102.6/128) = −0.96063 dB), every `itu_2p7ghz_4x8` preset value, and preset-to-band-params equality. |
| RT-44 | Fixed. Paper line 352 gives 62.69 dBm/MHz and the refreeze commit; README's per-beam 78.3 dBm claims and the activity-model description are corrected; "Part 27 limit" wording is gone from the comments and the plan; the `CLAUDE.md` subband claim is qualified for zero shares. |
| RT-45 | Fixed. The three CRLF files are LF; `test_redteam_20261201` and `test_redteam_20261202` restore the caller's RNG; `verifyR23GoldenReference` tags its temp folder with `tempname`. The old user paths in git history and the public marked draft remain the owner's call. |
| RT-46 | Fixed. The progress window is closed by an `onCleanup`. (Checked statically: no public option makes the loop throw on demand.) |
| RT-47 | Fixed in code, not run live. After a successful pycraf import, a pycraf call error is a FAIL. The k-less fallback for the single-element call is used only when `k = 12`, since pycraf's default is 12. The live gate still can't run on the Mac (pycraf won't build for its Python 3.9). |

### Full suite

`run_all_tests` through `generate_r23_mvp_readiness_report` on MATLAB R2025b Update 4, fresh clone of the branch: 80 tests, 78 pass, 0 fail, 0 error, 2 skip (live pycraf). All four golden references still verify at their 1e-6 dB tolerance, so the peak-search change didn't move them and they weren't refrozen; the 2.7 GHz working-paper figures weren't regenerated for the same reason (their numbers are printed to 0.01 dB).

### Mutation check of the new tests

The nine mutants that survived the suite in this review, plus two aimed at the new fixes, were run against `test_redteam_20261202` alone:

| Mutant | Caught by |
|---|---|
| `Pbelow = Pout` (RT-41) | RT-41 brute force (26.5 dB) |
| `isBelow = false` (RT-41) | RT-41 brute force (16.5 dB) |
| `Pbar = alphaSweep·S + T` (RT-41) | RT-41 time-weighted formula |
| exceedance `'last'` → `'first'` (RT-42) | RT-42 known answer |
| `phi_i = −steerAzDeg` (RT-43) | RT-43 azimuth side |
| 2.7 GHz sub-array tilt 3° → 6° (RT-43) | RT-43 literals and preset-to-band equality |
| `rho` ignored in the array factor (RT-43) | RT-43 `rho` delta |
| peak search single pass per size (RT-34) | RT-34 |
| frame mixture collapsed to one off atom (RT-32) | RT-32a and RT-32c |

All caught. A first attempt at the tilt mutant hit the 7 GHz preset by mistake (same text appears earlier in the file); it was rerun on the 2.7 GHz block.

### Tests changed to the new contract

- `test_activity_weighted_cdf` T8 asserted the old frame behavior (the whole off mass at the sweep level). It now checks the three-part mixture against a brute-force quantile, the region labels, and that one frame budget drives both outputs.
- `test_r23_validation_artifacts` set a top-level `params.numSnapshots` that the runner always ignored; the RT-33 check rejects it, so the dead line was removed (`params.sim.numSnapshots` is the real setting and stays).
