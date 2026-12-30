# Red team review: 4.9 GHz band plan

- **Date:** 2026-12-30
- **Target:** `docs/PLAN_4p9GHz_band_option.md`, first draft, against commit `0a9372e`
- **Reviewer:** independent agent, same model family as the drafter
- **Verdict:** ship with fixes. All confirmed findings are fixed in the plan.
- **Prior review:** none for this plan

## Summary

The approach is sound: a parameter set with no new antenna math. The main risk
was a +3 dB run that has the right EIRP but is labeled as a user override,
which the first draft's checks could have missed.

## Findings

Each was checked again against the code or the source before the fix.

| ID | Severity | Finding | Status | Fix in the plan |
|---|---|---|---|---|
| P-01 | Major | A +3 dB run could be stamped as a user override and still pass | CONFIRMED (runner:2883 forwards the tier only for 2.7 GHz) | Pass conditions 7 and 11 |
| P-02 | Major | Label check skipped the assumptions table and snapshot | CONFIRMED | Pass condition 8 |
| P-03 | Major | "Before and after" check had no saved baseline | CONFIRMED | Pass condition 1 |
| P-04 | Minor | Error identifiers and check order weren't stated | CONFIRMED | Pass condition 9 |
| P-05 | Minor | Citation ran past the end of a 189-line file | CONFIRMED | 97-188 |
| P-06 | Minor | ITU density gap used a table with no reference bandwidth | CONFIRMED (5D/716 Table 9 Note 6 supplies it) | 8.7 to 12.7 dB |
| P-07 | Minor | Output is per 100 MHz channel, not for the whole band | CONFIRMED | Goal and channel row |
| P-08 | Minor | "Exactly 3 dB" didn't cover percentile maps | CONFIRMED | Summary and pass condition 4 |
| P-09 | Minor | Another preset silently drops the +3 dB | CONFIRMED | New error `tierPresetConflict` |
| P-10 | Minor | Wrong ITU document number | CONFIRMED (it's 5D/989) | S1 corrected |

## Checks run

| Check | Result |
|---|---|
| Numbers recomputed | Pass |
| File and line citations | One wrong, fixed |
| Search for 2.7 GHz special cases | No file missing from the plan |
| Frequency never enters the EIRP | Pass, by code trace |
| Test count (81 today, 82 after) | Pass |

## Not run

- No MATLAB simulation. The claim that the 2.7 and 4.9 GHz results are
  identical rests on a code trace. Pass condition 3 tests it.
- No planted-error calibration of the reviewer.

## Refuted

Three candidate findings were dropped.
