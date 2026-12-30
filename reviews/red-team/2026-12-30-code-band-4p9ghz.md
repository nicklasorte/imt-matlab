# Red team review: 4.9 GHz band code

- **Date:** 2026-12-30
- **Target:** `feat/band-4p9ghz`, first build (before the fixes in `b88bd92`)
- **Reviewer:** independent agent, same model family as the drafter
- **Verdict:** don't ship as reviewed. All seven findings are addressed in `b88bd92`.
- **Prior review:** `reviews/red-team/2026-12-30-plan-band-4p9ghz.md` (plan)

## Findings

| ID | Severity | Finding | Fix |
|---|---|---|---|
| C-01 | Major | Test B11 compared text with the wrong case and would fail | Test corrected |
| C-02 | Major | A `conductedPowerDbm` override with `'plus3db'` ran at 85 dBm but was labeled 88 dBm | The tier's EIRP is kept at 4.9 GHz; test B15 |
| C-03 | Major | Nested or scenario `'plus3db'` params with another preset skipped `tierPresetConflict` | The check reads the carried tier; test B9 |
| C-04 | Minor | The `tierPresetConflict` advice didn't work | Message rewritten |
| C-05 | Minor | An empty `powerTier` in `r23ScenarioPreset` started to error | Accepted again; test B10 |
| C-06 | Minor | Tests weaker than the plan | Minimum EIRP, plot title, all snapshot files, seeds, and densities added |
| C-07 | Minor | Stale docs | `CLAUDE.md`, README, and help text updated |

**Recorded change:** an invalid `powerTier` given with 7 GHz or no band now
raises `powerTierRequiresBand` instead of `unknownTier`.

**Also fixed:** C-02 affected the existing 2.7 GHz and 7 GHz options too. With
`powerTier = 'nonrural'` and only `conductedPowerDbm` overridden, a 2.7 GHz
run used 85 dBm instead of 82.15 dBm. The nested sector EIRP is now kept in
every band. Test O10 in `test_runR23AasEirpCdfGrid_band2p7_overrides`.

## Checks run after the fixes

| Check | Result |
|---|---|
| `test_band4p9` in MATLAB R2025b | 15 of 15 checks pass |
| 41 parameter outputs for 7 and 2.7 GHz, before and after | `isequal` |
| Planted errors | 11 of 11 caught, in Octave 8.4 with stand-ins for MATLAB-only functions |
| Code Analyzer | No new messages in the changed files |

## Not checked by the reviewer

- No MATLAB was run.
- The 5D/989 tables weren't available to the reviewer. The drafter read
  Tables 11 and 18 from the document.
