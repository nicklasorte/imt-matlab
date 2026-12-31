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
