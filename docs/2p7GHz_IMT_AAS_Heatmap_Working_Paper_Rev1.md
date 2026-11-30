DRAFT // PRE-DECISIONAL

# 2.7 GHz IMT AAS EIRP heatmap working paper

Revision 1 (draft), November 30, 2026

## Study objective and approach

### Objective

The objective of this analysis is to develop an independent Federal model of the azimuth- and elevation-dependent radiation characteristics of a 2.7 GHz International Mobile Telecommunications (IMT) Advanced Antenna System (AAS) base station operating in the 2700-2800 MHz band. The model produces antenna gain and Equivalent Isotropically Radiated Power (EIRP) distributions for a single base-station sector, for use as the base-station input to downstream sharing analyses in the band.

The analysis applies the same ITU AAS modeling framework and Monte Carlo method used in the 7 GHz IMT-AAS Heatmap Working Paper. The 2.7 GHz case changes the parameter set, not the antenna equations: the antenna model works in wavelengths, so carrier frequency enters only as metadata.[^plan-summary] The implemented case uses a 4 × 8 AAS configuration from the ITU-R Working Party 5D (WP 5D) table for 1 710-4 990 MHz and a sector peak EIRP of 85.0 dBm per 100 MHz (derived), set by the 47 CFR Part 27 base-station limit of 65 dBm/MHz.[^band-power]

**Note:** CTIA will provide an update to its 2.7 GHz heatmap. When that update is available, this paper will remove its references to the 7 GHz study, including the 7 GHz comparison tables. References to 7 GHz in this draft are interim and are marked with a footnote.

### Approach

The analysis consists of two components.

First, a 2.7 GHz AAS reference model is built from the ITU WP 5D antenna parameters for 1 710-4 990 MHz and the ITU deployment parameters for bands between 2 and 3 GHz. Monte Carlo simulation generates azimuth- and elevation-dependent distributions of composite antenna gain and EIRP. For each iteration, the model randomizes user equipment (UE) locations within the sector, calculates the corresponding beam-steering directions, and evaluates the AAS composite antenna patterns over a common observation grid. Repeating this process produces a statistical distribution of antenna gain and EIRP at each azimuth and elevation.

Second, the analysis evaluates two sensitivities to the baseline:

1. **Power basis.** The baseline uses the Part 27 limit (85.0 dBm per 100 MHz). A comparison case uses the ITU table power (72.28 dBm per 100 MHz) on the same antenna, which isolates the 12.7 dB power difference from the antenna pattern.
2. **Deployment environment.** The baseline is urban macro (20 m base-station height, 0.4 km cell radius). A comparison case uses suburban macro (25 m, 0.8 km).

A separate narrowband output reports per-subband EIRP density in dBm/MHz, which shows the density a narrowband receiver sees and checks it against the 65 dBm/MHz Part 27 limit.

Three randomized UE locations per sector determine the base-station beam-steering directions. Monte Carlo iterations of UE placement and AAS beam direction produce the heatmap grid in the same form as the 7 GHz study.[^ctia-7ghz]

Code: <https://github.com/nicklasorte/imt-matlab> (commit `7b39796`).

### Key differences from the 7 GHz case

| Parameter | 2.7 GHz (this paper) | 7 GHz ITU baseline |
| --- | --- | --- |
| Band and center frequency | 2700-2800 MHz, 2750 MHz | 7125-8400 MHz |
| Radiating sub-arrays (rows × columns) | 4 × 8 | 8 × 16 |
| Physical elements, both polarizations | 192 | 768 |
| Peak antenna gain | 26.22 dBi | 32.2 dBi |
| Sector peak EIRP | 85.0 dBm/100 MHz (Part 27) | 78.3 dBm/100 MHz (ITU table) |
| Conducted power, both polarizations | 58.78 dBm/100 MHz | 46.1 dBm/100 MHz |
| Base-station height, urban / suburban | 20 m / 25 m | 18 m / 20 m |
| Cell radius, urban / suburban | 0.4 km / 0.8 km | 0.4 km / 0.8 km |
| Approximate main-beam width, horizontal × vertical (derived) | 12.7° × 6.0° | 6.3° × 3.0° |

: Table 1: 2.7 GHz and 7 GHz model inputs[^ctia-7ghz]

The 2.7 GHz panel has one quarter of the elements of the 7 GHz panel, so its main beam is about twice as wide in each plane and its peak gain is about 6 dB lower. The Part 27 power basis more than offsets the lower gain: the 2.7 GHz sector peak EIRP is 6.7 dB above the 7 GHz ITU baseline.[^ctia-7ghz]

## Monte Carlo simulation parameters

This section describes the Monte Carlo parameters and modeling assumptions that generate the EIRP distribution for a single base-station sector at each azimuth and elevation. Each step uses the same implementation as the 7 GHz study; only the parameter values differ. For a full list of inputs, see Tables 3 through 6.[^ctia-7ghz]

### 1. UE randomization

For each Monte Carlo iteration, the model places three UEs uniformly in area across the two-dimensional sector. The radial distance is drawn so that UE density per square meter is constant, not constant per meter of range.[^ue-sampling]

- The urban sector radius is 400 m and the suburban sector radius is 800 m.[^band-deploy]
- The sector azimuth is ±60° from the base-station boresight.[^r23-deploy]
- The minimum distance from the base station to a UE is 35 m.[^r23-deploy]
- The UE height is 1.5 m.[^r23-ue]

Only the base-station height and the cell radius come from the ITU 2-3 GHz deployment table. The model inherits every other deployment field, including the minimum UE distance, sector width, and three sectors per site, from the 7 GHz defaults[^ctia-7ghz].[^band-deploy]

### 2. AAS azimuth and elevation pointing angles

After the UEs are placed, the model calculates the azimuth and elevation from the base station to each UE.[^ue-angles] The model then limits the steering azimuth to ±60°[^r23-deploy] and the steering elevation to −10° through 0° (global theta 90° through 100°, derived) for macro deployments.[^beam-limits]

The taller 2.7 GHz base station steers beams further below the horizon than the 7 GHz base station does. Table 2 shows the geometric consequences.[^ctia-7ghz]

| Quantity (derived) | 2.7 GHz urban | 2.7 GHz suburban | 7 GHz urban | 7 GHz suburban |
| --- | --- | --- | --- | --- |
| Base-station height above UE | 18.5 m | 23.5 m | 16.5 m | 18.5 m |
| Elevation to a UE at the cell edge | −2.65° | −1.68° | −2.36° | −1.32° |
| Elevation to a UE at 35 m | −27.9° | −33.9° | −25.2° | −27.9° |
| Ground range below which the −10° limit applies | 104.9 m | 133.3 m | 93.6 m | 104.9 m |
| Share of UEs steered to the −10° limit | 6.2% | 2.6% | 4.7% | 1.5% |

: Table 2: Steering geometry by band and environment (derived from heights, radii, the 35 m minimum distance, and uniform-in-area placement)[^ctia-7ghz]

UEs closer than the limit range are served by the lower edge of the electrical beam, consistent with the ITU note quoted in the 7 GHz working paper.[^ctia-7ghz]

### 3. AAS composite gain pattern

The model calculates the composite gain of the 4 × 8 sub-array panel with the ITU extended AAS model: the single-element pattern, plus the sub-array factor of three vertically stacked elements with a 3° pre-set electrical downtilt,[^preset] plus the 4 × 8 array factor steered toward the UE, all in the panel frame after a 6° mechanical downtilt.[^array-factor]

| Parameter | 2.7 GHz ITU-based case |
| --- | --- |
| Radiating sub-arrays (rows × columns) | 4 × 8 |
| Elements per sub-array | 1 × 3 |
| Vertical element spacing in sub-array | 0.7λ |
| Vertical sub-array spacing | 2.1λ |
| Horizontal sub-array spacing | 0.5λ |
| Sub-array electrical downtilt | 3° |
| Mechanical downtilt | 6° |
| Element gain (includes 2 dB ohmic loss) | 6.4 dBi |
| Peak antenna gain | 26.22 dBi |
| Sector peak EIRP | 85.0 dBm/100 MHz |

: Table 3: Model inputs, 2.7 GHz AAS

The vertical sub-array spacing is the same 2.1λ used at 7 GHz, so the vertical grating lobe sits about 28° from the steered beam in both bands (derived from arcsin(1/2.1)). With half as many rows, the 2.7 GHz vertical main beam is about twice as wide. At 2750 MHz the wavelength is 0.109 m, so the radiating aperture is about 0.92 m tall by 0.44 m wide (derived).[^ctia-7ghz]

[Figures 1 and 2 pending: horizontal-plane and vertical-plane cuts of the 4 × 8 pattern at azimuth 0° and elevation 0° and −2°. Produce from the rev 34 configuration.]

### 4. Per-beam EIRP

Steps 1 through 3 produce, for each Monte Carlo iteration, N = 3 composite gain patterns, one beam steered toward each UE. Step 4 converts each beam's gain pattern into an EIRP pattern.

The conducted power follows from the sector peak EIRP and the peak gain: 85.0 dBm − 26.22 dBi = 58.78 dBm per 100 MHz across both polarizations, or 40.72 dBm per sub-array per polarization (derived).[^band-power]

The N = 3 co-scheduled UEs share the channel bandwidth equally, and the base station beamforms toward each UE with the entire array, so each beam carries one third of the power. The per-beam peak EIRP is 85.0 dBm − 10·log10(3) = 80.23 dBm (derived).[^per-beam]

Each beam's EIRP pattern over the observation grid is then:

| EIRP_beam(az, el) = 80.23 dBm + G_b(az, el) − max G_b | (1) |
| --- | --- |

Where:

- *EIRP_beam(az, el)* is the EIRP of one beam toward the observation direction, in dBm/100 MHz.
- *G_b(az, el)* is the composite antenna gain of steered beam *b* toward that direction, in dBi.
- *max G_b* is the peak of that beam's composite gain over the observation grid, in dBi.[^eirp-grid]

Each beam is normalized to its own peak, so every beam reaches 80.23 dBm in its peak direction wherever it is steered. This neglects scan loss: a beam steered off boresight has a lower peak gain than 26.22 dBi in the physical array, but the model doesn't reduce its EIRP. The assumption is conservative (it overstates EIRP for off-axis beams), and it is the same assumption the 7 GHz model makes.[^ctia-7ghz]

### 5. Single-iteration EIRP: combining the N simultaneous beams

Within each Monte Carlo iteration, all three beams transmit simultaneously. At each azimuth and elevation grid point, the model converts the three beam EIRPs to linear power, sums them, and converts the sum back to dBm.[^linear-sum]

| EIRP_snapshot(az, el) = 10·log10( Σ_{i=1..3} 10^(EIRP_beam,i(az, el)/10) ) | (2) |
| --- | --- |

The result is the aggregate EIRP for one Monte Carlo snapshot of the simultaneously scheduled beams. Because the beams are summed in power rather than as complex fields, the snapshot value is an expected (symbol-averaged) EIRP, not an instantaneous coherent sum. The model performs no time averaging across snapshots. The full sector peak of 85.0 dBm is reached only when all three beams point at the same grid cell; in a typical snapshot the observed peak is lower.

### 6. EIRP distribution and percentile heatmap

The model repeats steps 1 through 5 for the configured number of Monte Carlo iterations (2,000 in the planned 2.7 GHz runs).[^runs] At each grid cell, it accumulates the empirical distribution of aggregate EIRP across independent snapshots and reports percentile maps, the mean, the minimum, and the maximum.

[Figure 3 pending: four-step plot from single-beam gain to the 50th-percentile EIRP heatmap, urban macro, 85.0 dBm/100 MHz, N = 3. Produce from rev 34.]

## Monte Carlo snapshot reference

The snapshot definition is unchanged from the 7 GHz study. Each Monte Carlo iteration is an independent static realization of UE locations and beam-pointing directions, with no physical duration. The baseline does not model slots or frames, UE motion or persistence, or temporal correlation between realizations. Successive realizations aren't consecutive time intervals, and the baseline results can't be averaged over 10 ms, 1 second, 1 minute, or 15 minutes without added assumptions about scheduling, traffic activity, UE mobility, and temporal correlation.[^ctia-7ghz]

### TDD and network loading

The 2.7 GHz parameter set keeps the 7 GHz values: a time division duplex (TDD) activity factor of 0.75 and a network loading factor of 0.20.[^tdd] These values are carried as reference metadata and aren't applied in the baseline EIRP grid. Either of the two options described in the 7 GHz working paper applies unchanged:[^ctia-7ghz]

- **Option 1, average-power scaling:** shifts each realization down by 10·log10(p), where p = 0.75 × 0.20 = 0.15, a reduction of 8.24 dB (derived).
- **Option 2, activity-weighted probability:** keeps the active EIRP values and assigns the inactive fraction (85% of the time at p = 0.15, derived) to the off state.

The 7 GHz working paper's examples use a 25% loading factor (p = 0.1875). The 2.7 GHz paper uses 20%, the ITU first loading option.[^ctia-7ghz]

## Bandwidth and resource allocation per beam

The 2.7 GHz case uses a 100 MHz TDD channel, 2700-2800 MHz.[^band-power] Because the channel is 100 MHz, the "per 100 MHz" quantities in the model apply without rescaling. The sector peak EIRP is divided equally among the N = 3 beams, a 4.77 dB reduction per beam, and the beams are summed in linear power to form each snapshot.

## Narrowband EIRP density and the Part 27 limit

The band-integrated heatmap spreads each beam's power across one third of the channel. A narrowband receiver can instead see a sub-band occupied by a single UE's beam at the full conducted-power density. The model's optional per-subband output reports this worst case in dBm/MHz as a separate result; it doesn't change the band-integrated heatmap.[^subband]

At a beam center, the per-subband peak density is the sector peak EIRP divided by the channel bandwidth:

| Peak density = 85.0 dBm − 10·log10(100 MHz) = 65.0 dBm/MHz | (3) |
| --- | --- |

This equals the Part 27 limit by construction. The band-integrated density at a single beam center is 80.23 dBm − 20 dB = 60.23 dBm/MHz (derived), about 4.8 dB lower. The repo's test suite checks that the per-subband peak equals 65 dBm/MHz to within 1e-9 dB and that no cell exceeds it.[^test-band]

The per-subband result is a frequency-division worst case, not a scheduling result. Analyses of narrowband receivers should state which of the two views they use.

## 5G NR signal modeling

The baseline 2.7 GHz heatmap, like the 7 GHz heatmap, models antenna-face EIRP from simultaneously served UE-directed downlink beams. It doesn't simulate a full 5G NR waveform. SSB broadcast beams, per-resource-element offsets (DM-RS, PT-RS, CSI-RS), PRB weighting, and MU-MIMO layering are optional layers that are off in the baseline. The 2.7 GHz-specific defaults for the SSB beam count and the DFT codebook port layout aren't implemented yet; see "Open items."[^ctia-7ghz]

| Model attribute | Value or approach used | Source |
| --- | --- | --- |
| Antenna array and element pattern | 4 × 8 sub-arrays of 1 × 3 elements, extended AAS model | ITU-R WP 5D (1 710-4 990 MHz table) / NTIA |
| Sector peak EIRP | 85.0 dBm/100 MHz (65 dBm/MHz) | 47 CFR Part 27 / NTIA |
| Base-station height and cell radius | 20 m and 0.4 km urban; 25 m and 0.8 km suburban | ITU-R WP 5D (2-3 GHz deployment table) |
| Other deployment fields | Inherited from the 7 GHz parameter set | NTIA implementation |
| Number of simultaneous UE beams | 3 | ITU-R / NTIA implementation |
| Beamforming methodology | UE-directed AAS beams | ITU-R / NTIA |
| Sector power allocation | Equal division among simultaneous beams | NTIA implementation |
| UE spatial distribution | Uniform in area, 35 m minimum distance | NTIA implementation |
| Traffic-beam EIRP aggregation | Linear power sum of simultaneous beams | NTIA implementation |
| Narrowband density | Optional separate per-subband output | NTIA implementation |
| SSB, DM-RS, PT-RS, CSI-RS | Optional layers, off in baseline | NTIA implementation |

: Table 4: Sources of principal modeling assumptions[^ctia-7ghz]

## Antenna gain heatmap

[Figures 4 and 5 pending: antenna gain CDF at a single bin, and the 50th-percentile antenna gain heatmap (peak gain 26.22 dBi). Produce from rev 34 with `outputDomain='both'`.]

The gain heatmap reports the peak gain envelope across the three beams in each cell, not a power sum, so far-off-axis cells sit at the pattern floor with nearly degenerate distributions.

## Planned runs

The entry script defines four 2.7 GHz configurations. All four use a 2° azimuth by 1° elevation grid over the full sphere, 0.1 dB histogram bins, 2,000 Monte Carlo iterations, and the panel output frame.[^runs] None of them has run in the entry script as of commit `7b39796`; the script's active configuration is the 7 GHz rev 33 case.[^ctia-7ghz]

| Rev | Configuration | Purpose |
| --- | --- | --- |
| 34 | Urban, 85.0 dBm, EIRP and gain, pointing histogram | 2.7 GHz baseline |
| 35 | Suburban, 85.0 dBm | Deployment sensitivity (25 m, 0.8 km) |
| 36 | Urban, 85.0 dBm, 1 MHz per-subband output | Narrowband density and the 65 dBm/MHz check |
| 37 | Urban, 72.28 dBm | ITU-table power sensitivity |

: Table 5: Planned 2.7 GHz runs

## Results

Results are pending the runs in Table 5. The only 2.7 GHz result in the repo is a regression anchor: a 20-snapshot urban run on a coarse 7 × 6 grid (azimuth −60° to 60° in 20° steps, elevation −10° to 0° in 2° steps). Its maximum observed EIRP is 84.10 dBm, below the 85.0 dBm sector peak, and its power self-check passes.[^golden] It is sized to detect code regressions, not to characterize the distribution, and the paper doesn't report findings from it.

## Considerations for downstream radar analyses

These points concern how the heatmap feeds a receiver analysis. They are method observations, not results.

- **Above-horizon cells.** With 6° mechanical downtilt and beams steered at or below the horizon, a receiver near the horizon sits in the upper sidelobes. The vertical grating lobe is about 28° from the steered beam, and the main beam is twice as wide as at 7 GHz.[^ctia-7ghz] Percentile maps for elevations from 0° to about +30° warrant separate reporting.
- **Narrowband density.** When a receiver bandwidth is narrow compared with 100 MHz, the band-integrated EIRP understates the density in that receiver's band. The per-subband output bounds it at 65 dBm/MHz.
- **Handoff format.** The per-angle percentile table exporter writes one row per azimuth and elevation with percentile columns. The column layout that the aggregate Monte Carlo expects for its base-station EIRP input needs confirmation before export.

## Parameter tables

### Deployment-related parameters for bands between 2 and 3 GHz (as implemented)

| Parameter | Urban macro | Suburban macro | Source |
| --- | --- | --- | --- |
| Cell radius | 0.4 km | 0.8 km | ITU 2-3 GHz table |
| Base-station antenna height | 20 m | 25 m | ITU 2-3 GHz table |
| Inter-site distance (√3 × radius) | 693 m | 1,386 m | Derived |
| Sectorization | 3 sectors | 3 sectors | Inherited |
| Sector half-width | 60° | 60° | Inherited |
| Minimum BS-UE ground distance | 35 m | 35 m | Inherited |
| Channel bandwidth | 100 MHz | 100 MHz | NTIA (2700-2800 MHz) |
| Duplex | TDD | TDD | NTIA |
| BS TDD activity factor | 75% | 75% | Inherited (matches ITU table) |
| Network loading factor | 20% | 20% | Inherited |

: Table 6: Deployment parameters

### UE parameters

| Parameter | Value | Source |
| --- | --- | --- |
| UEs transmitting simultaneously per sector | 3 | Inherited |
| UE height | 1.5 m | Inherited |

: Table 7: UE parameters

### Beamforming antenna characteristics, 1 710-4 990 MHz (as implemented)

| Row | Parameter | Value |
| --- | --- | --- |
| 1.2 | Element gain (includes ohmic loss) | 6.4 dBi |
| 1.3 | Element horizontal / vertical 3 dB beamwidth | 90° / 65° |
| 1.4 | Front-to-back ratio | 30 dB |
| 1.5 | Polarization | Linear ±45° |
| 1.6 | Array configuration (rows × columns of sub-arrays) | 4 × 8 |
| 1.7 | Horizontal / vertical sub-array spacing | 0.5λ / 2.1λ |
| 1.7a | Element rows per sub-array | 3 |
| 1.7b | Vertical element separation in sub-array | 0.7λ |
| 1.7c | Pre-set sub-array downtilt | 3° |
| 1.8 | Array ohmic loss | 2 dB |
| 1.9 | Conducted power per sub-array, per polarization | 40.72 dBm (Part 27); 28 dBm (ITU) |
| 1.10 | Horizontal coverage range | ±60° |
| 1.11 | Vertical coverage range (global theta) | 90°-100° |
| 1.12 | Mechanical downtilt | 6° |
| 1.13 | Sector peak EIRP | 85.0 dBm (Part 27); 72.28 dBm (ITU) |

: Table 8: Beamforming antenna characteristics

The geometry rows match the WP 5D table for 4 400-4 800 MHz macro urban and suburban held in the project files, which lists 4 × 8 sub-arrays, 28 dBm conducted power per sub-array, and 72.2 dBm sector EIRP. The 1 710-4 990 MHz table itself (Document 5D/716, Annex 4.4) still needs confirmation against an official copy.

### AAS antenna gain and power calculation

| Quantity | Equation | Part 27 case | ITU-power case |
| --- | --- | --- | --- |
| Sub-array gain | 10·log10(3) | 4.77 dB | 4.77 dB |
| Array gain | 10·log10(4 × 8) | 15.05 dB | 15.05 dB |
| Peak antenna gain | 6.4 + 4.77 + 15.05 | 26.22 dBi | 26.22 dBi |
| Sector peak EIRP | 65 dBm/MHz + 10·log10(100) | 85.0 dBm | 72.28 dBm |
| Conducted power, both polarizations | EIRP − peak gain | 58.78 dBm | 46.06 dBm |
| Conducted power per sub-array, per polarization | Conducted − 10·log10(4 × 8 × 2) | 40.72 dBm | 28.0 dBm |
| Per-beam peak EIRP (N = 3) | EIRP − 10·log10(3) | 80.23 dBm | 67.51 dBm |

: Table 9: AAS antenna gain and power calculation (derived; matches the code values to 0.01 dB)

## Open items

1. **Power basis (decided).** The paper uses 65 dBm/MHz EIRP, the rounded Part 27 value of 3280 W/MHz (65.16 dBm/MHz) that applies in counties with 100 or fewer persons per square mile. The general Part 27 value is 1640 W/MHz (62.15 dBm/MHz), which would give 82.15 dBm/100 MHz. Run 37 bounds the low end at the ITU table power.
2. **ITU source tables.** Confirm the 1 710-4 990 MHz antenna table and the 2-3 GHz deployment rows against Document 5D/716 Annex 4.4. The code values were read from public secondary copies (5D/TEMP/628(Rev.2) and ECC Report 348).
3. **Mixed assumption.** The ITU panel was sized for 72.28 dBm. Reaching 85.0 dBm takes 12.7 dB more conducted power per sub-array (40.72 dBm, about 11.8 W per sub-array per polarization, derived). Confirm this is acceptable or document it as a bounding case.
4. **Rev-number collision.** Rev numbers 34-37 are also used by the July 2026 permutation-sweep blocks later in the entry script, and the script loads a saved `sim_results_<rev>.mat` when one exists (`tf_recalc_eirp = 0`). A stale file from an earlier 7 GHz run would be loaded silently. Before producing 2.7 GHz figures, set `tf_recalc_eirp = 1` or renumber, and check that `result.metadata.frequencyMHz` equals 2750.
5. **Unimplemented plan items.** The SSB beam-count default, the codebook port layout for 32 ports, the assumptions-table rows, and the optional Phased Array System Toolbox cross-check from the band plan aren't in the repo yet.
6. **Figures and results.** Every figure and every numeric finding is pending runs 34-37.
7. **Superseded function links in the 7 GHz paper.** The 7 GHz working paper links `compute_beam_angles_bs_to_ue.m`, `clamp_beam_to_r23_coverage.m`, and `imt2020_composite_pattern_extended.m`. The runner's call path uses `imtAasUeToBeamAngles.m`, `imtAasApplyBeamLimits.m`, and `imtAasArrayFactor.m` instead. The clamp logic is the same in both families, but this paper cites the functions on the active path.

## Appendix A: code traceability

### Baseline

- Repository: `nicklasorte/imt-matlab`, branch `main`, commit `7b397968383cfe2bffbdc0b06cfe55716316982b`.
- Entry point: `init_run_imt_matlab_rev4.m`. Active configuration at this commit: rev 33 (7 GHz, 90.8 dBm). The 2.7 GHz configurations (rev 34-37) are commented out.
- External boundary: `persistent_var_exist_with_corruption` (cache check) and `plasma` (colormap), both from `Basic_Functions`, which isn't part of this trace.
- Test status: the readiness report generated November 17, 2026 (MATLAB R2025b Update 4) lists 73 passed, 0 failed, 2 skipped (pycraf, Python unavailable), including `test_imtBandDefaultParams` and `test_runR23AasEirpCdfGrid_band2p7`.[^readiness]

### Evidence map

| Report claim | Implementation | Configuration | Evidence level |
| --- | --- | --- | --- |
| 2.7 GHz parameters (4 × 8, 26.22 dBi, 85.0 dBm, 2750 MHz, 20/25 m) | `matlab/imtBandDefaultParams.m:68-121` | `opts.band = '2p7ghz'` | Static inspection; unit test passes |
| 4 × 8 geometry preset and gain calculation | `matlab/aasGeometryPreset.m:213-232, 279-284` | Default preset for the band | Static inspection |
| Band selects the parameter set in the runner | `matlab/runR23AasEirpCdfGrid.m:2238-2267` | `opts.band` present | Static inspection |
| Height, radius, and minimum distance drive UE sampling | `matlab/runR23AasEirpCdfGrid.m:999-1002` | All runs | Static inspection |
| Uniform-in-area UE placement | `matlab/imtAasSampleUePositions.m:92, 109-110` | All runs | Static inspection |
| BS-to-UE angles | `matlab/imtAasUeToBeamAngles.m:79-81` | All runs | Static inspection |
| Steering clamp to ±60°, −10° to 0° | `matlab/imtAasApplyBeamLimits.m:81-82`, `matlab/imtAasSingleSectorParams.m:71, 76` | Macro deployments | Static inspection |
| Array and sub-array factor | `matlab/imtAasArrayFactor.m:167-185` | All runs | Static inspection |
| Per-beam peak normalization (scan loss neglected) | `matlab/imtAasEirpGrid.m:62, 69` | All runs | Static inspection |
| Per-beam power split and linear sum | `matlab/imtAasSectorEirpGridFromBeams.m:255, 279` | `splitSectorPower = true` | Static inspection |
| Narrowband 65 dBm/MHz peak | `matlab/test_runR23AasEirpCdfGrid_band2p7.m:103-108` | `opts.subband` on | Test passes per readiness report |
| Golden reference: 84.10 dBm maximum | `artifacts/golden/band2p7_urban_small_grid_v1/selfcheck.json` | 20 snapshots, coarse grid, commit `e9677fb` | Supplied result; regression anchor only |
| Planned runs 34-37 | `init_run_imt_matlab_rev4.m:448-504` | Commented out | Not executed |

### In-scope functions

- `imtBandDefaultParams`, `imtBandName`: build and name the band parameter set.
- `aasGeometryPreset`: returns the 4 × 8 geometry and calculated gain.
- `r23DefaultParams`: supplies inherited deployment, UE, and TDD values.
- `runR23AasEirpCdfGrid`: Monte Carlo driver and statistics accumulator.
- `imtAasGenerateBeamSet`, `imtAasSampleUePositions`, `imtAasUeToBeamAngles`, `imtAasApplyBeamLimits`: UE placement and beam steering.
- `imtAasSectorEirpGridFromBeams`, `imtAasEirpGrid`, `imtAasCompositeGain`, `imtAasArrayFactor`, `imt_aas_mechanical_tilt_transform`: composite pattern, per-beam EIRP, and aggregation.
- `update_eirp_histograms`: streaming per-cell histogram update.
- Display and file helpers (`plotR23AasEirpCdfGrid`, `ParForWaitbarCreateMH_time`, cache checks): not part of the method.

### Call graph (core path)

```mermaid
graph TD
  init[init_run_imt_matlab_rev4] --> run[runR23AasEirpCdfGrid]
  run --> resolve[resolveInputs]
  resolve --> bandname[imtBandName]
  resolve --> band[imtBandDefaultParams]
  band --> r23[r23DefaultParams]
  resolve --> geom[aasGeometryPreset]
  run --> sector[imtAasSingleSectorParams]
  run --> beamset[imtAasGenerateBeamSet]
  beamset --> sample[imtAasSampleUePositions]
  beamset --> angles[imtAasUeToBeamAngles]
  beamset --> limits[imtAasApplyBeamLimits]
  run --> tilt[imt_aas_mechanical_tilt_transform]
  run --> grid[imtAasSectorEirpGridFromBeams]
  grid --> eirp[imtAasEirpGrid]
  eirp --> comp[imtAasCompositeGain]
  comp --> af[imtAasArrayFactor]
  run --> hist[update_eirp_histograms]
```

[^ctia-7ghz]: Interim reference. CTIA will provide an update to its 2.7 GHz heatmap; when it is available, the references to 7 GHz will be removed from this paper.
[^plan-summary]: Band plan, summary: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/docs/PLAN_2p7GHz_band_option.md#L14-L17>
[^band-power]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtBandDefaultParams.m#L82-L107>
[^band-deploy]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtBandDefaultParams.m#L69-L97>
[^r23-deploy]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/r23DefaultParams.m#L115-L119>
[^r23-ue]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/r23DefaultParams.m#L125-L126>
[^ue-sampling]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasSampleUePositions.m#L92-L110>
[^ue-angles]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasUeToBeamAngles.m#L79-L81>
[^beam-limits]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasApplyBeamLimits.m#L81-L82> and <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasSingleSectorParams.m#L68-L76>
[^array-factor]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasArrayFactor.m#L167-L185>
[^preset]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/aasGeometryPreset.m#L213-L232>
[^eirp-grid]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasEirpGrid.m#L59-L69>
[^per-beam]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasSectorEirpGridFromBeams.m#L254-L256>
[^linear-sum]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/imtAasSectorEirpGridFromBeams.m#L278-L280>
[^runs]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/init_run_imt_matlab_rev4.m#L448-L504>
[^tdd]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/r23DefaultParams.m#L142-L143>
[^subband]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/runR23AasEirpCdfGrid.m#L376-L400>
[^test-band]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/matlab/test_runR23AasEirpCdfGrid_band2p7.m#L103-L108>
[^golden]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/artifacts/golden/band2p7_urban_small_grid_v1/selfcheck.json#L1-L14>
[^readiness]: <https://github.com/nicklasorte/imt-matlab/blob/7b397968383cfe2bffbdc0b06cfe55716316982b/reports/r23_mvp_readiness_report.md#L7-L12>
