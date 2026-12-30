# Red team review: plan to red team the code in parts

- **Date:** 2026-12-30
- **Target:** `docs/PLAN_red_team_by_part.md`, first draft (13 parts, not published), against commit `fc6fa4c`
- **Reviewer:** independent agent, from the same model family as the author
- **Verdict:** ship with fixes. All findings are addressed in `392ffd5`, except m5, which stays in the plan as a check.
- **Prior review:** none

## Summary

The split, counts, and line table were right. The instructions weren't: several pass conditions would have failed on correct code and buried real findings under false ones. The plan also had no step to regenerate the goldens, figures, and paper after a fix.

## Major findings

All are CONFIRMED.

| ID | Finding | Evidence | Fix in the plan |
|---|---|---|---|
| M1 | `isequal(stats)` always fails, even on two identical runs | `stats` holds `elapsedSeconds` and `opts` | Compare the four result fields and the percentile maps |
| M2 | "N identical beams sum to the sector EIRP within 1e-9 dB" fails on correct code | On a 1° grid, three beams peak at 78.2985 dBm, not 78.3, because the grid misses the beam's peak | Compare N beams with one full-power beam (they match within 1.4e-14 dB) |
| M3 | The calibration reviewer could look up the planted errors | Its prompt linked to the public repo | Use a local copy with no `.git` folder and no mention of calibration, and errors that the tests miss |
| M4 | No step regenerated goldens, figures, or paper numbers after fixes | No such step in the draft | New step after each wave, with owner approval to refreeze |
| M5 | The end-to-end part had no usable target | Goldens hold 20 snapshots; there was no 4.9 GHz reference; the draw order wasn't stated | One 2,000-draw reference run for each band, and the draw order stated |
| M6 | "No bad value runs silently" counted empty values | `getOpt` treats `[]` as "use the default" | The prompt says so and tests it |
| M7 | "Every malformed file stops with an error" can't be met | Metadata is optional, and a swap of two equal-length axes can't be detected | The prompt lists the cases that must stop |
| M8 | The golden check asked for the smallest error that passes, which is zero | Logic | Asks for the largest error that passes |
| M9 | The plan wasn't on `main`, where the prompts point | Draft only | Published in `392ffd5` |

## Minor findings

| ID | Finding | Status | Fix in the plan |
|---|---|---|---|
| m1 | "Exact percentile" wasn't defined | CONFIRMED | Nearest rank |
| m2 | A 7 GHz EIRP override with no band doesn't report the power mismatch, a limit accepted under RT-07 | CONFIRMED | Named as a known limit |
| m3 | The DFT codebook claim was too strong | CONFIRMED | Reworded to match the code |
| m4 | The sign of `comparePercentileMaps` read as reversed | CONFIRMED | A minus B |
| m5 | `comparePercentileMaps` doesn't compare the units of its inputs | CONFIRMED by reading | Kept as a check in part 9; the code gap is open |
| m6 | The 1e-4 dB peak-search limit doesn't hold for 32 x 32 arrays | CONFIRMED | Limited to 16 x 16 |
| m7 | Part 3 didn't own the band and EIRP override lines | CONFIRMED | Lines moved |
| m8 | The memory estimate claim was too broad | CONFIRMED by reading | Reworded |
| m9 | The NumPy draw match fails for seed 0 | Not run in MATLAB | "Nonzero seed" |
| m10 | Parallel parts would compete for one MATLAB | PLAUSIBLE | Run MATLAB jobs one after another |
| m11 | Outside sources weren't gathered first | CONFIRMED | New step |

The reviewer also found the docs part too large, and found no owner for the Word files or the modeling choices. The plan now has 14 parts, and part 13 covers both.

## Checks run

These used GNU Octave or Python, not MATLAB.

| Check | Result |
|---|---|
| Each of 212 `.m` files and 3,817 runner lines has one owner | Pass, before and after the fixes |
| Finding IDs, file names, and test count (83) | Pass |
| Independent gain function, 200 random cases | Within 2.3e-8 dB |
| pycraf 2.1.0, 60 new parameter sets | Within 2.3e-11 dB |
| UE range distribution, 1e6 draws | Maximum gap 0.0007 |
| Python rebuild of two goldens with the right draw order | Maximum within 2.2e-6 dB; percentile files equal |
| Corrected M1 condition, chunked and band `'7ghz'` runs | Equal |

## Not run

- Anything in MATLAB
- TS 38.214, Doc. 5D/716, and Doc. 5D/989 against the code
- Example scripts, entry scripts, and plots
- A second review of the fixed plan

## Refuted

10 candidate findings were dropped.
