# Red team review: plan for the combined 2.7 GHz and 4.4-4.94 GHz working paper

- **Date:** 2027-01-01
- **Target:** `docs/PLAN_combined_working_paper_2p7_4p9.md` at commit `687b008` (code at `af8833f`)
- **Reviewer:** independent agent that didn't see the drafting. It's from the same model family as the drafter, so a person or a different model should also review the plan.
- **Verdict:** ship with fixes. All 16 findings are fixed in the revised plan.
- **Prior review:** none for this plan. `reviews/red-team/2026-12-31-part-13.md` reviewed the current 2.7 GHz paper.

## Summary

The main claim holds: carrier frequency is metadata only, so the two bands give the same EIRP at 65 dBm/MHz for the same seed. The first draft failed on its own checks. Two pass conditions couldn't pass as written, one was circular, the run table didn't supply three figures and one table, and the outline left out the gap between the study power and the ITU power density.

## Findings

Every finding was checked again by the drafter against the cited line, the ITU document, or a MATLAB run before it went in this report.

| ID | Finding | Severity | Status | Evidence | Fix in the plan |
|---|---|---|---|---|---|
| RT-01 | The non-rural offset is −2.8516 dB, not −2.85, so the 1e-9 dB check can't pass | Major | Confirmed | `imtBandPowerTier.m:98` sets `10*log10(1640e3)` = 62.1484 | Condition 4 uses the exact value; the paper prints "−2.85 dB (rounded)" |
| RT-02 | The "no 7 GHz" check fails on "2.7 GHz" and misses "7.125-8.4 GHz", `'7ghz'`, and 78.3 | Major | Confirmed | "2.7 GHz" contains "7 GHz" | Condition 9 uses bounded patterns and a longer list |
| RT-03 | The outline leaves out the study power minus the ITU density, which repeats RT-1301 | Major | Confirmed | 5D/716 Table 9 row 1.13 and Note 6: 2.7 to 5.7 dB at 2.7 GHz; 8.7 to 12.7 dB at 4.4-4.94 GHz; 11.7 to 15.7 dB at 68 dBm/MHz (recomputed) | Section 3 row, summary sentence, condition 11 |
| RT-04 | The gain step cites code that the runner doesn't execute, and three steps are missing | Major | Confirmed | `imtAasEirpGrid.m:77` calls `imtAasGainFromPrep`; the frame rotation is at `imtAasGainPrep.m:75-77`; the peak search is at `imtAasEirpGrid.m:91-100` | The walkthrough has 12 steps and names the code that runs |
| RT-05 | The run table doesn't supply Figures 9 and 10, the gain map in the global frame, or the effect sizes in section 9; three runs aren't needed | Major | Confirmed | `Graphics_Ideas.md:114, 196`; `opts.subband` doesn't change `stats` | New run table (R1 to R7, S1 to S4) |
| RT-06 | "All EIRP in dBm/MHz" invites two wrong readings: the main map is 4.77 dB low for a narrowband receiver, and the files hold dBm per 100 MHz | Major | Confirmed | `figure_numbers.json`: `sectorEirpDbm` 85 | "Section 8 content": unit rule and receiver-bandwidth rule |
| RT-07 | The trace check compares a formula with itself, and a trace that calls the runner's functions passes by construction | Major | Confirmed | `imtAasSectorEirpGridFromBeams.m:262`; `imtAasSampleUePositions.m:90` calls `rng(seed)` with no generator | Condition 5: reference gain path against the fast path, and `rng(34, 'twister')` |
| RT-08 | "No typed results" covers three sections and has no rule for inputs | Major | Confirmed | Plan text | Condition 2 covers the whole template, with an allow-list |
| RT-09 | The repo is public, so a push of the paper is a release before the owner's review | Major | Confirmed | Plan order of work | Decision 9 and a new order of work. The owner decides |
| RT-10 | A checksum of a `.mat` file can't confirm a rerun | Major | Confirmed | MATLAB: two saves of the same data gave different SHA-256 values | The repo keeps a checksum of the content |
| RT-11 | The sharing-analysis section lacks three sectors, the meaning of a percentile, and dependence between cells; no map of the earlier findings | Major | Confirmed | Plan outline | "Section 8 content" and "Earlier findings" |
| RT-12 | Style rules with no checker, a script with no scope, and a "-ing" rule that the subject can't meet | Major | Confirmed (STE dictionary details are plausible, not checked) | Plan "Style" | Rulings table, script scope, two word lists, signed checklist, condition 12 |
| RT-13 | Two conditions name tools that the plan doesn't define | Minor | Confirmed | `git ls-files` | `tools/check_docx.py`, `reference.docx`, and the scan are named |
| RT-14 | Snapshot 1 of seed 34 has no beam near the three reference cells | Minor | Confirmed | MATLAB: UEs at −55.4°, 33.6°, and −48.9°; the cells read 30.5, 44.9, and 23.0 dBm/MHz | A fourth cell at azimuth 34°, elevation −10° (60.1 dBm/MHz) |
| RT-15 | Two default fields don't match the ITU table of the band; the risk named the wrong examples | Minor | Confirmed | 5D/716 Table 5-2: UE gain −3 dBi for 1-3 GHz; the code has −4 dBi. Neither field changes the EIRP | Risk 2 and condition 10 |
| RT-16 | Smaller points: the test count is 94 now, B6 is a 40-snapshot check, and three conditions lacked a tolerance or a region | Minor | Confirmed | `reports/r23_mvp_readiness_report.md`; `test_band4p9.m` | Summary, conditions 3, 6, 8, and 14 |

## Opposing filer and hardest questions

**Strongest rebuttal:** The maps show an input, not a finding. The paper sets 65 dBm/MHz, the rural-county value of a rule that doesn't apply to these bands, in urban cells. The ITU table that supplies the antenna gives 2.7 to 12.7 dB less. Every beam keeps full EIRP at all scan angles. The second band wasn't analyzed: its numbers are copies.

**What survives:** the antenna and deployment values, the band identity as a statement about the model, the power offsets, the power limit and count checks, and the sampling-error statement. **What needs the fixes:** any reading of the map as typical or as a bound, and the 4.4-4.94 GHz result as independent work.

| Question | Answered by the revised plan |
|---|---|
| Why is the rural power value used in an urban cell, and how far is it above the ITU density? | Yes: summary, section 3, condition 11. The choice itself is the owner's |
| Is a percentile a percent of time, and how do the TDD and load factors enter? | Yes: "Section 8 content" |
| Who checked the 4 × 8 pattern independently? | Yes: section 10 must say that no one did |
| How do I get a three-sector site, or many sites, from this map? | Yes: "Section 8 content" |
| What was computed for 4.4-4.94 GHz, and what covers 4 800-4 940 MHz? | Yes: runs R2 and R4, and the note in section 3 |

## Checks run

| Check | Result |
|---|---|
| Every cited file and line read at `af8833f` | Done; four line references corrected |
| Seeding and draw order in the runner | The trace is feasible; frames and the sub-band output use no draws |
| Numbers recomputed (60.2288, 62.1484, 2.8516, the ITU gaps) | Match |
| Snapshot 1 of seed 34 rebuilt in Python, then in MATLAB | Match |
| 5D/716 Annex 4.4 tables compared with the code values | Match, except the two fields in RT-15 |
| MAT-file checksum of two saves of the same data | Different, as the reviewer expected |

## Not run

- The reviewer had no MATLAB or Octave, so it ran no test and no model run. The drafter ran the two MATLAB checks above.
- Doc. 5D/989 wasn't available to the reviewer. The 4.4-4.94 GHz antenna and deployment rows were checked against 5D/716 only.
- The reviewer wasn't calibrated with planted errors.
- The STE100 dictionary status of single words.

## Refuted

The reviewer dropped six candidate findings in its own refutation pass. The drafter dropped none.
