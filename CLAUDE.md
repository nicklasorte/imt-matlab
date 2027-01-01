# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

MATLAB implementation of the ITU-R Rec. M.2101-0 IMT-2020 Active-Antenna-System
(AAS) base-station antenna / EIRP model, plus a streaming Monte Carlo harness
for per-direction EIRP statistics. The math is a clean-room port of
`pycraf.antenna.imt` — no pycraf source is copied. There is no build step;
everything is plain MATLAB functions in `matlab/`.

## Common commands

```matlab
% from the repo root, in MATLAB:
run_all_tests                                  % full suite, prints per-test summary

% individual tests (after addpath('matlab'))
test_against_pycraf_strict                     % <-- regression gate, see below
test_aas_monte_carlo_eirp
test_export_eirp_percentile_table
test_ue_sector_sampler
test_runtime_scaling_controls
test_r23_aas_defaults
test_r23_extended_aas_eirp
test_imtAasEirpGrid
test_imtAasValidationExport
test_runR23AasEirpCdfGrid
test_single_sector_eirp_mvp

% demos
demo_aas_monte_carlo_eirp
demo_r23_aas_eirp_grid
demo_export_eirp_percentile_table
run_single_sector_eirp_demo
% from examples/
runAasEirpGridExample
runAasEirpValidationExport
runSingleSectorEirpDemoExample
```

`run_all_tests.m` adds `matlab/` to the path automatically; individual scripts
need `addpath('matlab')` first when run from the repo root. Skipped tests do
not fail the suite (pycraf tests skip cleanly when Python/pycraf is missing or a pycraf call errors;
set `IMT_REQUIRE_PYCRAF=1` to make that skip a failure). Called with no
output argument (`matlab -batch run_all_tests`), a failing suite ends in
`error('run_all_tests:failed', ...)`, so the process exits nonzero.

## The pycraf strict equivalence gate

`test_against_pycraf_strict` is the authoritative regression gate: it compares
`imt2020_single_element_pattern.m` and `imt2020_composite_pattern.m` against
`pycraf.antenna` on a fixed (az, el) grid plus 3 fixed and 50 seeded-random
beam pointings, with **`max abs error <= 1e-6 dB`**.

**Any change to the antenna math (single-element pattern, composite array
factor, angle conventions, `k` / `rho` handling) MUST keep this test passing.**
Run it in an environment where pycraf is installed
(`pip install pycraf`, then `pyenv('Version', '/path/to/python')` once in
MATLAB) before merging changes to those two files. The strict gate's pass
rule is the contract for the simple M.2101 path; the R23 extended path is
explicitly *not* bit-equivalent to pycraf. It matches pycraf's extended
pattern at `rho = 1` (`test_redteam_w2_part02`, frozen reference). Below 1 it
differs on purpose: `rho` applies to the array of sub-arrays, not inside a
passively fed sub-array (RT-208). The strict gate's config is
deliberately asymmetric (A_m ≠ SLA_nu, φ ≠ θ, N_H ≠ N_V, d_H ≠ d_V, ρ < 1,
k = 8). `test_imt2020_pycraf_frozen_reference` compares the same two
functions with pycraf 2.1.0 output frozen in
`references/pycraf/imt2020_pycraf_reference.mat`; it needs no Python and
never skips, so the M.2101 path is checked on every machine.
`references/pycraf/make_pycraf_references.py` regenerates and checks both
frozen files.

## Three parallel APIs — pick the right one

All three APIs implement the same R23 7.125-8.4 GHz macro reference
(peak 78.3 dBm / 100 MHz = 46.1 dBm txPower + 32.2 dBi peak gain), but
live in different naming conventions and serve different purposes:

| API | Naming | Entry points | Purpose |
| --- | --- | --- | --- |
| Original / Monte Carlo | `imt2020_*`, `imt_aas_*`, `imt_r23_aas_*` (snake_case) | `imt_aas_bs_eirp`, `run_imt_aas_eirp_monte_carlo`, `imt_r23_aas_eirp_grid` | Streaming Monte Carlo, percentile/exceedance maps |
| AAS-01/AAS-02 export | `imtAas*` (camelCase) | `imtAasEirpGrid`, `imtAasCompositeGain`, `imtAasDefaultParams`, `imtAasExportEirpGridCsv`, `runR23AasEirpCdfGrid` | Deterministic per-(az,el) EIRP grid + streaming CDF-grid runner |
| R23 single-sector MVP (AAS-01 BS-driven) | snake_case (`get_default_bs`, `compute_eirp_grid`, ...) | `get_default_bs`, `run_single_sector_eirp_demo`, `run_monte_carlo_snapshots`, `compute_cdf_per_grid_point` | BS-input-driven 1-site / 1-sector / N-UE EIRP CDF MVP |

The Monte Carlo runner dispatches on `cfg.patternModel` (`'m2101'` vs
`'r23_extended_aas'`) via `imt_aas_bs_eirp.m`. Don't conflate
`imt_r23_aas_defaults()` (snake_case, returns the full Monte Carlo cfg with
`patternModel`) with `imtAasDefaultParams()` (camelCase, returns the params
struct used by the `imtAas*` deterministic-grid functions). The R23
single-sector MVP wraps `imtAasDefaultParams()` via `get_r23_aas_params()`
and reuses the `imtAas*` antenna primitives - it does not introduce a
fourth set of antenna math.

When extending: prefer adding to whichever family already owns the function
you're calling. Cross-family changes are easy to make accidentally
inconsistent.

## Streaming-only invariant (Monte Carlo / runR23AasEirpCdfGrid path)

The streaming Monte Carlo path (`run_imt_aas_eirp_monte_carlo`,
`runR23AasEirpCdfGrid`) **never materializes the per-draw `Naz x Nel x
numMc` EIRP cube**. `update_eirp_histograms` keeps a fixed-size
aggregator only:

- `stats.counts` — `Naz x Nel x Nbin uint32` histogram
- `stats.sum_lin_mW` — running linear-mW sum (the linear-mW mean is the
  correct "average power" estimator; do not average dBm)
- `stats.min_dBm`, `stats.max_dBm` — running per-cell extrema

Downstream consumers (`eirp_percentile_maps`, `eirp_cdf_at_angle`,
`eirp_exceedance_maps`, `export_eirp_percentile_table`) all operate on
this aggregator. **Do not add code paths that reconstruct the raw EIRP
cube** in the streaming path — for the default 65,341-cell grid with
`numMc = 1e4` the cube would be ~4.9 GiB (5.2 GB). Use `estimate_aas_mc_memory`
to size structures before allocating.

Chunking is bit-exact: chunked and unchunked runs with the same seed produce
identical `counts / sum_lin_mW / min_dBm / max_dBm`
(`test_runtime_scaling_controls` enforces this). New code that changes the
RNG sequence, loop order, or aggregator update must preserve that property.

The R23 single-sector MVP (`run_monte_carlo_snapshots` /
`compute_cdf_per_grid_point`) intentionally returns the full
`Naz x Nel x numSnapshots` EIRP cube because the AAS-01 contract is
explicit about exposing `EIRP(grid_point, snapshot)`. Defaults are kept
modest (37 x 9 x 100 ~= 33k doubles); for large grids prefer the
streaming `runR23AasEirpCdfGrid` runner.

**Fast gain path.** `imtAasGainPrep` holds everything about the pattern that
doesn't depend on the beam (tilted angles, element pattern, sub-array factor,
row and column phase vectors); `imtAasGainFromPrep` forms one beam with two
matrix-vector products. The runner builds `imtAasBeamGridPrep` once per run
and passes it as `opts.beamPrep`. `imtAasArrayFactor` keeps the direct
`N_H x N_V` sum as the independent reference: **change the antenna math in
both places**, and keep `test_gain_prep` passing. Evaluate beams one at a
time (matrix-vector), so a beam's result doesn't depend on how many beams
share the draw. `update_eirp_histograms` increments counts by linear index;
don't bring back an `accumarray` over the whole histogram. Under
`matlab -batch` the runner opens no progress window.

## SSB broadcast sweep option (`opts.ssb`) — never touches the traffic stats

`runR23AasEirpCdfGrid` has an optional, **default-off** SSB broadcast
sweep + 3GPP-time-weighted EIRP layer driven entirely by the nested
`opts.ssb` struct. It is implemented by three new one-function-per-file
modules that reuse the existing antenna engine
(`imtAasSectorEirpGridFromBeams`) — no new antenna math, no Phased Array /
5G Toolbox dependency:

- `imtAasDlFrameTimeBudget.m` — counts TS 38.214 DL OFDM symbols/sec and
  collapses them onto two spatial classes (`sweep`: SSB+SIB1+CSS-PDCCH+TRS;
  `ue`: PDSCH+USS-PDCCH+per-UE CSI-RS), returning `alphaSweep` / `alphaUe`
  / `alphaIdle`.
- `imtAasTimeWeightedGrid.m` — `Pbar = alphaSweepPower*S + alphaUe*T`
  (linear), with `avg_dBm` (time-average) and `peak_dBm` (worst-case
  envelope of `stats.max_dBm` and the scaled `ssb.envelope_dBm`, NOT a power
  sum). A sweep signal has the power of its own bandwidth at the traffic's
  power density (SSB: 7.2 of 100 MHz, RT-802). `out.ssb` itself stays at the
  full sector EIRP, which is a density, not a channel power.
- `imtAasCheckTimeBudget.m` — errors on unknown, mixed, or non-struct budgets.
- `imtAasSsbOption.m` — builds the sweep tiers and drives the two above.

**Hard invariant: `opts.ssb` never mutates `stats` or `percentileMaps`.**
The sweep runs *after* the streaming aggregator and the power self-check,
attaches only to NEW output fields (`out.ssb`, `out.timeWeighted`,
`out.metadata.includesSsbSweep` / `.ssbConfig`), and uses deterministic
(non-random) sweep beams. When `opts.ssb` is absent/`[]`, the traffic
`stats` / `percentileMaps` / self-check are byte-identical to before for a
fixed seed (`test_runR23AasEirpCdfGrid_ssb` enforces this). The traffic
`stats` struct — including `stats.max_dBm` — is READ-ONLY to this path.
This is a broadcast duty-cycle model, distinct from the per-UE PMI
codebook selection in `opts.beamSelection = 'codebook'`.

## Per-RE EPRE option (`opts.epre`) — separate per-RE density, never the baseline

`runR23AasEirpCdfGrid` has an optional, **default-off** per-RE EPRE-offset
layer driven by the nested `opts.epre` struct. It applies the 3GPP **TS
38.214 V19.2.0 Clause 4.1** downlink per-resource-element EPRE offsets —
DM-RS power boost (Table 4.1-1), optional PT-RS power boost (Tables 4.1-2 /
4.1-2A), and the CSI-RS-vs-SSB `powerControlOffsetSS` — implemented by two
one-function-per-file modules with no new antenna math:

- `imtAasEpreOffsets.m` — pure, deterministic Clause 4.1 table lookup
  returning `dmrsBoostDb`, `ptrsBoostDb`, `csirsOffsetDb`,
  `hottestBoostDb = max(dmrsBoostDb, ptrsBoostOverTotalDb)`, plus a resolved
  config and `specReference`. The PT-RS boost is per layer; over all layers
  it's `ptrsBoostDb - 10*log10(pdschLayers)`, close to 0 dB (RT-804). No antenna math, no RNG.
- `imtAasApplyEpreEnvelope.m` — reads a **full-density** aggregator (the
  sub-band one, in dBm per channel width; the runner accumulates it when
  `opts.epre` or `opts.subband` is on) and returns the per-RE worst-case
  envelope, its `max_dBm + hottestBoostDb`. Don't pass the traffic `stats`:
  their 1/N split made the result up to 10·log10(N) too low (RT-801). Optional
  per-RE-envelope percentile maps (computed on a COPY whose bin
  edges are shifted by `hottestBoostDb`), and a CSI-RS-class envelope when a
  sweep envelope is supplied.

**Hard invariant: `opts.epre` never mutates `stats`, `percentileMaps`,
`selfCheck`, or the `opts.ssb` outputs.** DM-RS / PT-RS boosts are
**power-conserving over a slot and over the channel bandwidth**: they do
**NOT** raise the band-integrated EIRP in dBm/100 MHz and are deliberately
kept off the band-integrated CDF and out of the band-integrated sector-peak
self-check. The layer runs *after* the streaming aggregator, the power
self-check, and the SSB sweep, and attaches only NEW fields (`out.epre`,
`out.metadata.includesEpre` / `.epreConfig`). When `opts.epre` is
absent/`[]`, `out.epre = []` and every existing output is byte-identical to
before for a fixed seed (`test_runR23AasEirpCdfGrid_epre` enforces this).

The **ITU band-integrated result (78.3 dBm/100 MHz sector EIRP) is and
remains the baseline.** `out.epre.perRePeakEnvelope_dBm` is a **separate**
per-RE EIRP **density** worst case: it is **NOT additive with the
band-integrated dBm/MHz CDF**, it is **allowed to exceed** the 78.3 dBm
band-integrated sector peak by design, and it is **not** clamped to it nor
fed into the band-integrated self-check. This is distinct from the
`opts.ssb` broadcast duty-cycle model and the `opts.beamSelection` codebook
path.

## Rank / MU-MIMO layering option (`opts.layering`) — reshapes the CDF; ITU rank-1 is the baseline

`runR23AasEirpCdfGrid` has an optional, **default-off** rank / MU-MIMO
layering layer driven by the nested `opts.layering` struct. It replaces the
implicit "N beams = N rank-1 UEs, each at `sectorEirp − 10·log10(N)`"
assumption with a **rank / MU-MIMO layering** model consistent with the
3GPP **TS 38.214 V19.2.0** framework (Clause 5.1.1.1 transmission scheme 1,
up to 8 layers for one UE; Clause 5.1.6.2 DM-RS port bound; Clause
5.2.2.5.1 RI/rank reporting; Clause 5.2.2.2.x PMI codebook / CSI-RS port
bound). Implemented by one new one-function-per-file module that reuses the
existing antenna engine — **no new antenna math**:

- `imtAasExpandUeLayers.m` — expands the N-UE beam set from
  `imtAasGenerateBeamSet` into an `L = Σ r_u` layer beam set. Each UE is
  served with a rank `r_u` (1 to 8, fixed or drawn from a rank PMF); `L` is capped
  at `maxTotalLayers` (default 8, a study assumption, not a 3GPP limit) via a `greedy` clip rule that never takes
  a UE below rank 1 (when N alone exceeds the cap, every UE keeps rank 1,
  `L = N`, and `out.layering.ueCountExceedsMaxLayersDraws` counts the draws,
  with a warning); the `r_u > 1`
  layers sit in a small Gaussian angular cone (`layerSpreadDeg`, default
  2°) around the UE direction, clamped to the steering envelope via
  `imtAasApplyBeamLimits`. The per-layer power split
  (`sectorEirp − 10·log10(L)`) and the **incoherent linear-mW** sum fall out
  automatically in `imtAasSectorEirpGridFromBeams` from `numel(steerAzDeg)`.

**Unlike `opts.epre`** (a post-hoc per-RE envelope that never touches the
band-integrated CDF), `opts.layering` changes the **per-draw beam set**, so
when enabled it **does reshape `stats` / `percentileMaps` / the EIRP CDF** —
that is the point. It is an explicitly-labelled **alternative scenario** for
sensitivity, not the new default.

**Hard invariants (enforced by `test_imtAasExpandUeLayers` and
`test_runR23AasEirpCdfGrid_layering`):**

- **Byte-identical when off.** When `opts.layering` is absent/`[]` (or
  `enable=false`), `imtAasExpandUeLayers` is **not called at all** → zero
  extra RNG → `stats`, `percentileMaps`, `selfCheck`, `out.ssb`, `out.epre`
  are byte-identical to before for a fixed seed. `out.layering = []`,
  `out.metadata.includesLayering = false`.
- **Rank 1 + `layerSpreadDeg` 0 == off.** Enabling with a fixed rank of 1
  and zero spread is an **identity expansion**: it returns the UE directions
  unchanged and consumes **zero RNG**, so the traffic `stats` are
  byte-identical to the off case. (A *fixed* rank consumes no RNG; a rank
  PMF draws one rank per UE; spread offsets draw only when `sigma > 0`.)
- **Own random stream (RT-709).** Layering and PRB weighting each draw from
  their own stream, seeded from `opts.seed`, so the UE positions equal the
  baseline's for the same seed and difference maps are paired. A variable UE
  count still draws from the main stream. Layering requires
  `splitSectorPower = true`.
- **Power conserved.** `L` layers at `sectorEirp − 10·log10(L)` sum to
  `sectorEirp`, so the band-integrated sector peak and the power self-check
  are unchanged in **bound** (the observed aggregate max stays
  `≤ sectorEirp`); only the **spatial distribution** of where the power
  lands changes. The traffic `stats` struct (including `stats.max_dBm`)
  feeds the self-check exactly as before.

The **ITU M.2101 reference remains the baseline.** The ITU assumption (IMT
characteristics Table A-2, Note 1: "the AAS BS beamforms towards each UE
using the entire array", 3 UEs, equal split) is exactly the current default
— 3 UEs, rank-1 each, equal power split — and is recovered by leaving
`opts.layering` off. The scheduler / rank / power-split model is
**statistical** (gNB co-scheduling, power split and rank selection are
implementation-defined in TS 38.214), **not a normative 38.214 algorithm**;
the SU-MIMO layer angular spread is a stand-in for channel angular spread
(no channel model). With layering on, the scalar
`metadata.perBeamPeakEirpDbm` (computed pre-loop from the fixed `N`) is no
longer the realized per-layer power — the realized distribution is surfaced
in `out.layering.perLayerPeakEirpDbm`. This is distinct from the `opts.ssb`
broadcast duty-cycle model, the `opts.epre` per-RE density, and the
`opts.beamSelection` codebook path.

## PRB / bandwidth weighting option (`opts.prbWeighting`) — SENSITIVITY ONLY, departs from ITU

`runR23AasEirpCdfGrid` has an optional, **default-off** per-UE PRB /
bandwidth weighting layer driven by the nested `opts.prbWeighting` struct.
It replaces the uniform per-beam power split (`sectorEirp − 10·log10(N)`,
every beam equal) with an **unequal per-UE bandwidth (PRB) weighting**:
each co-scheduled UE gets a fractional bandwidth share `f_u` (Σ f_u = 1),
and at constant EPRE (3GPP **TS 38.214 V19.2.0 Clause 4.1**) its
band-integrated power is proportional to its PRB share, so
`perBeamEirp_u = sectorEirp + 10·log10(f_u)`. Implemented by one new
one-function-per-file module that reuses the existing antenna engine — **no
new antenna math**:

- `imtAasPrbWeights.m` — pure-except-for-RNG weight generator. Returns the
  per-beam linear power-fraction `wBeam` (Σ = 1), the per-UE share vector
  `ueShares` (Σ = 1), a `participationRatio = 1/Σ f_u²` (effective number of
  UEs), the resolved `config`, and a `specReference`. `mode` `'fixed'`
  (normalized `weights`, no RNG) or `'random'` (toolbox-free **log-normal
  softmax**: `e = exp(sigma·randn(1,Nue)); f = e/Σe`, exactly `Nue` `randn`
  draws when `sigma > 0`, **no** `gamrnd` / Dirichlet). `spread = 0` → equal
  shares (no RNG). Composes with `opts.layering` via `layerUeIndex`: a UE's
  share is divided equally across its `r_u` layers
  (`wBeam(l) = f_u / r_u`). The dB conversion happens at the call site, not
  in the helper.

**Unlike `opts.epre`** (a separate per-RE envelope) **and unlike
`opts.layering`** (which reshapes the CDF but keeps the ITU power-split
*philosophy*), `opts.prbWeighting` **deliberately departs from the ITU
M.2101 equal-bandwidth *assumption*** (IMT characteristics Table A-2,
Note 1: *"UEs share equally the channel bandwidth"*). It is therefore an
**explicitly-labelled sensitivity scenario that is NOT ITU-compliant**: it
**must never** become the default, the equal-split ITU case **remains the
reference**, and weighted results are to be presented **alongside** (never
*instead of*) the baseline. This is for a federal regulatory paper — the
divergence from ITU must be unmistakable in `out.prbWeighting.notes` /
metadata.

**Invariants (enforced by `test_imtAasPrbWeights` and
`test_runR23AasEirpCdfGrid_prbWeighting`):**

- **Byte-identical when off.** When `opts.prbWeighting` is absent/`[]` (or
  `enable=false`), `imtAasPrbWeights` is **not called at all** → zero extra
  RNG → `stats`, `percentileMaps`, `selfCheck`, `out.ssb`, `out.epre`,
  `out.layering` are byte-identical to before for a fixed seed.
  `out.prbWeighting = []`, `out.metadata.includesPrbWeighting = false`.
- **Equal shares == off WITHIN TOLERANCE (NOT byte-identical).** The off
  path computes the scalar `sectorEirp − 10·log10(N)`; the enabled-equal
  path computes the per-beam vector `sectorEirp + 10·log10(1/N)`.
  Mathematically equal but a **different floating-point expression**, so
  they can differ in the last ULP. Asserted as `percentileMaps.values`
  within `1e-6` dB **and** `sum_lin_mW` within relative `1e-9` — do **not**
  assert `isequal` on `stats.counts` (integer histogram counts can differ
  by ±1 at a bin boundary). Equal shares consume zero RNG.
- **Power conserved.** Σ f_u = 1, so total power is conserved — only the
  **spatial distribution** of where the power lands changes. The
  band-integrated sector peak and the power self-check (observed aggregate
  max `≤ sectorEirp`) are unchanged in **bound**.
- **Band-integrated only.** Frequency-selective occupancy (a narrowband
  victim seeing only the beams present on its sub-band) is the **separate
  subband / PRG item** and is out of scope; the channel bandwidth and the
  dBm/MHz normalization basis are unchanged.

Like `opts.layering`, enabling `opts.prbWeighting` **does reshape `stats` /
`percentileMaps` / the EIRP CDF** — that is the point. With it on, the
scalar `metadata.perBeamPeakEirpDbm` is the fixed-N equal-split nominal, not
the realized per-beam power; the realized distribution is in
`out.prbWeighting.perBeamPeakEirpDbm`. The scheduler / PRB-allocation model
is **statistical** (PRB allocation is implementation-defined in TS 38.214),
**not a normative algorithm**. This is distinct from the `opts.ssb`
broadcast duty-cycle model, the `opts.epre` per-RE density, the
`opts.layering` rank/MU-MIMO model, and the `opts.beamSelection` codebook
path.

## Per-subband / narrowband EIRP option (`opts.subband`) — separate output, narrowband worst case

`runR23AasEirpCdfGrid` has an optional, **default-off** per-subband
(narrowband) EIRP **density** layer driven by the nested `opts.subband`
struct. The band-integrated heatmap answers the **wideband-victim**
question (power summed over the full channel bandwidth); `opts.subband`
answers the **narrowband-victim** question (often the binding FSS / EESS
coordination constraint). At constant EPRE (3GPP **TS 38.214 V19.2.0 Clause
4.1**), under frequency-division scheduling (OFDMA — the ITU "each UE gets
1/N of the bandwidth" picture taken literally) any **narrow** slice of
spectrum is occupied by a **single** UE's beam radiating at the **full**
per-RE EPRE density — *not* the `sectorEirp − 10·log10(N)` band-split power.
So a narrowband victim at direction θ sees, in the worst sub-band, the
**best-aligned co-scheduled beam at full EPRE density**, and the per-subband
EIRP density (dBm/MHz) is **about 10·log10(N) higher** than the
band-integrated dBm/MHz density at a beam center. Implemented by one new
one-function-per-file module that reuses the existing antenna engine — **no
new antenna math**:

- `imtAasSubbandEnvelope.m` — pure (**no RNG**). Evaluates every beam at the
  **full sector EIRP** (no power split; uses `imtAasSectorEirpGridFromBeams`
  with `splitSectorPower = false`, the foolproof fallback path, ~2× envelope
  cost per draw) and returns the per-cell max-over-beams density
  `perSubbandDensityEnvelope_dBmPerMHz = maxEnvelopeEirpDbm(full EPRE) −
  10·log10(bandwidthMHz)`, the headline `perSubbandPeak_dBmPerMHz =
  sectorEirp − 10·log10(bandwidthMHz)`, the `subbandMHz` validity bound, the
  resolved `config`, narrowband-worst-case `notes`, and a `specReference`.
  The equivalent efficient form (`conductedPowerDensity + maxEnvelopeGainDbi`)
  is documented in the config but the fallback is used so the single-beam
  reduction is exact and the user-facing `gainStats` is untouched.

**Unlike `opts.layering` / `opts.prbWeighting`** (which **reshape** the
band-integrated CDF), `opts.subband` is a **separate output in the style of
`opts.epre`**: it accumulates into its **own** streaming histogram (its own
density-domain bin edges) and attaches only NEW fields (`out.subband`,
`out.metadata.includesSubband` / `.subbandConfig`). When off, `out.subband =
[]` and every existing output is **byte-identical** for a fixed seed.

**Invariants (enforced by `test_imtAasSubbandEnvelope` and
`test_runR23AasEirpCdfGrid_subband`):**

- **Byte-identical when off (and even when on).** `opts.subband` consumes
  **zero RNG** and **never touches** `stats` / `percentileMaps` /
  `selfCheck` / `out.ssb` / `out.epre` / `out.layering` / `out.prbWeighting`
  — enabling it leaves all of them byte-identical for a fixed seed. This is
  the cleanest non-breaking layer.
- **Headline peak.** `out.subband.perSubbandPeak_dBmPerMHz == sectorEirp −
  10·log10(bandwidthMHz)` (within `1e-9`).
- **`~10·log10(N)` delta.** `out.subband.deltaVsBandIntegrated_dB` (measured
  at the co-located per-subband-hottest cell so grid-miss cancels) ≈
  `10·log10(N)` within `0.1` dB; `deltaNominal_dB == 10·log10(N)` exactly
  when every draw has N UEs. With a variable UE count or zero-share PRB
  beams, the delta reference uses the realized mean number of UEs. Layers of
  one UE share its bandwidth, so they count once (RT-810;
  `out.subband.realizedNumUes`, `.realizedNumBeams`, `.numBeamsBasis`).
- **Power-split-independent.** Because a narrowband victim sees one beam at
  full EPRE, the per-subband density depends **only on the beam
  directions** — it is identical with vs without `opts.prbWeighting` (no-RNG
  fixed config with every share > 0; a zero-share beam is dropped, so it
  no longer appears in the envelope) and with vs without the `opts.layering` power split (fixed
  rank 1 / spread 0, identity expansion), same seed. It **does** use the
  layer-expanded `L` directions, so it composes with `opts.layering`.
- **Validity bound.** A `subbandMHz` above the smallest UE allocation
  (`bandwidthMHz / N` for equal shares) sets the
  `out.subband.validity.spansMultipleUeAllocations` flag (sub-band would span
  >1 UE allocation; the result overstates the EIRP); validate `0 <
  subbandMHz <= bandwidthMHz` (`imtAasSubbandEnvelope:invalidSubbandMHz`).

The **band-integrated ITU result (78.3 dBm/100 MHz sector EIRP) remains the
baseline.** `out.subband.percentileMaps` is a **separate** per-subband
density distribution (dBm/MHz), presented **alongside** the band-integrated
baseline, **not** additive with the band-integrated dBm/MHz CDF. It is the
narrowband **worst case** under a frequency-division assumption — a
statistical model consistent with the TS 38.214 framework, **not** a
normative scheduling result. Out of scope (note as future refinements): per
sub-band precoding / PRG angular variation, the full per-subband occupancy
*distribution* (only the worst-case envelope is computed), and per-RE EPRE
boosts (combining `opts.subband` with `opts.epre`'s DM-RS boost gives the
absolute narrowband worst case, but `opts.subband` stays at nominal EPRE).
This is distinct from the `opts.ssb` broadcast duty-cycle model, the
`opts.epre` per-RE density, the `opts.layering` rank/MU-MIMO model, the
`opts.prbWeighting` bandwidth weighting, and the `opts.beamSelection`
codebook path.

## Band option (`opts.band`) — 2.7 and 4.9 GHz parameter sets, no new antenna math

`runR23AasEirpCdfGrid` accepts `opts.band` (`'7ghz'` default, `'2p7ghz'`,
`'4p9ghz'`).
`imtBandName` canonicalizes aliases; `imtBandDefaultParams(band, env)`
returns the nested params (`'7ghz'` is `isequal` to `r23DefaultParams`);
the band picks the default geometry preset (`'2p7ghz'` ->
`itu_2p7ghz_4x8`). An explicit `aasGeometryPreset` still wins and sets
`metadata.bandPresetMismatch`; a 2.7 or 4.9 GHz preset without its band
errors (`presetRequiresBand`).

- **Byte-identical when absent.** No band anywhere -> historical
  `r23DefaultParams` / `r23_1x3_default` path, and no band metadata fields
  are added (`test_runR23AasEirpCdfGrid_band2p7` T1 checks band absent ==
  `'7ghz'`).
- **2.7 GHz sources.** Antenna: Table 9 (1 710-4 990 MHz, urban/suburban
  macro) of Annex 4.4 to ITU-R WP 5D Doc. 5D/716 (4x8, 26.22 dBi); checked
  against the document 2026-11-30. Power: a study assumption **by analogy** to 47 CFR
  27.50 (Part 27 does NOT cover 2700-2800 MHz). `powerTier` 'rural'
  (default; 3280 W/MHz rural-county tier, rounded to 65 dBm/MHz = 85 dBm /
  100 MHz, an upper bound for urban/suburban) or 'nonrural' (1640 W/MHz =
  62.15 dBm/MHz = 82.15 dBm), or the ITU density 'itu10mhz' / 'itu20mhz'
  (72.28 dBm over the Table 5-1 channel of 10 or 20 MHz = 62.28 / 59.27
  dBm/MHz), not 52.28. Deployment: only BS height and cell radius from
  Table 5-1 (2-3 GHz rows) (urban 20 m / 400 m, suburban 25 m /
  800 m); everything else inherited. 2750 MHz, 100 MHz, TDD.
- **Per-MHz ceiling identity, not compliance.** `opts.subband` headline
  peak == tier density by construction.
- **Power precedence.** flat `maxEirpPerSector_dBm` > `sectorEirpDbm` /
  `conductedPowerDbm` geometry override > nested `bs.*` (with the band's
  default preset, or a custom preset without power) > a non-default preset's
  own power. A caller-set EIRP is marked `metadata.eirpIsExplicit` in the
  returned nested params, so a rerun keeps it. Band runs stamp
  `powerSource`, `powerOverridden`, `powerTier`, `powerIdentityResidual_dB`,
  and `eirpDensityExceedsLimit`; overrides rewrite `powerBasis` as
  `User override (...)`. Default runs are byte-identical.
- **Fail closed.** Explicit band vs supplied nested params mismatch ->
  `runR23AasEirpCdfGrid:bandParamsMismatch`; `powerTier` without band
  `'2p7ghz'` or `'4p9ghz'`, or against nested params with another tier ->
  error.
- **4.9 GHz (`'4p9ghz'`).** 4400-4940 MHz, center 4670 MHz, 100 MHz
  channel. Same ITU 4x8 panel, heights, and radii as 2.7 GHz
  (`itu_4p9ghz_4x8`; 5D/989 Annex 4.4 Tables 11 and 18). Tiers `'baseline'`
  (65 dBm/MHz) and `'plus3db'` (68 dBm/MHz) are study assumptions; don't
  describe them as Part 27 or ITU values. Same seed: baseline stats are
  `isequal` to the 2.7 GHz rural tier, and `'plus3db'` is +3 dB in every
  cell (`test_band4p9`). Tiers don't cross bands; in both bands, a tier with
  another geometry preset errors (`tierPresetConflict`).
- **Power is a density in every band.** `imtBandSetChannelBandwidth` keeps
  dBm/MHz when the channel width changes (owner decisions, 2026-12-30 for 2.7
  and 4.9 GHz, 2026-12-31 for 7 GHz): the gain is fixed, and the sector EIRP
  and conducted power follow. An explicit EIRP wins. At 7 GHz, 78.3 dBm over
  100 MHz is 81.31 dBm over 200 MHz, and the other 7 GHz geometry presets
  scale the same way (`test_7ghz_channel_width`).
- **Labels follow the run.** `resolveNestedPower` compares the nested power with
  the default of the same band, environment, tier, and width. Build any text
  that states a power from the resolved values (`imtBandPowerNote`,
  `withPowerNote`). `test_redteam_20261230` covers this.
- **Fail closed (wave 1).** `presetRequiresBand`, `nestedGeometryIgnored`,
  `coverageMismatch`, `deploymentMismatch`.
- Only `runR23AasEirpCdfGrid` (camelCase family) is band-aware. The
  snake_case Monte Carlo and single-sector MVP families stay 7 GHz.

## Entry scripts (`init_run_*.m`)

Entry scripts call `imt_setup_paths` (repo root) for all path setup; a
machine-specific path goes only in the gitignored `imt_local_paths.m`.
RT-11 / RT-45 (`test_redteam_20261201` / `_20261202`) fail on any
`init_run_*.m` in the root with an absolute user path or CRLF, including
untracked local scripts; `imt_fix_entry_scripts` converts CRLF and lists
the path lines. `.gitattributes` forces LF on checkout.
`test_entry_script_setup` covers all of this. Do not loosen RT-11/RT-45.

## Study workbooks and `recreate_study/`

`imtStudyInputs` lists every workbook input, and the reader, the maker, and the
README sheet all use it. `imtStudyRun` reads one workbook, runs it, and writes
`runs/Rev<N>/`. It never replaces a finished Rev folder.

`recreate_study/init_recreate_study_rev1.m` downloads the repo at the commit in
`code_version`. That commit must be on `main`, and its own suite must pass,
because the script runs it. To move the pin: commit the code, set `code_version`
to that commit, run `make_recreate_study_files` with the next package version,
and commit again. Then run the package from an empty folder (`check_only`,
`self_check`, and the full study) before anyone sends it. Merge with a
fast-forward or a merge commit. A squash or rebase removes the pinned commit.

## Input validation (fail closed)

`runR23AasEirpCdfGrid` errors on an unknown flat option name
(`runR23AasEirpCdfGrid:unknownOption`, with a did-you-mean hint) and on an
unknown field of `opts.layering`, `opts.prbWeighting`, `opts.subband`,
`opts.epre`, `opts.ssb`, or `opts.externalBeamsetOpts`. The allow-list is `knownFlatOptionNames()` at the
end of the runner; `test_redteam_20261201` checks that every
`getOpt(opts, ...)` / `isfield(opts, ...)` read is listed, so **add a new
flat option to that list and to the help text** (`test_redteam_w2_part06`
checks both). Other fail-closed checks: a `params` option that isn't a
complete nested struct, an environment label over another environment's height
and radius, `externalBeamFile` without `beamSelection = 'external'`, histogram edges and
out-of-range samples (`update_eirp_histograms`, counted in
`stats.numBelowRange` / `numAboveRange` and warned once), integer draw
counts, non-finite thresholds and angles in the consumers, antenna
parameter ranges (`rho`, `k`, beamwidths, spacings), and the frame time
budget (`loadFactor`, `scs_kHz`, TDD pattern, always-on symbols vs DL
symbols, SSB count and period, control symbols, unknown or mixed
`ssb.timeBudget` fields). An option or nested param that has no effect in the
run warns (`checkOptionsInUse`, `warnNestedWithoutEffect`). `out.nestedParams`
holds the values that the run used, flat options included, so it repeats the
run. The runners restore the caller's global RNG state after a seeded run.

Functions that accepted bad inputs have `arguments` blocks (`test_argument_checks`).
For a new block: declare defaults as `[]` and keep the `nargin` / `isempty` lines,
so that `[]` still means the default. Use `mustBe*` validators, not a class
declaration, because a class converts the value. Leave an argument unchecked in
the block when the body already checks it, so that its error identifier stays.
Use `mustBeStructOrEmpty` for a settings struct, and `imtAasCheckOptionNames` for its
field names. The runner and 21 functions use it; when you add a setting to one of
them, add it to its list, and to the list of any caller that passes it on.

## Angle conventions (matched to pycraf and M.2101)

- External `azim ∈ [-180°, 180°]`, `elev ∈ [-90°, 90°]`
- Internal polar `θ = 90° - elev`
- Beam tilt `θ_i = -elev_i` (sic — see the inline note in
  `imt2020_composite_pattern.m`; this is the M.2101 / pycraf convention)
- Negative elevation means **below the horizon / downtilt**. The R23 nominal
  beam at -9° elevation sits below the horizon as expected.
- For the R23 extended path, `imt_aas_mechanical_tilt_transform` rotates the
  sector frame into the panel frame via a single y-axis rotation; the array
  factor is then evaluated in the panel frame.

## Power / gain accounting (don't double-count)

`eirp_dBm = txPower_dBm + gain_dBi - feederLoss_dB`. `txPower_dBm` is
**conducted** power. The composite pattern returned in dBi already aggregates
the array factor — **do not add `10*log10(N_H * N_V)` on top of the gain**.

For the R23 single-sector MVP, `bs.eirp_dBm_per_100MHz` is the **sector
peak EIRP** (default 78.3). When the sector simultaneously serves N UEs,
`compute_eirp_grid` / `run_monte_carlo_snapshots` split the sector
budget across simultaneous beams via
`perBeamPeakEirpDbm = sectorEirpDbm - 10*log10(N)` when
`splitSectorPower = true` (default). The aggregate across N identical
beams equals one full-power beam: never above `sectorEirpDbm`, and equal
to it where the grid holds the beam's pattern peak
(`test_single_sector_eirp_mvp`). The snake_case
`run_imt_aas_eirp_monte_carlo` with `combineBeams = 'sum_mW'` applies the
same split (`txPower - 10*log10(nB)` per beam).

**Peak normalization is grid-independent.** `imtAasEirpGrid` (and so
`imtAasSectorEirpGridFromBeams`, `runR23AasEirpCdfGrid`,
`compute_eirp_grid`) computes `sectorEirp + G(az,el) - Gpeak`, where
`Gpeak` is the steered pattern's maximum over the whole sphere from
`imtAasPatternPeakSearch` (coarse 4°×3° pass, local maxima as candidates,
13×13 windows at three sizes that re-center until they stop moving;
capped below by the supplied grid's maximum). Measured against a dense
reference, the search misses the peak by at most about 2e-5 dB for the
R23 8×16, CTIA 1×6 and 2.7 GHz 4×8 arrays at steering out to ±116°
azimuth (RT-34 sweep, 2026-12-02), so the EIRP in a direction depends on
the other evaluated directions by no more than that, and no cell exceeds
the sector EIRP; a grid that
misses the peak reads below it (about 1.25 dB on a 2° grid for the ~3°
R23 vertical beam). **Do not normalize to `max(grid)`** - that was red
team RT-13 (off-peak EIRP 0.1 dB high on a 1° grid, up to ~10 dB on a 5°
grid, tens of dB on partial or single-point grids).

For the R23 extended path, `cfg.normalizeToPeakGain = true` (default)
renormalises the raw extended gain so the pattern **maximum** over the
sphere (`imtAasPatternPeakSearch`, panel frame) equals `cfg.peakGain_dBi`
exactly, so no direction exceeds it. Normalizing at the steering
direction instead was RT-14 (a grating lobe up to ~21 dB over the peak
for steering far below the horizon). Toggling this off changes EIRP
magnitudes.

## Plots are in dBm per 1 MHz

Every EIRP plot shows dBm per 1 MHz, in the values as well as the label (owner
decision, 2026-12-31). Results, CSV files, and color limits passed to other code
stay in dBm per channel; the `'CLim'` option of the EIRP plotters is in dBm per
1 MHz. In a plotter, subtract `imtAasPer1MHzDb(result)`, label the axis with
`imtAasElevationLabel(result)`, draw with `imtAasDrawMap` (not `surf` or
`imagesc`), and open the figure with `imtAasFigure`. `test_redteam_w3_part12`
fails on an EIRP label with another unit.

## Scope (what this codebase intentionally does NOT do)

This is the antenna / EIRP piece only. None of the following are implemented
and adding them is out of scope unless the task explicitly asks:

- path loss (free-space, terrain, clutter, atmospheric)
- frequency-dependent rejection (FDR), receiver I/N, SINR
- FS / FSS victim antennas, coordination distance
- multi-site / 19-site aggregation, SEAMCAT-style aggregate compatibility
- IMT/UE laydown, scheduling, mobility
- full SSB / CSI-RS / PMI selection (the `ue_sector` beam sampler is a
  UE-driven approximation, not Quadriga)
- spurious-domain scaling, F.1336 sectoral patterns
- GPU / `parfor` acceleration (the streaming aggregator is not thread-safe
  for shared state)

## Conventions worth preserving

- Symbol names follow M.2101 / pycraf one-to-one (`G_Emax`, `A_m`, `SLA_nu`,
  `phi_3db`, `theta_3db`, `d_H`, `d_V`, `N_H`, `N_V`, `rho`, `k`).
- `N_V = 8` rows, `N_H = 16` columns for the R23 8x16 sub-array layout.
- `k = 12` is M.2101 default; `k = 8` (3GPP measurement-fitted) is supported
  via `cfg.k`.
- Tests assert percentile-map monotonicity, histogram-count totals, CDF
  endpoints, exceedance-probability monotonicity, and seed reproducibility.
  These invariants tend to catch subtle aggregator bugs — keep them.
- This is **not ITU-certified**. Cross-check against M.2101 and 3GPP TR
  37.840 before using results in regulatory contexts.

## MATLAB EXECUTION REQUIREMENT

Future Claude Code / MATLAB MCP runs MUST follow this protocol.

Use the MATLAB MCP tool if available.

Before editing:

- Check that MATLAB MCP is connected.
- Check that MATLAB can see the repo.
- Add the repo and `matlab/` folder to the MATLAB path if needed.

After editing, run:

- `run_all_tests`

If a focused test was added, also run that test directly.

If MATLAB MCP is unavailable or MATLAB cannot run, do NOT claim tests
passed. State clearly:

- MATLAB MCP unavailable, or MATLAB execution failed
- the exact error
- which tests were not run

Do not skip failing tests. Do not loosen assertions just to pass. Fix
only the failing implementation or test issue.

### Readiness report

`generate_r23_mvp_readiness_report` is a one-command readiness artifact
for the R23 MVP. It runs `run_all_tests` and writes
`reports/r23_mvp_readiness_report.md`. Run it after substantive R23 MVP
changes:

```matlab
addpath('matlab');
generate_r23_mvp_readiness_report();
```

If MATLAB is unavailable:

- perform static inspection only
- state clearly that MATLAB execution was unavailable, and that the
  readiness report was not generated
