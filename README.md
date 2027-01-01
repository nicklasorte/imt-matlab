# imt-matlab

MATLAB implementation of the ITU-R Rec. M.2101-0 IMT-2020 Active-Antenna-System
(AAS) base-station antenna / EIRP model, with a streaming Monte Carlo harness
for per-direction EIRP statistics.

Two pattern paths are supported:

* the **simple M.2101 composite path** (`imt2020_composite_pattern.m`),
  unchanged - this is what the existing `pycraf` parity tests cover at
  `1e-6 dB` tolerance, and
* a new **R23 7.125-8.4 GHz Extended AAS path**
  (`imt2020_composite_pattern_extended.m` +
  `imt_r23_aas_defaults.m` + `imt_r23_aas_eirp_grid.m`) for the macro
  base-station configuration described below.

The streaming runner `runR23AasEirpCdfGrid` also has a **2.7 GHz band
option** (2700-2800 MHz, ITU 1 710-4 990 MHz 4 x 8 AAS, EIRP assumed by
analogy to 47 CFR 27.50). See
[2.7 GHz band option](#27-ghz-band-option-optsband--2p7ghz) for the
parameters, `examples/runBand2p7MacroBaseline.m` for the baseline macro-cell
heatmap in dBm/MHz, and `docs/` for the 2.7 GHz working paper. A
[4.9 GHz band option](#49-ghz-band-option-optsband--4p9ghz) covers
4400-4940 MHz.

## Layout

```
run_all_tests.m                        single entry point for the test suite
matlab/
├── imt2020_single_element_pattern.m   single element gain (M.2101 Table 3)
├── imt2020_composite_pattern.m        composite array gain (simple M.2101)
├── imt2020_composite_pattern_extended.m R23 extended AAS composite (sub-array + tilt)
├── imt_aas_mechanical_tilt_transform.m  sector->panel y-axis rotation
├── imt_r23_aas_defaults.m             R23 7/8 GHz macro AAS configuration
├── imt_r23_aas_eirp_grid.m            deterministic R23 EIRP grid
├── demo_r23_aas_eirp_grid.m           R23 EIRP grid demo
├── imt_aas_bs_eirp.m                  conducted-power-to-EIRP mapping (M.2101 + R23)
├── sample_aas_beam_direction.m        beam-pointing samplers (uniform/sector/fixed/list/ue_sector)
├── update_eirp_histograms.m           streaming per-cell stats update
├── run_imt_aas_eirp_monte_carlo.m     MC driver, never stores the EIRP cube
├── runR23AasEirpCdfGrid.m             source-aligned R23 EIRP CDF-grid MVP
├── r23DefaultParams.m                 centralized nested R23 parameter builder (urban/suburban)
├── r23ToImtAasParams.m                adapter from nested r23DefaultParams to flat imtAasDefaultParams
├── plotR23AasEirpCdfGrid.m            mean + percentile heatmaps for the R23 MVP
├── plotR23AasPointingHeatmap.m        antenna pointing-angle (az/el) heatmaps for the R23 MVP
├── eirp_percentile_maps.m             per-angle percentile maps from histograms
├── eirp_cdf_at_angle.m                empirical CDF at one (az,el)
├── eirp_exceedance_maps.m             P(EIRP >= threshold) maps
├── export_eirp_percentile_table.m     one-row-per-(az,el) p000:p100 CSV export
├── demo_aas_monte_carlo_eirp.m        end-to-end example
├── demo_export_eirp_percentile_table.m demo for the percentile-table CSV
├── test_against_pycraf.m              optional pycraf cross-check via pyenv
├── test_against_pycraf_strict.m       strict pycraf equivalence gate (3 fixed + 50 random beams)
├── test_aas_monte_carlo_eirp.m        MATLAB-only self tests
├── test_export_eirp_percentile_table.m self tests for the table exporter
├── test_ue_sector_sampler.m           self tests for the ue_sector beam sampler
├── test_r23_aas_defaults.m            self tests for the R23 7/8 GHz defaults
├── test_r23_extended_aas_eirp.m       self tests for the R23 extended AAS path
├── estimate_aas_mc_memory.m           memory estimator for hist / pctile / CSV
├── estimate_r23_mvp_cube_memory.m     memory estimator for the R23 MVP EIRP cube
├── imtAasCheckOptionNames.m           error on a misspelled setting name, with the right spelling
├── mustBeStructOrEmpty.m              validator for arguments blocks: a struct, or [] for the default
├── profile_aas_monte_carlo_runtime.m  runtime profiler + full-grid extrapolation
├── test_runtime_scaling_controls.m    self tests for chunking / memory / progress
├── test_r23_mvp_runtime_memory_guardrails.m self tests for the R23 MVP cube guard
├── test_runR23AasEirpCdfGrid.m        self tests for the R23 EIRP CDF-grid MVP
├── test_r23DefaultParams.m            self tests for the centralized parameter builder
├── test_r23_parameterized_run.m       self tests for parameterized run / pointing heatmaps
├── imtBandName.m                      canonical band key ('7ghz' default, '2p7ghz', '4p9ghz')
├── imtBandDefaultParams.m             nested params for a band and environment
├── imtBandPowerTier.m                 2.7 and 4.9 GHz EIRP tiers in dBm/MHz
├── test_band4p9.m                     self tests for the 4.9 GHz band option
└── test_runR23AasEirpCdfGrid_band2p7.m self tests for the 2.7 GHz band option
examples/
├── runBand4p9EirpCdfGridExample.m     4.4-4.94 GHz example at 65 and 68 dBm/MHz
├── runBand2p7MacroBaseline.m          2.7 GHz macro baseline heatmap, all EIRP in dBm/MHz
└── makeBand2p7WorkingPaperFigures.m   Figures 1-5 and figure_numbers.json for the working paper
docs/
├── 2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md (.docx)  2.7 GHz working paper
├── 2p7GHz_Working_Paper_Graphics_Ideas.md (.docx)        20 proposed explanatory graphics
├── PLAN_2p7GHz_band_option.md         band-option plan, delivered and deferred items
└── figures/2p7ghz/                    working-paper figures and figure_numbers.json
```

## What was ported from pycraf

Source: `pycraf/antenna/imt.py` and `pycraf/antenna/cyantenna.pyx` (commit on
`master` at the time of writing).

The MATLAB code reimplements the same closed-form equations - none of the
pycraf source is copied. The mapping is:

| pycraf entity                                    | MATLAB equivalent                          |
| ------------------------------------------------ | ------------------------------------------ |
| `_A_EH(phi, A_m, phi_3db, k)`                    | inline in `imt2020_single_element_pattern` |
| `_A_EV(theta, SLA_nu, theta_3db, k)`             | inline in `imt2020_single_element_pattern` |
| `_imt2020_single_element_pattern` (cython)       | `imt2020_single_element_pattern.m`         |
| `imt2020_composite_pattern_cython`               | `imt2020_composite_pattern.m`              |
| linear-mW EIRP combination                       | `imt_aas_bs_eirp.m`                        |

The MATLAB composite pattern uses the **same exponent** as pycraf:

```
arg(m,n) = 2π · ( n·d_V·cos(θ)
                + m·d_H·sin(θ)·sin(φ)
                + n·d_V·sin(θ_i)
                - m·d_H·cos(θ_i)·sin(φ_i) )
```

with `m = 0..N_H-1`, `n = 0..N_V-1`, and the rho-weighted recombination

```
A_A = A_E + 10·log10( 1 + ρ·(|S|² / (N_H·N_V) - 1) ).
```

## What was mapped from M.2101-0

Recommendation ITU-R M.2101-0 (`R-REC-M.2101-0-201702-I!!PDF-E.pdf`),
Annex 1 / Tables 3 and 4 specify:

* Table 3 gives the per-element horizontal cut `A_E,H(φ) = -min(12·(φ/φ_3dB)², A_m)`
* Table 3 gives the per-element vertical cut `A_E,V(θ) = -min(12·((θ-90°)/θ_3dB)², SLA_ν)`
* Table 3 gives the combined element pattern `A_E(φ,θ) = G_E,max - min(-(A_E,H + A_E,V), A_m)`
* Table 4 gives the array superposition vector and the rho-correlation form (with rho = 1
  giving fully correlated array gain; see 3GPP TR 37.840 §5.4.4.1.4)
* the angle conventions used inside the equations

The MATLAB code uses the same symbol names and units throughout, so
M.2101 readers can step from the document into the source one-to-one.

## Vertical Angle Conventions

The implementation uses **internal elevation** throughout all antenna and
beam computations:

* **Internal elevation (`elDeg`)**: 0° at the horizon, negative values
  below the horizon (downtilt). This is the convention used internally
  by all antenna pattern functions and beam steering.
* **R23 global theta (`thetaGlobalDeg`)**: The M.2101 global-theta
  convention where 90° is the horizon and 100° is 10° below the horizon.
* **Conversion**: `thetaGlobalDeg = 90 - elDeg` (one-to-one, verified by
  tests).

The R23 source vertical coverage is **global theta 90°–100°**, which
corresponds to internal elevation **−10°–0°**. The code exposes both
representations side-by-side in key functions:

* `compute_beam_angles_bs_to_ue.m`: returns both `rawElDeg` and
  `rawThetaGlobalDeg`
* `clamp_beam_to_r23_coverage.m`: returns both `steerElDeg`,
  `steerThetaGlobalDeg`, and `thetaGlobalLimitsDeg`
* `generate_single_sector_layout.m`: exposes both `elLimitsDeg` and
  `verticalCoverageGlobalThetaDeg`

This dual representation allows consumers to use whichever convention is
natural for their context without re-deriving the conversion. The
relationship is enforced by `test_single_sector_eirp_mvp` test S14
(vertical-convention contract).

## R23 7/8 GHz Extended AAS

The R23 macro base-station AAS for the 7.125-8.4 GHz IMT band uses an
*extended* composite pattern: each cell of the horizontal x vertical
sub-array grid contains a fixed-downtilt vertical sub-array, and the
whole panel is mechanically downtilted. Three new files implement this
on top of the existing single-element pattern:

| file | role |
| ---- | ---- |
| `imt_r23_aas_defaults.m`             | reference R23 configuration struct |
| `imt_aas_mechanical_tilt_transform.m`| sector-frame -> panel-frame y-axis rotation |
| `imt2020_composite_pattern_extended.m` | composite gain with sub-array + mechanical tilt |
| `imt_r23_aas_eirp_grid.m`             | deterministic per-direction EIRP grid |

The original simple M.2101 path (`imt2020_composite_pattern.m`) is
unchanged. The strict pycraf parity tests (`test_against_pycraf`,
`test_against_pycraf_strict`) still cover that path at `1e-6 dB`.

### Reference configuration

`imt_r23_aas_defaults('macroUrban')` (or `'macroSuburban'`) returns:

| field                              | value                  |
| ---------------------------------- | ---------------------- |
| `frequencyMHz`                     | `8000`                 |
| `bandwidthMHz`                     | `100`                  |
| `sectorEirp_dBm_per100MHz`         | `78.3`                 |
| `peakGain_dBi`                     | `32.2`                 |
| `txPower_dBm`                      | `46.1`                 |
| `feederLoss_dB`                    | `0`                    |
| `G_Emax`                           | `6.4` (incl. 2 dB ohmic) |
| `phi_3db, theta_3db`               | `90, 65`               |
| `A_m, SLA_nu`                      | `30, 30`               |
| `N_V x N_H` (rows x cols)          | `8 x 16`               |
| `d_H, d_V` (sub-array spacing)     | `0.5, 2.1` wavelengths |
| `subarray.numVerticalElements`     | `3`                    |
| `subarray.d_V`                     | `0.7` wavelengths      |
| `subarray.downtiltDeg`             | `3`                    |
| `mechanicalDowntiltDeg`            | `6`                    |
| `bsHeight_m` (macroUrban / macroSuburban) | `18` / `20`     |
| `numSectors`, `sectorAzimuthsDeg`  | `3`, `[0 120 240]`     |
| `horizontalCoverageDeg`            | `60` (+/-)             |

> The R23 row x column = 8 x 16 array maps to `N_V = 8` (vertical sub-
> arrays / rows) and `N_H = 16` (horizontal columns) in the repo's array
> factor convention.

UE / network metadata (UEs per sector, UE antenna gain, body loss, TDD
activity factors, PCMAX, P0_PUSCH, alpha, network loading factors) are
attached to `cfg` for downstream use but are **not** consumed by this
EIRP-only step.

### Math

Mechanical downtilt is a single y-axis rotation of the observation and
beam directions before the antenna math is evaluated:

```
v        = [cos(EL)*cos(AZ); cos(EL)*sin(AZ); sin(EL)]
v_panel  = Ry(tiltDownDeg) * v
AZ_panel = atan2d(v_panel.y, v_panel.x)   wrapped to [-180, 180]
EL_panel = asind(v_panel.z)
```

So a sector-frame direction at `(0, -tiltDownDeg)` lands at panel
`(0, 0)`. The N_H x N_V sub-array array factor is identical to the
simple M.2101 form, evaluated in the panel frame; the new piece is the
fixed-downtilt vertical sub-array of `L = numVerticalElements` elements
with internal spacing `dSub` wavelengths and steering elevation
`-thetaSub`:

```
argSub(l) = 2*pi * l * dSub * ( cos(theta_panel) + sin(thetaSub) )
AFsub     = | sum_l exp(j*argSub(l)) |^2 / L
```

The full extended composite is

```
A_ext = A_E + 10*log10( 1 + rho*(AF_array - 1) ) + 10*log10(AFsub)
```

with the same `A_E`, `phi`, `theta`, and `theta_i = -elev_i` conventions
as the simple path.

Setting `cfg.normalizeToPeakGain = true` (the default) renormalises the
raw extended gain so the pattern maximum equals `cfg.peakGain_dBi`
exactly, and no direction exceeds it:

```
gain_dBi = rawGain_dBi - rawPeak_dBi + cfg.peakGain_dBi
```

`rawPeak_dBi` is the maximum of the raw steered pattern over the whole
sphere, found by `imtAasPatternPeakSearch` in the panel frame. Before
2026-12-01 it was the raw gain at the beam direction, which let a
grating or sub-array lobe exceed `cfg.peakGain_dBi` by up to about
21 dB for steering far below the horizon (red team RT-14).

### EIRP grid

```matlab
addpath('matlab');
cfg = imt_r23_aas_defaults('macroUrban');
out = imt_r23_aas_eirp_grid(-180:1:180, -90:1:30, cfg);
% out.gain_dBi              [Naz x Nel]   composite gain [dBi]
% out.eirp_dBm_per100MHz    [Naz x Nel]   EIRP per 100 MHz [dBm]
% out.eirp_dBW_perHz        [Naz x Nel]   EIRP spectral density [dBW/Hz]
%   = eirp_dBm_per100MHz - 30 - 10*log10(cfg.bandwidthMHz * 1e6)
```

The default beam pointing places the peak at the combined sub-array +
mechanical downtilt direction, i.e. `(azim_i, elev_i) = (0, -9)` for the
R23 defaults. With those defaults the pattern peaks at
`78.3 dBm/100 MHz` (= `46.1 + 32.2`) where the panel-frame main lobe
lands; a grid that doesn't hold that direction reads slightly below it.

`demo_r23_aas_eirp_grid.m` runs end-to-end and produces an EIRP map.

### Scope of this step

This is a deterministic / Monte-Carlo-compatible **base-station EIRP
grid only**. It does *not* implement:

* free-space or terrain path loss
* clutter loss
* FS / FSS victim antennas
* frequency-dependent rejection (FDR)
* network aggregation across base stations
* I/N or SEAMCAT-style aggregate compatibility

`run_imt_aas_eirp_monte_carlo` accepts the R23 cfg without modification
- the per-iteration beam pointing is drawn by
`sample_aas_beam_direction`, the per-direction EIRP is computed via
`imt_aas_bs_eirp(..., cfg)` (which dispatches on `cfg.patternModel`), and
the streaming histogram update is unchanged.

## Exporting the R23 AAS EIRP grid

`examples/runAasEirpValidationExport.m` is the AAS-02 validation /
export layer on top of the AAS-01 sector-EIRP grid (PR #10). It builds
the deterministic R23 macro AAS antenna-face EIRP distribution for the
nominal (broadside, -9 deg) beam, plots the grid plus horizontal /
vertical 1-D cuts, and writes a long-form CSV with a JSON metadata
sidecar. It does **not** model path loss, receiver geometry, or
coordination - the payload is *antenna-face EIRP only*.

### How to run

```matlab
addpath('matlab');
runAasEirpValidationExport
```

(or `cd examples; runAasEirpValidationExport`).

The example uses the AAS-01 default grid:

```
azGridDeg  = -180:1:180;
elGridDeg  =  -90:1:90;
steerAzDeg =  0;
steerElDeg = -9;
```

and the R23 reference parameters from `imtAasDefaultParams()` (8 x 16
sub-array layout, 3 vertical elements per sub-array, 0.7 lambda
intra-sub-array spacing, 2.1 lambda sub-array spacing, 0.5 lambda
horizontal spacing, 3 deg sub-array downtilt, 6 deg mechanical downtilt,
6.4 dBi element gain). The beam peak radiates **78.3 dBm / 100 MHz**,
matching the R23 macro reference; a grid that misses the beam peak reads
slightly below it, and no cell exceeds it.

### Where artifacts are written

All under `examples/output/`:

| file | content |
| ---- | ------- |
| `aas_eirp_grid_r23_macro.csv`               | long-form `az_deg, el_deg, eirp_dbm_per_100mhz`, one row per (az, el) cell |
| `aas_eirp_grid_r23_macro_metadata.json`     | sidecar metadata (params + steering + notes); plain-text fallback if `jsonencode` is unavailable |
| `aas_eirp_grid_r23_macro.png`               | EIRP heatmap (2-D az/el) |
| `aas_eirp_horizontal_cut_r23_macro.png`     | horizontal cut at the steering elevation |
| `aas_eirp_vertical_cut_r23_macro.png`       | vertical cut at the steering azimuth |

`imtAasExportEirpGridCsv` uses base MATLAB only; PNG export uses
`exportgraphics` when available and falls back to `saveas` otherwise.

### Files added in this slice

| file | role |
| ---- | ---- |
| `matlab/imtAasPatternCuts.m`             | nearest-grid horizontal / vertical 1-D cuts + peak summary |
| `matlab/imtAasExportEirpGridCsv.m`       | long-form CSV + JSON / text metadata sidecar |
| `matlab/plotImtAasPatternCuts.m`         | two-figure plot of the cuts |
| `examples/runAasEirpValidationExport.m`  | end-to-end validation / export driver |
| `matlab/test_imtAasValidationExport.m`   | self tests, wired into `run_all_tests` |

### Angle convention

* `az_deg`  - azimuth relative to sector boresight; positive to the
  left of boresight, range `[-180, 180]`. `0 deg` is the sector
  boresight.
* `el_deg`  - elevation relative to the horizon; range `[-90, 90]`.
  `0 deg` is the horizon. **Negative elevation means downtilt /
  below the horizon**, so the nominal R23 main beam at -9 deg sits
  below the horizon as expected.
* The mechanical downtilt and sub-array downtilt are applied internally
  by `imtAasCompositeGain` / `imtAasEirpGrid`; the export uses the
  sector-frame angles as written above.

### Scope (what this slice is NOT)

This is labelled a **deterministic R23 macro AAS MVP export**. It is
intentionally limited to one base-station sector's antenna-face EIRP
distribution. It does **not** implement, and does not claim equivalence
with:

* IMT laydown / UE laydown
* path loss / propagation models
* receiver I / N
* CDF / CCDF aggregation
* coordination distance
* FS / FSS receiver logic
* full ITU-R M.2101 / pycraf parity (separate strict tests cover the
  simple M.2101 path; the extended R23 path is not bit-equivalent)

The peak normalization is preserved from AAS-01:

```
eirpGridDbm = sectorEirpDbm + compositeGainDbi - Gpeak
```

where `Gpeak` is the steered pattern's maximum over the whole sphere
(`imtAasPatternPeakSearch`), so the beam peak radiates exactly
`sectorEirpDbm` (78.3 dBm / 100 MHz) and no direction exceeds it. The
EIRP in a direction doesn't depend on which other directions are
evaluated; a grid that misses the peak reads below 78.3. Before
2026-12-01 `Gpeak` was `max(compositeGainDbi(:))` over the supplied grid,
which forced every grid's maximum to 78.3 and made off-peak EIRP
grid-dependent: about 0.1 dB high on a 1 deg grid, up to about 10 dB high
on a 5 deg grid, and tens of dB high on partial grids (red team RT-13).

## Reference validation for AAS cuts

`examples/runAasReferenceValidation.m` is the AAS-03 reference-validation
harness on top of the AAS-01 / AAS-02 cuts. It compares the
MATLAB-generated horizontal and vertical EIRP pattern cuts against
optional reference CSVs and reports bounded dB error metrics with a
deterministic pass / fail gate. It does **not** model path loss,
receiver geometry, or coordination - it is still *antenna-face EIRP
only*.

### How to run

```matlab
addpath('matlab');
runAasReferenceValidation
```

(or `cd examples; runAasReferenceValidation`).

### Where reference CSVs live

```
references/aas/r23_macro_horizontal_cut.csv   (optional)
references/aas/r23_macro_vertical_cut.csv     (optional)
```

The CSV format is documented in `references/aas/README.md`. Required
columns are `angle_deg` and `eirp_dbm_per_100mhz`; optional columns are
`gain_dbi` and `notes`. Reference values can come from pycraf, ITU
validation material, or frozen MATLAB-reviewed outputs. Bit-perfect
parity is **not** the AAS-03 target - bounded dB error metrics are.

### Skip behavior when references are absent

If neither CSV is present, `runAasReferenceValidation` prints a clear
"skipped" message and returns a summary with `summary.skipped = true`
(without failing). The accompanying `test_imtAasReferenceComparison`
test exercises this path so that MATLAB-only environments without any
reference artifacts still pass `run_all_tests`.

### Where artifacts are written

When at least one reference CSV is present, all under
`examples/output/`:

| file | content |
| ---- | ------- |
| `aas_reference_validation_summary.csv`        | one row per cut: max / RMS / main-lobe error metrics, applied thresholds, pass/fail flag |
| `aas_reference_horizontal_comparison.png`     | two-panel actual-vs-reference + error plot for the horizontal cut |
| `aas_reference_vertical_comparison.png`       | two-panel actual-vs-reference + error plot for the vertical cut |

### Pass / fail tolerances

`imtAasComparePatternCut` defaults (overridable via opts):

| field                       | default | meaning                                  |
| --------------------------- | ------- | ---------------------------------------- |
| `maxAbsErrorDb`             | `1.0`   | global max absolute error gate           |
| `rmsErrorDb`                | `0.5`   | global RMS error gate                    |
| `mainLobeMaxAbsErrorDb`     | `0.5`   | main-lobe max absolute error gate        |
| `mainLobeWindowDeg`         | `20`    | main-lobe window centered on actual peak |
| `ignoreBelowDbm`            | `-80`   | ignore points where actual & ref both below this floor |
| `interpolateReference`      | `true`  | linearly interpolate ref onto actual grid|

A comparison passes only when all three error gates are met. Failures
are reported with explicit reasons in `cmp.failReasons` and printed by
`runAasReferenceValidation`.

### Files added in this slice

| file | role |
| ---- | ---- |
| `matlab/imtAasLoadReferenceCutCsv.m`         | base-MATLAB CSV loader for reference pattern cuts |
| `matlab/imtAasComparePatternCut.m`           | actual-vs-reference comparison + pass/fail gates |
| `matlab/plotImtAasReferenceComparison.m`     | two-panel comparison plot (cuts + error) |
| `examples/runAasReferenceValidation.m`       | end-to-end reference-validation driver |
| `references/aas/README.md`                   | reference CSV format + angle conventions |
| `matlab/test_imtAasReferenceComparison.m`    | self tests, wired into `run_all_tests` |

### Scope (what this slice is NOT)

Same scope envelope as AAS-01 / AAS-02. This slice is still **antenna-face
EIRP only**: it does not add path loss, propagation, receiver I / N,
CDF / CCDF aggregation, coordination distance, FS / FSS receiver
geometry, or IMT / UE laydown.

## UE-driven beam angles for one AAS sector

`examples/runAasBeamDrivenEirp.m` adds the minimal **UE-geometry layer**
needed to generate physically consistent AAS beam steering angles for a
**single base-station sector**. The pipeline is:

```
UE positions  ->  raw beam (az, el)  ->  clipped beam (az, el)  ->  EIRP grid
                  imtAasUeToBeamAngles  imtAasApplyBeamLimits     imtAasEirpGrid
```

This layer is **not** a network laydown, **not** a multi-site cluster,
and **not** a received-power model. It only answers: *given UE positions
around one sector, what AAS beam steering angles should be used?*

### How to run

```matlab
addpath('matlab');
runAasBeamDrivenEirp
```

(or `cd examples; runAasBeamDrivenEirp`).

The driver prints the number of beams, min / max raw and clipped
steering angles, and how many beams were clipped in azimuth / elevation.
For three representative beams (boresight, sector edge, and a clipped
or closest UE) it computes the per-(az, el) EIRP grid via
`imtAasEirpGrid` and reports the peak EIRP. With the R23 reference
parameters every beam, including the clipped ones, peaks at
`78.3 dBm / 100 MHz` at its pattern peak; on a 2 deg grid the grid
maximum reads up to about 1.1 dB below that, and never above it.

### Reference deployment defaults

`imtAasSingleSectorParams(deployment)` returns the per-deployment
geometry envelope:

| deployment      | bsHeight_m | cellRadius_m | minUeDistance_m | sector |
| --------------- | ---------- | ------------ | --------------- | ------ |
| `macroUrban`    | 18         | 400          | 35              | +/-60 deg |
| `macroSuburban` | 20         | 800          | 35              | +/-60 deg |
| `microUrban`    | 6          | 180          | 5               | +/-60 deg |
| `microSuburban` | 6          | 300          | 5               | +/-60 deg |

UE height defaults to `1.5 m` and the BS sits at the origin with a
sector boresight of `0 deg` azimuth.

### Angle convention

* `steerAzDeg` is **relative to sector boresight**. `steerAzDeg = 0`
  points along boresight; positive is to the left of the boresight in
  the sector frame, matching the rest of the repo.
* `steerElDeg` is **relative to the horizon** (0 deg = horizon).
  **Negative elevation = downtilt** (UE below the BS antenna).
* The raw fields `rawSteerAzDeg` and `rawSteerElDeg` always carry the
  un-clamped pointing angles so callers can distinguish a beam that
  *fits* the steering envelope from one that *was clipped* via
  `wasAzClipped` / `wasElClipped`.

### R23 steering envelope (clipping)

`imtAasApplyBeamLimits` clamps raw steering angles to the R23 envelope:

| axis      | limit      |
| --------- | ---------- |
| azimuth   | `[-60, 60]` deg |
| elevation | `[-10, 0]` deg macro, `[-30, 0]` deg micro |

`runR23AasEirpCdfGrid` takes the elevation limits from
`aas.verticalCoverageGlobal_deg` and the azimuth limits from
`deployment.sectorHalfWidthDeg` in the nested params. Set
`aas.horizontalCoverage_deg` to match the half-width; a mismatch errors.
`metadata.elevationClampedFraction` gives the share of beams at a limit.

The vertical limit reflects the R23 vertical coverage of 90-100 deg in
the M.2101 global-theta convention, which maps to elevation
`[-10, 0]` in this repo's `(az, el)` convention.

### Sampling rules

`imtAasSampleUePositions` draws UE positions inside one sector with:

* **azimuth uniform** in `sector.azLimitsDeg` (default `+/-60 deg`).
* **radial uniform-in-area** so 2-D UE density is uniform on the
  annulus:

  ```
  r = sqrt(r_min^2 + u * (r_max^2 - r_min^2)),  u ~ U(0, 1)
  ```

  with `r_min = 35 m` (macro) or `5 m` (micro) and `r_max = sector.cellRadius_m`.

The sampler accepts an optional `seed` for deterministic draws, and
saves / restores the global RNG state on entry / exit so it does not
perturb a caller-managed Monte Carlo stream. Explicit `azRelDeg` /
`r_m` / `ueHeight_m` overrides are also supported (and validated
against the sector envelope).

### Files added in this slice

| file | role |
| ---- | ---- |
| `matlab/imtAasSingleSectorParams.m`     | per-deployment geometry + steering limits |
| `matlab/imtAasSampleUePositions.m`      | uniform-in-area UE sampler with explicit overrides |
| `matlab/imtAasUeToBeamAngles.m`         | UE position -> raw beam (az, el) |
| `matlab/imtAasApplyBeamLimits.m`        | clamp raw angles to sector / R23 limits |
| `matlab/imtAasGenerateBeamSet.m`        | one-shot wrapper: sample -> raw -> clipped |
| `examples/runAasBeamDrivenEirp.m`       | end-to-end histogram + EIRP-grid demo |
| `matlab/test_imtAasBeamAngles.m`        | self tests, wired into `run_all_tests` |

### Scope (what this slice is NOT)

This is geometry only. There is no path loss, no propagation, no
receiver, no I / N, no CDF / CCDF aggregation, no multi-site / 19-site
cluster, no IMT / UE scheduling, no FS / FSS receiver geometry, and no
coordination-distance logic.

## UE-driven sector EIRP grid

`examples/runAasUeDrivenSectorEirpGrid.m` combines the antenna-face
EIRP model with the AAS-04 UE-driven beam generator to produce the
**sector-level EIRP distribution** when one IMT AAS macro sector is
simultaneously serving `N_UE` UEs. The pipeline is:

```
UE geometry  ->  beam (az, el)  ->  per-beam EIRP grids  ->  aggregate sector EIRP grid
imtAasSampleUePositions
imtAasUeToBeamAngles
imtAasApplyBeamLimits     imtAasEirpGrid     imtAasSectorEirpGridFromBeams
```

### How to run

```matlab
addpath('matlab');
runAasUeDrivenSectorEirpGrid
```

(or `cd examples; runAasUeDrivenSectorEirpGrid`).

The driver prints `numBeams`, `sectorEirpDbm`, `perBeamPeakEirpDbm`,
the peak aggregate / envelope EIRP, and a per-beam steering table; it
saves PNG heatmaps and CSV exports under `examples/output/`.

### Power semantics (R23 macro 7.125-8.4 GHz)

`imtAasDefaultParams` carries the R23 power split explicitly:

| field                                       | value | meaning |
| ------------------------------------------- | ----- | ------- |
| `txPowerDbmPer100MHz`                       | 46.1  | conducted BS transmit power [dBm / 100 MHz] |
| `peakGainDbi`                               | 32.2  | peak composite antenna gain [dBi] |
| `sectorEirpDbm`                             | 78.3  | **sector peak** EIRP [dBm / 100 MHz] (= 46.1 + 32.2) |
| `numUesPerSector`                           | 3     | simultaneously served UEs per sector |
| `sectorEirpIncludesTwoPolarizations`        | true  | sector EIRP sums both orthogonal polarizations |
| `elementGainIncludesOhmicLoss`              | true  | the 6.4 dBi element gain already absorbs the 2 dB ohmic loss |
| `defaultSplitSectorPowerAcrossBeams`        | true  | per-beam peak EIRP = sectorEirpDbm - 10*log10(numBeams) |

Key point: **78.3 dBm / 100 MHz is the sector peak EIRP, not a
per-simultaneous-beam allowance.** A single reference beam may peak at
the full 78.3 dBm / 100 MHz, but in a 3-UE simultaneous snapshot the
sector power is split across the three BS-UE links:

```
perBeamPeakEirpDbm = sectorEirpDbm - 10*log10(numBeams)
                   = 78.3 - 10*log10(3)
                   ~ 73.53 dBm / 100 MHz
```

The aggregate sector EIRP grid is built by linear-mW power summation
over the per-beam EIRP grids:

```
aggregateEirpDbm = 10*log10(sum(10.^(perBeamEirpDbm / 10), 3))
```

When the three simultaneous beams point in identical directions, the
aggregate peak EIRP returns to ~78.3 dBm / 100 MHz (three -4.77 dB
peaks summing in linear power). When the beams point in different
directions, the aggregate peak is below 78.3 dBm / 100 MHz because each
beam contributes its own steered main lobe.

`maxEnvelopeEirpDbm` (the per-cell `max` over beams) is the
worst-direction envelope - it is **not** the aggregate; for the split
path its peak is at most `perBeamPeakEirpDbm`, and equals it where the
grid holds a beam's pattern peak.

### Files added in this slice

| file | role |
| ---- | ---- |
| `matlab/imtAasSectorEirpGridFromBeams.m`        | aggregate sector EIRP grid from a beam set (linear-mW sum) |
| `matlab/imtAasCreateDefaultSectorEirpGrid.m`    | one-shot helper (defaults + UE-driven beams + aggregate grid) |
| `matlab/plotImtAasSectorEirpGrid.m`             | aggregate / envelope / per-beam heatmaps |
| `examples/runAasUeDrivenSectorEirpGrid.m`       | end-to-end demo + CSV / PNG export |
| `matlab/test_imtAasSectorEirpGridFromBeams.m`   | self tests, wired into `run_all_tests` |

### Scope (what this slice is NOT)

This is **antenna-face EIRP only**. No path loss, no receiver antenna
gain, no I / N, no CDF / CCDF, no coordination-distance logic, no TDD
activity factor, no network loading factor, no multi-site / 19-site
cluster, no FS / FSS receiver geometry, and no IMT / UE scheduling.

## 2.7 GHz band option (`opts.band = '2p7ghz'`)

`runR23AasEirpCdfGrid` accepts an optional band selector. When no band is
given, every output is byte-identical to the R23 7.125-8.4 GHz path.

```matlab
opts = struct('band', '2p7ghz', 'environment', 'urban', 'numMc', 1000);
result = runR23AasEirpCdfGrid(opts);

% or nested params / named scenarios
result = runR23AasEirpCdfGrid(imtBandDefaultParams('2p7ghz', 'suburban'));
result = runR23AasEirpCdfGrid(r23ScenarioPreset('2p7ghz-urban'));
```

| Item | 2.7 GHz value | Source |
| --- | --- | --- |
| Band | 2700-2800 MHz, TDD, centre 2750 MHz, 100 MHz channel | Study assumption |
| Antenna | 4 x 8 sub-arrays, 3 elements each, 0.5 / 2.1 / 0.7 lambda, 3 deg sub-array tilt, 6 deg mechanical tilt, 6.4 dBi element; 26.22 dBi peak gain (`aasGeometryPreset('itu_2p7ghz_4x8')`) | ITU-R WP 5D, Annex 4.4 to Doc. 5D/716, Table 9 (1 710-4 990 MHz), urban/suburban macro |
| Power, default (`powerTier = 'rural'`) | 65 dBm/MHz EIRP = 85 dBm / 100 MHz sector peak; conducted 58.78 dBm | Study assumption by analogy to the 47 CFR 27.50 **rural-county** tier (3280 W/MHz = 65.16 dBm/MHz, rounded), used for both environments as an upper bound |
| Power, `powerTier = 'nonrural'` | 62.15 dBm/MHz = 82.15 dBm / 100 MHz; conducted 55.93 dBm | Study assumption by analogy to the 47 CFR 27.50 non-rural tier (1640 W/MHz) |
| BS height / cell radius | Urban 20 m / 400 m; suburban 25 m / 800 m | Annex 4.4 to Doc. 5D/716, Table 5-1 (2-3 GHz rows) |
| Power, `powerTier = 'itu10mhz'` / `'itu20mhz'` | 62.28 / 59.27 dBm/MHz = 82.28 / 79.27 dBm / 100 MHz | Table 9 row 1.13 (72.28 dBm) over the Table 5-1 typical channel, 10 or 20 MHz (Note 6) |
| Other deployment, TDD activity, loading | Inherited from `r23DefaultParams` | Unchanged |

**Power basis.** Part 27 doesn't cover 2700-2800 MHz. Both tiers are study
assumptions by analogy to the Part 27 mid-band base-station limits
(27.50(d), (j), (k)); the 3280 W/MHz tier applies only to counties with 100
or fewer persons per square mile, so the default urban and suburban runs are
an upper bound. `metadata.powerBasis`, `metadata.powerTier`, and
`metadata.powerSource` record which basis a run used; any override is stamped
`User override (...)` with `metadata.powerOverridden = true`.

**ITU comparison.** Table 9 gives 72.28 dBm over the Table 5-1 typical
channel for 1-3 GHz, "10 or 20 MHz" (Note 6), which is **62.28 or
59.27 dBm/MHz**. On a density basis the default tier is 2.7 to 5.7 dB above
ITU, not 12.7 dB. For the ITU density over 100 MHz, run with
`powerTier = 'itu10mhz'` (82.28 dBm) or `'itu20mhz'` (79.27 dBm).
`sectorEirpDbm = 72.28` is the ITU *total* power spread over 100 MHz
(52.28 dBm/MHz), 7 to 10 dB below the ITU density. The parameter values
were checked against Annex 4.4 to Doc. 5D/716 on 2026-11-30; every antenna
and deployment row the code uses matches.

**Mixed assumption.** The ITU 4 x 8 panel was sized for 72.28 dBm over 10 or 20 MHz.
At 85 dBm it needs about 755 W conducted at boresight, and more at wide
steering angles, because every beam is held at the sector EIRP at its own
peak (`metadata.powerAssumptionNote`).

With `opts.subband` on, the per-subband peak equals the tier density
(65 dBm/MHz by default). That is an identity of the model (sector EIRP minus
10·log10(bandwidth)), not a regulatory compliance check.

**Overrides and mixes.** An explicit `band` that disagrees with supplied
nested params raises `runR23AasEirpCdfGrid:bandParamsMismatch`. A nested
`bs.maxEirpPerSector_dBm` edit (including the `r23ScenarioPreset`
`maxEirpPerSector_dBm` override) is honored with the band's default preset; a
non-default preset (for example `ctia_7ghz_1x6`) applies its own power. A
sector EIRP above the power tier's density sets
`metadata.eirpDensityExceedsLimit` and warns. Flat `bandwidthMHz`,
`frequencyMHz`, `bsHeight_m`, and `cellRadius_m` aren't runner options; they
warn `runR23AasEirpCdfGrid:ignoredFlatOption`.

**Channel width.** In every band, the power is a density. When
`channelBandwidth_MHz` changes, the sector EIRP follows it at the same
dBm/MHz: 65 dBm/MHz is 85 dBm over 100 MHz and 88.01 dBm over 200 MHz. At
7 GHz, 78.3 dBm over 100 MHz is 81.31 dBm over 200 MHz (ITU-R WP 5D
Annex 4.15 to Doc. 5D/1191, Tables 4A-2 and 4A-48, Note 3), and the power of the other 7 GHz geometry
presets scales the same way. The antenna gain stays the
same and conducted power changes. An explicit `maxEirpPerSector_dBm` wins.
In nested params that you edit by hand, an EIRP still at the default 100 MHz
value counts as unedited; use `r23ScenarioPreset` with both overrides, or the
flat `maxEirpPerSector_dBm` option, to hold that total.

**Nested antenna edits.** The geometry preset sets the array fields, so an
edited `aas.numRows`, tilt, or spacing raises `nestedGeometryIgnored`. Pass the
flat option (`arrayRows`, `mechanicalDowntiltDeg`, and so on) instead. A band
preset without its `band` raises `presetRequiresBand`, and a `deployment` that
disagrees with the environment raises `deploymentMismatch`.

Frequency is metadata only: the antenna math works in wavelengths, so no
antenna-math file changed. No independent in-repo check of the 4 x 8 pattern
has run (the pycraf gate skips without numpy, and the planned Phased Array
cross-check is deferred). See `docs/PLAN_2p7GHz_band_option.md`,
`test_runR23AasEirpCdfGrid_band2p7`, and
`test_runR23AasEirpCdfGrid_band2p7_overrides`.

### Recreate the 10,000-draw study

To run the 2.7 GHz and 4.4-4.94 GHz heatmaps with one script and two Excel
workbooks, see [`recreate_study`](recreate_study/README.md). The script downloads
this code, runs the tests, and compares your results with the study.

### Baseline macro-cell heatmap in dBm/MHz

`examples/runBand2p7MacroBaseline.m` runs the 2.7 GHz macro baseline (the
rev 34 settings: 10,000 snapshots, 2 x 1 deg full-sphere grid, panel frame)
at one of the two Part 27-analogy tiers and writes every EIRP output in
dBm/MHz. It accepts only `'rural'` (65 dBm/MHz) and `'nonrural'`
(62.15 dBm/MHz), and it asserts the sector peak and the power self-check on
every run.

```matlab
addpath('matlab', 'examples');
s = runBand2p7MacroBaseline();                            % urban, 65 dBm/MHz
s = runBand2p7MacroBaseline('powerTier', 'nonrural');     % 62.15 dBm/MHz
s = runBand2p7MacroBaseline('environment', 'suburban');   % 25 m, 800 m
% smoke test, about a minute:
s = runBand2p7MacroBaseline('numMc', 50, 'azGridDeg', -60:4:60, ...
    'elGridDeg', -20:2:10, 'makePlots', false);
```

It writes `summary.json`, a per-cell percentile CSV (P5, P50, P95, P99 in
dBm/MHz), and a figure to `examples/output/band2p7_baseline_<tier>_<env>/`.
The runner computes EIRP per 100 MHz channel; the script subtracts
10·log10(100) = 20 dB, an exact offset.

### Working paper

`docs/2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md` (and `.docx`) states
every EIRP in dBm/MHz and uses only the two Part 27-analogy tiers.
`docs/2p7GHz_Working_Paper_Graphics_Ideas.md` proposes 20 graphics that
explain how the simulation works.

The working paper's Figures 1 through 5 and the numbers its results
section quotes come from one script:

```matlab
addpath('matlab', 'examples');
makeBand2p7WorkingPaperFigures();   % rev 34 run, about 3 minutes
```

It writes the PNGs and `figure_numbers.json` to `docs/figures/2p7ghz/`.

## 4.9 GHz band option (`opts.band = '4p9ghz'`)

```matlab
opts = struct('band', '4p9ghz', 'environment', 'urban', 'numMc', 1000);
result = runR23AasEirpCdfGrid(opts);       % 65 dBm/MHz
opts.powerTier = 'plus3db';
result = runR23AasEirpCdfGrid(opts);       % 68 dBm/MHz
```

| Item | Value | Source |
| --- | --- | --- |
| Band | 4400-4940 MHz, center 4670 MHz, TDD, 100 MHz channel | Study choice |
| Power | `'baseline'` 65 dBm/MHz = 85 dBm / 100 MHz; `'plus3db'` 68 dBm/MHz = 88 dBm / 100 MHz | Study assumptions, not a rule limit or an ITU value |
| Antenna | 4 x 8 sub-arrays, 26.22 dBi (`itu_4p9ghz_4x8`) | ITU-R 5D/989 Annex 4.4 Table 18; the same values in 5D/716 Annex 4.4 Table 9 |
| Deployment | Urban 20 m / 400 m; suburban 25 m / 800 m | 5D/989 Annex 4.4 Table 11; 5D/716 Table 6-1 |

- **The baseline heatmap equals the 2.7 GHz rural-tier heatmap** for the
  same seed. The antenna (in wavelengths), heights, radii, and power are the
  same, and carrier frequency is metadata only. The bands differ in path loss
  and receivers, which this repo doesn't model.
- **`'plus3db'` raises the minimum, maximum, and mean EIRP by 3 dB** in every
  cell.
- 65 dBm/MHz is 8.7 to 12.7 dB above the ITU density (72.28 dBm over a 40 to
  100 MHz channel).
- Totals are per 100 MHz channel, not for the whole band.
- In both bands, a `powerTier` with a different `aasGeometryPreset` errors
  (`tierPresetConflict`), because that preset brings its own power.

Scenario presets: `4p9ghz-urban` and `4p9ghz-suburban`. Example:
`examples/runBand4p9EirpCdfGridExample.m`. Test: `test_band4p9`.

## R23 7/8 GHz Extended AAS EIRP CDF-grid MVP

`runR23AasEirpCdfGrid(opts)` is the **source-aligned MVP** for the
R23 7.125-8.4 GHz Extended AAS per-(az, el) **EIRP CDF-grid generator**.
It is `imtAasDefaultParams` + `imtAasGenerateBeamSet` +
`imtAasSectorEirpGridFromBeams` driven by a streaming Monte Carlo loop:
each draw samples `numBeams` UE-driven beam steering angles, builds the
aggregate antenna-face sector EIRP grid by linear-mW summation across
the simultaneous beams, and updates a fixed-size per-cell histogram.
The full per-draw EIRP cube is **never** materialised.

This is **antenna-face EIRP only**. There is **no path loss**, **no
receiver antenna**, **no receiver gain**, **no I / N**, **no
propagation**, **no coordination distance**, and **no 19-site
laydown** in this slice.

### How to run

```matlab
addpath('matlab');

% Default 1000-draw run on the full grid, urban macro, 3 simultaneous UEs
out = runR23AasEirpCdfGrid();

% End-to-end example: 100 draws, plots, CSV + metadata under examples/output/
runR23AasEirpCdfGridExample
```

#### Parameterized usage

`runR23AasEirpCdfGrid` accepts (a) a flat `opts` struct, (b) a nested
parameter struct from `r23DefaultParams(environment)`, or (c)
`'Name', Value` pairs. The number of UEs per sector, the maximum sector
EIRP, and the deployment environment (`'urban'` / `'suburban'`) are all
input-configurable - none are baked into helper functions.

```matlab
% Default run (urban, 3 UEs/sector, 78.3 dBm/100 MHz sector EIRP)
out = runR23AasEirpCdfGrid();

% Suburban macro preset via the centralized parameter builder
params = r23DefaultParams("suburban");
out    = runR23AasEirpCdfGrid(params);

% Tune individual fields on the nested params struct
params = r23DefaultParams("suburban");
params.ue.numUesPerSector       = 10;       % 10 UEs/sector
params.bs.maxEirpPerSector_dBm  = 75;       % 75 dBm/100 MHz sector EIRP
out = runR23AasEirpCdfGrid(params);

% Same overrides via name-value pairs
out = runR23AasEirpCdfGrid( ...
    'environment',          'suburban', ...
    'numUesPerSector',      10, ...
    'maxEirpPerSector_dBm', 75);

% Pointing heatmaps (azimuth / elevation per (az, el) grid cell)
plotR23AasPointingHeatmap(out, 'azimuth');
plotR23AasPointingHeatmap(out, 'elevation');
```

Recognised flat `opts` fields and name-value keys (all optional):

| key                       | default                          | meaning |
| ------------------------- | -------------------------------- | ------- |
| `numUesPerSector`         | `3`                              | UEs per sector (a.k.a. `numBeams`); positive integer |
| `maxEirpPerSector_dBm`    | `78.3`                           | sector peak EIRP [dBm / 100 MHz]; finite scalar |
| `environment`             | `'urban'`                        | `'urban'` (`'macroUrban'`) or `'suburban'` (`'macroSuburban'`) |
| `numMc`                   | `1000`                           | Monte Carlo draws (a.k.a. `numSnapshots`) |
| `azGridDeg`               | `-180:1:180`                     | azimuth grid [deg] |
| `elGridDeg`               | ` -90:1:90`                      | elevation grid [deg] |
| `binEdgesDbm`             | `-100:1:120`                     | histogram bin edges [dBm] |
| `percentiles`             | `[1 5 10 20 50 80 90 95 99]`     | percentile maps to compute |
| `seed`                    | `1`                              | RNG seed (set once at start) |
| `splitSectorPower`        | `true`                           | split sector EIRP across simultaneous beams |
| `computePointingHeatmap`  | `true`                           | compute mean pointing-angle heatmaps |
| `mcChunkSize`             | `min(numMc,500)`                 | positive integer number of draws per processing chunk |
| `progressEvery`           | `0`                              | print progress every N draws |
| `outputCsvPath`           | `''`                             | optional `p000:p100` table CSV |
| `outputMetadataPath`      | `''`                             | optional JSON / text metadata sidecar |
| `outputFrame`             | `'global'`                       | observation-grid frame: `'global'` (curved, default), `'sector'` (alias of global), or `'panel'` (flat); case-insensitive |

#### Observation frame: `'global'` (curved, default) vs `'panel'` (flat)

By default the per-direction EIRP maps are reported in the **sector /
global frame** (`outputFrame = 'global'`, alias `'sector'`). In that frame
the mechanical downtilt is applied as a coordinate **rotation** of the
observation grid into the panel's local frame (ITU-R IMT characteristics
Note 8 / 3GPP TR 36.814 A.2.1.6.2). This is correct and standards-
conformant, and is why iso-gain / null bands appear **curved** across
azimuth: a feature that sits at a fixed panel elevation maps to an azimuth-
dependent sector elevation. The default is unchanged.

Set `outputFrame = 'panel'` to opt into the **un-rotated panel (local)
frame**. The supplied `az`/`el` axes are then interpreted as already being
panel-frame directions, so the observation-grid rotation is skipped and the
same features come out **flat** (constant elevation across azimuth). No
interpolation and no `NaN` filling is introduced — only the frame that the
`az`/`el` axes *label* changes.

```matlab
opts = struct();
opts.aasGeometryPreset = 'ctia_7ghz_1x6';
opts.outputFrame       = 'panel';        % flat panel-frame maps
result = runR23AasEirpCdfGrid(opts);
% result.metadata.outputFrame -> 'panel'
```

Important: the gain at any given **physical** direction is identical in
both frames — the electronic beam steering is always rotated from the
sector frame regardless of the choice, so only the observation grid is
affected. Note that in the panel frame `el = 0` is the *tilted boresight*,
so bands sit roughly `mechanicalDowntiltDeg` degrees away from where a
sector-frame reference would place them. Omitting `outputFrame` behaves
exactly as before. The same field is honored on the deterministic path via
`cfg.observationFrame = 'panel'` for `imt_r23_aas_eirp_grid` (and on the
`imtAas*` primitives via `params.observationFrame`).

#### Suburban macro defaults (vs urban)

| field                                      | urban  | suburban |
| ------------------------------------------ | ------ | -------- |
| `params.deployment.cellRadius_m`           | 400    | 800      |
| `params.deployment.bsHeight_m`             | 18     | 20       |
| `params.deployment.bsDensityPerKm2`        | 10     | 2.4      |
| `params.deployment.belowRooftopFraction`   | 0.65   | 0.15     |

The Extended AAS antenna table (8 x 16 sub-array, 6.4 dBi element gain,
90/65 deg beamwidths, 30 dB front-to-back, 0.5 / 2.1 / 0.7 lambda
spacings, 3 deg sub-array downtilt, 6 deg mechanical downtilt, +/- 60
deg horizontal coverage, 90-100 deg global-theta vertical coverage) is
**identical** for macro urban and macro suburban at 7.125-8.4 GHz.

#### Output struct

| field             | meaning |
| ----------------- | ------- |
| `out.params`           | flat `imtAasDefaultParams`-shaped struct used (with overrides applied) |
| `out.nestedParams`     | nested `r23DefaultParams` struct with the values that ran, flat options included. Pass it back in to repeat the run, and repeat the options that aren't nested fields (geometry, `outputFrame`, `clampElevation`, `ueCountModel`, `beamSelection`, and the optional layers; `out.opts` lists them) |
| `out.sector`           | `imtAasSingleSectorParams` deployment / steering envelope |
| `out.stats`            | streaming aggregator (counts, sum_lin_mW, min/max, mean_dBm, ...) |
| `out.percentileMaps`   | per-cell percentile EIRP maps |
| `out.pointing`         | mean pointing azimuth / elevation per grid cell (degrees) |
| `out.selfCheck`        | power-semantics self-check (`pass`/`warn`/`fail` status, expected vs observed sector / per-beam peak EIRP) |
| `out.metadata`         | run metadata: environment, numUesPerSector, maxEirpPerSector_dBm, sourceDefault, scenarioPreset / sourceReference (if a preset was used), no-path-loss caveats |

#### R23 scenario presets (reproducible baselines)

`r23ScenarioPreset` is a thin reproducibility / configuration layer on
top of `r23DefaultParams`. It selects a named, source-grounded R23
study configuration, stamps explicit scenario / source metadata, and
forwards optional overrides into the existing nested params struct. It
is **not** a new propagation model, scheduler, or network-loading
implementation — it is a way to run named R23-aligned studies
consistently and to compare runs safely.

```matlab
% Urban macro baseline (R23 7.125-8.4 GHz)
params = r23ScenarioPreset("urban-baseline");
out    = runR23AasEirpCdfGrid(params);

% Suburban macro baseline (R23 7.125-8.4 GHz)
params = r23ScenarioPreset("suburban-baseline");
out    = runR23AasEirpCdfGrid(params);

% Lightweight per-call override (e.g. 10 UEs / sector)
params = r23ScenarioPreset("urban-baseline", ...
                           "numUesPerSector", 10);
out    = runR23AasEirpCdfGrid(params);
```

Canonical preset contents (all source-grounded against the existing
R23 / ITU-R IMT macro reference):

| field                                       | urban-baseline | suburban-baseline |
| ------------------------------------------- | -------------- | ----------------- |
| `params.deployment.environment`             | `urban`        | `suburban`        |
| `params.deployment.cellRadius_m`            | 400            | 800               |
| `params.deployment.bsHeight_m`              | 18             | 20                |
| `params.deployment.bsDensityPerKm2`         | 10             | 2.4               |
| `params.ue.numUesPerSector`                 | 3              | 3                 |
| `params.bs.maxEirpPerSector_dBm`            | 78.3           | 78.3              |
| `params.bs.channelBandwidth_MHz`            | 100            | 100               |
| `params.sim.randomSeed`                     | 20260101       | 20260102          |

Both presets share the R23 7.125-8.4 GHz Extended AAS macro antenna
table (8 x 16 sub-array, 6.4 dBi element gain, 90/65 deg beamwidths,
0.5 / 2.1 / 0.7 lambda spacings, 3 deg sub-array downtilt, 6 deg
mechanical downtilt) and the 78.3 dBm / 100 MHz sector peak EIRP.

Every preset stamps explicit metadata that propagates into
`out.metadata`:

| metadata field                              | meaning |
| ------------------------------------------- | ------- |
| `metadata.scenarioPreset`                   | canonical preset name |
| `metadata.scenarioCategory`                 | e.g. `baseline` |
| `metadata.sourceReference`                  | text reference to R23 source assumptions |
| `metadata.reproducible`                     | `true` for preset-driven runs |
| `metadata.presetOverrides`                  | overrides actually applied |
| `metadata.referenceOnly.networkLoadingFactor` | reference value (NOT active in EIRP-grid run) |
| `metadata.referenceOnly.bsTddActivityFactor`  | reference value (NOT active in EIRP-grid run) |

> **Note.** `referenceOnly.*` values are stamped purely for traceability
> against R23 study assumptions. The current MVP does **not** model
> network loading, TDD activity, clutter, rooftop, or scheduler
> behaviour. Rooftop / clutter / below-rooftop assumptions are
> intentionally **not** exposed at the preset layer. These remain
> antenna-face EIRP runs only.

To compare two scenarios side-by-side:

```matlab
a = r23ScenarioPreset("urban-baseline");
b = r23ScenarioPreset("suburban-baseline");
diff = compareR23ScenarioMetadata(a, b);
```

`compareR23ScenarioMetadata` returns a struct array of
`field` / `a` / `b` / `equal` entries for the canonical scenario
fields and prints a small diff table by default. Pass
`'Print', false` to suppress the printout.

To exercise the full preset workflow (urban + suburban + diff +
self-check) end-to-end:

```matlab
runR23ScenarioPresetExample
```

This runs both presets through `runR23AasEirpCdfGrid`, renders the
mean EIRP and pointing-azimuth heatmaps, prints metadata + scenario
differences + the power-semantics self-check, and saves PNGs under
`examples/output/r23_scenario_presets/`.

#### AAS geometry presets (R23/ITU default and CTIA 7 GHz 1x6)

`runR23AasEirpCdfGrid` accepts a name-value `aasGeometryPreset`
argument that selects the radiating-subarray geometry used by the IMT
AAS EIRP model. This is a **transmit-side antenna change only** — no
propagation, no clutter, no receiver modeling, no UE uplink, no
deployment laydown is touched.

```matlab
% R23/ITU default (unchanged behaviour)
resultDefault = runR23AasEirpCdfGrid();

% Explicit R23/ITU default
resultR23 = runR23AasEirpCdfGrid("aasGeometryPreset","r23_1x3_default");

% CTIA 7 GHz 1x6 sensitivity case
resultCtia = runR23AasEirpCdfGrid("aasGeometryPreset","ctia_7ghz_1x6");

% Custom override
resultCustom = runR23AasEirpCdfGrid( ...
    "aasGeometryPreset","custom", ...
    "arrayRows", 4, ...
    "arrayCols", 16, ...
    "subarrayElementRows", 6, ...
    "subarrayElementCols", 1, ...
    "subarrayElementVerticalSpacingLambda", 0.7, ...
    "radiatingSubarrayHorizontalSpacingLambda", 0.5, ...
    "radiatingSubarrayVerticalSpacingLambda", 4.2, ...
    "subarrayDowntiltDeg", 3, ...
    "mechanicalDowntiltDeg", 6, ...
    "elementGainDbi", 6.4, ...
    "sectorEirpDbm", 90.8, ...
    "conductedPowerDbm", 58.6);
```

`runR23AasEirpCdfGrid()` (no arguments) is exactly equivalent to
`runR23AasEirpCdfGrid("aasGeometryPreset","r23_1x3_default")`. The
R23/ITU configuration remains the default model. It represents the
source-aligned Extended AAS baseline used for WRC-27 sharing studies.

| field                                              | r23_1x3_default | ctia_7ghz_1x6 |
| -------------------------------------------------- | --------------- | -------------- |
| `arrayRows`                                        | 8               | 4              |
| `arrayCols`                                        | 16              | 16             |
| `subarrayElementRows`                              | 3               | 6              |
| `subarrayElementCols`                              | 1               | 1              |
| `subarrayElementVerticalSpacingLambda`             | 0.7             | 0.7            |
| `radiatingSubarrayHorizontalSpacingLambda`         | 0.5             | 0.5            |
| `radiatingSubarrayVerticalSpacingLambda`           | 2.1             | 4.2            |
| `subarrayDowntiltDeg`                              | 3               | 3              |
| `mechanicalDowntiltDeg`                            | 6               | 6              |
| `elementGainDbi`                                   | 6.4             | 6.4            |
| `sectorEirpDbm`                                    | 78.3            | 90.8           |
| `conductedPowerDbm`                                | 46.1            | 58.6           |
| total physical elements across two polarizations    | 768             | 768            |
| `calculatedSubarrayGainDb` (= `10*log10(L)`)        | ~4.77           | ~7.78          |
| `calculatedArrayGainDb` (= `10*log10(N_H * N_V)`)   | ~21.07          | ~18.06         |
| `calculatedAntennaGainDbi`                          | ~32.24          | ~32.24         |

The `ctia_7ghz_1x6` preset represents the CTIA 7 GHz AAS
design/sensitivity case based on the table showing a 4x16 subarray
configuration, six elements per subarray, 768 total elements across two
polarizations, approximately 32.2 dBi antenna gain, and approximately
90.8 dBm total macrocell EIRP at 58.6 dBm conducted power. No public source
for that table is on record, so name one before you cite the values. Note that
the CTIA preset rebalances the vertical aperture (more elements per
subarray, fewer radiating subarrays) and increases conducted power /
sector EIRP — the antenna gain stays at ~32.2 dBi.

The resolved geometry is propagated into `out.metadata.aasGeometry`
for auditability:

| `out.metadata.aasGeometry` field                    | meaning |
| --------------------------------------------------- | ------- |
| `aasGeometryPreset`                                 | canonical preset name |
| `arrayRows`, `arrayCols`                            | radiating sub-array grid per polarization |
| `subarrayElementRows`, `subarrayElementCols`        | physical elements inside one sub-array |
| `subarrayElementVerticalSpacingLambda`              | intra-subarray vertical element spacing [lambda] |
| `radiatingSubarrayHorizontalSpacingLambda`          | radiating sub-array horizontal spacing [lambda] |
| `radiatingSubarrayVerticalSpacingLambda`            | radiating sub-array vertical spacing [lambda] |
| `subarrayDowntiltDeg`, `mechanicalDowntiltDeg`      | electrical / mechanical downtilt [deg] |
| `elementGainDbi`                                    | single-element absolute gain [dBi] |
| `calculatedSubarrayGainDb`                          | `10*log10(subarrayElementRows*subarrayElementCols)` |
| `calculatedArrayGainDb`                             | `10*log10(arrayRows*arrayCols)` |
| `calculatedAntennaGainDbi`                          | `elementGainDbi + calculatedSubarrayGainDb + calculatedArrayGainDb` |
| `totalPhysicalElementsAcrossPolarizations`          | `2 * arrayRows * arrayCols * subarrayElementRows * subarrayElementCols` |
| `sectorEirpDbm`                                     | preset / resolved sector peak EIRP [dBm / 100 MHz] |
| `totalConductedPowerDbm`                            | preset / resolved total conducted power [dBm] |

The preset layer fails closed on bad input: unknown preset names,
non-positive / non-integer subarray or array dimensions, non-finite
spacings or gains, and unknown override field names all raise MATLAB
errors with stable identifiers.

To run all three presets side-by-side and print the resolved geometry:

```matlab
runAasGeometryPresetExample
```

#### Power-semantics self-check

`runR23AasEirpCdfGrid` includes a lightweight runtime self-check that
guards against future EIRP normalization or aggregation regressions
(power double-counting, missing per-beam split, etc.). After the
streaming pass it compares the observed grid maximum to the expected
sector peak / per-beam peak EIRP and writes the result into
`out.selfCheck.powerSemantics`:

| field                                   | meaning |
| --------------------------------------- | ------- |
| `expectedSectorPeakEirp_dBm`            | sector peak EIRP budget (`maxEirpPerSector_dBm`) |
| `expectedPerBeamPeakEirp_dBm`           | per-beam peak EIRP (sector peak minus `10*log10(numUesPerSector)` when split) |
| `observedMaxGridEirp_dBm`               | max of `stats.max_dBm` across the (az, el) grid |
| `peakShortfall_dB`                      | expected per-beam peak minus observed |
| `tolerance_dB`                          | numeric slack (default 1e-6 dB) |
| `warnShortfallThreshold_dB`             | soft-warn threshold (default 3 dB) |
| `splitSectorPower`                      | echoed input flag |
| `status`                                | `pass` / `warn` / `fail` |
| `message`                               | human-readable summary |

Decision rules:

- **HARD FAIL** — `runR23AasEirpCdfGrid` raises
  `runR23AasEirpCdfGrid:powerSelfCheckFail` if any observed EIRP
  exceeds the sector peak EIRP budget by more than the tolerance.
  This indicates a real bug in EIRP normalization / aggregation /
  per-beam splitting.
- **SOFT WARN** — `runR23AasEirpCdfGrid` issues
  `runR23AasEirpCdfGrid:powerSelfCheckWarn` if the observed peak is
  more than 3 dB below the expected per-beam peak. This is
  informational only: coarse grids, random steering, and beam
  splitting may legitimately prevent the sampled grid from landing on
  the beam peak. The run continues normally.
- **PASS** — otherwise.

The standalone helper `r23PowerSemanticsSelfCheck` may also be called
directly with `(observedMax_dBm, sectorEirpDbm, perBeamPeakEirpDbm,
splitSectorPower)` for unit testing.

### UE-driven 3-beam sector snapshots

Each Monte Carlo draw represents one *sector snapshot* of `numBeams`
simultaneously served UEs. `imtAasGenerateBeamSet`:

```
imtAasSampleUePositions  ->  imtAasUeToBeamAngles  ->  imtAasApplyBeamLimits
```

samples UE positions uniformly in area within the sector annulus, maps
each to a raw beam steering angle, and clamps to the R23 steering
envelope (`az ∈ [-60, 60]`, `el ∈ [-10, 0]` deg). The per-beam EIRP
grids are produced by `imtAasEirpGrid` and combined into the aggregate
grid by `imtAasSectorEirpGridFromBeams`:

```
aggregateEirpDbm = 10*log10(sum(10.^(perBeamEirpDbm / 10), 3))
```

### Power semantics (R23 macro 7.125-8.4 GHz)

| field                       | value | meaning |
| --------------------------- | ----- | ------- |
| `txPowerDbmPer100MHz`       | `46.1` | conducted BS transmit power [dBm / 100 MHz] |
| `peakGainDbi`               | `32.2` | peak composite antenna gain [dBi] |
| `sectorEirpDbm`             | `78.3` | **sector peak** EIRP [dBm / 100 MHz] = 46.1 + 32.2 |
| `numUesPerSector`           | `3`    | simultaneously served UEs per sector |
| `defaultSplitSectorPowerAcrossBeams` | `true` | per-beam peak EIRP split across simultaneous beams |

Key points:

* A **single reference beam** may peak at the full sector EIRP,
  `78.3 dBm / 100 MHz`.
* In a **3-UE simultaneous snapshot** the sector power is split across
  the three BS-UE links:
  ```
  perBeamPeakEirpDbm = sectorEirpDbm - 10*log10(numBeams)
                     = 78.3 - 10*log10(3)
                     ~ 73.53 dBm / 100 MHz
  ```
* The aggregate sector EIRP grid is a **linear power sum** across the
  simultaneous beams (not an envelope). When the three beams point in
  identical directions the aggregate peak returns to ~78.3 dBm/100 MHz
  (three -4.77 dB peaks summing in linear power); when they point in
  different directions the aggregate peak is below 78.3 dBm/100 MHz.

### Streaming histograms / percentile maps

`runR23AasEirpCdfGrid` reuses `update_eirp_histograms` and
`eirp_percentile_maps`, so a 65,341-cell `(az, el)` grid with
`numMc = 1e4` runs without materialising the ~4.9 GiB (5.2 GB) raw EIRP cube.
The streaming aggregator is the only state that grows with grid size,
not with `numMc`.

### CDF semantics

`out.percentileMaps` is the source-side Monte Carlo CDF over UE-driven
beam pointings, **not** a time-probability distribution. There is no
TDD activity factor, no network loading, and no propagation in this
slice; do not interpret percentiles as the probability that a victim
receiver sees a given EIRP unless those layers are added downstream.

### Optional SSB broadcast sweep + time-weighted EIRP (`opts.ssb`)

`runR23AasEirpCdfGrid` can additionally model the **always-on SSB
broadcast beam sweep** and combine it with the UE-driven traffic grid
into a **3GPP-time-weighted** EIRP grid. The feature is fully driven
through a nested `opts.ssb` struct and is **default-off**:

```matlab
opts = struct();
opts.aasGeometryPreset = 'r23_1x3_default';
opts.ssb = struct();                          % presence enables the sweep (all defaults)
opts.ssb.timeBudget.frame.loadFactor = 0.20;  % network load gating PDSCH + USS-PDCCH
result = runR23AasEirpCdfGrid(opts);

result.ssb           % SSB sweep grid (envelope_dBm, timeAvg_dBm, per-beam ...)
result.timeWeighted  % Pbar = alphaSweepPower*S + alphaUe*T (avg_dBm, peak_dBm, share)
result.metadata.includesSsbSweep   % true
```

When `opts.ssb` is absent or `[]`, the outputs (`stats`,
`percentileMaps`, the power self-check, and every metadata field except
the new boolean `metadata.includesSsbSweep`) are **byte-identical** to a
run without the feature for a fixed seed. The SSB results are attached to
**new** output fields (`out.ssb`, `out.timeWeighted`) and the traffic
`stats` struct is never mutated.

The sweep beams are evaluated through the **same antenna engine** as the
traffic beams (`imtAasSectorEirpGridFromBeams`): identical normalization,
mechanical-tilt transform and `observationFrame`. No Phased Array System
Toolbox / 5G Toolbox dependency is introduced.

#### Two-class duty-cycle model

Every DL emission in TS 38.214 is counted in OFDM symbols/second
(`imtAasDlFrameTimeBudget`) and collapsed onto two spatial map classes:

| class    | signals                                            | spatial footprint |
| -------- | -------------------------------------------------- | ----------------- |
| `sweep`  | SSB + SIB1 + CSS-PDCCH + TRS (+ beam-mgmt CSI-RS, PRS) | the SSB beam sweep tiers |
| `ue`     | PDSCH + USS-PDCCH + per-UE CSI-RS                   | the served-beam traffic grid |

The duty-cycle fractions `alphaSweep` (load-independent) and `alphaUe`
(scales with `loadFactor`) are time shares. The sweep signals are also
narrower than the channel, so each one's time is weighted by the share of
the channel that it fills, at the power density of the traffic:

| Signal | Bandwidth at 30 kHz | Source | Power in 100 MHz |
| ------ | ------------------- | ------ | ---------------- |
| SSB | 7.2 MHz (240 subcarriers) | TS 38.211 7.4.3.1 | −11.4 dB |
| SIB1 and common PDCCH | 17.28 MHz (48 resource blocks) | study assumption | −7.6 dB |
| TRS | 18.72 MHz (52 resource blocks) | TS 38.214 5.1.6.1.1 | −7.3 dB |
| Beam-management CSI-RS, PRS | whole channel | study assumption | 0 dB |

Set another width with the `bandwidth_MHz` field of each signal
(`cssBandwidth_MHz` for the common PDCCH). The default SIB1 count is one
12-symbol message in each SSB beam every 20 ms, the repetition that
TS 38.331 gives for multiplexing pattern 1. Where that doesn't fit (a sparse
downlink pattern or many beams), the budget errors; set
`sib.symbolsPerSsbPeriod`.

```
Pbar = alphaSweepPower * S + alphaUe * T     (linear mW)
   alphaSweepPower = sum over sweep signals of (time share x power share)
   S  = 10.^(ssb.timeAvg_dBm/10)             sweep conditional mean (mean over sweep beams)
   T  = stats.mean_lin_mW                    UE/traffic conditional mean (Monte Carlo)
avg_dBm = 10*log10(Pbar)
```

with `alphaIdle = max(1 - alphaSweep - alphaUe, 0)` being the idle/UL
time that radiates nothing. `out.ssb` holds each sweep beam at the full
sector EIRP, which is right for a power density in dBm/MHz. Use
`out.timeWeighted` for power over the channel.

#### Worst-case envelope vs. time-average

Two distinct quantities are returned and must not be conflated:

* **`timeWeighted.avg_dBm`** — the **time-average** EIRP per direction
  (duty-cycle weighted). Use this for average-power / long-term
  coexistence metrics.
* **`timeWeighted.peak_dBm`** — the **worst-case envelope**: the higher
  of `stats.max_dBm` and the sweep peak per direction (an envelope,
  **not** a power sum). The sweep peak is `ssb.envelope_dBm` scaled to the
  widest sweep signal: 7.3 dB lower with the default frame. Use this for
  worst-case / instantaneous limits on channel power.

`timeWeighted.sweepShareOfAvg = alphaSweepPower*S ./ Pbar` (in `[0,1]`) is the
fraction of the time-average power contributed by the broadcast sweep; it
is high near the horizon broadcast tiers and low in steep-down traffic
directions.

#### `opts.ssb` schema

| field | default | meaning |
| ----- | ------- | ------- |
| `opts.ssb` | absent → disabled | struct presence enables the sweep |
| `.enable` | `true` (when struct) | master on/off |
| `.coarseConf` | `[3 3 2]` (= 8 SSBs) | az-beams per elevation tier |
| `.elTiersDeg` | `[6 0 -3]` | elevation per tier [deg] (0 = horizon, + above, − below) |
| `.azRangeDeg` | `sector.azLimitsDeg` (± 60) | sweep azimuth span |
| `.azPointsDeg` / `.elPointsDeg` | — | explicit per-beam lists (override `coarseConf` / `elTiersDeg`) |
| `.splitSectorPower` | `false` | each SSB beam peaks at the full sector EIRP |
| `.timeBudget.frame.*` | TS 38.214 (preferred) | frame-based symbol budget (see below) |
| `.timeBudget.{numSSB,symbolsPerSSB,ssbScs_kHz,ssbPeriod_ms,dlFraction,loadFactor}` | — | legacy simple budget (back-compat). Giving both budgets is an error. |

The above-horizon `+6` / `0` deg tiers are intentional and are **not**
clamped to the `[-10, 0]` traffic envelope (`imtAasCompositeGain`
validates electronic steering only to ± 90 deg).

The **frame** time budget (`opts.ssb.timeBudget.frame`) follows TS 38.214
V19.2.0: `scs_kHz` (30), `loadFactor` (0.20), `tdd`
(`.dlSlots .specialDlSymbols .ulSlots .periodSlots` = DDDSU `[3 10 1 5]`),
`ssb` (`.L` defaults to the sweep beam count, `.symbolsPerBlock` 4,
`.period_ms` 20), `sib`, `pdcch` (`.coresetSymbols` 1, 2, or 3,
`.broadcastShare` 0.2), `trs` (`.mapClass` `'sweep'` or `'ue'`),
`csirsUe` (`.numUes` defaults to `numUesPerSector`), `csirsBeamMgmt`,
`prs`, and `pdsch` (`.mappingType` / `.L`, validated against Table
5.1.2.1-1). See `imtAasDlFrameTimeBudget` for the per-term derivation.

### Time / activity model — one source of truth

There is **ONE** activity model: the symbol-counted DL frame budget
(`imtAasDlFrameTimeBudget`, 3GPP TS 38.214). Every time/activity output
is a view of that one budget. The standalone `tddActivityFactor` /
`networkLoadingFactor` knobs are **legacy** — kept for back-compat, but
they are *not* derived from the frame budget and can disagree with it.

Two distinct questions, two distinct outputs, **one** budget behind both:

| question | output | how |
| -------- | ------ | --- |
| What is the long-term / I-N **time-average** EIRP per direction? | `out.timeWeighted.avg_dBm` | `alphaSweepPower*S + alphaUe*T` (linear), duty-cycle weighted |
| What is the absolute **worst case** per direction? | `out.timeWeighted.peak_dBm` | `max(stats.max_dBm, scaled ssb.envelope_dBm)` (envelope, not a power sum) |
| What EIRP is exceeded **X % of the time**? | `out.activityWeightedPercentileMaps` | CDF view: on-fraction `p`, off-region = the always-on sweep levels |

The **"% of time exceeded" CDF** (`out.activityWeightedPercentileMaps`,
opt-in via `opts.activityWeightedCdf`) is the CDF view of the *same*
model. Its unconditional CDF is

```
F(x) = (1 - p) * [off floor] + p * F_on(traffic)
```

`opts.activityModel` selects where `p` and the off floor come from:

| `opts.activityModel` | on-fraction `p` | off-region floor |
| -------------------- | --------------- | ---------------- |
| `'legacy'` (default) | `tddActivityFactor * networkLoadingFactor` | scalar `opts.activityOffFloorDbm` (default `-Inf`) |
| `'frame'`            | `alphaUe` from `imtAasDlFrameTimeBudget` | split: `alphaSweep` at the levels of the sweep beams, `alphaIdle` at `opts.activityOffFloorDbm` |

Under `'frame'` the CDF is a mixture from one frame budget: `alphaUe` of
the time on the traffic distribution, `alphaSweep` on the sweep, and
`alphaIdle` (nothing radiated) at
`opts.activityOffFloorDbm` (default `-Inf`). Its linear mean equals
`timeWeighted.avg_dBm` when the idle floor is `-Inf`, and the SSB
time-weighted grid uses the same frame budget unless you give it a legacy
`opts.ssb.timeBudget` (a warning names the mismatch). Before 2026-12-02
the whole off fraction sat at the sweep level, which read high (red team
RT-32). The sweep radiates one beam at a time, so by default
(`opts.activityOffFloorUses = 'perBeam'`) each beam and signal bandwidth
has its own level for its share of the time. `'timeAvg'` and `'envelope'`
put all the sweep time at one level, the mean or the largest over the
beams. `'timeAvg'` keeps the mean but not the percentiles, and
`'envelope'` keeps neither (red team RT-803). The frame is
`opts.ssb.timeBudget.frame` when present, else a default frame with
`frame.ssb.L` = the sweep beam count and `frame.csirsUe.numUes` =
`numUesPerSector` — the **same** defaults `imtAasTimeWeightedGrid` uses,
so `p` matches the grid's `alphaUe`. With `opts.ssb` disabled the default
frame budget is still built for `p`, but the off floor falls back to the
scalar `opts.activityOffFloorDbm` (with a warning that no sweep floor is
available).

```matlab
opts.activityWeightedCdf  = true;
opts.activityModel        = 'frame';     % p = alphaUe, sweep levels
opts.ssb                  = struct();    % always-on sweep -> one level per beam
result = runR23AasEirpCdfGrid(opts);
result.activityWeightedPercentileMaps.activeFraction   % == result.timeWeighted.alphaUe (same frame budget)
```

**Consistency guard.** With the default `'legacy'` model, if both the
activity-weighted CDF *and* the SSB sweep are enabled and the legacy
`p = tdd*load` disagrees with `out.timeWeighted.alphaUe` (for example,
the defaults `0.15` vs `0.1386` with the simple budget), `runR23AasEirpCdfGrid` warns once
(`runR23AasEirpCdfGrid:activityModelMismatch`) and points you at
`activityModel='frame'`. The check is the pure helper
`imtAasActivityFrameConsistency(budget, pLegacy)`
(`.deltaAlphaUe`, `.consistent`).

> The standalone `tddActivityFactor` / `networkLoadingFactor` factors are
> **legacy**. Prefer `activityModel='frame'` so the "% of time" CDF and
> the time-weighted I-N grid are sourced from the one TS 38.214 budget.

### Files added in this slice

| file | role |
| ---- | ---- |
| `matlab/runR23AasEirpCdfGrid.m`        | source-aligned R23 EIRP CDF-grid runner |
| `matlab/plotR23AasEirpCdfGrid.m`       | mean + per-percentile heatmaps |
| `examples/runR23AasEirpCdfGridExample.m` | small deterministic end-to-end demo |
| `matlab/test_runR23AasEirpCdfGrid.m`   | self tests, wired into `run_all_tests` |
| `matlab/imtAasDlFrameTimeBudget.m`     | TS 38.214 DL OFDM-symbol time budget (sweep / UE duty cycles) |
| `matlab/imtAasTimeWeightedGrid.m`      | time-weighted EIRP combine (`Pbar = alphaSweep*S + alphaUe*T`) |
| `matlab/imtAasSsbOption.m`             | always-on SSB broadcast sweep builder + time-weighting driver |
| `matlab/test_imtAasDlFrameTimeBudget.m` | time-budget self tests, wired into `run_all_tests` |
| `matlab/test_imtAasTimeWeightedGrid.m` | time-weighted combine self tests |
| `matlab/test_imtAasSsbOption.m`        | SSB sweep builder self tests |
| `matlab/test_runR23AasEirpCdfGrid_ssb.m` | `opts.ssb` integration / default-off invariant tests |
| `matlab/imtAasActivityFrameConsistency.m` | pure legacy-`p` vs frame-`alphaUe` consistency check |
| `matlab/test_activity_weighted_cdf.m`  | `opts.activityWeightedCdf` legacy + `'frame'` integration tests |
| `matlab/test_activity_frame_consistency.m` | frame-vs-legacy consistency + mismatch-warning tests |

### Scope (what this slice is NOT)

This slice is **antenna-face EIRP only**. It does **not** add path
loss, propagation, receiver antennas, receiver gain, I / N, FS / FSS
receiver geometry, coordination-distance logic, multi-site / 19-site
aggregation, or IMT / UE scheduling.

An **optional** always-on SSB broadcast sweep and a 3GPP-time-weighted
(TDD- and load-aware) EIRP combination are available via `opts.ssb`
(see [Optional SSB broadcast sweep](#optional-ssb-broadcast-sweep--time-weighted-eirp-optsssb)
below). They are **default-off**: when `opts.ssb` is absent the traffic
streaming aggregator, percentile maps and power self-check are
byte-identical to before. The SSB sweep is a broadcast duty-cycle model,
not full per-UE CSI-RS / PMI codebook selection (that lives in the
separate `opts.beamSelection = 'codebook'` path).

## External PMI beam sets (`beamSelection = 'external'`)

`runR23AasEirpCdfGrid` can be driven from an **external** delivered PMI /
codebook beam set — vendor-simulated or measured absolute composite-gain
patterns — instead of the internal analytic element-pattern + array-factor
model. This is additive: omitting the new options leaves every existing
result byte-identical.

```matlab
opts = struct();
opts.aasGeometryPreset = 'r23_1x3_default';
opts.beamSelection     = 'external';
opts.externalBeamFile  = '/path/to/pmi_codebook.mat';
result = runR23AasEirpCdfGrid(opts);
```

`opts.beamSelection` accepts `'ideal'` (default), `'codebook'`,
`'external'`, and `'internal'` as an alias for `'ideal'`. The default
remains `'ideal'`, and `out.metadata.beamSelection` still reports `'ideal'`
when the option is omitted.

### Expected MAT schema

Determined by inspection of the delivered files (e.g.
`7p4_N1-8_N2-8_N-16_M-8_SA3x1_O2x2_T0.mat`):

| Variable | Class / size | Meaning |
|---|---|---|
| `beams` | `double [numBeams x numEl x numAz]` | **Absolute composite gain in dBi.** Beam *i* is `squeeze(beams(i,:,:))`. |
| `az` | `double [1 x numAz]` | Azimuth samples, degrees, strictly increasing. |
| `el` | `double [1 x numEl]` | Elevation samples, degrees, strictly increasing. |
| `metadata` | `char [1 x N]` | **JSON string**, not a struct. Decoded with `jsondecode`. |
| `pmi_env` | `double [numEl x numAz]` | Envelope; must equal `squeeze(max(beams,[],1))`. |

Notes on the delivered data:

* Values are **absolute composite gain in dBi** — the element pattern,
  sub-array factor and array factor are already included. Nothing is added
  on top downstream.
* The beam dimension is **first** in the file. The loader permutes to the
  canonical `[nAz x nEl x numBeams]` order so each beam page is contiguous.
* There is **no zero padding**. A `-300` dBi null sentinel appears at a
  couple of points; real pattern data covers the whole delivered domain.
  Out-of-domain requests return `beamset.gainFloorDbi`, never `0` dBi,
  which would otherwise be read as a real 0 dBi gain.
* **PMI index ordering is arbitrary** (the vendor's own documentation says
  so) and is never used to select a beam.
* Files are MAT **v7**, so `matfile` partial loading re-inflates the whole
  tensor on every access. The loader therefore performs exactly one
  `load()`, before the Monte Carlo loop — never per draw. A small
  `<file>.peakcache.mat` sidecar caches the per-beam peak table so repeat
  runs skip the recompute; it is matched by the source file's MD5
  and never caches the tensor itself.
* Axes must be in degrees: elevation within ±90 and azimuth within -180 to
  360. Azimuth 0 to 359 is accepted, and the wrapped sample is added. If `az`
  and `el` have the same length, a swap of the two can't be detected.
* A UE direction outside the file's angles raises
  `imtAasExternalBeamSelect:steerOutsideDomain`.

### Frame assumption (important)

The delivered `az`/`el` are **panel-frame, pre-mechanical-tilt**, the same
convention `imt_aas_codebook_select` uses. The delivered metadata carries
`array_electrical_tilt_deg = mechanical_downtilt_deg =
subarray_downtilt_deg = 0`, i.e. no tilt of any kind is baked into the
patterns.

`imtAasCompositeGain` rotates the **steering direction** from the sector
frame into the panel frame exactly as on the analytic path, then evaluates
the delivered pattern there. The pattern itself is **not** rotated a second
time. Treating these patterns as sector-frame would apply the mechanical
downtilt twice.

### Verifying the frame of external pattern data

Deciding whether a delivered pattern file is panel-frame or sector-frame is
a measurement, not a reading of the metadata — vendor tilt fields are often
zero-filled regardless. A nonzero mechanical or electrical tilt in the metadata
raises `imtAasLoadExternalBeamset:tiltInPatterns`; after you confirm the frame,
`allowTiltMetadata` in `opts.externalBeamsetOpts` accepts the file. This records the method that works and the one that
does not, because the obvious calibration is inverted and will send you the
wrong way.

**What does not work: comparing `outputFrame = 'global'` against
`'panel'` on a Monte-Carlo envelope.** The intuition is that mechanical
tilt bows constant-elevation features with azimuth, so the sector-frame
("global") render should look *more* curved than the panel-frame one.
Measured on an MC envelope it comes out backwards — `'global'` reads
*flatter* than `'panel'`.

The reason is that the runner rotates the **steering direction** by the
mechanical tilt in *both* frames; the frames differ only in whether the
**observation grid** is rotated too. For `'global'`, grid and steering
rotate together and the bowing cancels. For `'panel'`, only the steering
rotates, so the envelope bows. The curvature intuition is sound for a
**single fixed pattern** and false for an **envelope swept over many
steering directions** — the very thing an MC run produces. Do not use it
as a frame check.

**Also unreliable: per-beam curvature at high `|az|`.** These are pencil
beams. Away from a beam's own main lobe the profile is deep sidelobe
structure with many near-equal nulls, and the best-fit elevation shift for
such a column is meaningless — it locks onto whichever null happens to
score best. Restrict any band-shift metric to a window around boresight
(the regression test uses `|az| <= 60`), and never read a per-beam number
from the far azimuth tails.

**What does work: the positive control.** Do not ask "is this pattern
flat?" — a metric that is broken and always returns zero answers "yes".
Ask instead whether *the same metric* can detect a tilt you inserted
yourself:

1. Measure the curvature metric on the data **as delivered**.
2. Rotate that same data by a known tilt through
   `imt_aas_mechanical_tilt_transform`.
3. Re-measure with the identical metric, and confirm it (a) reads clearly
   nonzero and (b) grows monotonically with the rotation angle.

The data is compared against **itself**, so no cross-frame runner
convention enters. On the delivered 7 GHz file this reads **0.0000
as-delivered** versus **0.9884 rotated by 6°** — the metric is alive, and
the delivered data is flat. `test_imtAasExternalBeamGainFrame` is this
construction as a regression test (T1–T3), and it exists precisely so the
"always returns zero" failure cannot pass silently.

**Conclusion for the delivered 7 GHz set.** The patterns are
**panel-frame with zero sub-array downtilt**. The decisive evidence is
where the highest-gain codebook entries peak in elevation:

| Hypothesis | Predicted peak elevation | Observed |
|---|---|---|
| Sector-frame (3° sub-array + 6° mechanical already baked in) | ≈ −9° | no |
| Panel-frame + 3° sub-array downtilt | ≈ −3° | no |
| **Panel-frame, zero downtilt of any kind** | **≈ 0°** | **yes** |

The two joint-highest entries (beams 121 and 136, both 32.1963 dBi) peak at
el = **−0.80°** and **+0.80°** — straddling boresight symmetrically, which
is what an untilted array gives. This is what `beamSelection = 'external'`
assumes, so PR #62's handling is correct: the steering direction is rotated
into the panel frame and the delivered pattern is evaluated there, never
rotated a second time.

### As-delivered sub-array downtilt

The delivered patterns report `subarray_downtilt_deg = 0`, whereas
`aasGeometryPreset('r23_1x3_default')` defaults to
`subarrayDowntiltDeg = 3`. The patterns are used **as delivered**: no
elevation offset is synthesized to compensate, because that would inject an
invented modeling assumption into vendor data.

> For an apples-to-apples external-vs-ideal comparison, run the
> `'ideal'` / `'codebook'` baseline with the `subarrayDowntiltDeg = 0`
> override so both sides share the same assumption. The external beam set
> uses **0 deg** sub-array downtilt, distinct from the `r23_1x3_default`
> 3 deg default.

### Preserved power convention

This option changes only the **gain source**. The per-beam EIRP split
convention is untouched: with `splitSectorPower` on, each beam still gets
`P_beam = sectorEirp - 10*log10(N)`, and the peak-normalization invariant
still holds regardless of where the gain came from.

### Geometry cross-check

The active `aasGeometryPreset` is cross-checked against the file's
metadata automatically. A beam set synthesized for a different array
raises `imtAasLoadExternalBeamset:geometryMismatch` rather than silently
producing wrong numbers. For the delivered 8x8 file the mapping is:

| File metadata | Value | `r23_1x3_default` |
|---|---|---|
| `physical_grid_horizontal_cols_per_pol` | 16 | `arrayCols` 16 |
| `physical_grid_vertical_rows_per_pol` | 8 | `arrayRows` 8 |
| `aas_subarray_rows` / `_cols` | 3 / 1 | `subarrayElementRows` 3 |
| `num_physical_elements` | 768 | 768 |
| `element_spacing_v_wavelengths` | 0.7 | `subarrayElementVerticalSpacingLambda` 0.7 |
| `element_spacing_h_wavelengths` | 0.5 | `radiatingSubarrayHorizontalSpacingLambda` 0.5 |

Note that `N1` / `N2` in the filename are the **logical port** grid, not
the physical element grid — `N1=8, N2=8` with a 16x8 physical grid is
consistent, not a mismatch.

### Beam selection rule

`opts.externalBeamSelectionMode`:

* `'exhaustive'` (default) — evaluate every beam's gain at the requested
  steering direction and take the argmax. This is the real-world PMI
  feedback rule and mirrors the `'exhaustive'` validation mode of
  `imt_aas_codebook_select`. Vectorized: the four bracketing grid indices
  are resolved once and combined across the whole beam dimension in a
  single pass.
* `'nearestPeak'` — pick the beam whose recorded peak direction is nearest
  the request. Cheaper, but ignores pattern shape.

### Beam coverage — read before comparing external against ideal/codebook

`'ideal'` and `'codebook'` synthesize a beam continuously for whatever
direction each draw asks for, so they can never miss a beam. `'external'`
can only use entries of a **finite** delivered codebook, and a low-`numMc`
run touches only a fraction of them. Every external run therefore reports:

```
out.metadata.externalBeamset.uniqueBeamsSelected
out.metadata.externalBeamset.numBeams
out.metadata.externalBeamset.coverageFraction
```

This is a passive counter — it applies the same `imtAasExternalBeamSelect`
rule the gain path uses, and never feeds back into EIRP or gain output.

Measured on the delivered 256-entry 7 GHz set (`r23_1x3_default`, 3 UEs,
`az -120:2:120`, `el -30:0.2:30`, seeds 3 / 17 / 101):

| `numMc` | unique beams (seed 3 / 17 / 101) | % of 256 | worst-seed peak gap |
|---:|:---|---:|---:|
| 8 | 19 / 21 / 20 | 7–8 % | 0.2496 dB |
| 25 | 42 / 42 / 43 | 16–17 % | 0.1208 dB |
| 50 | 59 / 61 / 56 | 22–24 % | 0.0013 dB |
| 100 | 75 / 76 / 75 | 29–30 % | 0.0013 dB |
| 200 | 86 / 87 / 89 | 34–35 % | 0.0013 dB |
| 400 | 99 / 98 / 94 | 37–39 % | 0.0007 dB |
| 800 | 102 / 101 / 100 | 39–40 % | 0.0007 dB |
| 1600 | 102 / 101 / 101 | 39–40 % | 0.0007 dB |
| 3200 | 102 / 102 / 101 | 39–40 % | 0.0007 dB |
| 6400 | 102 / 102 / 101 | 39–40 % | 0.0007 dB |

Coverage is a property of the **steering directions**, not of the output
grid: the selected-beam *set* is identical at `el` steps of 0.2°, 2° and
5°, so this curve can be measured cheaply on a coarse grid. Extended that
way to `numMc = 25600` (76 800 beam-directions), all three seeds sit at
**102**.

**Coverage saturates near 102 of 256 (≈ 40 %), not at 256** — and that
ceiling is imposed by the deployment, not by the codebook:

* Swept over the **full delivered pattern domain**, every one of the 256
  entries is the max-gain choice *somewhere*: **256 / 256** are selectable.
  There are no dead or dominated entries in the file.
* Restricted to the **panel-frame steering directions this scenario
  actually produces** (`az` ∈ [−59.9°, +59.9°], `el` ∈ [−6.96°, +3.64°]),
  only **128 / 256** remain selectable.
* Of those, **102** are ever actually selected, because the steering
  distribution does not fill that box uniformly.

> **Do not read "coverage well under 100 %" as "not converged".** For this
> delivered set 100 % is unreachable by construction, so that reading sends
> you chasing draw counts that cannot help. The check is that coverage has
> **plateaued**: compare `uniqueBeamsSelected` at `numMc` and `2 x numMc`
> and require the count to stop moving.

The unexercised entries do **not** understate the envelope *peak*: the best
peak gain among beams never selected in any run is **31.4980 dBi**, a full
**0.6983 dB below** the file's 32.1963 dBi maximum. What goes unexercised
are entries serving elevations this deployment never steers to. Upper-tail
percentiles from a run that has not yet plateaued are still understated,
which is what the plateau check is for.

### Where the reported peak shortfall comes from

Against the delivered 7 GHz file (direct-path reference
`max(pmi_env(:)) = 32.1963 dBi`), a `numMc = 8` run peaks 0.7356 dB low.
That shortfall is **two independent terms**, both measured:

| Term | Value | Fixed by |
|---|---|---|
| Coverage — `32.1963 −` best peak among *selected* beams | 0.1166 dB | more draws (identical at every grid step) |
| Grid — rendering the selected beam's peak onto a finite grid | 0.6190 dB @ 2° el step; 0.1330 dB @ 0.2° | finer grid |

At the original 2° grid the split was grid 0.6190 / coverage 0.1166, so the
grid term dominated. But the grid term is about resolving the peaks of the
beams that **were** selected — it has nothing to do with sampling
`el = −0.8°`, the peak elevation of the file's own best beams. Adding
`el = −0.8` to the grid gives a **bit-identical** result, because the
peak-owning entries are not selected at all at `numMc = 8`, seed 3. Any
explanation phrased as "the grid does not sample el = −0.8" is wrong, and
this null result is the evidence.

The peak is owned by a **cluster of four mirror-related entries**, not one
beam: 121 and 136 tie exactly at 32.196274 dBi (peaks at
`az = ∓2.0°, el = ∓0.8°`), and 120 / 137 sit 8 × 10⁻⁶ dB lower at
32.196266. Only these four are within 0.5 dB of the maximum — the next
entry is 0.70 dB down — so the coverage term collapses the moment **any
one** of the four is selected, not when a particular one is.

Both terms are seed-dependent, and coverage is the one that moves. At seed
101 an entry of the cluster (136) is already selected at `numMc = 8` and
the gap there is 0.0013 dB on the 0.2° grid; at seed 3 the first cluster
member (137) arrives by `numMc = 25`, while beam 121 itself does not appear
until between draw 400 and 800. Treat the decomposition above as a **seed-3
worked example**, not as a fixed property of the file.

### Recommended minimum `numMc` for external-beam runs

**Use `numMc >= 800` for any external-beamset run whose output is quoted as
an envelope or an upper-tail percentile.** At 800 draws all three seeds have
reached the coverage plateau (100–102 of the 102 attainable entries), every
member of the peak-gain cluster has been exercised, and the peak gap sits at
the 0.0007 dB rounding floor — below 800 the beam census is still climbing,
so the codebook is only partly sampled.

Measured across seeds 3 / 17 / 101 on the delivered 7 GHz file:

| Criterion | Threshold | First satisfied at |
|---|---|---|
| MC peak gap vs the direct-path reference | < 0.1 dB, worst seed, and stays there | `numMc` = **50** |
| Unique-beam coverage | plateaued (no growth at `2 x numMc`) | `numMc` = **800** |
| p50 gain map, RMS change | < 0.1 dB | **never reached** — see below |

Coverage is the binding criterion: the peak recovers roughly 16× earlier
than the beam census does, because only four near-identical entries own the
maximum and any one of them recovers it. A run that clears only the peak
criterion is **not** enough to support an external-vs-ideal comparison.

**The p50 map does not reach 0.1 dB RMS, and cannot with the default
bins.** Successive-refinement RMS (`p50` at `numMc` vs at `2 x numMc`,
restricted to cells within 40 dB of the map peak) falls from 3.6–3.9 dB at
`numMc = 8` to 0.32–0.44 dB at 3200 → 6400, and seed-to-seed RMS at
`numMc = 6400` is still 0.49 dB. Part of that residual is not sampling
noise at all: `gainBinEdgesDbi` defaults to 0.5 dB bins, and the percentile
maps are histogram-derived, so differencing two independently quantised maps
has an RMS floor of about **0.20 dB** on its own. A sub-0.1 dB RMS criterion
on `p50` is therefore unattainable regardless of draw count — tighten
`opts.gainBinEdgesDbi` first if a percentile map has to be converged to
better than a few tenths of a dB.

### Provenance

`out.metadata` carries `beamSelection`, `externalBeamFile`,
`externalBeamsetChecksum` (MD5), `numExternalBeams`, and a light
`externalBeamset` descriptor. The beam tensor is **never** copied into
`out.metadata` or `out.params` — for the delivered 8x8 file that would be a
1.33 GB copy.

The file's own frequency metadata is passed through verbatim, including any
discrepancy: the delivered `7p4_*` files report
`carrier_frequency_hz = 3.7e9`, which disagrees with the `7p4` (7.4 GHz)
filename prefix. This is recorded in
`out.metadata.externalBeamset.frequencyNote` and never silently reconciled.

## R23 single-sector EIRP CDF MVP (BS-input-driven)

A minimal, R23-aligned MVP for generating per-(azimuth, elevation) EIRP
CDFs from one base station / one sector / N (default 3) UE-driven beams.
The module is a clean, BS-input-driven API that lives alongside the
streaming `runR23AasEirpCdfGrid` runner: every function accepts the
`bs` struct returned by `get_default_bs`, so any field on `bs` can be
overridden without editing simulator code.

What this MVP **does** implement:

* 1 site / 1 sector / 3 UEs (R23 default; configurable)
* UE-driven beamforming - the BS beam is steered toward each UE
* full Extended AAS array math (8 x 16 sub-arrays, 3 elements per
  vertical sub-array, 0.7 lambda intra-sub-array spacing, 0.5 lambda
  horizontal / 2.1 lambda vertical sub-array spacing, 3 deg fixed
  sub-array downtilt, 6 deg mechanical downtilt)
* azimuth coverage clamp +/- 60 deg, elevation coverage 90..100 deg
  global theta (= elevation -10..0 deg)
* Monte Carlo snapshots returning EIRP(grid_point, snapshot)
* per-cell empirical CDF and percentile maps
* deterministic outputs for a fixed RNG seed
* optional PNG / CSV export of per-cell CDF maps

What it explicitly **does NOT** implement (out of scope for this MVP):

* path loss (free-space, terrain, clutter, atmospheric)
* receiver antennas, receiver gain, I / N, FDR
* FS / FSS coordination geometry
* multi-site / 19-site aggregation, IMT-IMT aggregation
* full SSB / CSI-RS / PMI beam acquisition (UE-driven steering only)

### Vertical convention (internal elevation vs. R23 global theta)

The MVP carries two equivalent vertical-angle representations side by
side. Neither is silently substituted for the other; the conversion is
exposed in code (and tested in `test_single_sector_eirp_mvp`):

* **internal elevation** (used by every existing antenna call):
  `elevationDeg`, range `[-90, 90]`, `0 deg = horizon`,
  **negative = downtilt** (below the horizon). The R23 nominal beam at
  -9 deg elevation sits below the horizon, as expected.
* **R23 global theta** (M.2101 / WP5D vertical convention):
  `thetaGlobalDeg`, range `[0, 180]`, `90 deg = horizon`,
  `100 deg = 10 deg below horizon`.
* **conversion** (one-line, exact):
  `thetaGlobalDeg = 90 - elevationDeg`.

Both forms appear on the beam structs returned by the MVP:

| internal field   | R23 global-theta field   | source                           |
| ---------------- | ------------------------ | -------------------------------- |
| `rawElDeg`       | `rawThetaGlobalDeg`      | `compute_beam_angles_bs_to_ue`   |
| `steerElDeg`     | `steerThetaGlobalDeg`    | `clamp_beam_to_r23_coverage`     |
| `elLimitsDeg`    | `thetaGlobalLimitsDeg`   | `clamp_beam_to_r23_coverage` / layout |

The R23 source vertical coverage envelope is `thetaGlobal ∈ [90, 100]`
deg, equivalent to `elevation ∈ [-10, 0]` deg. Both forms are exposed on
the layout struct via `elLimitsDeg = [-10, 0]` and
`verticalCoverageGlobalThetaDeg = [90, 100]`. The MVP remains one site,
one sector, three UEs, and continues to exclude path loss, clutter, FS /
FSS modeling, interference aggregation, and network laydown.

### Default base-station input (override-friendly)

```matlab
bs = get_default_bs();
% bs =
%   id                  = "BS_001"
%   position_m          = [0, 0, 18]
%   azimuth_deg         = 0
%   sector_width_deg    = 120
%   height_m            = 18
%   environment         = "urban"        ("urban" or "suburban")
%   eirp_dBm_per_100MHz = 78.3           (R23 sector peak)
```

Every function in the MVP takes `bs` as input - **no values are
hardcoded internally**. Any field can be overridden:

```matlab
bs = get_default_bs();
bs.height_m       = 25;          % taller BS
bs.position_m(3)  = 25;          % keep position_m / height_m in sync
bs.azimuth_deg    = 30;          % rotate sector boresight 30 deg
bs.eirp_dBm_per_100MHz = 76.0;   % de-rated sector EIRP
```

For the suburban environment, start from `get_default_bs('suburban')`, which has
the 20 m height. Changing only `bs.environment` keeps the 18 m urban height, and
the run warns.

If `bs.height_m` and `bs.position_m(3)` disagree,
`generate_single_sector_layout` issues a warning and `bs.height_m`
wins.

### Function map

| function                              | role                                            |
| ------------------------------------- | ----------------------------------------------- |
| `get_default_bs()`                    | R23 default BS struct                           |
| `get_r23_aas_params()`                | R23 antenna params (matches `imtAasDefaultParams`) |
| `validate_r23_params(params)`         | sanity-check antenna params                     |
| `generate_single_sector_layout(bs, params)` | sector geometry + steering envelope       |
| `sample_ue_positions_in_sector(bs, params, seed, N)` | uniform-area UE draws inside sector |
| `compute_beam_angles_bs_to_ue(bs, ue, params)` | raw geometric BS->UE pointing angles    |
| `clamp_beam_to_r23_coverage(bs, beams, params)` | clip to +/- 60 az / [-10, 0] el        |
| `compute_bs_gain_toward_grid(bs, beams, grid, params)` | composite BS gain per beam (dBi)  |
| `compute_eirp_grid(bs, ue, grid, params, opts)` | one-snapshot per-direction EIRP grid (dBm) |
| `run_monte_carlo_snapshots(bs, grid, params, simConfig)` | MC EIRP cube `[Naz Nel numSnapshots]` |
| `compute_cdf_per_grid_point(eirpGrid, percentiles)` | per-cell CDF + percentile maps     |
| `plot_or_export_results(mc, cdf, opts)` | optional PNG / CSV export                     |
| `run_single_sector_eirp_demo(opts)`   | end-to-end demo                                 |

### How to run

```matlab
addpath('matlab');

% Default R23 single-sector demo (urban, 100 snapshots, 3 UEs).
out = run_single_sector_eirp_demo();

% Override the BS height + azimuth, save artifacts:
out = run_single_sector_eirp_demo(struct( ...
    'bsOverrides', struct( ...
        'height_m',    25, ...
        'position_m',  [0, 0, 25], ...
        'azimuth_deg', 30), ...
    'numSnapshots', 200, ...
    'seed',         42, ...
    'savePlot',     true, ...
    'saveCsv',      true, ...
    'plotPath',     'output/eirp_p95.png', ...
    'csvPath',      'output/eirp_pcts.csv'));

out.summary.peakAggregateEirpDbm     % ~ 78.3 dBm/100 MHz
out.cdfOut.percentileEirpDbm          % Naz x Nel x P
out.mcOut.eirpGrid                    % Naz x Nel x numSnapshots
```

A standalone example wrapper that writes artifacts under
`examples/output/` is in `examples/runSingleSectorEirpDemoExample.m`.

### Default grid and memory

The demo uses a coarse default grid (`az = -90:5:90`, `el = -30:5:10`)
and 100 snapshots (`numSnapshots = 100`). At those defaults the cube
size is 37 x 9 x 100 = ~33k doubles (~260 KB). For larger grids prefer
`runR23AasEirpCdfGrid`, which uses the streaming histogram aggregator
and never materializes the EIRP cube.

### Power semantics

`bs.eirp_dBm_per_100MHz = 78.3` is the **sector peak EIRP**. When the
sector simultaneously serves N UEs, the sector power is split across
the simultaneous BS-UE links by default
(`simConfig.splitSectorPower = true`):

```
perBeamPeakEirpDbm = bs.eirp_dBm_per_100MHz - 10*log10(N)
```

So with N = 3 the per-beam peak is 78.3 - 10*log10(3) ~ 73.53
dBm / 100 MHz. The aggregate peak across the 3 simultaneous beams (when
they happen to overlap perfectly) is 78.3 dBm / 100 MHz, conserving the
sector budget. Setting `splitSectorPower = false` lets each beam peak at
the full sector EIRP - use only for single-reference-beam diagnostics.

### R23 MVP acceptance contract

`test_r23_mvp_acceptance_contract` is a narrow, fast acceptance gate
that pins the R23 single-site / single-sector / N-UE EIRP CDF-grid MVP
as a **product contract**, not as a math regression. It complements
`test_single_sector_eirp_mvp` (which owns antenna math) and exists to
catch drift that would silently break callers or smuggle out-of-scope
modeling into the MVP core.

What it locks down:

* **Public API surface**: every MVP function file exists and is callable
  on the path (`get_r23_aas_params`, `validate_r23_params`,
  `get_default_bs`, `generate_single_sector_layout`,
  `sample_ue_positions_in_sector`, `compute_beam_angles_bs_to_ue`,
  `clamp_beam_to_r23_coverage`, `compute_bs_gain_toward_grid`,
  `compute_eirp_grid`, `run_monte_carlo_snapshots`,
  `compute_cdf_per_grid_point`, `run_single_sector_eirp_demo`).
* **R23 defaults**: 3 UEs / sector, 120 deg sector width, 35 m min UE
  distance, 18 m BS height, 78.3 dBm / 100 MHz BS EIRP, 8 x 16 Extended
  AAS array, +/- 60 deg horizontal coverage, `[90, 100]` global-theta
  vertical coverage and `[-10, 0]` internal elevation coverage.
* **Vertical convention**: `rawThetaGlobalDeg` on
  `compute_beam_angles_bs_to_ue`, `steerThetaGlobalDeg` and
  `thetaGlobalLimitsDeg` on `clamp_beam_to_r23_coverage`,
  `thetaGlobalDeg = 90 - elevationDeg`, horizon -> 90 deg, 10 deg
  downtilt -> 100 deg.
* **Determinism**: a small `numSnapshots = 5` MC run with a fixed seed
  is bit-equal across reruns; `eirpGrid` shape is `[Naz, Nel,
  numSnapshots]`; per-cell percentile maps are non-decreasing.
* **Input-driven BS**: overriding `bs.height_m`, `bs.azimuth_deg`, and
  `bs.eirp_dBm_per_100MHz` propagates to downstream beam angles, global
  theta, azimuth offset, and per-beam peak EIRP without mutating the
  defaults returned by `get_default_bs()`.
* **Scope guard**: a static token scan over the MVP core MATLAB files
  (the ten functions consumed by `run_single_sector_eirp_demo`) refuses
  out-of-scope tokens (`p2001`, `p2108`, `pathLoss`, `clutterLoss`,
  `fsReceiver`, `fssReceiver`, `victimReceiver`,
  `interferenceAggregation`, `nineteenSite`, `fiftySevenSector`,
  `numSites = 19`, `numSectors = 57`).
* **Legacy hygiene**: best-effort repo-wide scan finds no occurrences
  of the legacy project-specific token (any casing). The check
  constructs the literal token indirectly inside the test so this
  README and the test source itself stay clean of the token. To verify
  locally, run a case-insensitive `grep` for the legacy token across
  the repo - it should return zero matches.

How to run:

```matlab
addpath('matlab');
test_r23_mvp_acceptance_contract
```

It is also wired into `run_all_tests` after `test_single_sector_eirp_mvp`,
so `run_all_tests` covers it automatically. The gate exists to prevent
drift beyond the one-site, one-sector, three-UE EIRP CDF-grid MVP - it
deliberately does not assert anything about path loss, FS / FSS
receivers, interference aggregation, or 19-site / 57-sector laydown,
none of which are part of this MVP.

### Deterministic ground-truth antenna geometry tests

`test_r23_ground_truth_antenna_geometry` is a small set of "known
answer" geometry checks that anchor the R23 single-sector EIRP CDF-grid
MVP to behaviour that is independent of any tuning choice in the
antenna model. The tests are deterministic - no Monte Carlo, no random
seeds - and use fixed UE / grid geometries so a flipped elevation sign
or a swapped azimuth-clamp side cannot pass.

It covers:

* **Boresight peak**: a UE directly in front of the sector at default
  height (1.5 m, 200 m range) gives a small natural downtilt that sits
  inside the R23 envelope, so no clamp occurs. The composite BS gain
  evaluated at the steered direction is the max among coarse azimuth-
  offset comparison points at the same elevation.
* **Off-axis gain drop**: with the same steered beam, the composite
  gain decreases monotonically across azimuth offsets `{0, 30, 60}`
  deg from boresight at the steered elevation.
* **R23 global-theta convention**: a UE at the same height as the BS
  yields `rawElDeg ~ 0` and `rawThetaGlobalDeg ~ 90`; a UE 10 deg
  below the horizon yields `rawElDeg ~ -10` and
  `rawThetaGlobalDeg ~ 100` (matching `thetaGlobalDeg = 90 - elevationDeg`).
* **Beam clamp behaviour**: `rawElDeg = +5` clamps to
  `steerElDeg = 0` / `steerThetaGlobalDeg = 90`; `rawElDeg = -20`
  clamps to `steerElDeg = -10` / `steerThetaGlobalDeg = 100`;
  `rawAzDeg = +/-90` and `-75` clamp to `+/-60` while a `+45` raw
  azimuth is left untouched.
* **EIRP finite / relative sanity**: with the boresight setup the
  per-beam EIRP at the aligned grid point is finite and exceeds the
  off-axis comparison points; output dimensions match the documented
  `[Naz, Nel, numBeams]` shape.

How to run:

```matlab
addpath('matlab');
test_r23_ground_truth_antenna_geometry
```

It is wired into `run_all_tests` after
`test_r23_mvp_acceptance_contract`, so `run_all_tests` covers it
automatically.

### Deterministic EIRP power-normalization tests

`test_r23_eirp_power_normalization` is a small set of deterministic
checks that pin the R23 single-sector MVP power-accounting contract.
Like the ground-truth geometry tests, it uses fixed UE / grid setups
and no Monte Carlo, so a broken power split or beam-aggregation rule
cannot pass.

It verifies:

* **Sector EIRP override behaviour**: with a single-UE single-cell
  aligned setup, dropping `bs.eirp_dBm_per_100MHz` from `78.3` to
  `75.0` shifts the aligned aggregate EIRP by exactly `-3.3` dB and
  does not mutate `get_default_bs()` defaults.
* **Equal split across 3 UE beams**: with `splitSectorPower = true`
  and three UEs, `perBeamPeakEirpDbm == sectorEirpDbm - 10*log10(3)`.
* **Linear aggregation across simultaneous beams**: three identical
  aligned beams each carrying `1/3` of the sector budget linearly
  add back to the full sector EIRP at the aligned cell, matching the
  no-split single-beam aligned EIRP within numerical tolerance.
* **Aggregate EIRP vs. max-envelope EIRP**: for three UEs at distinct
  azimuths inside the `+/- 60` deg sector, `aggregateEirpDbm >=
  maxEnvelopeEirpDbm` holds at every grid cell (within fp tolerance),
  because the aggregate is the linear-mW sum across beams.

How to run:

```matlab
addpath('matlab');
test_r23_eirp_power_normalization
```

It is wired into `run_all_tests` after
`test_r23_ground_truth_antenna_geometry`, so `run_all_tests` covers
it automatically.

### Deterministic grid-rotation and symmetry tests

`test_r23_grid_rotation_symmetry` is a small set of deterministic
geometry checks that pin the relationship between the world frame, the
sector frame, and the (az, el) observation grid in the R23 single-sector
EIRP MVP. Like the ground-truth and power-normalization tests, it uses
fixed UE / grid setups and no Monte Carlo, so a silent flip between
global and relative azimuth, an asymmetric clamp, or a broken
sector-frame rotation cannot pass.

It verifies:

* **BS azimuth override behaviour**: a UE held fixed at global azimuth
  `0` deg yields `rawAzDeg = 0` when `bs.azimuth_deg = 0` and
  `rawAzDeg = -30` when `bs.azimuth_deg = +30`. The UE world position
  and `get_default_bs()` defaults are unchanged across the two runs.
* **Global-vs-relative azimuth consistency**: rotating both the BS
  boresight and the UE / grid by the same angle in the world frame
  preserves the relative geometry. `bs.azimuth_deg = 0` with UE at
  global `+30` and `bs.azimuth_deg = +45` with UE at global `+75`
  produce identical `rawAzDeg`, `steerAzDeg`, composite gain, and
  per-beam EIRP at the aligned `+30` deg sector-frame grid cell.
* **Left/right sector symmetry**: with a UE on boresight, the
  composite gain and per-beam EIRP at sector-frame `-30` and `+30` deg
  match within numerical tolerance, as expected from the y-mirror
  symmetry of the panel-frame array factor (mech tilt is a pure
  y-axis rotation).
* **Sector-edge behaviour**: the `+/-60` deg edge gains and EIRPs
  are equal to each other and both sit below the boresight reference.
* **Deterministic dimensions**: every EIRP output is finite and has
  the documented `[Naz, Nel, numBeams]` / `[Naz, Nel]` shape.

How to run:

```matlab
addpath('matlab');
test_r23_grid_rotation_symmetry
```

It is wired into `run_all_tests` after
`test_r23_eirp_power_normalization`, so `run_all_tests` covers it
automatically.

### Monte Carlo and CDF validation

`test_r23_monte_carlo_and_cdf` is a lightweight suite that pins the
statistical contracts of `run_monte_carlo_snapshots` /
`sample_ue_positions_in_sector` / `compute_cdf_per_grid_point`. It uses
small grids and modest snapshot counts so it stays fast in
`run_all_tests`. It does NOT introduce path loss, FS / FSS modeling,
interference aggregation, or multi-site scaling - it only validates the
existing antenna-face Monte Carlo + CDF pipeline.

It verifies:

* **Deterministic reproducibility**: two runs with the same `seed`
  produce a bit-equal `eirpGrid` (no hidden RNG, no per-call reseed
  drift).
* **Variability sanity**: two runs with different seeds produce
  different cubes, while the per-cell linear-mW mean EIRP stays within
  a small tolerance (the underlying physics is unchanged).
* **UE sampling sanity**: across many snapshots every drawn UE stays
  inside the R23 sector (`>= minUeDistance_m`, `<= cellRadius_m`,
  `|azRel| <= hCoverageDeg`), the antenna height stays at 1.5 m, and
  the (x, y) population is non-degenerate.
* **CDF monotonicity**: per-cell empirical CDFs are non-decreasing,
  end exactly at 1, start above 0, and contain no NaNs / Infs.
* **CDF shape sanity**: at the boresight + nominal R23 downtilt cell
  the EIRP distribution spans a non-trivial range, so a Monte Carlo
  loop that has accidentally collapsed to a single deterministic
  snapshot is caught.
* **Output dimension consistency**: `eirpGrid` has shape
  `[Naz, Nel, numSnapshots]`, percentile maps have shape
  `[Naz, Nel, numel(percentiles)]`, and the per-cell mean / min / max
  reductions have shape `[Naz, Nel]`.

How to run:

```matlab
addpath('matlab');
test_r23_monte_carlo_and_cdf
```

It is wired into `run_all_tests` after
`test_r23_grid_rotation_symmetry`, so `run_all_tests` covers it
automatically.

### Runtime and memory guardrails

The R23 single-sector MVP path
(`run_monte_carlo_snapshots` -> `compute_cdf_per_grid_point`)
intentionally returns the **full per-snapshot EIRP cube**
`eirpGrid : Naz x Nel x numSnapshots` (double precision). That is the
shape `compute_cdf_per_grid_point` consumes, and it is the documented
AAS-01 contract. Use it for **MVP-scale runs and small validation
sweeps** where the cube fits comfortably in RAM.

For larger grids and / or larger snapshot counts the full-cube path
gets expensive in a hurry. As a reference, the `runR23AasEirpCdfGrid`
default 361 x 181 grid with `numMc = 1e4` would alone need
`361 * 181 * 1e4 * 8 B ~ 4.87 GiB` for the cube. Use the
**streaming / histogram workflow** (`runR23AasEirpCdfGrid`) for those
jobs - it never materializes the per-draw EIRP cube and instead keeps
a fixed-size `Naz x Nel x Nbin` histogram aggregator
(plus per-cell sums / min / max).

To make accidental misuse fail closed, `run_monte_carlo_snapshots`
accepts two optional `simConfig` fields:

* `simConfig.maxCubeMiB` - cap on the estimated full EIRP cube size in
  MiB. Default `256`. The estimate is produced by
  `estimate_r23_mvp_cube_memory(Naz, Nel, numSnapshots)` and includes
  about 30 kB for each snapshot's beam and UE structs. With small grids, the
  structs are most of the total, so a run with 10,000 snapshots needs
  `allowLargeCube = true`. MATLAB used about 57 kB per snapshot in a test, so
  the estimate isn't an overcount.
* `simConfig.allowLargeCube` - logical, default `false`. When the
  estimate exceeds `maxCubeMiB` and `allowLargeCube` is `false` the
  call errors out with id
  `run_monte_carlo_snapshots:cubeTooLarge`. The error message names
  the offending dimensions and points the user at the two escape
  hatches: reduce `gridPoints` / `simConfig.numSnapshots`, or use the
  streaming `runR23AasEirpCdfGrid` workflow. Setting
  `allowLargeCube = true` bypasses the guard for an intentional
  oversized run.

The default 256 MiB cap is conservative on purpose - all existing
small-grid MVP tests sit in the low-MB range and are unaffected. The
guard is a memory safety check only: it does not change the antenna
math, the EIRP accounting, or the CDF semantics.

How to run the guardrail tests:

```matlab
addpath('matlab');
test_r23_mvp_runtime_memory_guardrails
```

It is wired into `run_all_tests` after `test_r23_monte_carlo_and_cdf`,
so `run_all_tests` covers it automatically.

### Streaming-vs-full-cube equivalence

`test_r23_streaming_vs_full_cube_equivalence` is a small deterministic
cross-check between the two parallel R23 single-sector EIRP runners:

* the **full-cube path** (`run_monte_carlo_snapshots` ->
  `compute_cdf_per_grid_point`) is used for **small validation** runs
  where the per-snapshot `Naz x Nel x numSnapshots` cube fits in RAM
  and the AAS-01 contract requires exposing the raw cube, and
* the **streaming path** (`runR23AasEirpCdfGrid` ->
  `update_eirp_histograms` -> `eirp_percentile_maps`) is used for
  **larger runs** where the cube would exceed `maxCubeMiB` and only the
  per-cell histogram aggregator is kept.

Both runners share the same antenna primitives (`imtAasEirpGrid`), the
same UE sampler (`imtAasSampleUePositions`), and the same R23 power
budget (`78.3 dBm / 100 MHz` sector peak, split across `numBeams`
simultaneous beams when `splitSectorPower = true`). The equivalence
test runs a 7 x 5 grid with 10 draws / 3 beams / fixed seed through
both runners and checks:

* identical `(az, el)` grids, `numDraws`, `numBeams`,
  `splitSectorPower`, `sectorEirpDbm`, and `perBeamPeakEirpDbm`
* per-cell linear-mW mean EIRP maps within `1e-3 dB`
* per-cell percentile maps within the streaming-path histogram bin
  width (the streaming path returns bin midpoints, the full-cube path
  interpolates raw sorted EIRP values, so this is the irreducible
  discretisation gap)
* outputs are finite and the right shape on both sides

Run it directly with:

```matlab
addpath('matlab');
test_r23_streaming_vs_full_cube_equivalence
```

It is wired into `run_all_tests` after
`test_r23_mvp_runtime_memory_guardrails`.

## Angle conventions

Matched to pycraf:

* external azimuth `azim` ∈ [-180°, 180°]
* external elevation `elev` ∈ [-90°, 90°]
* internal polar angle `θ = 90° - elev`
* beam tilt convention `θ_i = -elev_i` (M.2101 / pycraf convention; see
  `imt2020_composite_pattern.m` for the inline note)

## Assumptions

* Conducted `txPower_dBm` is the total power radiated by the array. The
  composite pattern returned in dBi already aggregates the array factor,
  so no additional `10·log10(N_H·N_V)` term is added on top of the gain.
* Element separation `d_H`, `d_V` are in wavelengths, no out-of-band
  scaling is applied automatically; if needed scale `d` for OOB
  frequency exactly as pycraf documents.
* The default multiplication factor `k = 12` matches M.2101. The 3GPP
  measurement-fitted value `k = 8` is supported by passing `cfg.k = 8`.
* Monte Carlo: per-cell statistics use the central limit on uniform
  draws; the linear-mW mean is the appropriate "average power" estimator.
* Per-cell histogram bin edges are user-supplied; out-of-range samples
  are clipped to the first / last bin (consistent with empirical-CDF
  conventions).

## Limitations

* Only the M.2101 base-station AAS antenna and EIRP piece is implemented.
  No path loss, no SINR, no scheduling, no UE mobility, no aggregation
  across multiple base stations, no spurious-domain scaling.
* The IMT advanced (LTE) sectoral peak / average side-lobe patterns
  from F.1336 are not ported.
* No GPU / parallel acceleration is built in. `parfor` can be wrapped
  around the Monte Carlo loop in `run_imt_aas_eirp_monte_carlo.m` but
  the streaming update is not yet thread-safe for shared state.
* **This is not ITU-certified.** It is a research / engineering port for
  internal use. Always cross-check against M.2101 and 3GPP TR 37.840
  before using results in regulatory or compliance contexts.

## Quick start

```matlab
addpath('matlab');

% 1. Self tests
test_aas_monte_carlo_eirp();

% 2. Pycraf cross-check (if pyenv + pycraf available)
test_against_pycraf();

% 2b. Strict pycraf equivalence gate (3 fixed + 50 randomized beams,
%     max abs error <= 1e-6 dB).
test_against_pycraf_strict();

% 3. Demo
out = demo_aas_monte_carlo_eirp();
```

## Entry scripts and machine-specific paths

The `init_run_*.m` entry scripts hold no machine-specific paths. Each one
starts with:

```matlab
addpath(fileparts(mfilename('fullpath')));
folder1 = imt_setup_paths();
cd(folder1)
```

`imt_setup_paths` adds the repo and `matlab/` to the path and finds
`Basic_Functions` from, in order: a gitignored `imt_local_paths.m` in the
repo root, the `IMT_BASIC_FUNCTIONS` environment variable, or a folder
named `Basic_Functions` up to three levels above the repo. Put any path
that only exists on your computer in `imt_local_paths.m`, for example:

```matlab
setenv('IMT_BASIC_FUNCTIONS', 'D:\work\Basic_Functions');
```

The suite fails if a `init_run_*.m` in the repo root holds an absolute
user path (RT-11) or Windows CRLF line endings (RT-45), including scripts
you add locally. For a script written on Windows, run
`imt_fix_entry_scripts` from the repo root: it converts CRLF to LF and
lists, with line numbers, each absolute path still in the script, which
you then replace with the three lines above. `.gitattributes` checks out
`.m` files with LF on every OS.

## R23 MVP readiness report

`generate_r23_mvp_readiness_report` is a one-command readiness artifact
generator for the R23 single-sector EIRP CDF-grid MVP. It does not change
antenna math or model behavior; it runs `run_all_tests`, records the
pass / fail status, checks the core MVP file inventory, performs a
best-effort legacy-token hygiene scan, and writes a Markdown summary.

```matlab
% from the repository root, in MATLAB:
addpath('matlab');
generate_r23_mvp_readiness_report();
```

The Markdown report is written to:

```
reports/r23_mvp_readiness_report.md
```

(the `reports/` directory is created if needed). The report contains a
summary, per-test results table, core MVP file inventory, scope-boundary
confirmation (one site / one sector / three UEs / transmit-side EIRP
only, no path loss / clutter / FS / FSS / interference aggregation /
19-site / 57-sector), known limitations, and a next-recommended-action
section.

`generate_r23_mvp_readiness_report` returns a struct mirroring the
report (timestamp, MATLAB version, test results, core-file inventory,
hygiene scan, output path) for programmatic use.

## Validation Snapshot Artifacts

`exportR23ValidationSnapshot` writes a lightweight reproducibility
metadata sidecar for a validated `runR23AasEirpCdfGrid` run. It does
not change antenna math, modeling behavior, or storage strategy.

```matlab
addpath('matlab');
params = r23ScenarioPreset("urban-baseline");
out    = runR23AasEirpCdfGrid(params);
exportR23ValidationSnapshot(out, "artifacts/run001");
```

The runner stamps best-effort provenance fields onto `out.metadata`:

| Field | Source | Fallback |
| --- | --- | --- |
| `repoCommitSha` | `git rev-parse HEAD` | `'unknown'` |
| `matlabVersion` | `version` + `version('-release')` | `'unknown'` |
| `platform` | `os-arch` from `ispc/ismac/isunix` + `computer('arch')` | `'unknown'` |
| `validationTimestampUtc` | ISO 8601 UTC string | local time string |

`exportR23ValidationSnapshot(out, outputDir)` writes:

```
outputDir/
  metadata.json           - run metadata (provenance + scenario)
  selfcheck.json          - power-semantics self-check result
  scenario_diff.json      - scenarioPreset / overrides / referenceOnly
  percentile_summary.csv  - per-percentile min/median/max across the grid
  validation_summary.txt  - human-readable provenance + status sheet
```

This is **lightweight reproducibility metadata, not raw Monte Carlo
storage**. The full per-draw EIRP cube is never written, the streaming
histogram is intentionally not exported, and each artifact is small
(typically < 4 KiB; the test suite caps each at 256 KiB). The intent is
to make a validated run replayable: same git SHA + MATLAB version +
scenario preset + overrides yields the same numbers under a fixed seed.

Scope guard: this helper does not introduce path loss, clutter, rooftop
modeling, receiver, I/N, propagation, coordination distance, or
multi-site aggregation. It is observability / reproducibility hardening
only.

## Golden Reference Scenario

`r23GoldenReferenceScenario` + `verifyR23GoldenReference` together
provide four **frozen regression anchors** for the AAS EIRP runner.
This is not a new model. It does not introduce propagation, path loss,
clutter, rooftop modeling, receiver behavior, I/N, aggregation, or
multi-site deployment. The goal is to lock in current deterministic
behavior before any of those layers are added later, so future changes
that quietly perturb the antenna-face EIRP path get caught.

Frozen scenarios:

| Name | Configuration |
| --- | --- |
| `r23-urban-baseline-small-grid-v1` | urban-baseline preset, seed=20260101, numSnapshots=20, az=-60:20:60, el=-10:2:0, percentiles=[1 5 10 20 50 80 90 95 99] |
| `r23-urban-panelframe-small-grid-v1` | The same, with `outputFrame = 'panel'` |
| `r23-ctia-1x6-small-grid-v1` | The same, with `aasGeometryPreset = 'ctia_7ghz_1x6'` |
| `band2p7-urban-small-grid-v1` | 2.7 GHz urban, seed=20261101, the same grid |

A pass shows that the result hasn't changed since the freeze. It doesn't show
that the result is right, because the frozen numbers come from this code.

Each tracked golden has a folder like this one:

```
artifacts/golden/r23_urban_baseline_small_grid_v1/
  golden_manifest.json    - frozen expected values + tolerances + git SHA
  percentile_cells.csv    - every cell, on this grid and on a wide grid
  metadata.json           - run metadata (provenance + scenario)
  selfcheck.json          - power-semantics self-check struct
  scenario_diff.json      - scenario preset / overrides / referenceOnly
  percentile_summary.csv  - per-percentile min/median/max across the grid
  validation_summary.txt  - human-readable provenance + status sheet
```

Run the verifier:

```matlab
addpath('matlab');
result = verifyR23GoldenReference("r23-urban-baseline-small-grid-v1");
```

The verifier rebuilds the named scenario, executes
`runR23AasEirpCdfGrid`, exports a temporary snapshot, and compares it
against the tracked golden using two tolerances:

| Field | Tolerance | Why |
| --- | --- | --- |
| `observedMaxGridEirp_dBm` | 1e-4 dB | deterministic from a fixed seed; the pattern peak search is good to about 2e-5 dB |
| `percentile_summary.csv` values, `maxPercentileAcrossGrid_dBm` | 0.51 dB | values are emitted in 1 dB bin centers; 0.51 dB accommodates half-bin behavior without masking real regressions |

`result` is a struct with `.passed`, a per-field `.summary`, and a
`.differences` array suitable for diffing.

## Testing

There is one entry point that runs the full suite and prints a pass / fail
summary:

```matlab
% from the repository root
run_all_tests
```

`run_all_tests.m` adds `matlab/` to the path, runs the test functions
below, and prints a single per-test summary line plus a final
`pass / fail / skip / error` count. Skipped tests do not fail the suite.

### MATLAB-only tests

These run with no Python dependency:

```matlab
addpath('matlab');
test_aas_monte_carlo_eirp();          % antenna sanity + Monte Carlo stats
test_export_eirp_percentile_table();  % p000..p100 table exporter
test_ue_sector_sampler();             % UE-driven sector beam sampler
test_single_sector_eirp_mvp();        % R23 single-sector / 3-UE MVP
```

`test_single_sector_eirp_mvp` covers the BS-input-driven MVP end to
end:

* `get_default_bs` returns the R23 baseline (h=18, az=0, 120 deg sector,
  78.3 dBm/100 MHz, urban)
* `validate_r23_params` accepts `get_r23_aas_params` and rejects bad
  overrides (`numColumns = -1` -> `validate_r23_params:badType`)
* `generate_single_sector_layout` returns +/- 60 az / [-10, 0] el
  envelopes, 35 m min UE distance, env-driven cell radius (urban 400 m
  / suburban 800 m), and `bs.height_m` wins on `position_m(3)` mismatch
* `sample_ue_positions_in_sector` keeps UEs inside [35, cellRadius] m,
  inside `azLimitsDeg`, at 1.5 m height, with seeded reproducibility
* `compute_beam_angles_bs_to_ue` matches `atan2d` analytically and gives
  negative elevation (downtilt) for default UE / BS heights
* `clamp_beam_to_r23_coverage` clips az to +/- 60 and el to [-10, 0]
  and flags clipping
* `compute_bs_gain_toward_grid` peak gain is within 0.1 dB of the R23
  reference 32.2 dBi
* `compute_eirp_grid` aggregate peak for three identical beams is at
  most `bs.eirp_dBm_per_100MHz` (equal to it where the grid holds the
  beam peak), with per-beam peak
  `78.3 - 10*log10(3) = 73.53` dBm/100 MHz
* `run_monte_carlo_snapshots` is deterministic for a fixed seed and
  produces an `[Naz Nel numSnapshots]` cube
* `compute_cdf_per_grid_point` percentile maps are non-decreasing along
  the percentile axis
* BS overrides change behaviour: `bs.height_m = 25` increases downtilt,
  `bs.eirp_dBm_per_100MHz = 70` lowers per-beam and aggregate peak by
  exactly 8.3 dB
* `run_single_sector_eirp_demo` runs end to end and produces non-empty
  per-cell CDF maps
* `sample_aas_beam_direction` `ue_sector` mode draws UE heights uniformly
  from `ue_height_range_m` (and reports them in `dbg.ueHeight_m`);
  scalar `ue_height_m` mode still works
* same-seed reruns produce identical `stats.counts` and `stats.mean_dBm`;
  a different seed changes at least some counts or means
* `stats.counts` sums to `numMc` at every `(az, el)` cell, percentile
  maps are finite at populated cells and monotonic non-decreasing in
  percentile, and the returned struct never carries a raw EIRP cube
* the optional CSV export round-trips via `readtable`

`test_ue_sector_sampler` covers:

* `ue_sector` returns azimuths inside `[sector_az - W/2, sector_az + W/2]`
* `ue_sector` returns elevations equal to `atan2d(ue_height_m - bs_height_m, range_m)`
* `uniform_area` produces a larger average BS-to-UE range than
  `uniform_radius` over the same `[r_min_m, r_max_m]`
* a fixed RNG seed produces repeatable UE-driven beam draws
* the existing `uniform`, `sector`, `fixed`, and `list` sampler modes
  still pass unchanged
* the Monte Carlo runner accepts `mode='ue_sector'` without changing the
  downstream histogram, CDF, percentile maps, exceedance maps, or
  per-(az,el) percentile-table exporter behavior

`test_aas_monte_carlo_eirp` covers:

* single-element boresight equals `G_Emax`
* single-element off-axis gain is lower than boresight
* composite pattern returns finite values over an az/el grid
* composite gain changes when beam pointing changes
* `rho = 0` collapses the array contribution toward the single-element
  pattern
* `rho = 1` gives the full coherent composite result (boresight =
  `G_Emax + 10*log10(N_H * N_V)`)
* azimuth symmetry around boresight (`rho = 1`)
* fixed-beam mode is repeatable across runs with the same seed
* histogram counts sum to `numMc` at every `(az, el)` cell
* the empirical CDF is monotonic non-decreasing at every populated cell
* the final CDF value equals 1 at every populated cell
* `mean_lin_mW` and `mean_dBm` reflect averaging in linear mW (not dBm),
  cross-checked against an independent recomputation of the EIRP cube
* per-percentile maps are monotonic non-decreasing in `p`
* exceedance probability `P(EIRP >= thr)` is non-increasing in threshold

`test_export_eirp_percentile_table` covers:

* default `azGrid = -180:1:180`, `elGrid = -90:1:90` produces a 65,341 x
  103 table
* the first two columns are `azimuth_deg` and `elevation_deg`
* percentile columns are named `p000` through `p100` in order
* per-row monotonicity of `p000:p100`
* `p000` equals the minimum occupied EIRP bin center, `p100` equals the
  maximum occupied EIRP bin center
* cells with zero samples produce `NaN` across `p000:p100`
* the function operates on the streaming histogram only (no raw EIRP
  sample cube required)
* CSV is written when `outputCsvPath` is provided
* the function returns the table when `outputCsvPath` is omitted or
  empty

### Pycraf comparison test (optional)

`test_against_pycraf` cross-checks the MATLAB single-element and
composite patterns against pycraf, evaluated on the same input grid
(`azim = -180:10:180`, `elev = -90:10:90`) with identical parameters
(`G_Emax = 8`, `A_m = SLA_nu = 30`, `phi_3db = theta_3db = 65`,
`d_H = d_V = 0.5`, `N_H = N_V = 8`, `rho = 1`, `k = 12`) and three
beam-pointing cases:

| `azim_i` | `elev_i` |
| -------- | -------- |
| 0        |   0      |
| 30       |  -5      |
| -45      | -10      |

Each comparison prints max abs error and mean abs error in dB and passes
when `max abs error <= 1e-6 dB`.

Install pycraf if you want to run this comparison:

```bash
pip install pycraf
```

Then point MATLAB at the right Python interpreter (one-time):

```matlab
pyenv('Version', '/path/to/python')   % only if MATLAB hasn't picked it up
test_against_pycraf();
```

If `pyenv`, Python, or pycraf is not available the test prints a clear
`SKIP` message with the reason and does not fail the MATLAB-only test
runs. Pycraf validation is **optional but recommended** for any change
that touches the antenna math.

### Strict pycraf equivalence gate

`test_against_pycraf_strict` is the authoritative regression gate for
the antenna math. It directly compares the MATLAB
`imt2020_single_element_pattern.m` and `imt2020_composite_pattern.m`
against `pycraf.antenna.imt2020_single_element_pattern` and
`pycraf.antenna.imt2020_composite_pattern` on the spec input grid
(`azim = -180:10:180`, `elev = -90:10:90`) with identical parameters
(`G_Emax = 8`, `A_m = SLA_nu = 30`, `phi_3db = theta_3db = 65`,
`d_H = d_V = 0.5`, `N_H = N_V = 8`, `rho = 1`, `k = 12`).

Beam-pointing cases:

| `azim_i`   | `elev_i`   |
| ---------- | ---------- |
| 0          |   0        |
| 30         |  -5        |
| -45        | -10        |
| 50 random  | 50 random  |

The 50 randomized cases are drawn from a fixed `RandStream` seed
(`mt19937ar`, seed `20240501`) so the same beam directions are exercised
on every run. `azim_i` is uniform in `[-180, 180]` deg and `elev_i` is
uniform in `[-90, 90]` deg.

**Pass rule:** `max abs error <= 1e-6 dB` across every (az, el) point and
every beam-pointing case.

Run it from MATLAB:

```matlab
addpath('matlab');
test_against_pycraf_strict();          % standalone
% or via the suite:
run_all_tests
```

Like `test_against_pycraf`, the strict variant skips cleanly when
`pyenv`, Python, or pycraf is unavailable - it prints a clear `SKIP`
message with the reason and does not fail MATLAB-only test runs.

> **Any change that touches the antenna math (single-element pattern,
> composite array factor, angle conventions, `k` / `rho` handling) MUST
> leave `test_against_pycraf_strict` passing.** Treat this as the
> regression gate for pycraf parity. Do not merge changes to
> `imt2020_single_element_pattern.m` or `imt2020_composite_pattern.m`
> without rerunning this test in an environment where pycraf is
> installed.

## Beam-pointing samplers

`sample_aas_beam_direction(opts)` is the only entry point for choosing the
AAS beam pointing(s) used by every Monte Carlo iteration. It supports two
families of sampling, controlled by `opts.mode`.

### Direct beam-direction sampling

The original modes draw beam azimuth / elevation directly, without any
implicit UE geometry:

| `opts.mode` | What it draws                                                                        |
| ----------- | ------------------------------------------------------------------------------------ |
| `uniform`   | `azim ~ U(opts.azim_range)`, `elev ~ U(opts.elev_range)`                             |
| `sector`    | uniform within a 3-sector cell of width `opts.sector_az_width` centered on `opts.sector_az`; elevation uniform within `opts.elev_range` |
| `fixed`     | deterministic `opts.azim_i` / `opts.elev_i` (useful for repeatability tests)         |
| `list`      | uniform draws from `opts.azim_list` / `opts.elev_list`                               |

In these modes the sampler does **not** know about the base-station height,
the cell radius, or where any UE actually is - it just hands a `(beamAz,
beamEl)` pair to the Monte Carlo engine.

### UE-driven sector sampling (`ue_sector`)

`mode = 'ue_sector'` is a higher-level wrapper that puts a randomized UE
inside a sector and converts that UE into the beam pointing the BS would
use:

```matlab
beamSampler.mode             = 'ue_sector';
beamSampler.sector_az_deg    = 0;     % sector boresight azimuth   [deg]
beamSampler.sector_width_deg = 120;   % sector opening             [deg]
beamSampler.r_min_m          = 10;    % minimum BS-to-UE range     [m]
beamSampler.r_max_m          = 500;   % maximum BS-to-UE range     [m]
beamSampler.bs_height_m      = 25;    % base-station antenna AGL   [m]
beamSampler.ue_height_m      = 1.5;   % UE antenna AGL             [m]
beamSampler.numBeams         = 1;     % UEs (and beams) per draw

% Optional distribution controls (defaults shown):
beamSampler.radial_distribution = 'uniform_area';   % or 'uniform_radius'
beamSampler.az_distribution     = 'uniform';
beamSampler.elev_clip_deg       = [-90 90];
```

These defaults aren't the R23 geometry of `runR23AasEirpCdfGrid`. To draw the
same beams as that runner (urban macro), set `r_min_m = 35`, `r_max_m = 400`,
`bs_height_m = 18`, `elev_clip_deg = [-10 0]`, and `numBeams = 3`. Without the
elevation limit, UEs near the station are served by beams steeper than -10
degrees, and the mean EIRP well below the horizon is up to 13 dB higher.

A nonzero sector azimuth turns the panel to face that azimuth, so a sector at
120 degrees gives the map of the 0 degree sector turned by 120 degrees.

Geometry per UE:

```
beamAz_deg = sector_az_deg + uniform(-sector_width_deg/2, sector_width_deg/2)

if radial_distribution == 'uniform_area':
    r = sqrt( r_min_m^2 + rand() * (r_max_m^2 - r_min_m^2) )
elif radial_distribution == 'uniform_radius':
    r = r_min_m + rand() * (r_max_m - r_min_m)

beamEl_deg = atan2d(ue_height_m - bs_height_m, r)
```

`uniform_area` makes UE locations uniformly distributed over the annulus
between `r_min_m` and `r_max_m` (the natural choice when UEs are spread
uniformly across the sector). `uniform_radius` weighs near-in radii more
heavily and is mostly useful for sensitivity tests.

The sampler optionally returns a third `dbg` struct with the underlying
UE geometry, useful for plotting or debugging:

```matlab
[beamAz, beamEl, dbg] = sample_aas_beam_direction(beamSampler);
% dbg.ueRange_m, dbg.ueAz_deg, dbg.ueEl_deg, dbg.ueX_m, dbg.ueY_m
```

In `ue_sector` mode, Monte Carlo draws randomized UE locations inside the
sector, converts each UE to an AAS beam pointing direction, and then
computes EIRP toward each fixed observation azimuth / elevation bin. The
streaming histogram, percentile maps, exceedance maps and table exporter
are all unchanged - the only thing that changes is how the per-iteration
beam pointing is chosen.

```matlab
mcOpts.beamSampler = struct( ...
    'mode', 'ue_sector', ...
    'sector_az_deg', 0, 'sector_width_deg', 120, ...
    'r_min_m', 10, 'r_max_m', 500, ...
    'bs_height_m', 25, 'ue_height_m', 1.5, ...
    'radial_distribution', 'uniform_area', ...
    'numBeams', 1);
stats = run_imt_aas_eirp_monte_carlo(cfg, mcOpts);
```

## Per-(az,el) EIRP percentile table

`export_eirp_percentile_table(stats, csvPath)` collapses the streaming
histogram into a flat table where each row is one (azimuth, elevation)
observation bin and the columns `p000`, `p001`, ..., `p100` hold the EIRP
in dBm at integer CDF percentiles 0..100.

```
azimuth_deg, elevation_deg, p000, p001, ..., p100
```

The CDF is the empirical distribution over Monte Carlo active-beam
realizations at each fixed observation direction. Bin centers are used
as the EIRP value for each percentile via the smallest histogram bin
whose cumulative probability is at least `q/100`. By convention `p000`
is the first nonzero occupied bin center and `p100` is the last nonzero
occupied bin center, so the `p000:p100` columns are monotonically
non-decreasing across each row. Cells with zero samples emit `NaN`
across all percentile columns.

For the default `azGrid = -180:1:180` and `elGrid = -90:1:90` the table
has `361 * 181 = 65,341` rows and `2 + 101 = 103` columns.

```matlab
addpath('matlab');
out = demo_export_eirp_percentile_table();   % writes eirp_percentile_table.csv
```

The exporter never reconstructs the raw EIRP sample cube; it operates
directly on the streaming histogram (`stats.counts` /
`stats.histCounts`).

## pycraf comparison mode

`test_against_pycraf.m` uses MATLAB's `pyenv` to import `pycraf.antenna`
and `astropy.units`, evaluates `imt2020_single_element_pattern` and
`imt2020_composite_pattern` on the spec grid in both languages, and
reports max / mean abs error per case. A reference run of the underlying
equations against pycraf 2.1 reproduces the result to within ~2.4e-12 dB
across a 37x19 (az, el) grid. The test skips cleanly when Python or
pycraf is unavailable. See the [Testing](#testing) section for the input
grid, parameters, and beam-pointing cases that the test sweeps.

`test_against_pycraf_strict.m` is the strict equivalence gate that
covers the same single-element and composite-pattern checks plus 50
additional randomized beam-pointing cases at a fixed `1e-6 dB`
tolerance; see the
[Strict pycraf equivalence gate](#strict-pycraf-equivalence-gate) section
above. **Any change to the antenna math must keep this test passing.**

## Scaling and runtime

The full default observation grid is `azGrid = -180:1:180` and
`elGrid = -90:1:90`, which is `361 * 181 = 65,341` az/el cells. Runtime
scales roughly with

```
T  ~  numAz * numEl * numMc * N_H * N_V
```

(antenna evaluations dominate; the streaming histogram update scales with
`numAz * numEl` per draw and is independent of `numMc` per call).

### Storage strategy

The Monte Carlo engine never materialises the per-draw `Naz x Nel x numMc`
EIRP cube. Instead, `update_eirp_histograms` keeps a fixed-size streaming
aggregator:

* `stats.counts` ............. `Naz x Nel x Nbin uint32` histogram
* `stats.sum_lin_mW` ......... `Naz x Nel double` running linear-mW sum
* `stats.min_dBm`, `max_dBm` . `Naz x Nel double` running per-cell extrema

For the full default grid with `binEdges = -50:1:120` (170 bins) the
histogram is `~42 MiB`, the percentile table is `~52 MiB`, and the
CSV is on the order of `~80 MiB`. A raw EIRP cube at `numMc = 1e4`
would be `~4.9 GiB (5.2 GB)` for the same grid - prefer histogram storage.

### Estimating memory before a run

`estimate_aas_mc_memory(numAz, numEl, numBins[, countType[, opts]])` is a
pure-arithmetic estimator. It never allocates the structures it sizes:

```matlab
addpath('matlab');
out = estimate_aas_mc_memory(361, 181, 170, 'uint32', ...
    struct('numMc', 1e4, 'verbose', true));
```

It returns:

* `histCountsBytes`, `streamingSumsBytes`, `perCellExtrasBytes`,
  `totalRunningBytes`
* `percentileTableBytes`, `csvBytes`
* `rawCubeBytesPerDraw`, `rawCubeBytesAtNumMc`, `rawCubeWarning`
  (the warning fires when a hypothetical raw cube exceeds
  `rawCubeWarnThresholdBytes`, default 1 GiB)
* `summary` - a multi-line human-readable string

When `opts.verbose = true` it also prints the summary.

### Profiling runtime

`profile_aas_monte_carlo_runtime` runs benchmark cases and extrapolates
to the full grid. By default it runs:

| case   | azGrid       | elGrid       | numMc |
| ------ | ------------ | ------------ | ----- |
| small  | `-30:5:30`   | `-20:5:10`   | 100   |
| medium | `-90:2:90`   | `-30:2:10`   | 500   |

It then estimates full-grid runtime at `numMc = 1e3`, `1e4`, `1e5` from
a fit of two more timed runs: a fixed cost per draw plus a cost per cell. The
full-grid case is a
*dry-run estimate by default*; pass `opts.runFullGrid = true` and
`opts.fullGridNumMc` to actually execute the full grid.

```matlab
addpath('matlab');
out = profile_aas_monte_carlo_runtime();           % small + medium
out = profile_aas_monte_carlo_runtime(struct( ...
    'cases', {{'small'}}, ...
    'verbose', true, ...
    'quiet',   true));                             % minimal output
```

The result struct contains per-case timings (`elapsedSeconds`,
`secondsPerDraw`, `secondsPerCellPerDraw`) plus an `extrapolation`
sub-struct with `numMc1e3 / numMc1e4 / numMc1e5` runtime estimates and a
linked memory estimate from `estimate_aas_mc_memory`.

### Chunking, progress, reproducibility

`run_imt_aas_eirp_monte_carlo` accepts three controls relevant to large
runs:

| field               | type    | default     | meaning                                                  |
| ------------------- | ------- | ----------- | -------------------------------------------------------- |
| `mcOpts.seed`       | scalar  | (unset)     | RNG seed; identical seeds reproduce identical stats.     |
| `mcOpts.mcChunkSize`| integer | `numMc`     | Process MC draws in chunks of this size.                 |
| `mcOpts.progressEvery` | int  | 0 (silent)  | Print `[MC] i / N (..%) elapsed=.. ETA=..` every N draws.|

Chunking does **not** change the RNG sequence, the loop iteration order,
or the streaming aggregator update; chunked and unchunked runs with the
same seed produce **bit-identical** `counts / sum_lin_mW / min_dBm /
max_dBm`. This is exercised by `test_runtime_scaling_controls`.

The driver also reports `stats.elapsedSeconds` (wall-clock seconds spent
inside the MC loop) so callers can record per-run timing without
wrapping `tic / toc` themselves.

### Recommended workflow

1. **Run the test suite** to confirm the antenna math and streaming
   aggregator are healthy in your environment:

   ```matlab
   run_all_tests
   ```

2. **Run the small demo** end-to-end to sanity-check plotting and the
   per-(az,el) summary:

   ```matlab
   addpath('matlab');
   out = demo_aas_monte_carlo_eirp();
   ```

3. **Run the profiler** to measure per-cell-per-draw cost on the local
   machine and to extrapolate to the full grid:

   ```matlab
   prof = profile_aas_monte_carlo_runtime();
   ```

4. **Estimate memory** for the chosen grid / numMc / countType:

   ```matlab
   mem = estimate_aas_mc_memory(361, 181, 170, 'uint32', ...
       struct('numMc', 1e4, 'verbose', true));
   ```

5. **Run the full grid** with the chosen `numMc`, a fixed `seed`, and
   chunking + progress reporting tuned for the run:

   ```matlab
   mcOpts = struct( ...
       'numMc', 1e4, 'azGrid', -180:1:180, 'elGrid', -90:1:90, ...
       'binEdges', -50:1:120, ...
       'seed', 1, 'mcChunkSize', 500, 'progressEvery', 500, ...
       'beamSampler', struct('mode', 'sector', ...
           'sector_az', 0, 'sector_az_width', 120, ...
           'elev_range', [-10, 0], 'numBeams', 1));
   stats = run_imt_aas_eirp_monte_carlo(cfg, mcOpts);
   ```

6. **Export the percentile table** for downstream consumers:

   ```matlab
   export_eirp_percentile_table(stats, 'eirp_percentile_table.csv');
   ```

`test_runtime_scaling_controls` covers:

* the memory estimator returns positive finite estimates and rejects
  unknown `countType`s
* the raw-cube warning fires when the implied raw cube exceeds the
  configurable threshold (and stays quiet otherwise)
* the profiler runs a tiny benchmark without error and reports
  `secondsPerDraw > 0`
* chunked and unchunked runs with the same seed produce bit-identical
  streaming statistics
* identical seeds produce identical stats; different seeds do not
* `progressEvery = 0` emits no progress lines, while `progressEvery > 0`
  emits at least one `[MC] ... ETA=...` line
