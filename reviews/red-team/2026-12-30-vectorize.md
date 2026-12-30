# Red team review: faster Monte Carlo loop

- **Date:** 2026-12-30
- **Target:** `feat/band-4p9ghz`, commits `d8d3f78` and `ca009be`, compared with `40c4305`
- **Reviewer:** independent agent, same model family as the drafter
- **Verdict:** ship with fixes. All four findings are fixed.

## Findings

| ID | Severity | Finding | Fix |
|---|---|---|---|
| V-01 | Medium | A NaN in an unused parameter stopped the run with a false mismatch error | `isequaln`; test V6 |
| V-02 | Low | A malformed `externalBeamset` fell back to the analytic pattern without an error | Shared `imtAasResolveExternalBeamset`; test V8 |
| V-03 | Low | The histogram size check skipped the bin dimension | Checked; test V5 |
| V-04 | Medium | `test_gain_prep` missed several planted errors | V1 widened, V7 and V8 added; 10 of 10 planted errors caught |

## Evidence

- **Same results:** in MATLAB R2025b, histogram counts and percentile maps are
  identical to the old code for three configurations. Maximum EIRP differs by
  at most 3e-13 dB and minimum EIRP by at most 2e-10 dB.
- **Same gain:** 3,888 cases against the direct sum in Octave 8.4, worst
  difference 2.7e-14 of the pattern peak.
- **Time per draw** (fastest of three runs each, no progress window, on a
  heavily loaded Mac, so treat the ratios as approximate):

| Configuration | Before | After | Ratio |
|---|---|---|---|
| 7 GHz, 181 x 181 grid | 887 ms | 141 ms | 6.3 |
| 2.7 GHz, 181 x 181 grid | 629 ms | 105 ms | 6.0 |
| 2.7 GHz, 25 x 16 grid | 127 ms | 54 ms | 2.3 |

- Under `matlab -batch`, a run also skips the progress window, which took
  2 to 5 seconds to open.

## Not tested

The interactive progress window.
