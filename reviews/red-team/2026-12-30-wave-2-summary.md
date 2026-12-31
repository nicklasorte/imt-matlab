# Red team wave 2: summary

- **Date:** 2026-12-30
- **Target:** imt-matlab@`43345df`
- **Parts:** 2 (reference patterns), 6 (inputs and options), 7 (layering, PRB weighting, UE count), 8 (SSB, activity, EPRE, sub-band), 9 (external beams, codebooks, comparison)
- **Reviewers:** one independent agent for each part, from the same model family as the author
- **Verdict:** ship with fixes. No critical findings.

## Summary

The default runs and the antenna math are correct. The problems are in optional outputs and in inputs that are ignored without a message. The SSB, activity, and per-RE outputs need model fixes before anyone quotes them. The external beam loader needs input checks before it reads a new file. There are 19 major and 42 minor findings.

## Major findings

The coordinator reproduced all 19 in MATLAB R2025b. MATLAB draws different random numbers than Octave, so some values differ from the part reports.

| ID | Finding | MATLAB result |
|---|---|---|
| RT-201 | 3-D angle arrays give wrong gain in the M.2101 pattern | 14.25 dBi instead of 6.34 dBi. No caller in the repo passes 3-D arrays |
| RT-602 | Editing the environment in the nested parameters changes the label, not the geometry | Labeled suburban; same counts as urban, at 18 m / 400 m |
| RT-603 | An incomplete or misspelled `params` struct is ignored | A 50 dBm request runs at 78.3 dBm |
| RT-604 | The sector half-width isn't checked | -60, `'60'`, `[60 90 120]`, -1, and 400 all run; the highest cell ranges from 53.0 to 75.8 dBm, against 70.8 dBm |
| RT-605 | The metadata file omits the optional layers that ran | Five layer flags missing; activity fraction 0.150 in the file, 0.141 in the run |
| RT-606 | `splitSectorPower = false` ends in a false power error | Four of four seeds stop at 150 draws. No wrong number is returned |
| RT-607 | The returned parameters don't hold flat overrides | Run used 10 UEs; returned parameters say 3 |
| RT-608 | Parts of the SSB time budget are ignored | A misspelled field gives an activity share of 0.141 instead of 0.401 |
| RT-609 | An option that needs another option is ignored | A missing external beam file runs as the ideal pattern |
| RT-701 | Per-layer power ignores PRB weighting | Reported 70.5 dBm for every layer; true range 69.3 to 74.0 dBm |
| RT-801 | The "per-RE worst case" assumes the 1/N power split | Low by 1.8 to 4.8 dB, median 4.7 dB |
| RT-802 | Each SSB beam gets the power of the full 100 MHz channel | Time average high by up to 3.4 dB; median 2.0 dB at and above the horizon |
| RT-803 | The frame-model percentiles average the sweep over all beams | 99th percentile 69.2 dBm where one beam gives 78.2 dBm |
| RT-804 | The PT-RS boost for one layer is applied to all layers | 6 dB high with four layers |
| RT-805 | The default budget has one SIB1 message for eight SSB beams | With eight messages, the time average rises by up to 4.0 dB |
| RT-901 | A UE outside the external file's angles gets beam 1 at full power | Confirmed with a ±45° file |
| RT-902 | The external loader accepts axes in the wrong convention | Azimuth 0 to 359, polar elevation, and radians all run; the highest mean cell is 75.2, 46.1, and 45.2 dBm, against 68.0 dBm |
| RT-903 | Tilt in the external file's metadata is ignored | Beam 6° low; gain at the UE 14.2 dBi instead of 32.2 dBi |
| RT-904 | `comparePercentileMaps` reports a unit difference as a power difference | dBm/100 MHz against dBm/MHz reads as a 20 dB difference |

RT-801 and RT-804 have opposite signs, so one can hide the other. RT-802 and RT-805 also partly cancel. Fix each pair together.

## Minor findings

RT-202 to RT-209, RT-610 to RT-618, RT-702 to RT-709, RT-806 to RT-813, and RT-905 to RT-913. The part reports give the details. RT-807 overlaps RT-608, and the late stop in RT-702 is RT-606.

MATLAB confirmed RT-205, RT-206, RT-612, RT-706, RT-808 (negative control symbols), RT-810 (layers counted as UEs), and RT-905. Two needed MATLAB to settle:

- **RT-611:** In MATLAB, `enable = 'false'` and vectors stop with a generic error. The numbers -1 and 0.2 do turn the layer on.
- **RT-709:** Confirmed for PRB weighting and for layer spread, which the reviewer couldn't test. With the same seed, a layer that has no physical effect still changes the percentile maps by 1 to 3 dB at 300 draws. Same-seed difference maps therefore contain sampling noise.

The other minor findings rest on the reviewers' Octave or Python runs, or on the specification text.

## What held up

- The M.2101 functions match pycraf within 2.6e-10 dB on 200 new parameter sets.
- The frozen pycraf reference regenerates exactly.
- The extended pattern stays within 2.6e-5 dB of its stated peak for 100 random steerings.
- Every power offset in the code matches the tables in TS 38.214 V19.2.0, Clause 4.1.
- The downlink symbol count matches a hand count exactly.
- Layering, PRB weighting, and variable UE count conserve total power on every draw.
- No option changes the main results when it's off. The SSB, activity, EPRE, and sub-band options don't change them when they're on.

## Effect on published results

None found. The 2.7 GHz paper uses the baseline and the sub-band peak identity, and both hold. It leaves the SSB, EPRE, and layering options off.

## Baseline and coverage

- `run_all_tests` in MATLAB on the code of this commit: 84 tests, 82 pass, 0 fail, 2 skip (pycraf).
- The reviewers planted 56 errors in scratch copies. The tests in their own parts caught 19 and missed 37. Tests in other parts catch at least two of the misses. See RT-202, RT-203, RT-618, RT-703, RT-813, and RT-913.
- The plan requires calibration only for wave 1, so these reviewers weren't calibrated.

## Not checked

- The live pycraf gate through MATLAB. The same functions were compared with pycraf through Octave.
- A delivered 7 GHz external beam file. The tests used synthetic files.
- External beams combined with SSB, layering, PRB weighting, or sub-band options.

## Disposition (branch `fix/wave-2`)

Tests came first for each part: `test_redteam_w2_part02`, `_part06`, `_part07`, `_part08`, and `_part09` were committed, and failed, before the code changed. All 61 findings are addressed.

| Findings | Fix |
|---|---|
| RT-201 to RT-209 | 3-D angle arrays work. Missing spacing or peak gain is an error. `imt_r23_aas_eirp_grid` returns total EIRP and scales the per-100 MHz value. The extended pattern has a frozen pycraf reference |
| RT-602 to RT-604, RT-608 to RT-616 | A label without its geometry, an incomplete `params`, a bad half-width, a bad flag, a misspelled or mixed time budget, and a beam file without its mode are errors. Options and nested parameters without effect warn |
| RT-605 | The metadata file is written from the final metadata |
| RT-606 | With no power split, the self-check limit is the sum of the beams |
| RT-607 | `out.nestedParams` holds the values that ran, and repeats the run |
| RT-701 to RT-709 | Per-layer power follows PRB weighting. Layering and PRB weighting have their own random streams, so comparisons at the same seed are paired |
| RT-801, RT-804 | The per-RE envelope uses one beam at full power density. The PT-RS boost is taken over all layers |
| RT-802, RT-805 | Each sweep signal has the power of its own bandwidth. SIB1 is counted in each SSB beam, every 20 ms |
| RT-803, RT-809 | Activity percentiles use one level for each sweep beam and signal, and are exact for any floor |
| RT-806 to RT-808, RT-810 to RT-813 | The consistency check uses the budget that ran. Frame values are checked. The sub-band limit counts UEs and uses the smallest share. Labels, clauses, and tests are corrected |
| RT-901 to RT-913 | The loader checks axes, frame, tilt, and geometry. Steering outside the file is an error. The comparison checks units and frame |
| RT-617, RT-618 | The help lists every option, and tests check it against the code |

### Results that change

Default runs don't change. These optional outputs do:

- `timeWeighted.avg_dBm` and `peak_dBm`, and frame activity percentiles. With the default frame, the time share of the sweep goes from 0.097 to 0.247, but its power-weighted share is 0.037.
- `epre.perRePeakEnvelope_dBm`: up to 10 log10(N) higher.
- Runs with layering or PRB weighting: different random draws for the same seed.

### Review of the fixes

A fresh reviewer found 2 major and 4 minor problems in the first version, and planted 13 errors, of which the tests caught 8. All 6 problems are fixed, and all 5 missed errors now have a test.

- **Major:** The default SIB1 count followed the SSB period, so a 5 ms period stopped with an error. TS 38.331 repeats SIB1 every 20 ms for multiplexing pattern 1.
- **Major:** An explicit EIRP was lost when returned parameters ran again with the same geometry preset. The preset's 90.8 dBm replaced 70 dBm.

The reviewer is from the same model family as the author. It confirmed that the main results don't change (13 configurations), and that the activity percentiles match a brute-force sort.

### Results in MATLAB R2025b

- `run_all_tests` on `5197a65`: 90 tests, 88 pass, 0 fail, 2 skip (pycraf).
- Runs before and after the fixes: 14 of 14 cases have identical counts, sums, minimums, maximums, percentiles, and metadata.
- Run time is unchanged for the default, layering, PRB, and EPRE runs. The SSB run with the frame activity model went from 0.17 s to 0.20 s on a small grid.

### Still open

- **SIB1 and common PDCCH bandwidth:** 48 resource blocks is a study assumption.
- **Sparse downlink patterns:** One SIB1 message in each SSB beam doesn't fit in some of them. The run stops, and the message names the setting.
