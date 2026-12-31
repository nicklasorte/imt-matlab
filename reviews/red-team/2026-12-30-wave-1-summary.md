# Red team wave 1: summary

- **Date:** 2026-12-30
- **Target:** imt-matlab@`d81dd30`
- **Parts:** 1 (antenna gain), 3 (power and bands), 4 (UE drops and beams), 5 (Monte Carlo statistics)
- **Reviewers:** one independent agent for each part, from the same model family as the author
- **Verdict:** ship with fixes. No critical findings.

## Summary

The default macro runs in all three bands are correct. The problems are in options and overrides: some runs carry the wrong power label, some ignore a setting without saying so, and the micro environments use the wrong minimum UE distance. There are 9 major and 18 minor findings after duplicates are merged.

## Major findings

The coordinator reproduced all nine in MATLAB R2025b, except that the EIRP effect of RT-304 comes from Octave and Python.

| ID | Finding | MATLAB result |
|---|---|---|
| RT-301 | Overriding only conducted power with another preset labels the run as the band default | 90.8 dBm run labeled with the 65 dBm/MHz basis; residual -8.56 dB |
| RT-302 | A nested EIRP of 85 dBm keeps the label of a non-default tier | `plus3db` run at 65 dBm/MHz labeled 68 dBm/MHz |
| RT-303 | A changed channel bandwidth keeps 85 dBm and the 65 dBm/MHz label | 200 MHz run is 61.99 dBm/MHz with no flag |
| RT-304, RT-401 | Micro environments use a 35 m minimum UE distance. Annex 4.4 to Doc. 5D/716 gives 5 m | 35 m; EIRP toward steep downward angles is understated by about 1 to 4 dB at the 99th percentile |
| RT-305 | A 2.7 GHz or 4.9 GHz preset without its band runs under a 7 GHz label | 85 dBm run labeled 8000 MHz, gain 32.2 dBi |
| RT-310 | Edits to the nested antenna fields are dropped without a message | 8 rows and 3° requested; 4 rows and 6° used |
| RT-402 | The runner ignores the coverage range in the nested parameters, but reports it | Same counts as the default run; metadata reports 120° |
| RT-501 | The pointing-weighted map in the panel frame uses horizon angles, so it sits 6° off the EIRP map | Mean pointing elevation stays at -4.65° while the EIRP map moves from -4.60° to +0.39° |
| RT-601 | `'deployment','macroSuburban'` as a name-value pair runs urban geometry under a suburban label | 18 m / 400 m; the same option in a struct gives 20 m / 800 m |

RT-310 came from a calibration review, and RT-601 from the part 4 review. Neither is in the main list of a part report.

## Minor findings

RT-101 to RT-105, RT-306 to RT-309, RT-403 to RT-406, and RT-502 to RT-506. The part reports give the details. MATLAB confirmed RT-101, RT-103, RT-104, RT-105, RT-403, and RT-506. For RT-502, 118 median cells in a 40-draw test were capped at the -60 dBi edge, by up to 21.7 dB. For RT-504, MATLAB shows the rounding problem at 451 of 2,199 edges, all from -67.7 to 9.9 dBm by the reviewer's model; the 60.1 dBm example in the report is specific to Octave.

## Effect on published results

None found. The 2.7 GHz paper uses the default macro settings and quotes the 50th and 95th percentiles, which 2,000 draws support. Its quoted gains are above the -60 dBi edge.

## Calibration

Three separate reviewers each got a copy of part 1, 3, or 5 with three planted errors. They found all 9. The errors were picked to pass the part's tests that run in Octave. At least one is caught by a test in another part.

## Baseline and coverage

- `run_all_tests` in MATLAB on this commit: 83 tests, 81 pass, 0 fail, 2 skip (pycraf).
- The reviewers used GNU Octave and Python, not MATLAB.
- The reviewers planted 48 errors of their own in scratch copies to check the tests. The tests they ran caught 32 and missed 16. Tests outside part 1's list caught 4 of its 6 misses. See RT-102, RT-309, RT-405, and RT-505.
- All four reviewers saw some earlier findings before they finished, usually one-line summaries from a text search. Their reports say so.

## Not checked

- The source of the CTIA panel numbers (90.8 dBm, 58.6 dBm). No document is named.
- The progress window in an interactive session.
