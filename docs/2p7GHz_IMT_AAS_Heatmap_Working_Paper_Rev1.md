DRAFT//PRE-DECISIONAL

# 2.7 GHz IMT AAS EIRP heatmap working paper

Revision 1 (draft), November 30, 2026. Updated January 1, 2027: the baseline run uses 10,000 snapshots instead of 2,000. Updated November 30, 2026: power basis corrected after the red team review, Figures 1 through 5 added, every EIRP restated in dBm/MHz, and the analysis limited to the two power tiers assumed by analogy to 47 CFR Part 27.

**Units:** This paper states every EIRP in dBm/MHz. The model computes EIRP per 100 MHz channel; the paper subtracts 10·log10(100) = 20 dB, an exact offset. Conducted power is also stated per MHz.

## Study objective and approach

### Objective

The objective of this analysis is to develop an independent Federal model of the azimuth- and elevation-dependent radiation characteristics of a 2.7 GHz International Mobile Telecommunications (IMT) Advanced Antenna System (AAS) base station operating in the 2700-2800 MHz band. The model produces antenna gain and Equivalent Isotropically Radiated Power (EIRP) distributions for a single base-station sector, for use as the base-station input to downstream sharing analyses in the band.

The analysis applies the same ITU AAS modeling framework and Monte Carlo method used in the 7 GHz IMT-AAS Heatmap Working Paper. The 2.7 GHz case changes the parameter set, not the antenna equations: the antenna model works in wavelengths, so carrier frequency enters only as metadata.[^plan-summary] The implemented case uses a 4 × 8 AAS configuration from the ITU-R Working Party 5D (WP 5D) table for 1 710-4 990 MHz (Table 9 of Annex 4.4 to Document 5D/716)[^itu716] and a sector peak EIRP of 65 dBm/MHz. That value is a study assumption by analogy to the 47 CFR 27.50 base-station limit for counties with 100 or fewer persons per square mile (3280 W/MHz, 65.16 dBm/MHz, rounded). A second case uses the 27.50 limit for all other counties, 1640 W/MHz (62.15 dBm/MHz). Part 27 doesn't cover 2700-2800 MHz, so both are study assumptions.[^band-power]

**Note:** CTIA will provide an update to its 2.7 GHz heatmap. When that update is available, this paper will remove its references to the 7 GHz study, including the 7 GHz comparison tables. References to 7 GHz in this draft are interim and are marked with a footnote.

### Approach

The analysis consists of two components.

First, a 2.7 GHz AAS reference model is built from the ITU WP 5D antenna parameters for 1 710-4 990 MHz and the ITU deployment parameters for bands between 2 and 3 GHz. Monte Carlo simulation generates azimuth- and elevation-dependent distributions of composite antenna gain and EIRP. For each iteration, the model randomizes user equipment (UE) locations within the sector, calculates the corresponding beam-steering directions, and evaluates the AAS composite antenna patterns over a common observation grid. Repeating this process produces a statistical distribution of antenna gain and EIRP at each azimuth and elevation.

Second, the analysis evaluates two sensitivities to the baseline:

1. **Power basis.** The baseline uses the rural tier by analogy to Part 27, 65 dBm/MHz, an upper bound for the urban and suburban cases. A comparison case on the same antenna uses the non-rural tier by analogy to Part 27, 62.15 dBm/MHz (1640 W/MHz), 2.85 dB lower. The paper doesn't use the ITU table power.
2. **Deployment environment.** The baseline is urban macro (20 m base-station height, 0.4 km cell radius). A comparison case uses suburban macro (25 m, 0.8 km).

A separate narrowband output reports per-subband EIRP, which shows the EIRP a narrowband receiver sees in its own band. Its peak equals the sector peak EIRP by construction; it isn't a check of compliance with any rule.

Three randomized UE locations per sector determine the base-station beam-steering directions. Monte Carlo iterations of UE placement and AAS beam direction produce the heatmap grid in the same form as the 7 GHz study.[^ctia-7ghz]

Code: <https://github.com/nicklasorte/imt-matlab> (model code at commit `2a52aad`; Figures 1 through 5 from `examples/makeBand2p7WorkingPaperFigures.m`; the baseline heatmap in dBm/MHz from `examples/runBand2p7MacroBaseline.m`; see Appendix A).

### Key differences from the 7 GHz case

| Parameter | 2.7 GHz (this paper) | 7 GHz ITU baseline |
| --- | --- | --- |
| Band and center frequency | 2700-2800 MHz, 2750 MHz | 7125-8400 MHz |
| Radiating sub-arrays (rows × columns) | 4 × 8 | 8 × 16 |
| Physical elements, both polarizations | 192 | 768 |
| Peak antenna gain | 26.22 dBi | 32.2 dBi |
| Sector peak EIRP | 65 dBm/MHz (rural tier, by analogy to Part 27) | 58.3 dBm/MHz (ITU table) |
| Conducted power, both polarizations | 38.78 dBm/MHz | 26.1 dBm/MHz |
| Base-station height, urban / suburban | 20 m / 25 m | 18 m / 20 m |
| Cell radius, urban / suburban | 0.4 km / 0.8 km | 0.4 km / 0.8 km |
| Approximate main-beam width, horizontal × vertical (derived) | 12.7° × 6.0° | 6.3° × 3.0° |

: Table 1: 2.7 GHz and 7 GHz model inputs[^ctia-7ghz]

The 2.7 GHz panel has one quarter of the elements of the 7 GHz panel, so its main beam is about twice as wide in each plane and its peak gain is about 6 dB lower. The assumed power basis more than offsets the lower gain: the 2.7 GHz sector peak EIRP is 6.7 dB above the 7 GHz ITU baseline.[^ctia-7ghz]

## Monte Carlo simulation parameters

This section describes the Monte Carlo parameters and modeling assumptions that generate the EIRP distribution for a single base-station sector at each azimuth and elevation. Each step uses the same implementation as the 7 GHz study; only the parameter values differ. For a full list of inputs, see Tables 3 through 6.[^ctia-7ghz]

### 1. UE randomization

For each Monte Carlo iteration, the model places three UEs uniformly in area across the two-dimensional sector. The radial distance is drawn so that UE density per square meter is constant, not constant per meter of range.[^ue-sampling]

- The urban sector radius is 400 m and the suburban sector radius is 800 m.[^band-deploy]
- The sector azimuth is ±60° from the base-station boresight.[^r23-deploy]
- The minimum distance from the base station to a UE is 35 m.[^r23-deploy]
- The UE height is 1.5 m. The ITU table also puts 70% of UEs indoors, in principle on different floors. The model doesn't include upper floors, which would point some beams higher and raise the EIRP near and above the horizon.[^r23-ue]

Only the base-station height and the cell radius come from the ITU 2-3 GHz deployment table. The model inherits every other deployment field, including the minimum UE distance, sector width, and three sectors per site, from the 7 GHz defaults[^ctia-7ghz].[^band-deploy]

### 2. AAS azimuth and elevation pointing angles

After the UEs are placed, the model calculates the azimuth and elevation from the base station to each UE.[^ue-angles] The model then limits the steering azimuth to ±60°[^r23-deploy] and the steering elevation to −10° through 0°[^r23-coverage] (global theta 90° through 100°, derived) for macro deployments.[^beam-limits]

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
| Sector peak EIRP | 65 dBm/MHz (rural tier); 62.15 dBm/MHz (non-rural tier) |

: Table 3: Model inputs, 2.7 GHz AAS

The vertical sub-array spacing is the same 2.1λ used at 7 GHz, so the array-factor grating lobe sits about 28° from the steered beam in both bands (derived from arcsin(1/2.1)). In the model's full pattern the upper lobe appears 30.5° above the beam peak, 14.1 dB below it, and a stronger lobe appears 25.5° below the beam peak, 8.7 dB below it (Figure 2), because the sub-array and element patterns shape it. With half as many rows, the 2.7 GHz vertical main beam is about twice as wide. At 2750 MHz the wavelength is 0.109 m, so the radiating aperture is about 0.92 m tall by 0.44 m wide (derived).[^ctia-7ghz]

Figures 1 and 2 show cuts through one beam steered to azimuth 0°, elevation −2°, a typical UE direction (Table 2). Both use the global frame, so elevation is measured from the horizon. The measured 3 dB widths, 12.7° by 6.0°, match the approximation in Table 1.

![Figure 1: The 4 × 8 beam is 12.7° wide in azimuth at its 3 dB points. Horizontal cuts of one beam steered to azimuth 0°, elevation −2° (global frame): through the beam (blue) and at the horizon (gray). Source: NTIA analysis with imt-matlab (2026).](figures/2p7ghz/fig1_horizontal_cut.png){width=6.5in fig-alt="Line chart of gain in dBi against azimuth from minus 180 to 180 degrees. The main lobe peaks at 25.3 dBi at azimuth 0 and is 12.7 degrees wide at its 3 dB points."}

![Figure 2: The vertical beam is 6.0° wide, and grating lobes sit 30.5° above it at −14.1 dB and 25.5° below it at −8.7 dB. Vertical cuts at azimuth 0° for beams steered to −2° (blue), 0°, and −10° (gray), global frame. Source: NTIA analysis with imt-matlab (2026).](figures/2p7ghz/fig2_vertical_cut.png){width=6.5in fig-alt="Line chart of gain in dBi against elevation from minus 90 to 90 degrees for three steering angles. The highlighted beam peaks near minus 2 degrees; a labeled grating lobe appears 30.5 degrees above it, 14.1 dB lower."}

### 4. Per-beam EIRP

Steps 1 through 3 produce, for each Monte Carlo iteration, N = 3 composite gain patterns, one beam steered toward each UE. Step 4 converts each beam's gain pattern into an EIRP pattern.

The conducted power follows from the sector peak EIRP and the peak gain: 65 dBm/MHz − 26.22 dBi = 38.78 dBm/MHz across both polarizations, or 20.72 dBm/MHz per sub-array per polarization (derived). For the non-rural tier the values are 35.93 dBm/MHz and 17.86 dBm/MHz (derived).[^band-power]

The N = 3 co-scheduled UEs share the channel bandwidth equally, and the base station beamforms toward each UE with the entire array, so each beam carries one third of the power. The per-beam peak EIRP is 65 dBm/MHz − 10·log10(3) = 60.23 dBm/MHz (derived), or 57.38 dBm/MHz for the non-rural tier.[^per-beam]

Each beam's EIRP pattern over the observation grid is then:

| EIRP_beam(az, el) = 60.23 dBm/MHz + G_b(az, el) − max G_b | (1) |
| --- | --- |

Where:

- *EIRP_beam(az, el)* is the EIRP of one beam toward the observation direction, in dBm/MHz (rural tier shown).
- *G_b(az, el)* is the composite antenna gain of steered beam *b* toward that direction, in dBi.
- *max G_b* is the peak of that beam's composite gain over the whole sphere, in dBi, found by a search that doesn't depend on the observation grid.[^eirp-grid]

Each beam is normalized to its own peak, so every beam reaches 60.23 dBm/MHz in its peak direction wherever it is steered, and the EIRP toward a direction doesn't depend on which other directions are evaluated. A grid point that misses the peak reads slightly below 60.23 dBm/MHz. This neglects scan loss: a beam steered off boresight has a lower peak gain than 26.22 dBi in the physical array, but the model doesn't reduce its EIRP. The assumption is conservative (it overstates EIRP for off-axis beams, by 1.9 dB on average and by up to 5.1 dB), and it is the same assumption the 7 GHz model makes.[^ctia-7ghz]

### 5. Single-iteration EIRP: combining the N simultaneous beams

Within each Monte Carlo iteration, all three beams transmit simultaneously. At each azimuth and elevation grid point, the model converts the three beam EIRPs to linear power, sums them, and converts the sum back to dBm.[^linear-sum]

| EIRP_snapshot(az, el) = 10·log10( Σ_{i=1..3} 10^(EIRP_beam,i(az, el)/10) ) | (2) |
| --- | --- |

The result is the aggregate EIRP for one Monte Carlo snapshot of the simultaneously scheduled beams. Because the beams are summed in power rather than as complex fields, the snapshot value is an expected (symbol-averaged) EIRP, not an instantaneous coherent sum. The model performs no time averaging across snapshots. The full sector peak of 65 dBm/MHz is reached only when all three beams point at the same grid cell; in a typical snapshot the observed peak is lower.

### 6. EIRP distribution and percentile heatmap

The model repeats steps 1 through 5 for the configured number of Monte Carlo iterations (10,000 in the 2.7 GHz runs).[^runs] At each grid cell, it accumulates the empirical distribution of aggregate EIRP across independent snapshots and reports percentile maps, the mean, the minimum, and the maximum. The array is ideal, with no amplitude or phase errors between elements, so the nulls and low sidelobes are deeper than in a real panel.

Figure 3 shows the four steps for the rev 34 configuration. The heatmaps use the panel frame, so elevation is measured from the panel boresight, which points 6° below the horizon.

![Figure 3: Three beams per snapshot and 10,000 snapshots turn one beam's pattern into the 50th-percentile EIRP heatmap. Urban macro, 65 dBm/MHz rural tier, N = 3, panel frame. Panels 1 to 3 show one demonstration snapshot with UEs at 60, 150, and 380 m; x marks the beam peaks. Source: NTIA analysis with imt-matlab (2027).](figures/2p7ghz/fig3_eirp_heatmap_steps.png){width=6.5in fig-alt="Four heatmaps of azimuth against elevation in a two by two grid: the gain of one beam, the same beam as EIRP peaking at 60.23 dBm/MHz, the power sum of three beams in one snapshot, and the 50th-percentile EIRP over 10,000 snapshots, concentrated along the panel boresight row."}

## Monte Carlo snapshot reference

The snapshot definition is unchanged from the 7 GHz study. Each Monte Carlo iteration is an independent static realization of UE locations and beam-pointing directions, with no physical duration. The baseline does not model slots or frames, UE motion or persistence, or temporal correlation between realizations. Successive realizations aren't consecutive time intervals, and the baseline results can't be averaged over 10 ms, 1 second, 1 minute, or 15 minutes without added assumptions about scheduling, traffic activity, UE mobility, and temporal correlation.[^ctia-7ghz]

### TDD and network loading

The 2.7 GHz parameter set keeps the 7 GHz values: a time division duplex (TDD) activity factor of 0.75 and a network loading factor of 0.20.[^tdd] These values are carried as reference metadata and aren't applied in the baseline EIRP grid. Either of the two options described in the 7 GHz working paper applies unchanged:[^ctia-7ghz]

- **Option 1, average-power scaling:** shifts each realization down by 10·log10(p), where p = 0.75 × 0.20 = 0.15, a reduction of 8.24 dB (derived).
- **Option 2, activity-weighted probability:** keeps the active EIRP values and assigns the inactive fraction (85% of the time at p = 0.15, derived) to the off state.

The 7 GHz working paper's examples use a 25% loading factor (p = 0.1875). The 2.7 GHz paper uses 20%, the ITU first loading option.[^ctia-7ghz]

## Bandwidth and resource allocation per beam

The 2.7 GHz case uses a 100 MHz TDD channel, 2700-2800 MHz.[^band-power] The model computes EIRP per 100 MHz channel, and the paper converts every EIRP to dBm/MHz by subtracting 20 dB. The conversion assumes the power is spread evenly across the channel, which matches the model's equal-bandwidth assumption. The sector peak EIRP is divided equally among the N = 3 beams, a 4.77 dB reduction per beam, and the beams are summed in linear power to form each snapshot.

## Narrowband EIRP

The band-integrated heatmap spreads each beam's power across one third of the channel. A narrowband receiver can instead see a sub-band occupied by a single UE's beam at the full conducted-power density. The model's optional per-subband output reports this worst case as a separate result; it doesn't change the band-integrated heatmap.[^subband]

At a beam center, the per-subband peak EIRP equals the sector peak EIRP:

| Per-subband peak EIRP = sector peak EIRP = 65 dBm/MHz (rural tier) or 62.15 dBm/MHz (non-rural tier) | (3) |
| --- | --- |

This is an identity of the model, not a check of compliance with a rule. The band-integrated EIRP at a single beam center is 60.23 dBm/MHz (derived), 4.77 dB lower, because each beam carries one third of the channel's power. The repo's test suite checks the identity to within 1e-9 dB and checks that the per-subband maximum over the grid lies between 64.5 and 65 dBm/MHz, so a power value carried over from the 7 GHz case would fail.[^test-band]

The per-subband result is a frequency-division worst case, not a scheduling result. Analyses of narrowband receivers should state which of the two views they use.

## 5G NR signal modeling

The baseline 2.7 GHz heatmap, like the 7 GHz heatmap, models antenna-face EIRP from simultaneously served UE-directed downlink beams. It doesn't simulate a full 5G NR waveform. SSB broadcast beams, per-resource-element offsets (DM-RS, PT-RS, CSI-RS), PRB weighting, and MU-MIMO layering are optional layers that are off in the baseline. The 2.7 GHz-specific defaults for the SSB beam count and the DFT codebook port layout aren't implemented yet; see "Open items."[^ctia-7ghz]

| Model attribute | Value or approach used | Source |
| --- | --- | --- |
| Antenna array and element pattern | 4 × 8 sub-arrays of 1 × 3 elements, extended AAS model | ITU-R WP 5D (1 710-4 990 MHz table) / NTIA |
| Sector peak EIRP | 65 dBm/MHz (rural tier); 62.15 dBm/MHz (non-rural tier) | Assumed by analogy to 47 CFR 27.50 / NTIA |
| Base-station height and cell radius | 20 m and 0.4 km urban; 25 m and 0.8 km suburban | ITU-R WP 5D (2-3 GHz deployment table) |
| Other deployment fields | Inherited from the 7 GHz parameter set | NTIA implementation |
| Number of simultaneous UE beams | 3 | ITU-R / NTIA implementation |
| Beamforming methodology | UE-directed AAS beams | ITU-R / NTIA |
| Sector power allocation | Equal division among simultaneous beams | NTIA implementation |
| UE spatial distribution | Uniform in area, 35 m minimum distance | NTIA implementation |
| Traffic-beam EIRP aggregation | Linear power sum of simultaneous beams | NTIA implementation |
| Narrowband EIRP | Optional separate per-subband output | NTIA implementation |
| SSB, DM-RS, PT-RS, CSI-RS | Optional layers, off in baseline | NTIA implementation |

: Table 4: Sources of principal modeling assumptions[^ctia-7ghz]

## Antenna gain heatmap

Figures 4 and 5 come from the rev 34 run with `outputDomain='both'`, in the panel frame.

![Figure 4: At the panel boresight the median gain envelope is 12.4 dBi; 30° above it the median is −4.9 dBi. CDF of the gain envelope (maximum over the three beams) at two grid cells over 10,000 snapshots, panel frame. Source: NTIA analysis with imt-matlab (2027).](figures/2p7ghz/fig4_gain_cdf.png){width=6.5in fig-alt="Two cumulative distribution curves of gain envelope in dBi: one for the panel boresight cell, highlighted, and one for the cell 30 degrees above it, lower."}

![Figure 5: The 50th-percentile gain envelope peaks at 15.55 dBi. 50th-percentile gain envelope over 10,000 snapshots, panel frame. Source: NTIA analysis with imt-matlab (2027).](figures/2p7ghz/fig5_gain_p50_heatmap.png){width=6.5in fig-alt="Heatmap of 50th-percentile gain in dBi over azimuth and elevation, panel frame, with the highest values along the boresight row within plus or minus 60 degrees of azimuth."}

The gain heatmap reports the peak gain envelope across the three beams in each cell, not a power sum, so far-off-axis cells sit at the pattern floor with nearly degenerate distributions.

## Runs

This paper uses four 2.7 GHz configurations, all at the two power tiers assumed by analogy to Part 27. All four use a 2° azimuth by 1° elevation grid over the full sphere, 0.1 dB histogram bins, 10,000 Monte Carlo iterations, and the panel output frame.[^runs] The rev 34 configuration was run by `examples/makeBand2p7WorkingPaperFigures.m` to produce Figures 3 through 5. `examples/runBand2p7MacroBaseline.m` runs the same baseline at either tier and writes every EIRP output in dBm/MHz. Runs 35, 36, and 39 haven't been executed. The entry script also defines ITU-power runs (37, 38, and 40), which this paper doesn't use; its active configuration is still the 7 GHz rev 33 case.[^ctia-7ghz]

| Rev | Configuration | Purpose |
| --- | --- | --- |
| 34 | Urban, 65 dBm/MHz, EIRP and gain, pointing histogram | 2.7 GHz baseline (run for Figures 3-5) |
| 35 | Suburban, 65 dBm/MHz | Deployment sensitivity (25 m, 0.8 km) |
| 36 | Urban, 65 dBm/MHz, 1 MHz per-subband output | Narrowband EIRP (identity check) |
| 39 | Urban, `powerTier = 'nonrural'`, 62.15 dBm/MHz | Non-rural tier by analogy to Part 27 |

: Table 5: 2.7 GHz runs

## Results

The results below describe one configuration, rev 34: urban macro, 65 dBm/MHz rural tier, 10,000 snapshots, panel frame, 2° × 1° grid. Every number in the bullets comes from `docs/figures/2p7ghz/figure_numbers.json`, written by the figure script; EIRP values are the file's per-100 MHz values less 20 dB. The last bullet describes one deterministic beam in the global frame, not the 10,000-snapshot distribution.

- The maximum EIRP at any grid cell over the 10,000 snapshots is 64.94 dBm/MHz, below the 65 dBm/MHz sector peak. The power self-check status is "pass".
- The 50th-percentile EIRP map peaks at about 53 dBm/MHz, at azimuth ±42° and elevation −1° (panel frame). The model is symmetric in azimuth, so a difference between mirrored cells is sampling error. Within ±60° azimuth and −10° to 0° elevation, mirrored cells differ by at most 0.5 dB at the 50th percentile and 0.7 dB at the 95th, so smaller differences between single cells aren't meaningful.
- The 50th-percentile gain envelope peaks at 15.55 dBi, below the calculated peak gain of 26.22 dBi.
- At the panel boresight cell, the gain envelope's median is 12.4 dBi and its 95th percentile is 25.0 dBi. At azimuth 0°, elevation +30° (panel frame), the median is −4.9 dBi and the 95th percentile is 7.8 dBi.
- One beam's measured 3 dB widths are 12.7° by 6.0° (global frame), consistent with Table 1.

The non-rural tier (run 39) uses the same seed and differs only in sector power, and EIRP scales directly with sector power. Its EIRP results should therefore equal the rural-tier results less 2.85 dB, to within the 0.1 dB histogram bin width (derived, not yet run). Its gain results are identical. The suburban and narrowband runs (35 and 36) are pending.

Outside these results, the repo also holds a regression anchor; its numbers come from `artifacts/golden/band2p7_urban_small_grid_v1/selfcheck.json`, not from the figure run: a 20-snapshot urban run on a coarse 7 × 6 grid (azimuth −60° to 60° in 20° steps, elevation −10° to 0° in 2° steps). Its maximum observed EIRP is 62.69 dBm/MHz, below the 65 dBm/MHz sector peak, and its power self-check passes.[^golden] It's sized to detect code regressions, not to characterize the distribution, so the paper doesn't report findings from it.

## Considerations for downstream radar analyses

These points concern how the heatmap feeds a receiver analysis. They are method observations, not results.

- **Above-horizon cells.** With 6° mechanical downtilt and beams steered at or below the horizon, a receiver near the horizon sits in the upper sidelobes. The vertical grating lobe is about 28° from the steered beam in the array factor and 30.5° above the beam peak in the full pattern (Figure 2), and the main beam is twice as wide as at 7 GHz.[^ctia-7ghz] Percentile maps for elevations from 0° to about +30° warrant separate reporting.
- **Narrowband density.** When a receiver bandwidth is narrow compared with 100 MHz, the band-integrated EIRP understates the EIRP in that receiver's band. The per-subband output bounds it at the sector peak EIRP, 65 dBm/MHz by default.
- **Handoff format.** The per-angle percentile table exporter writes one row per azimuth and elevation with percentile columns. The column layout that the aggregate Monte Carlo expects for its base-station EIRP input needs confirmation before export.

## Parameter tables

### Deployment-related parameters for bands between 2 and 3 GHz (as implemented)

| Parameter | Urban macro | Suburban macro | Source |
| --- | --- | --- | --- |
| Cell radius | 0.4 km | 0.8 km | ITU Table 5-1 (2-3 GHz) |
| Base-station antenna height | 20 m | 25 m | ITU Table 5-1 (2-3 GHz) |
| Inter-site distance (√3 × radius) | 693 m | 1,386 m | Derived |
| Sectorization | 3 sectors | 3 sectors | Inherited |
| Sector half-width | 60° | 60° | Inherited |
| Minimum BS-UE ground distance | 35 m | 35 m | Inherited (matches ITU Table 9, Note 7) |
| Channel bandwidth | 100 MHz | 100 MHz | NTIA (2700-2800 MHz) |
| Duplex | TDD | TDD | NTIA |
| BS TDD activity factor | 75% | 75% | Inherited (matches ITU Table 5-1) |
| Network loading factor | 20% | 20% | Inherited (ITU Table 5-1 lists 20% and 50%) |

: Table 6: Deployment parameters

### UE parameters

| Parameter | Value | Source |
| --- | --- | --- |
| UEs transmitting simultaneously per sector | 3 | Inherited (matches ITU Table 5-2) |
| UE height | 1.5 m | Inherited (matches ITU Table 5-2) |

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
| 1.9 | Conducted power per sub-array, per polarization | 20.72 dBm/MHz (rural tier); 17.86 dBm/MHz (non-rural tier) |
| 1.10 | Horizontal coverage range | ±60° |
| 1.11 | Vertical coverage range (global theta) | 90°-100° |
| 1.12 | Mechanical downtilt | 6° |
| 1.13 | Sector peak EIRP | 65 dBm/MHz (rural tier); 62.15 dBm/MHz (non-rural tier) |

: Table 8: Beamforming antenna characteristics

Every row except 1.9 and 1.13 matches Table 9 of Annex 4.4 to Document 5D/716, urban and suburban macro columns, checked against the document on November 30, 2026.[^itu716] Rows 1.9 and 1.13 replace the ITU power with the two tiers assumed by analogy to Part 27.

### AAS antenna gain and power calculation

| Quantity | Equation | Rural tier (default) | Non-rural tier |
| --- | --- | --- | --- |
| Sector peak EIRP | Assumed | 65.00 dBm/MHz | 62.15 dBm/MHz |
| Sub-array gain | 10·log10(3) | 4.77 dB | 4.77 dB |
| Array gain | 10·log10(4 × 8) | 15.05 dB | 15.05 dB |
| Peak antenna gain | 6.4 + 4.77 + 15.05 | 26.22 dBi | 26.22 dBi |
| Conducted power, both polarizations | EIRP − peak gain | 38.78 dBm/MHz (755 W over 100 MHz) | 35.93 dBm/MHz (391 W over 100 MHz) |
| Conducted power per sub-array, per polarization | Conducted − 10·log10(4 × 8 × 2) | 20.72 dBm/MHz | 17.86 dBm/MHz |
| Per-beam peak EIRP (N = 3) | EIRP − 10·log10(3) | 60.23 dBm/MHz | 57.38 dBm/MHz |

: Table 9: AAS antenna gain and power calculation (derived; matches the code values to 0.01 dB)

## Open items

1. **Power basis (decided).** The default is 65 dBm/MHz EIRP, by analogy to the 47 CFR 27.50 rural-county tier (3280 W/MHz, 65.16 dBm/MHz, rounded), kept as an upper bound for the urban and suburban cases. The non-rural tier (1640 W/MHz, 62.15 dBm/MHz) is available as `powerTier = 'nonrural'` (run 39). Part 27 doesn't cover 2700-2800 MHz, so both are study assumptions. The paper doesn't use the ITU table power.
2. **ITU source tables (resolved).** The antenna geometry rows match Table 9 and the deployment rows match Table 5-1 of Annex 4.4 to Document 5D/716, checked against the document on November 30, 2026.[^itu716] The values were first read from public secondary copies (5D/TEMP/628(Rev.2) and ECC Report 348); one correction followed: Table 5-1 gives the typical 1-3 GHz channel as 10 or 20 MHz, not 10 MHz only.
3. **Mixed assumption.** Table 9 gives this panel 72.28 dBm over a 10 or 20 MHz channel, which is 62.28 or 59.27 dBm/MHz. The rural tier is 2.7 to 5.7 dB above that. The non-rural tier (62.15 dBm/MHz) is between the two values. At 65 dBm/MHz the panel needs 38.78 dBm/MHz of total conducted power, about 755 W over the 100 MHz channel, or 20.72 dBm/MHz (about 11.8 W over 100 MHz) per sub-array per polarization (derived). Because every beam is held at the sector EIRP at its own peak, wide steering angles imply more. The conducted power follows the ITU gain formula, which isn't normalized for total radiated power. An antenna that conserves energy would need up to 1.8 dB more for the same EIRP near boresight. The run metadata carries this note as `powerAssumptionNote`. Confirm this is acceptable or document it as a bounding case.
4. **Rev-number collision.** Rev numbers 34 to 40 are also used by the July 2026 permutation-sweep blocks later in the entry script, and the script loads a saved `sim_results_<rev>.mat` when one exists (`tf_recalc_eirp = 0`). The script now stops if the settings in that file differ from the settings in the script. Before producing 2.7 GHz figures, set `tf_recalc_eirp = 1` or renumber, and check that `result.metadata.frequencyMHz` equals 2750.
5. **Deferred plan items.** The SSB sweep re-tiling for the wider 2.7 GHz beams, a check of the codebook port layout against TS 38.214, and the optional Phased Array System Toolbox cross-check are deferred (see the plan's "Delivered and deferred" table). The assumptions-table rows are delivered. No independent in-repo check of the 4 × 8 pattern has run: the pycraf strict gate skips where numpy is missing.
6. **Figures and results.** Figures 1 through 5 and the rev 34 results are in. Runs 35, 36, and 39 are pending. Figures 1 and 2 use the global frame and Figures 3 through 5 the panel frame; a downstream radar analysis needs the global frame, which the runner provides with `outputFrame = 'global'`.
7. **Superseded function links in the 7 GHz paper.** The 7 GHz working paper links `compute_beam_angles_bs_to_ue.m`, `clamp_beam_to_r23_coverage.m`, and `imt2020_composite_pattern_extended.m`. The runner's call path uses `imtAasUeToBeamAngles.m`, `imtAasApplyBeamLimits.m`, and `imtAasArrayFactor.m` instead. The clamp logic is the same in both families, but this paper cites the functions on the active path.

## Appendix A: code traceability

### Baseline

- Repository: `nicklasorte/imt-matlab`, branch `main`. Model code cited at commit `2a52aad90e2939a3211b7e191658d879ab9d5827` (the red team fixes). Figures: `examples/makeBand2p7WorkingPaperFigures.m`, output in `docs/figures/2p7ghz/` with `figure_numbers.json`. The figures were regenerated on January 1, 2027 from a 10,000-snapshot run at commit `af8833f`, which `figure_numbers.json` records. The earlier figures used 2,000 snapshots and a commit with the red team fixes of December 1 (`reviews/red-team/2026-12-01-full-repo.md`), including the grid-independent peak normalization (RT-13), which lowered the observed maximum EIRP from 64.91 to 64.87 dBm/MHz and left every other reported number unchanged. Moving to 10,000 snapshots raised the observed maximum to 64.94 dBm/MHz, moved the 50th-percentile gain peak from 15.65 to 15.55 dBi, and moved the boresight 95th percentile from 24.9 to 25.0 dBi.
- ITU source: Annex 4.4 to Document 5D/716-E (WP 5D Chairman's Report; source Document 5D/TEMP/422(Rev.2)), Tables 5-1, 5-2, and 9.
- Entry point: `init_run_imt_matlab_rev4.m`. Active configuration: rev 33 (7 GHz). The 2.7 GHz configurations (rev 34-40) are commented out; the figure script runs the rev 34 configuration directly.
- External boundary: `persistent_var_exist_with_corruption` (cache check) and `plasma` (colormap), both from `Basic_Functions`, which isn't part of this trace.
- Test status: `run_all_tests` in MATLAB R2025b Update 4 on January 1, 2027: 94 tests, 92 passed, 0 failed, 2 skipped (the live pycraf tests; the Mac's Python can't build pycraf).[^readiness] The two skipped tests didn't run and aren't evidence for this paper. `test_imt2020_pycraf_frozen_reference`, which compares the M.2101 patterns with frozen pycraf 2.1.0 output and never skips, passed.

### Evidence map

Line numbers refer to commit `2a52aad`, the same commit as most footnote links; the peak-normalization row and its footnote refer to commit `e0ef6f3`.

| Report claim | Implementation | Configuration | Evidence level |
| --- | --- | --- | --- |
| 2.7 GHz parameters (4 × 8, 26.22 dBi, 65 dBm/MHz, 2750 MHz, 20/25 m) | `matlab/imtBandDefaultParams.m:64-184` | `opts.band = '2p7ghz'` | Static inspection; unit test passes |
| Power tiers (Part 27 analogy) and power basis wording | `matlab/imtBandPowerTier.m`, `matlab/imtBandDefaultParams.m:104,169-176` | `powerTier` | Unit test passes |
| 4 × 8 geometry preset and gain calculation | `matlab/aasGeometryPreset.m:213-232, 279-284` | Default preset for the band | Static inspection |
| Band selects the parameter set in the runner; band and nested-params mismatch fails closed | `matlab/runR23AasEirpCdfGrid.m:2305-2448` | `opts.band` present | Static inspection; tests pass |
| Power provenance metadata (`powerSource`, `powerOverridden`, identity residual) | `matlab/runR23AasEirpCdfGrid.m:1756-1818` | Band runs | Tests pass |
| Height, radius, and minimum distance drive UE sampling | `matlab/runR23AasEirpCdfGrid.m:1003-1006` | All runs | Static inspection |
| Uniform-in-area UE placement | `matlab/imtAasSampleUePositions.m:92, 109-110` | All runs | Static inspection |
| BS-to-UE angles | `matlab/imtAasUeToBeamAngles.m:60-62` | All runs | Static inspection |
| Steering clamp to ±60°, −10° to 0° | `matlab/imtAasApplyBeamLimits.m:81-82`, `matlab/imtAasSingleSectorParams.m:71, 76` | Macro deployments | Static inspection |
| Array and sub-array factor | `matlab/imtAasArrayFactor.m:167-185` | All runs | Static inspection |
| Per-beam peak normalization (scan loss neglected) | `matlab/imtAasEirpGrid.m:66-82`, `matlab/imtAasPatternPeakSearch.m` | All runs | Unit test (`test_imtAasEirpGrid`, `test_redteam_20261201`) |
| Per-beam power split and linear sum | `matlab/imtAasSectorEirpGridFromBeams.m:255, 279` | `splitSectorPower = true` | Static inspection |
| Narrowband peak equals the sector peak EIRP (identity) | `matlab/test_runR23AasEirpCdfGrid_band2p7.m:105-116` | `opts.subband` on | Test passes |
| Golden reference: 62.69 dBm/MHz maximum | `artifacts/golden/band2p7_urban_small_grid_v1/selfcheck.json` | 20 snapshots, coarse grid, refrozen in commit `020c5c0` after the RT-13 fix | Supplied result; regression anchor only |
| Runs 34, 35, 36, and 39 | `init_run_imt_matlab_rev4.m` (2.7 GHz block) | Commented out | Rev 34 run by the figure script; 35, 36, and 39 not executed |
| Baseline heatmap in dBm/MHz | `examples/runBand2p7MacroBaseline.m` | Rural or non-rural tier | Asserts the tier and the self-check on every run |
| Figures 1-5 and results numbers | `examples/makeBand2p7WorkingPaperFigures.m` | Rev 34 | Script asserts and run log |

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
[^plan-summary]: Band plan, summary: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/docs/PLAN_2p7GHz_band_option.md#L17-L22>
[^band-power]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtBandDefaultParams.m#L104-L144>
[^band-deploy]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtBandDefaultParams.m#L106-L134>
[^r23-deploy]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/r23DefaultParams.m#L115-L119>
[^r23-ue]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/r23DefaultParams.m#L125-L126>
[^ue-sampling]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasSampleUePositions.m#L92-L110>
[^ue-angles]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasUeToBeamAngles.m#L60-L62>
[^beam-limits]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasApplyBeamLimits.m#L81-L82> and <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasSingleSectorParams.m#L68-L76>
[^array-factor]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasArrayFactor.m#L167-L185>
[^preset]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/aasGeometryPreset.m#L213-L232>
[^eirp-grid]: <https://github.com/nicklasorte/imt-matlab/blob/e0ef6f37cb522cb29e4b2fb8c7b96152e86599fb/matlab/imtAasEirpGrid.m#L66-L82>. Before commit `e0ef6f3` the peak was taken over the observation grid, which overstated off-peak EIRP by about 0.1 dB on fine grids and more on coarse ones (red team RT-13, `reviews/red-team/2026-12-01-full-repo.md`).
[^per-beam]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasSectorEirpGridFromBeams.m#L254-L256>
[^linear-sum]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/imtAasSectorEirpGridFromBeams.m#L278-L280>
[^runs]: <https://github.com/nicklasorte/imt-matlab/blob/c5c2ba88e7e59a8266b229da8775bd7d77025550/init_run_imt_matlab_rev4.m#L448-L532>
[^r23-coverage]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/r23DefaultParams.m#L164-L165>
[^tdd]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/r23DefaultParams.m#L142-L143>
[^subband]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/runR23AasEirpCdfGrid.m#L376-L400>
[^test-band]: <https://github.com/nicklasorte/imt-matlab/blob/2a52aad90e2939a3211b7e191658d879ab9d5827/matlab/test_runR23AasEirpCdfGrid_band2p7.m#L105-L116>
[^golden]: <https://github.com/nicklasorte/imt-matlab/blob/e0ef6f37cb522cb29e4b2fb8c7b96152e86599fb/artifacts/golden/band2p7_urban_small_grid_v1/selfcheck.json#L1-L12> (refrozen after the RT-13 fix).
[^readiness]: `reports/r23_mvp_readiness_report.md` (lines 7-12), regenerated January 1, 2027.
[^itu716]: ITU-R WP 5D, Annex 4.4 to Document 5D/716-E (June 29, 2021), *Characteristics of terrestrial component of IMT for sharing and compatibility studies in preparation for WRC-23*: Table 5-1 (deployment, 1-3 GHz), Table 5-2 (UE), and Table 9 (beamforming antenna characteristics, 1 710-4 990 MHz).
