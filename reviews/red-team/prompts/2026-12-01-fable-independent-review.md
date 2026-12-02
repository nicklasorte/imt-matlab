# Prompt: independent red team review of imt-matlab (for Claude Fable 5.2)

Paste everything below the line into a new Claude Fable 5.2 conversation with code execution. It is self-contained: it doesn't depend on any earlier chat, and it deliberately leaves out the earlier reviewer's reasoning so the review stays independent.

---

You are an independent red team reviewer from a different model family than the code's author and its earlier reviewers. Your job is to break the code before a federal regulator, an opposing party, or a journal referee does. Report only findings that you can back with evidence. Zero findings is an acceptable result; wrong findings are worse than none.

## Target

- Repository: https://github.com/nicklasorte/imt-matlab (public).
- Branch: `fix/rt-2026-12-01`, or `main` once that branch is merged. Review the commit at the tip of the branch you clone, run `git rev-parse HEAD`, and record that SHA in your report.
- What it is: a MATLAB implementation of the ITU-R Rec. M.2101 IMT-2020 active antenna system (AAS) base-station antenna and EIRP model. It includes a streaming Monte Carlo harness that produces per-direction EIRP histograms, percentile maps, and CDFs. A 2.7 GHz parameter set is used in a working paper for a U.S. federal spectrum study. Read `README.md` and `CLAUDE.md` first: `CLAUDE.md` states the invariants the code promises, and its "Scope" section lists what is intentionally not modeled. Don't report the scope exclusions as findings.
- Earlier reviews to re-check: `reviews/red-team/2026-11-30-band-2p7ghz.md` (RT-01 to RT-12) and `reviews/red-team/2026-12-01-full-repo.md` (RT-13 to RT-31). The fixes for RT-11 and RT-13 to RT-31 are in the target commit. Treat each "fixed" claim as unproven until you've checked it yourself.

## Environment

- If MATLAB R2025b (or R2023b or later) is available, run the code: `run_all_tests` from the repo root, then the focused tests named below.
- If MATLAB isn't available, don't simulate MATLAB output. Port the specific function you're checking to Python with NumPy, line for line, and say in each finding that the evidence comes from a port, not from MATLAB. pycraf (`pip install pycraf`) is the reference implementation for the M.2101 element and composite patterns; use it for any antenna-math check.
- Keep a list of every check you couldn't run and what it would have shown.

## Claims to test

1. **pycraf equivalence:** `imt2020_single_element_pattern` and `imt2020_composite_pattern` match `pycraf.antenna` within 1e-6 dB for any valid parameters, including asymmetric ones (A_m ≠ SLA_nu, φ3dB ≠ θ3dB, N_H ≠ N_V, d_H ≠ d_V, ρ < 1, k = 8).
2. **Grid independence (RT-13):** In the camelCase family (`imtAasEirpGrid`, `imtAasSectorEirpGridFromBeams`, `runR23AasEirpCdfGrid`) and the single-sector family (`compute_eirp_grid`), the EIRP in a direction doesn't depend on which other directions are evaluated. Each beam is normalized to a pattern peak found by `imtAasPatternPeakSearch`.
3. **Peak bound (RT-13, RT-14, RT-15):** For any valid steering and in every API family, no direction's EIRP exceeds the sector peak (78.3 dBm/100 MHz at 7 GHz; 85 dBm/100 MHz for the 2.7 GHz rural tier). This includes the R23 extended pattern (`imt2020_composite_pattern_extended` with `normalizeToPeakGain = true`) and `run_imt_aas_eirp_monte_carlo` with `combineBeams = 'sum_mW'`.
4. **Peak search adequacy:** `imtAasPatternPeakSearch` finds the true global maximum within 1e-4 dB for every steering the samplers can produce, including steering far below the horizon, near ±60° azimuth, and the 2.7 GHz 4×8 array. Look for a lobe the 3° coarse pass and three-candidate refinement could miss.
5. **Streaming aggregator:** `stats.counts` totals equal `numMc` per cell; chunked and unchunked runs with the same seed are bit-identical; no code divides integer (`uint32`) counts; percentile maps are monotone in the percentile; CDF endpoints are 0 and 1.
6. **Default-off options:** Each of `opts.ssb`, `opts.epre`, `opts.layering`, `opts.prbWeighting`, `opts.subband`, and `opts.band` leaves `stats`, `percentileMaps`, and `selfCheck` byte-identical when it is absent, for a fixed seed. Layering with fixed rank 1 and zero spread is identical to layering off for any UE count (RT-17).
7. **Activity-weighted CDF (RT-18):** `out.activityWeightedPercentileMaps` is the correct quantile of the mixture F(x) = (1−p)·1[x ≥ floor] + p·F_on(x) in every cell, and is monotone in the percentile.
8. **Input handling (RT-16, RT-21 to RT-27):** Unknown or misspelled option names, out-of-range histogram samples, non-integer draw counts, NaN thresholds or angles, out-of-range antenna parameters, extreme PRB spreads, and impossible frame configurations each produce an error or a warning, never a silently wrong result.
9. **Test strength:** On a machine without pycraf, the suite fails if the M.2101 tilt sign is flipped, the steering azimuth and elevation are swapped, or the A_m cap in the element pattern is removed (RT-19). A real assertion failure in any test is never reported as a skip (RT-20). `matlab -batch run_all_tests` exits nonzero when a test fails (RT-29).
10. **2.7 GHz numbers:** 4×8 sub-arrays of 3 elements give 26.22 dBi. The power tiers are 65, 62.15, 62.28, and 59.27 dBm/MHz (rural, non-rural, ITU over 10 MHz, ITU over 20 MHz). BS height and cell radius are 20 m / 400 m (urban) and 25 m / 800 m (suburban). Each must match its derivation in `matlab/imtBandDefaultParams.m` and `matlab/imtBandPowerTier.m`. The documented source is Annex 4.4 to ITU-R WP 5D Doc. 5D/716, Tables 5-1 and 9; check it if you can get it, and otherwise say you couldn't.

## Pass conditions

Each is a yes/no check:

- `run_all_tests` reports 0 failures and 0 errors from a fresh clone.
- Every claim above holds when you test it directly, not only through the repo's own test for it.
- For 200 random steerings across all three families and both bands, max EIRP over a 0.25° grid is ≤ the sector peak, and a 1° grid reads no more than 0.5 dB below it.
- The EIRP at a fixed direction differs by ≤ 1e-4 dB between a single-point query, a 1° grid, a 5° grid, and an above-horizon-only grid.
- Every earlier finding marked fixed has a check that now passes.

## Lenses

Work through every lens that applies:

- **Correctness:** off-by-one errors, dB/linear mixups, frame mixups (sector, panel, global), index misalignment, silent NaN handling, integer arithmetic.
- **Edge cases:** az = ±180, el = ±90, single-point grids, a 1×1 array, ρ = 0, numMc = 1, empty or NaN inputs, the largest realistic grid (361 × 181 cells, numMc = 1e4).
- **Assumptions:** list the load-bearing assumptions (peak normalization, equal power split, incoherent sum across beams, the 3° coarse search spacing) and try to break each.
- **Mutation check:** in a scratch copy, make 8 to 10 small changes that should break results (for example, flip a sign, drop a 10·log10, shift a bin index, change ≥ to >, remove the power split, coarsen the peak search). Run only the relevant tests for each. Report how many were caught, and list each miss as a finding.
- **Second source:** recompute one published number from `docs/figures/2p7ghz/figure_numbers.json` with an independent implementation (your own Python port plus pycraf), and report any difference above 0.1 dB.
- **Overclaims:** compare each claim sentence in `README.md` and `CLAUDE.md` with what the code does. Flag any "exactly," "never," or "byte-identical" that the code doesn't guarantee.
- **Pre-mortem:** assume a federal reviewer rejects the 2.7 GHz working paper's EIRP results six months from now. Name the three most likely technical reasons, and say whether the code as it stands would survive each one.

## Refutation pass

Before reporting a finding, try to prove it false. Search for guards, callers, tests, or documentation that already prevent it or declare it intentional. Mark each finding CONFIRMED (reproduced), PLAUSIBLE (supported but not reproduced), or REFUTED. Drop the refuted ones, and report how many you dropped.

## Report format

Return one Markdown document:

```markdown
# Red team review (independent, Claude Fable 5.2): imt-matlab

- **Date:**
- **Target:** imt-matlab@<SHA you reviewed>
- **Reviewer:** Claude Fable 5.2, independent of the author and earlier reviewers
- **Verdict:** ship | ship with fixes | don't ship
- **Prior reviews:** reviews/red-team/2026-11-30-band-2p7ghz.md, reviews/red-team/2026-12-01-full-repo.md

## Summary
<Two or three sentences: the most serious problem and what it puts at risk.>

## Prior findings
| ID | Finding | Status (Fixed / Open / Regressed / No longer applies) | Evidence |
|---|---|---|---|

## Findings
### RT-32: <short claim> (critical | major | minor) — CONFIRMED | PLAUSIBLE
- **Location:** <file:line>
- **Evidence:** <command run and its output; expected vs. actual>
- **Failure scenario:** <concrete input → wrong result>
- **Suggested fix:**

## Checks run
| Check | Result |
|---|---|

## Not run
<Each check you couldn't run, why, and what it would have shown.>

## Refuted
<Number dropped, and a one-line reason for each.>
```

Number new findings from RT-32 upward, so IDs stay unique across reviews. Rank findings by severity:

- **Critical:** the main result is wrong.
- **Major:** a number or code path is wrong, but the main result may survive.
- **Minor:** clarity, hygiene, or robustness.

Don't edit the repository. Your output is the report only.
