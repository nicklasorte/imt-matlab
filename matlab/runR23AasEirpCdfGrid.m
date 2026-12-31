function out = runR23AasEirpCdfGrid(varargin)
%RUNR23AASEIRPCDFGRID R23 7/8 GHz Extended AAS EIRP CDF-grid generator.
%
%   OUT = runR23AasEirpCdfGrid()
%   OUT = runR23AasEirpCdfGrid(OPTS)
%   OUT = runR23AasEirpCdfGrid(PARAMS)
%   OUT = runR23AasEirpCdfGrid('Name', Value, ...)
%   OUT = runR23AasEirpCdfGrid(PARAMS, 'Name', Value, ...)
%
%   Source-aligned MVP entry point for the R23 7.125-8.4 GHz Extended AAS
%   per-(azimuth, elevation) EIRP CDF-grid generator. For each Monte
%   Carlo draw the runner samples NUMUESPERSECTOR UE-driven beam
%   steering angles, builds the aggregate antenna-face sector EIRP grid
%   via imtAasSectorEirpGridFromBeams (linear-mW summed over the
%   simultaneous beams), and updates a streaming per-cell histogram and
%   pointing-angle aggregator. The full per-draw EIRP cube is NEVER
%   materialised.
%
%   This is antenna-face EIRP only. There is NO path loss, NO clutter,
%   NO receiver antenna gain, NO I / N, NO FS / FSS receiver logic, NO
%   coordination distance, and NO multi-site aggregation in this slice.
%
%   Three input styles are supported:
%
%   1) Flat OPTS struct (legacy):
%        opts.numMc, opts.azGridDeg, opts.elGridDeg, opts.binEdgesDbm,
%        opts.percentiles, opts.seed, opts.deployment, opts.numBeams,
%        opts.splitSectorPower, opts.progressEvery, opts.mcChunkSize,
%        opts.outputCsvPath, opts.outputMetadataPath,
%        opts.numUesPerSector, opts.maxEirpPerSector_dBm,
%        opts.ueCountModel, opts.minUesPerSector, opts.maxUesPerSector,
%        opts.meanUesPerSector,
%        opts.environment, opts.computePointingHeatmap,
%        opts.computePointingHistogram, opts.pointingAzBinEdgesDeg,
%        opts.pointingElBinEdgesDeg, opts.pointingWeightedMap,
%        opts.clampElevation, opts.beamSelection, opts.codebookOversample,
%        opts.outputDomain, opts.gainBinEdgesDbi,
%        opts.activityWeightedCdf, opts.activityModel,
%        opts.activityOffFloorUses, opts.tddActivityFactor,
%        opts.networkLoadingFactor, opts.activityOffFloorDbm,
%        opts.band ('7ghz' default, '2p7ghz', '4p9ghz'; see
%        imtBandDefaultParams), opts.powerTier (2.7 and 4.9 GHz; see
%        imtBandPowerTier), opts.outputFrame ('global' default, 'sector'
%        (the same), or 'panel': the frame of the az / el grid),
%        opts.externalBeamFile, opts.externalBeamSelectionMode,
%        opts.externalBeamsetOpts (for beamSelection = 'external'),
%        opts.ssb, opts.epre, opts.layering, opts.prbWeighting,
%        opts.subband (structs, described below), and
%        opts.params (a complete nested params struct, see style 2).
%      An unknown name errors. An empty value gives the default. Of a
%      repeated name-value name, the last one counts. An option that needs
%      another one (for example, codebookOversample without beamSelection =
%      'codebook') warns, and externalBeamFile without beamSelection =
%      'external' errors.
%      The flat OPTS struct also accepts the same AAS geometry fields as
%      the name-value form:
%        opts.aasGeometryPreset,
%        opts.arrayRows, opts.arrayCols,
%        opts.subarrayElementRows, opts.subarrayElementCols,
%        opts.subarrayElementVerticalSpacingLambda,
%        opts.radiatingSubarrayHorizontalSpacingLambda,
%        opts.radiatingSubarrayVerticalSpacingLambda,
%        opts.subarrayDowntiltDeg, opts.mechanicalDowntiltDeg,
%        opts.elementGainDbi,
%        opts.sectorEirpDbm, opts.conductedPowerDbm.
%      conductedPowerDbm changes only the metadata. The sector EIRP sets the
%      EIRP grids.
%      When both the flat-opts and name-value forms supply the same
%      geometry field in one call, the name-value form wins (matches the
%      override-merge semantics used for the non-geometry fields).
%
%   2) Nested PARAMS struct as built by r23DefaultParams. The runner
%      auto-detects fields .deployment / .ue / .bs / .aas / .sim and
%      flattens to internal opts. Per-call overrides may then be passed
%      as additional name-value pairs.
%
%   3) Name-value pairs e.g.
%        runR23AasEirpCdfGrid('numUesPerSector', 10, ...
%                             'maxEirpPerSector_dBm', 75, ...
%                             'environment', 'suburban')
%
%   AAS geometry preset (transmit-side antenna only):
%       runR23AasEirpCdfGrid('aasGeometryPreset', 'r23_1x3_default')
%           -> source-aligned R23/ITU Extended AAS baseline (default).
%       runR23AasEirpCdfGrid('aasGeometryPreset', 'ctia_7ghz_1x6')
%           -> CTIA 7 GHz 1x6 AAS sensitivity case (4x16 sub-array,
%              6 elements per sub-array, 768 total elements across two
%              polarizations, ~32.2 dBi antenna gain, ~90.8 dBm sector
%              EIRP at 58.6 dBm conducted power).
%       runR23AasEirpCdfGrid('aasGeometryPreset', 'r23_micro_8x8', ...
%                            'environment', 'microUrban')
%           -> ITU-R R23 7.125-8.4 GHz Small cell outdoor / Micro urban
%              reference (8x8 ELEMENT array, no sub-array, ~24.46 dBi
%              antenna gain, 61.5 dBm sector EIRP, 6 m BS height,
%              [-30, 0] elevation coverage, 10 deg mechanical tilt).
%              The geometry preset and the environment are independent
%              knobs, but the 'r23_micro_8x8' preset is intended to be
%              paired with environment 'microUrban' / 'microSuburban'.
%       runR23AasEirpCdfGrid('aasGeometryPreset', 'custom', ...
%                            'arrayRows', 4, 'arrayCols', 16, ...
%                            'subarrayElementRows', 6, ...)
%           -> explicit geometry sensitivity. All required geometry
%              fields must be supplied. See aasGeometryPreset for the
%              full list of override names.
%
%   Band option (non-breaking; default absent == R23 7.125-8.4 GHz):
%       runR23AasEirpCdfGrid('band', '2p7ghz')
%           -> 2.7 GHz TDD macro case (2700-2800 MHz, centre 2750 MHz,
%              100 MHz channel) from imtBandDefaultParams: ITU-R 1 710-
%              4 990 MHz 4x8 AAS antenna (aasGeometryPreset
%              'itu_2p7ghz_4x8', 26.22 dBi), power per powerTier (default rural tier, by analogy to 47 CFR 27.50)
%              (65 dBm/MHz = 85 dBm / 100 MHz), ITU 2-3 GHz BS height and
%              cell radius (urban 20 m / 400 m, suburban 25 m / 800 m).
%       runR23AasEirpCdfGrid('band', '4p9ghz')
%           -> 4.4-4.94 GHz TDD macro case (4400-4940 MHz, centre 4670 MHz,
%              100 MHz channel): aasGeometryPreset 'itu_4p9ghz_4x8',
%              65 dBm/MHz, or 68 dBm/MHz with 'powerTier', 'plus3db'
%              (study assumptions), 20 m / 400 m or 25 m / 800 m. In both
%              bands, a powerTier with a different geometry preset errors,
%              because that preset brings its own power (a 'custom' preset
%              without power uses the tier). In every band, the power is a
%              density: when bs.channelBandwidth_MHz changes, the sector EIRP
%              follows it unless you set the EIRP (7 GHz: 78.3 dBm over 100
%              MHz, 81.31 dBm over 200 MHz). A 2.7 or 4.9 GHz preset needs its
%              band ('presetRequiresBand').
%           opts.band = '7ghz' is the R23 default made explicit. An
%           explicit aasGeometryPreset still wins over the band default;
%           out.metadata.bandPresetMismatch flags a cross-band preset.
%           When no band is given, every output is byte-identical to the
%           historical path and no band metadata fields are added. Nested
%           params carrying metadata.band (imtBandDefaultParams,
%           r23ScenarioPreset('2p7ghz-urban'|'2p7ghz-suburban'|
%           '4p9ghz-urban'|'4p9ghz-suburban')) select
%           the band's default geometry automatically.
%
%   Beam selection (non-breaking; default 'ideal'):
%       runR23AasEirpCdfGrid('beamSelection', 'codebook', ...
%                            'codebookOversample', [4 4])
%       opts.beamSelection ('ideal' | 'codebook', default 'ideal'):
%           'ideal'    -> each beam points exactly at its served UE
%                         (continuous steering; historical behavior,
%                          byte-identical default).
%           'codebook' -> each beam is snapped to the nearest 3GPP
%                         TS 38.214 v19.2.0 Sec. 5.2.2.2.1 Type I
%                         single-panel oversampled-DFT (PMI) codebook
%                         beam, i.e. the quantized beam a real gNB would
%                         form from a reported PMI. Applied in the PANEL
%                         frame after the mechanical-tilt transform
%                         inside imtAasArrayFactor.
%       opts.codebookOversample: positive integer scalar or [O_H O_V]
%           pair, default [4 4] (TS 38.214 Table 5.2.2.2.1-2 default).
%           'external' -> each beam is taken from an EXTERNAL delivered
%                         PMI beam set (vendor / measured absolute
%                         composite-gain patterns) instead of the analytic
%                         element-pattern + array-factor model. Requires
%                         opts.externalBeamFile.
%           'internal' is accepted as an alias for 'ideal'.
%       opts.externalBeamFile: path to the delivered beam-set MAT file.
%           REQUIRED when beamSelection = 'external'; missing ->
%           runR23AasEirpCdfGrid:missingExternalBeamFile. The file is
%           loaded EXACTLY ONCE, before the Monte Carlo loop, via
%           imtAasLoadExternalBeamset, and rides params.externalBeamset
%           the same way params.beamCodebook does.
%       opts.externalBeamSelectionMode ('exhaustive' default |
%           'nearestPeak'): how a beam is picked for a steering
%           direction. 'exhaustive' evaluates every beam's gain at the
%           requested direction and takes the argmax (the real PMI
%           feedback rule); delivered PMI index ordering is arbitrary and
%           is never used for selection.
%       opts.externalBeamsetOpts: struct forwarded to
%           imtAasLoadExternalBeamset (geometry, validateEnvelope,
%           computeChecksum, useCache, ...). The ACTIVE aasGeometryPreset
%           is cross-checked automatically unless a geometry is supplied
%           here; a beam set built for a different array raises
%           imtAasLoadExternalBeamset:geometryMismatch.
%       External beam-set frame: the delivered az/el are PANEL-FRAME,
%           pre-mechanical-tilt (the delivered metadata carries zero
%           electrical / mechanical / sub-array tilt). The STEERING
%           direction is still rotated sector->panel exactly as on the
%           analytic path; the pattern itself is NOT rotated again.
%       As-delivered caveat: the delivered patterns report
%           subarray_downtilt_deg = 0 while aasGeometryPreset
%           ('r23_1x3_default') defaults to 3 deg. The patterns are used
%           AS DELIVERED and no offset is synthesized. For an
%           apples-to-apples external-vs-ideal comparison, run the
%           ideal/codebook baseline with subarrayDowntiltDeg = 0.
%       Surfaced in out.metadata.beamSelection / out.metadata.beamCodebook
%       / out.metadata.externalBeamFile / .externalBeamsetChecksum /
%       .numExternalBeams / .externalBeamset (light descriptor; the beam
%       tensor is never copied into metadata or into out.params).
%
%   BEAM COVERAGE (external mode only) -- read this before comparing
%   'external' against 'ideal' / 'codebook':
%       out.metadata.externalBeamset.uniqueBeamsSelected
%       out.metadata.externalBeamset.numBeams
%       out.metadata.externalBeamset.coverageFraction
%       report how many DISTINCT codebook entries were actually formed
%       across the whole run. This is a passive counter: it uses the same
%       imtAasExternalBeamSelect rule the gain path applies, and never feeds
%       back into EIRP/gain output.
%
%       Why it matters. 'ideal' and 'codebook' synthesize a beam
%       continuously for whatever direction each draw asks for, so they can
%       never "miss" a beam. 'external' can only ever use entries of a
%       FINITE delivered codebook, and a low-numMc run touches only a
%       fraction of them. Measured on the delivered 256-entry 7 GHz set
%       (3 UEs, seeds 3/17/101), unique beams selected:
%           numMc     8 -> 19/21/20      numMc   400 -> 99/98/94
%           numMc    25 -> 42/42/43      numMc   800 -> 102/101/100
%           numMc    50 -> 59/61/56      numMc  1600 -> 102/101/101
%           numMc   100 -> 75/76/75      numMc  3200 -> 102/102/101
%           numMc   200 -> 86/87/89      numMc  6400 -> 102/102/101
%       Coverage depends on the STEERING directions only, not on the output
%       grid: the selected-beam set is identical at el steps of 0.2, 2 and
%       5 deg.
%
%       Rule of thumb: the check is that coverage PLATEAUS -- compare
%       uniqueBeamsSelected at numMc and 2*numMc and require it to stop
%       moving. Do NOT read "coverage well under 100% of numBeams" as "not
%       converged": on this delivered set coverage saturates near 102 of
%       256 (~40%) and 100% is unreachable, because the ceiling is set by
%       the deployment's steering distribution, not by the codebook. Swept
%       over the FULL delivered pattern domain all 256 entries are
%       selectable somewhere; restricted to the steering directions this
%       scenario actually produces (az +/-59.9 deg, el -6.96..+3.64 deg)
%       only 128 remain selectable, and 102 are ever selected.
%
%       The unexercised entries do not understate the envelope PEAK -- the
%       best peak gain among never-selected beams is 31.4980 dBi, 0.6983 dB
%       below the file maximum -- but upper-tail percentiles from a run that
%       has NOT yet plateaued are still understated. RECOMMENDED MINIMUM for
%       any external run quoted as an envelope: numMc >= 800, the point at
%       which all seeds reach the plateau. See the README section
%       "Recommended minimum numMc for external-beam runs".
%
%   Worked example -- where the reported peak shortfall actually comes from.
%   Against the delivered 7 GHz file (direct-path reference
%   max(pmi_env(:)) = 32.1963 dBi), a numMc = 8 run peaked 0.7356 dB low.
%   That shortfall decomposes into TWO independent terms:
%       coverage : 32.1963 - max(peakGainDbi over the beams actually
%                  selected) = 0.1166 dB. Fixed by more draws, NOT by a
%                  finer grid; it is identical at every grid step.
%       grid     : the remainder, from rendering the selected beam's peak
%                  onto a finite output grid. 0.6190 dB at a 2 deg
%                  elevation step, 0.1330 dB at 0.2 deg.
%   So at the ORIGINAL 2 deg grid the split was grid 0.6190 / coverage
%   0.1166 -- grid dominated. NOTE the grid term is about resolving the
%   peaks of the beams that WERE selected; it has nothing to do with
%   sampling el = -0.8 deg (the peak elevation of the delivered file's own
%   best beams). Adding el = -0.8 to the grid produces a BIT-IDENTICAL
%   result, because the peak-owning entries are not selected at all at
%   numMc = 8, seed 3.
%       The peak is owned by a CLUSTER of four mirror-related entries, not
%   one beam: 121 and 136 tie exactly at 32.196274 dBi (az -/+2.0,
%   el -/+0.8), and 120/137 sit 8e-6 dB lower. Only these four are within
%   0.5 dB of the maximum, so the coverage term collapses as soon as ANY
%   one of them is selected. This is seed-dependent: at seed 101 beam 136
%   is already selected at numMc = 8 (gap 0.0013 dB on the 0.2 deg grid).
%   Treat the decomposition above as a SEED-3 WORKED EXAMPLE, not as a
%   fixed property of the file.
%       See imt_aas_dft_codebook / imt_aas_codebook_select for the
%       construction, the max-gain == nearest-bin property, and the
%       aliasing (grating lobe) caveat for the d_V = 2.1 lambda stack.
%
%   Output domain (non-breaking; default 'eirp'):
%       opts.outputDomain ('eirp' | 'gain' | 'both', default 'eirp'):
%           'eirp' -> EIRP CDF-grid only (historical behavior, byte-
%                     identical default; gain is not computed).
%           'gain' -> additionally compute the antenna GAIN heatmap, i.e.
%                     the realized served-beam composite gain in dBi per
%                     direction, combined as the MAX over simultaneous
%                     beams (an envelope, NOT a power sum). Geometry-
%                     agnostic: works unchanged for every aasGeometryPreset
%                     because the geometry already rides params.
%           'both' -> both of the above (EIRP is nearly free).
%       opts.gainBinEdgesDbi: histogram bin edges for the gain accumulator
%           [dBi], default -100:0.5:40. Surfaced via out.gainStats /
%           out.gainPercentileMaps and out.metadata.outputDomain /
%           .computeGain / .gainAggregation / .peakRealizedGainDbi.
%
%   Per-RE EPRE-offset layer (non-breaking; default OFF):
%       opts.epre absent / [] -> disabled, and stats / percentileMaps /
%           selfCheck (and any opts.ssb out.ssb / out.timeWeighted) are
%           byte-identical to today for a fixed seed.
%       opts.epre = struct(...) -> enables the 3GPP TS 38.214 V19.2.0
%           Clause 4.1 downlink per-resource-element EPRE-offset layer:
%           DM-RS power boost (Table 4.1-1), optional PT-RS power boost
%           (Tables 4.1-2 / 4.1-2A), and the CSI-RS-vs-SSB power offset
%           powerControlOffsetSS. Fields (resolved + validated by
%           imtAasEpreOffsets):
%             .dmrsConfigType        1 | 2          (default 1)
%             .dmrsCdmGroupsNoData   1 | 2 | 3       (default 2)
%             .includePtrs           logical        (default false)
%             .dmrsTypeEnh           logical        (default false)
%             .pdschLayers           1..8           (default 1, PT-RS only;
%                                    warns when it's above the layers per UE
%                                    in the run, see opts.layering)
%             .epreRatioState        0 | 1          (default 0, PT-RS only)
%             .csirsPowerOffsetSsDb  scalar dB      (default 0)
%       The ITU band-integrated baseline (78.3 dBm/100 MHz sector EIRP)
%       is and remains the baseline: DM-RS / PT-RS boosts are POWER-
%       CONSERVING over a slot and over the channel bandwidth, so they
%       are NOT added to stats / percentileMaps / the band-integrated CDF
%       and are NOT fed into the band-integrated sector-peak self-check.
%       Instead a SEPARATE per-RE worst-case EIRP DENSITY envelope is
%       surfaced: out.epre.perRePeakEnvelope_dBm = the largest EIRP of one
%       beam at the full power density, plus hottestBoostDb. One resource
%       element carries one UE's beam, so the 1/N power split of stats
%       doesn't apply to it (red team RT-801). That envelope is ALLOWED to exceed the 78.3 dBm
%       band-integrated sector peak by design (a hotter density on a
%       boosted RE) and is not clamped to it. See imtAasEpreOffsets and
%       imtAasApplyEpreEnvelope.
%
%   Rank / MU-MIMO layering layer (non-breaking; default OFF):
%       opts.layering absent / [] -> disabled, and every existing output
%           (stats, percentileMaps, the power self-check, opts.ssb,
%           opts.epre) is BYTE-IDENTICAL to today for a fixed seed (the
%           layer adds NO RNG draws when off).
%       opts.layering = struct(...) -> enables a rank / MU-MIMO layering
%           model consistent with the 3GPP TS 38.214 V19.2.0 framework that
%           REPLACES the implicit "N beams = N rank-1 UEs, each at
%           sectorEirp - 10*log10(N)" assumption. Each of the
%           numUesPerSector co-scheduled UEs is served with a RANK r_u
%           (1..8 layers); the total layer count L = sum(r_u) is capped at
%           maxTotalLayers (a study assumption); the sector power is
%           split across L LAYERS (perLayer = sectorEirp - 10*log10(L));
%           and the r_u > 1 layers of a UE are placed in a small Gaussian
%           angular cone around that UE's direction (a stand-in for channel
%           angular spread -- there is NO channel model in this repo).
%           Fields (resolved + validated by imtAasExpandUeLayers):
%             .rank            positive integer -> FIXED rank (default 1)
%                              OR 1xR prob vector -> rank PMF over 1..R
%             .maxTotalLayers  integer >= 1 (default 8)
%             .layerSpreadDeg  scalar OR [sigmaAz sigmaEl] (default 2 deg;
%                              0 => layers co-located)
%             .clipRule        'greedy' (default; trim highest-rank UEs
%                              first when sum(r_u) > maxTotalLayers)
%       UNLIKE opts.epre (a post-hoc per-RE envelope that never touches the
%       band-integrated CDF), opts.layering changes the per-draw BEAM SET,
%       so when enabled it DOES reshape stats / percentileMaps / the EIRP
%       CDF -- that is the point. This is an explicitly-labelled ALTERNATIVE
%       SCENARIO for sensitivity, not the new default: the ITU 3-UE /
%       rank-1 baseline (IMT characteristics Table A-2, Note 1: "the AAS BS
%       beamforms towards each UE using the entire array") is recovered
%       EXACTLY by leaving opts.layering off. Total radiated power is
%       conserved (L layers at sectorEirp - 10*log10(L) sum to sectorEirp),
%       so the band-integrated sector peak and the power self-check are
%       unchanged in BOUND; only the SPATIAL distribution of the EIRP
%       changes. Layers are summed INCOHERENTLY in linear mW (the existing
%       multi-beam convention). The scheduler / rank / power-split model is
%       STATISTICAL (gNB co-scheduling, power split and rank selection are
%       implementation-defined in TS 38.214), NOT a normative 38.214
%       algorithm. ENABLED + rank 1 + layerSpreadDeg 0 is an IDENTITY
%       expansion, byte-identical to OFF. See imtAasExpandUeLayers.
%
%   PRB / bandwidth weighting layer (non-breaking; default OFF;
%   SENSITIVITY ONLY -- DEPARTS FROM ITU):
%       opts.prbWeighting absent / [] -> disabled, and every existing output
%           (stats, percentileMaps, the power self-check, opts.ssb,
%           opts.epre, opts.layering) is BYTE-IDENTICAL to today for a fixed
%           seed because the layer adds NO RNG draws when off
%           (imtAasPrbWeights is not called at all). out.prbWeighting = [],
%           out.metadata.includesPrbWeighting = false.
%       opts.prbWeighting = struct(...) -> enables an UNEQUAL per-UE
%           bandwidth (PRB) weighting that REPLACES the uniform per-beam
%           power split (every beam at sectorEirp - 10*log10(N)) with
%           perBeamEirp_u = sectorEirp + 10*log10(f_u), where f_u is UE u's
%           fractional bandwidth share (sum f_u = 1). At constant EPRE (TS
%           38.214 Clause 4.1) band-integrated power is proportional to PRB
%           share. Fields (resolved + validated by imtAasPrbWeights):
%             .enable   logical (default true when the struct is present)
%             .mode     'fixed' | 'random' (default 'random')
%             .weights  1xNue per-UE shares (mode 'fixed'); nonneg/finite,
%                       not all zero; NORMALIZED to sum 1 internally
%             .spread   scalar sigma >= 0 (mode 'random'); log-normal share
%                       spread. sigma = 0 -> equal shares (recovers the ITU
%                       baseline; consumes NO RNG); larger sigma -> more
%                       unequal allocation. Default 0.5.
%       *** SENSITIVITY ONLY -- DEPARTS FROM THE ITU M.2101 BASELINE. ***
%       Unlike opts.layering (which reshapes the CDF but keeps the ITU power-
%       split PHILOSOPHY) and unlike opts.epre (a separate per-RE envelope
%       that never touches the baseline), opts.prbWeighting departs from the
%       ITU equal-bandwidth ASSUMPTION itself (IMT characteristics Table A-2,
%       Note 1: "UEs share equally the channel bandwidth"). It is therefore
%       NOT ITU-compliant and must NEVER be the default: the equal-split ITU
%       case is recovered by leaving it off and REMAINS the reference;
%       weighted results are to be presented ALONGSIDE (never INSTEAD OF) the
%       baseline. Like opts.layering, enabling it RESHAPES stats /
%       percentileMaps / the EIRP CDF (it changes per-beam power). Total
%       power is conserved (sum f_u = 1), so the band-integrated sector peak
%       and the power self-check are unchanged in BOUND; only the SPATIAL
%       distribution of the power changes. Band-integrated only: narrowband /
%       per-subband (frequency-selective occupancy) behaviour is the separate
%       subband / PRG item and is OUT OF SCOPE here -- the channel bandwidth
%       and the dBm/MHz normalization basis are NOT changed. Composition with
%       opts.layering is per-UE: UE u's power f_u is divided equally among its
%       r_u layers (perLayerEirp = sectorEirp + 10*log10(f_u / r_u)). The
%       scheduler / PRB-allocation model is STATISTICAL (implementation-
%       defined in TS 38.214), NOT a normative algorithm. See imtAasPrbWeights.
%
%   Per-subband / narrowband EIRP density layer (non-breaking; default OFF):
%       opts.subband absent / [] -> disabled, and every existing output
%           (stats, percentileMaps, the power self-check, opts.ssb, opts.epre,
%           opts.layering, opts.prbWeighting) is BYTE-IDENTICAL to today for a
%           fixed seed. The layer consumes NO RNG (it depends only on the
%           already-drawn beam directions plus a constant power offset), so
%           byte-identical-when-off is trivial. out.subband = [],
%           out.metadata.includesSubband = false.
%       opts.subband = struct(...) -> enables a SEPARATE narrowband
%           (per-subband) worst-case EIRP DENSITY output [dBm/MHz], the
%           frequency-selective-occupancy / narrowband-victim view. Fields:
%             .enable      logical (default true when the struct is present)
%             .subbandMHz  victim reference bandwidth, 0 < x <= bandwidthMHz
%                          (default 1; dBm/MHz convention)
%             .percentiles optional 1xP vector (default = opts.percentiles)
%       Unlike opts.layering / opts.prbWeighting (which RESHAPE the
%       band-integrated CDF), opts.subband is a SEPARATE OUTPUT in the style
%       of opts.epre: it NEVER touches stats / percentileMaps / the
%       band-integrated CDF / the self-check. The band-integrated ITU result
%       (78.3 dBm/100 MHz sector EIRP) is and remains THE reference. At
%       constant EPRE (TS 38.214 Clause 4.1), under frequency-division
%       scheduling a NARROW sub-band is occupied by a SINGLE UE's beam at the
%       FULL conducted-power density (not the band-split sectorEirp -
%       10*log10(N)), so a narrowband victim sees the best-aligned beam at
%       full EPRE: the per-subband density is ABOUT 10*log10(N) HIGHER than
%       the band-integrated dBm/MHz density at a beam center. It is
%       POWER-SPLIT-INDEPENDENT (depends only on beam directions, so it is
%       unaffected by opts.prbWeighting and the opts.layering power split, and
%       composes with opts.layering's L layer directions). It is the
%       narrowband WORST CASE under a frequency-division assumption, a
%       statistical model consistent with the TS 38.214 framework, NOT a
%       normative scheduling result; the per-subband result is an additional
%       view for narrowband victims, presented ALONGSIDE the band-integrated
%       baseline. See imtAasSubbandEnvelope.
%
%   Variable per-snapshot UE-count model (non-breaking; default 'fixed'):
%       opts.ueCountModel ('fixed' | 'uniform' | 'poisson', default
%           'fixed') -> how many co-scheduled UEs (= beams) are DRAWN each
%           Monte Carlo snapshot.
%           'fixed'   (default) -> NUMUESPERSECTOR beams every snapshot,
%                     drawing NOTHING extra. The loop RNG stream (and
%                     therefore stats / percentileMaps) is BYTE-IDENTICAL to
%                     today for a fixed seed, and out.ueCount = [].
%           'uniform' -> nUe ~ U{minUesPerSector .. maxUesPerSector} via
%                     base-MATLAB randi.
%           'poisson' -> nUe ~ Poisson(meanUesPerSector) via a base-MATLAB
%                     Knuth sampler (NO Statistics Toolbox), then clamped to
%                     [minUesPerSector, maxUesPerSector].
%       opts.minUesPerSector  integer >= 1 (default 1)
%       opts.maxUesPerSector  integer >= minUesPerSector
%           (default max(2*numUesPerSector, numUesPerSector+1))
%       opts.meanUesPerSector finite scalar > 0 = Poisson lambda
%           (default numUesPerSector)
%       The min/max/mean fields are validated and used ONLY when the model
%       is not 'fixed'. The variable models draw a per-snapshot count and
%       therefore INTENTIONALLY diverge from the fixed RNG stream (they
%       reshape stats / percentileMaps). Total sector power is conserved per
%       snapshot regardless of the drawn count: the even split / weighting
%       falls out of numel(beams.steerAzDeg) downstream, so the
%       band-integrated sector peak and the power self-check are unchanged in
%       BOUND. The model COMPOSES with opts.layering and opts.prbWeighting
%       (both derive the beam count per call), while the opts.ssb /
%       time-weighted frame budget continues to use the NOMINAL
%       numUesPerSector. The realized count distribution is surfaced in
%       out.ueCount (min/max/mean/tally/pmf).
%
%   Activity-weighted EIRP CDF layer (non-breaking; default OFF):
%       opts.activityWeightedCdf (logical, default false) -> EXPLICIT
%           trigger. When false (default), out.activityWeightedPercentileMaps
%           is [] and every existing output is byte-identical for a fixed
%           seed (the layer is computed post-hoc and adds no RNG draws).
%       When true, a STATISTICAL "% of time" activity-weighted EIRP CDF-grid
%       is derived from the always-on histogram in stats by treating
%           p = tddActivityFactor * networkLoadingFactor
%       as a PROBABILITY OF TRANSMISSION (M.2101-style activity factor): the
%       sector radiates at its FULL peak EIRP a fraction p of the time and
%       is off the rest. This reshapes the CDF (correct for a "% of time"
%       exceedance criterion) and is NOT a flat dB power-reduction offset --
%       it does not shift the whole distribution down. The requested output
%       percentile Pout maps to the always-on percentile
%           Pon = 100 - (100 - Pout) / p
%       when all traffic lies above opts.activityOffFloorDbm; requested
%       percentiles in the off region (Pon <= 0, i.e. Pout <= 100*(1-p))
%       then take that floor. The maps are exact quantiles for any floor.
%       p = 1 reproduces the raw percentileMaps exactly. p is geometry-
%       independent, so this works for every aasGeometryPreset.
%       opts.activityModel ('legacy' | 'frame', default 'legacy') selects
%           the activity SOURCE so this CDF view and the opts.ssb time-
%           weighted grid can share ONE model:
%           'legacy' (default) -> p = tddActivityFactor*networkLoadingFactor
%               (byte-identical historical behaviour). When BOTH this layer
%               and opts.ssb are enabled but p disagrees with
%               out.timeWeighted.alphaUe, a one-shot
%               runR23AasEirpCdfGrid:activityModelMismatch warning fires
%               (see imtAasActivityFrameConsistency).
%           'frame'            -> p = alphaUe from the symbol-counted TS
%               38.214 frame budget (imtAasDlFrameTimeBudget) -- the SAME
%               budget the time-weighted grid uses. The rest of the time
%               is the SSB sweep (alphaSweep) and idle (alphaIdle, at
%               opts.activityOffFloorDbm). The mean is consistent with
%               timeWeighted.avg_dBm. The frame is
%               opts.ssb.timeBudget.frame when present, else a default frame
%               with frame.ssb.L = sweep beam count and frame.csirsUe.numUes
%               = numUesPerSector. With opts.ssb disabled, the default frame
%               budget is still built for p, but the off floor falls back to
%               the scalar opts.activityOffFloorDbm with an
%               runR23AasEirpCdfGrid:activityFrameNoSweepFloor warning.
%       opts.activityOffFloorUses ('perBeam' | 'timeAvg' | 'envelope',
%           default 'perBeam') -> the levels of the sweep in the 'frame'
%           model. The sweep radiates one beam at a time, so 'perBeam' has
%           one level for each beam and signal bandwidth, each for its share
%           of the time (red team RT-803). 'timeAvg' and 'envelope' put all
%           the sweep time at one level, the mean or the largest over the
%           beams. All levels are at the power of the signal's bandwidth.
%       Fields (all default to nestedParams.bs / -Inf):
%           opts.tddActivityFactor    finite scalar in (0,1] (default 0.75)
%           opts.networkLoadingFactor finite scalar in (0,1] (default 0.20;
%               the ITU example overrides to 0.25 -> p = 0.1875). Used by the
%               'legacy' model only; tagged legacy under 'frame'.
%           opts.activityOffFloorDbm  off-region percentile value (default
%               -Inf). Validated only when activityWeightedCdf is true.
%       The raw percentileMaps remain the always-on PEAK distribution; the
%       gain maps are NOT affected.
%
%   Power semantics (R23 macro 7.125-8.4 GHz):
%       maxEirpPerSector_dBm = 78.3   sector peak EIRP [dBm / 100 MHz]
%       conductedPower_dBm   = 46.1   conducted BS power [dBm / 100 MHz]
%       peakGain_dBi         = 32.2   peak composite gain [dBi]
%       46.1 + 32.2 = 78.3
%
%   maxEirpPerSector_dBm is the SECTOR peak EIRP and is split across
%   simultaneous beams via perBeamPeakEirpDbm = sectorEirp - 10*log10(N)
%   when splitSectorPower = true (default). Conducted power and gain are
%   never both added on top of an already-stated sector EIRP.
%
%   Output (OUT struct):
%       .params             imtAasDefaultParams-shaped struct used.
%       .nestedParams       full nested r23DefaultParams struct with the
%                           values that the run used, flat options included.
%                           Pass it back in to repeat the run. Repeat
%                           these options too, because they aren't nested
%                           fields: the geometry options, outputFrame,
%                           clampElevation, ueCountModel and its limits,
%                           beamSelection and its options, and the
%                           optional layers. .opts lists them.
%       .sector             imtAasSingleSectorParams(deployment, params).
%       .opts               resolved flat opts struct (with defaults).
%       .stats              streaming aggregator (counts, sum_lin_mW,
%                           min_dBm, max_dBm, mean_dBm, ...).
%       .percentileMaps     struct from eirp_percentile_maps.
%       .gainStats          gain accumulator (same shape as .stats but in
%                           dBi; the realized served-beam composite gain,
%                           max over beams). Empty ([]) unless
%                           opts.outputDomain is 'gain' or 'both'.
%       .gainPercentileMaps gain percentile maps (.values in dBi). Always
%                           present; .values is empty unless gain was
%                           computed. See opts.outputDomain.
%       .activityWeightedPercentileMaps  STATISTICAL "% of time" activity-
%                           weighted EIRP percentile maps (opt-in only; []
%                           unless opts.activityWeightedCdf). Same shape as
%                           percentileMaps with .values Naz x Nel x P in
%                           .units (dBm per channel width), plus .activeFraction (p),
%                           .tddActivityFactor, .networkLoadingFactor,
%                           .onPercentileEquivalent (Pon), .inOnRegion,
%                           .offFloorDbm (scalar for 'legacy', per-cell
%                           Naz x Nel sweep level that .cellRegion compares
%                           with for 'frame'),
%                           .activityModel, .offFloorUses, .note and (frame
%                           only) .frameBudget. The raw percentileMaps remain
%                           the always-on peak distribution; gain maps are
%                           unaffected. The on-fraction p is either the
%                           legacy tdd*load or the frame-budget alphaUe -- see
%                           opts.activityModel / opts.activityWeightedCdf.
%       .pointing           pointing-angle aggregator (when computed):
%                             .azimuthDegGrid       Naz x Nel [deg]
%                             .elevationDegGrid     Naz x Nel [deg]
%                             .summaryStatistic     'meanAcrossSnapshots'
%                             .azWrappedConvention  'circular mean atan2d'
%                             .numSamples           Naz x Nel uint32
%       .pointingHistogram  joint (steering az, steering el) pointing-angle
%                           distribution over ALL beams and ALL snapshots
%                           (enabled by opts.computePointingHistogram).
%                           Distinct from .pointing, which is the per-cell
%                           MEAN pointing direction; this is the PMF of
%                           where the array actually points. It is NOT
%                           time-weighted (see metadata.notes). Fields:
%                             .counts           nAzBin x nElBin (az = rows)
%                             .pmf              counts / numInRange
%                             .azEdges/.elEdges bin edges [deg]
%                             .azCenters/.elCenters bin centers [deg]
%                             .azMarginalCounts sum over el (nAzBin x 1)
%                             .elMarginalCounts sum over az (nElBin x 1)
%                             .numSamples       numBeams * numMc
%                             .numInRange       samples landing in a bin
%                             .numOutOfRange    samples dropped by binning
%                                               (numInRange + numOutOfRange
%                                                == numSamples; no silent
%                                                drops)
%                           When disabled, counts/pmf/marginals are empty
%                           and edges/centers are still populated.
%       .pointingWeightedMap  OPT-IN (opts.pointingWeightedMap) max-EIRP
%                           main-beam map weighted by the pointing PMF: the
%                           PEAK sector EIRP / peak antenna gain scaled by the
%                           probability the array steers at each (az, el) on
%                           the SAME observation grid (azGrid x elGrid) as the
%                           EIRP / gain heatmaps. The "worst-case-but-likely"
%                           main beam for the FSS-zone (0,0) analysis. It
%                           reads beams.steerAzDeg/El directly (no extra RNG,
%                           does NOT force returnPerBeam) and leaves the raw
%                           maps untouched. Fields:
%                             .azGrid/.elGrid    observation grid [deg]
%                             .pmf               Naz x Nel pointing PMF
%                                                (sums to 1 over in-range cells)
%                             .eirpWeightedDbm   Naz x Nel = peakEirpDbm +
%                                                10*log10(pmf) [dBm/100MHz];
%                                                -Inf where pmf == 0
%                             .gainWeightedDbi   Naz x Nel = peakGainDbi +
%                                                10*log10(pmf) [dBi]
%                             .peakEirpDbm/.peakGainDbi  the resolved peaks
%                             .numSamples/.numInRange/.numOutOfRange  bookkeeping
%                                                (numInRange + numOutOfRange ==
%                                                numSamples; no silent drops)
%                             .units/.note
%                           When disabled, pmf / weighted maps are empty and
%                           azGrid/elGrid + the peak scalars are populated.
%       .selfCheck          power-semantics self-check struct:
%                             .powerSemantics       expected vs observed
%                                                   sector / per-beam peak
%                                                   EIRP, status field is
%                                                   'pass' / 'warn' / 'fail'
%                                                   (HARD FAIL on EIRP
%                                                    exceeding sector peak,
%                                                    SOFT WARN on coarse-
%                                                    grid undershoot).
%       .epre               per-RE EPRE-offset layer (TS 38.214 Clause
%                           4.1) when opts.epre is enabled, else []:
%                             .dmrsBoostDb / .ptrsBoostDb / .csirsOffsetDb
%                             .ptrsBoostOverTotalDb = ptrsBoostDb -
%                                 10*log10(pdschLayers)
%                             .hottestBoostDb = max(dmrsBoostDb,
%                                 ptrsBoostOverTotalDb)
%                             .perRePeakEnvelope_dBm  Naz x Nel per-RE
%                                 worst-case EIRP density [dBm per channel
%                                 width] = full-density maximum over beams
%                                 and draws + hottestBoostDb (a
%                                 SEPARATE quantity from the band-integrated
%                                 maps; may exceed the 78.3 dBm sector peak)
%                             .perRePeakPercentileMaps  percentile maps of
%                                 the shifted envelope (baseline histogram
%                                 never mutated)
%                             .csirsClassEnvelope_dBm  CSI-RS-class envelope
%                                 (sweep envelope + csirsOffsetDb) or []
%                             .notes / .specReference
%                           out.metadata.includesEpre / .epreConfig record
%                           whether the layer ran and the resolved config.
%       .layering           rank / MU-MIMO layering diagnostics when
%                           opts.layering is enabled, else []:
%                             .realizedTotalLayers  struct .min/.mean/.max of
%                                 the per-draw total layer count L
%                             .realizedRankTally    struct .rankValues (1..R)
%                                 and .counts (ranks observed across all
%                                 UE-draws)
%                             .perLayerPeakEirpDbm   struct .min/.mean/.max of
%                                 the realized per-layer peak EIRP, after
%                                 any PRB weighting. .mean is the mean
%                                 power in mW, as dBm.
%                             .radiatingLayers  struct .min/.mean/.max of the
%                                 layers with power (a UE with a zero PRB
%                                 share is scheduled but doesn't radiate)
%                             .spreadLayersClampedElevationFraction /
%                             .spreadLayersClampedAzimuthFraction  share of
%                                 the spread layers moved to a steering limit
%                             .clipCount   total layers trimmed by clipRule
%                             .config      resolved layering config
%                             .notes / .specReference
%                           out.metadata.includesLayering / .layeringConfig
%                           record whether the layer ran and the resolved
%                           config. Enabling layering RESHAPES stats /
%                           percentileMaps (alternative scenario); the ITU
%                           3-UE / rank-1 baseline is recovered with it off.
%       .prbWeighting       PRB / bandwidth-weighting diagnostics when
%                           opts.prbWeighting is enabled, else []
%                           (SENSITIVITY ONLY, departs from ITU):
%                             .perBeamPeakEirpDbm   struct .min/.mean/.max of
%                                 the realized per-beam EIRP across draws
%                                 (.mean is the mean power in mW, as dBm)
%                             .participationRatio   struct .min/.mean/.max of
%                                 the effective number of UEs (1/sum f_u^2)
%                             .config / .notes / .specReference
%                           out.metadata.includesPrbWeighting / .prbWeightingConfig
%                           record whether the layer ran and the resolved
%                           config. Enabling RESHAPES stats / percentileMaps
%                           (NOT ITU-compliant); the equal-split ITU baseline
%                           is recovered with it off and remains the reference.
%       .subband            per-subband / narrowband EIRP DENSITY view when
%                           opts.subband is enabled, else [] (SEPARATE output;
%                           the band-integrated baseline is byte-identical
%                           when off):
%                             .subbandMHz   victim reference bandwidth [MHz]
%                             .perSubbandPeak_dBmPerMHz  scalar headline
%                                 boresight density = sectorEirp -
%                                 10*log10(bandwidthMHz)
%                             .deltaVsBandIntegrated_dB  scalar headline,
%                                 measured (perSubband peak density minus the
%                                 band-integrated peak density); ~10*log10(N)
%                             .deltaNominal_dB  nominal 10*log10(number of
%                                 UEs). Layers of one UE count once.
%                             .percentileMaps  Naz x Nel x P per-subband
%                                 worst-case density [dBm/MHz] (same struct
%                                 shape as the band-integrated percentileMaps)
%                             .stats        streaming per-subband aggregator
%                             .validity     single-beam-per-subband bound
%                                 (the smallest UE allocation) and flag.
%                                 Above it, the result overstates the EIRP.
%                             .realizedNumBeams / .realizedNumUes  per draw
%                             .config / .notes / .specReference
%                           out.metadata.includesSubband / .subbandConfig
%                           record whether the layer ran and the resolved
%                           config. SEPARATE output (like opts.epre): the
%                           band-integrated CDF is NOT reshaped and is
%                           byte-identical when off.
%       .ueCount            variable per-snapshot UE-count diagnostics when
%                           opts.ueCountModel is not 'fixed', else [] (the
%                           default 'fixed' path is byte-identical):
%                             .model         resolved model name
%                             .nominalNumUes nominal numUesPerSector
%                             .minUes/.maxUes/.meanUesParam  resolved bounds
%                             .realizedMin/.realizedMax/.realizedMean  the
%                                 observed per-snapshot co-scheduled-UE count
%                             .countValues   1..maxUes
%                             .countTally    per-count snapshot tally
%                             .countPmf      countTally / numSnapshots
%                             .numSnapshots  snapshots drawn
%                           out.metadata.ueCountModel /
%                           .ueCountRealizedMean / .ueCountRealizedMin /
%                           .ueCountRealizedMax record the model and realized
%                           spread (RealizedMean is the constant numBeams
%                           when 'fixed').
%       .percentileTable    optional table from
%                           export_eirp_percentile_table when
%                           opts.outputCsvPath is provided.
%       .metadata           struct describing the run (generator, model,
%                           scope, no-path-loss/no-receiver caveats,
%                           environment, numUesPerSector,
%                           maxEirpPerSector_dBm, sourceDefault, ...).
%                           Provenance fields (best-effort, never fatal):
%                             .repoCommitSha          git HEAD or 'unknown'
%                             .matlabVersion          version + release tag
%                             .platform               os-arch identifier
%                             .validationTimestampUtc ISO 8601 UTC string
%
%   See also: r23DefaultParams, imtAasDefaultParams,
%             imtAasSingleSectorParams, imtAasGenerateBeamSet,
%             imtAasSectorEirpGridFromBeams, update_eirp_histograms,
%             eirp_percentile_maps, plotR23AasEirpCdfGrid,
%             plotR23AasPointingHeatmap, plotR23AasPointingHistogram,
%             plotR23AasPointingWeightedMap, imtAasPointingHistogram.

    % ---- argument resolution ----------------------------------------
    [opts, nestedParams, geom, resolveInfo] = resolveInputs(varargin);
    % Unknown nested-params field names fail closed (RT-33), and the
    % deployment values must be physical (RT-39).
    if resolveInfo.nestedSupplied
        checkNestedParamsNames(nestedParams);
        checkEnvironmentGeometry(nestedParams);
        warnNestedWithoutEffect(nestedParams);
    end
    checkDeploymentValues(nestedParams);
    checkNestedNumbers(nestedParams);
    % Options that the caller set, before the defaults fill in the rest.
    given = fieldnames(opts).';
    given = given(~cellfun(@(f) isempty(opts.(f)), given));
    if isfield(nestedParams.bs, 'feederLoss_dB') && ~isempty(nestedParams.bs.feederLoss_dB) && ...
            any(double(nestedParams.bs.feederLoss_dB(:)) ~= 0)
        warning('runR23AasEirpCdfGrid:feederLossIgnored', ...
            ['bs.feederLoss_dB has no effect: the sector EIRP is an input ' ...
             'and already includes every loss before the antenna.']);
    end

    % ---- apply AAS geometry preset to nested params -----------------
    % The preset selects the radiating-subarray geometry (R23 1x3 default
    % or CTIA 7 GHz 1x6) and the corresponding sector EIRP / conducted
    % power. It is purely a transmit-side antenna change: no propagation,
    % no clutter, no receiver, no laydown is touched.
    [nestedParams, powerSource] = applyGeometryPresetToNested( ...
        nestedParams, geom, resolveInfo);

    params = r23ToImtAasParams(nestedParams);

    % ---- output frame (non-breaking; default 'global') --------------
    % Resolve + validate opts.outputFrame and propagate it as
    % params.observationFrame so it rides the params struct down through
    % imtAasSectorEirpGridFromBeams -> imtAasEirpGrid -> imtAasCompositeGain.
    %   'global' (default) / 'sector' (alias) -> curved sector-frame maps
    %   'panel'                               -> flat panel-frame maps
    opts.outputFrame = resolveOutputFrame(opts);
    params.observationFrame = opts.outputFrame;

    % ---- beam selection (non-breaking; default 'ideal') --------------
    % Resolve + validate opts.beamSelection / opts.codebookOversample and
    % propagate the result as params.beamCodebook so it rides the params
    % struct down through imtAasSectorEirpGridFromBeams -> imtAasEirpGrid
    % -> imtAasCompositeGain -> imtAasArrayFactor, where the PANEL-FRAME
    % steering spatial frequencies are snapped to the Type I DFT grid
    % (after the mechanical-tilt transform, so the codebook is fixed to
    % the array as on real hardware).
    %   'ideal'    (default) -> continuous steering (historical, no-op)
    %   'codebook'           -> 3GPP TS 38.214 Sec. 5.2.2.2.1 Type I
    %                           single-panel oversampled-DFT (PMI) beams
    [opts.beamSelection, params.beamCodebook] = resolveBeamCodebook(opts);

    % ---- external beam set (non-breaking; only when beamSelection is
    % 'external') -------------------------------------------------------
    % Loaded EXACTLY ONCE here, before the Monte Carlo loop, and carried
    % on params.externalBeamset so it rides the same params path as
    % beamCodebook: imtAasSectorEirpGridFromBeams -> imtAasEirpGrid ->
    % imtAasCompositeGain, where it replaces the analytic element pattern
    % + array factor. The delivered files are ~689 MB / 1.33 GB resident
    % and MAT v7 (no partial loading), so a per-draw load would be fatal.
    externalBeamsetResolved = resolveExternalBeamset(opts, geom);
    % Passive beam-coverage counter (external mode only). A logical "seen"
    % flag per codebook entry, OR-ed once per draw. It reads nothing from the
    % gain path and feeds nothing back into it, so EIRP/gain outputs are
    % bit-identical whether or not it runs.
    externalBeamSeen = [];
    if externalBeamsetResolved.enable
        externalBeamSeen = false(externalBeamsetResolved.beamset.numBeams, 1);
    end
    if externalBeamsetResolved.enable
        % Attached ONLY when enabled, so the params struct on the
        % 'ideal'/'codebook' paths keeps its exact historical field set.
        params.externalBeamset = externalBeamsetResolved;
    end

    % ---- resolve opts with defaults ----------------------------------
    if ~isfield(opts, 'maxEirpPerSector_dBm') || isempty(opts.maxEirpPerSector_dBm)
        opts.maxEirpPerSector_dBm = nestedParams.bs.maxEirpPerSector_dBm;
    else
        % Explicit flat sector-EIRP override: highest precedence.
        powerSource = 'flatOverride';
    end

    % numBeams is the legacy alias for numUesPerSector. Resolution rules:
    %   * both present and equal              -> use it (no-op).
    %   * both present and disagree           -> numUesPerSector wins (warn).
    %   * only numUesPerSector present        -> set numBeams to match.
    %   * only numBeams present               -> set numUesPerSector to match.
    %   * neither present                     -> default from nested params.
    hasNumUes   = isfield(opts, 'numUesPerSector') && ~isempty(opts.numUesPerSector);
    hasNumBeams = isfield(opts, 'numBeams')        && ~isempty(opts.numBeams);
    if hasNumUes && hasNumBeams
        if ~isequal(double(opts.numBeams), double(opts.numUesPerSector))
            warning('runR23AasEirpCdfGrid:numBeamsConflict', ...
                ['opts.numBeams=%g conflicts with opts.numUesPerSector=%g; ' ...
                 'numUesPerSector wins.'], ...
                double(opts.numBeams), double(opts.numUesPerSector));
        end
        opts.numBeams = opts.numUesPerSector;
    elseif hasNumUes
        opts.numBeams = opts.numUesPerSector;
    elseif hasNumBeams
        opts.numUesPerSector = opts.numBeams;
    else
        opts.numUesPerSector = nestedParams.ue.numUesPerSector;
        opts.numBeams        = opts.numUesPerSector;
    end

    opts.numMc       = getOpt(opts, 'numMc',       nestedParams.sim.numSnapshots);
    opts.azGridDeg   = getOpt(opts, 'azGridDeg',   nestedParams.sim.azGrid_deg);
    opts.elGridDeg   = getOpt(opts, 'elGridDeg',   nestedParams.sim.elGrid_deg);
    for gridName = {'azGridDeg', 'elGridDeg'}                           % RT-614
        v = opts.(gridName{1});
        if ~(isnumeric(v) && isreal(v) && isvector(v) && all(isfinite(v)))
            error('runR23AasEirpCdfGrid:invalidGrid', ...
                '%s must be a vector of finite real angles [deg].', gridName{1});
        end
    end
    if isnumeric(opts.elGridDeg) && any(abs(double(opts.elGridDeg(:))) > 90 + 1e-9)
        error('runR23AasEirpCdfGrid:invalidElevation', ...
            'elGridDeg values must be within [-90, 90] deg (elevation, not polar angle) (RT-39).');
    end
    opts.binEdgesDbm = getOpt(opts, 'binEdgesDbm', nestedParams.sim.binEdges_dBm);
    opts.percentiles = getOpt(opts, 'percentiles', nestedParams.sim.percentiles);
    opts.seed        = getOpt(opts, 'seed',        nestedParams.sim.randomSeed);
    opts.deployment  = getOpt(opts, 'deployment',  ...
                            environmentToDeployment(nestedParams.deployment.environment));
    opts.deployment = environmentToDeployment(opts.deployment);   % accept 'suburban' too
    if isfield(opts, 'environment') && ~isempty(opts.environment) && ...
            ~strcmpi(environmentToDeployment(opts.environment), ...
            environmentToDeployment(nestedParams.deployment.environment))
        error('runR23AasEirpCdfGrid:deploymentMismatch', ...
            ['environment ''%s'' disagrees with the ''%s'' geometry of this ' ...
             'run. Drop one, or build the params for that environment.'], ...
            char(opts.environment), nestedParams.deployment.environment);
    end
    % The geometry comes from the nested params, so a deployment that names
    % another environment would only relabel the run (red team RT-601).
    if ~strcmpi(char(opts.deployment), ...
            environmentToDeployment(nestedParams.deployment.environment))
        error('runR23AasEirpCdfGrid:deploymentMismatch', ...
            ['deployment ''%s'' disagrees with the ''%s'' geometry of this ' ...
             'run. Drop one, or build the params for that environment.'], ...
            char(opts.deployment), nestedParams.deployment.environment);
    end
    opts.splitSectorPower    = getOpt(opts, 'splitSectorPower',    ...
                                        nestedParams.sim.splitSectorPower);
    opts.computePointingHeatmap = getOpt(opts, 'computePointingHeatmap', ...
                                        nestedParams.sim.computePointingHeatmap);

    % ---- pointing-angle histogram (non-breaking; default OFF) --------
    % Joint 2-D Monte Carlo distribution of the antenna POINTING ANGLES
    % (steering az/el across all beams and all snapshots). Distinct from
    % the MEAN-pointing heatmap above (out.pointing): this is the
    % probability distribution of where the array actually points. It reads
    % the already-generated beams.steerAzDeg/El (no extra RNG draws, no
    % per-beam EIRP grids), so the default-OFF path is byte-identical.
    %   Az +/-60 spans the sector coverage; el reaches -50 so the default
    %   edges cover BOTH the clamped [-10,0] case and the no-clamp case
    %   where beams steer to ~ -45. Both edge sets are overridable.
    opts.computePointingHistogram = getOpt(opts, 'computePointingHistogram', false);
    opts.pointingAzBinEdgesDeg    = getOpt(opts, 'pointingAzBinEdgesDeg', -60:2:60);
    opts.pointingElBinEdgesDeg    = getOpt(opts, 'pointingElBinEdgesDeg', -50:1:5);

    % ---- probability-weighted pointing map (non-breaking; default OFF) -
    % EXPLICIT trigger for the max-EIRP main-beam map weighted by the
    % probability the antenna actually steers there. The main beam's PEAK is
    % essentially constant (= sector peak EIRP, = peak antenna gain); only its
    % POINTING direction varies, so the weighted map is the peak scalar scaled
    % by the pointing PMF evaluated on the SAME observation grid (azGrid x
    % elGrid) as the EIRP / gain heatmaps. It reads the already-generated
    % beams.steerAzDeg/El (no extra RNG draws, no per-beam EIRP grids, no
    % returnPerBeam), so the default-OFF path is byte-identical.
    opts.pointingWeightedMap = getOpt(opts, 'pointingWeightedMap', false);

    % ---- output domain (non-breaking; default 'eirp') ---------------
    % 'gain' and 'both' both compute EIRP + gain: EIRP is nearly free (the
    % gain falls straight out of the same per-beam pattern eval) and the
    % rest of the pipeline depends on it, so only 'eirp' (the default)
    % skips the gain accumulator entirely. The gain heatmap is the
    % realized served-beam composite gain in dBi (max over beams envelope).
    opts.outputDomain    = getOpt(opts, 'outputDomain', 'eirp');   % 'eirp' | 'gain' | 'both'
    opts.gainBinEdgesDbi = getOpt(opts, 'gainBinEdgesDbi', -100:0.5:40);
    opts.outputDomain    = validateOutputDomain(opts.outputDomain);
    computeGain = ismember(lower(char(opts.outputDomain)), {'gain', 'both'});

    opts.clampElevation      = getOpt(opts, 'clampElevation',      true);
    opts.progressEvery       = getOpt(opts, 'progressEvery',       0);
    v = opts.progressEvery;                                             % RT-614
    if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v) && v >= 0 && v == floor(v))
        error('runR23AasEirpCdfGrid:invalidProgressEvery', ...
            'progressEvery must be a nonnegative integer (0 = no progress output).');
    end
    opts.mcChunkSize         = getOpt(opts, 'mcChunkSize',         ...
                                        min(double(opts.numMc), 500));
    opts.outputCsvPath       = getOpt(opts, 'outputCsvPath',       '');
    opts.outputMetadataPath  = getOpt(opts, 'outputMetadataPath',  '');
    opts.environment         = getOpt(opts, 'environment',         ...
                                        nestedParams.deployment.environment);

    % ---- SSB broadcast sweep option (non-breaking; default OFF) ------
    % opts.ssb absent / [] -> disabled, and the traffic-only outputs
    % (stats, percentileMaps, self-check) stay byte-identical. A struct
    % enables the always-on SSB sweep + time-weighted EIRP, attached to
    % NEW output fields (out.ssb / out.timeWeighted) AFTER the streaming
    % aggregator and power self-check are finalised, so neither is touched.
    opts.ssb = resolveSsbOpts(getOpt(opts, 'ssb', []));

    % ---- per-RE EPRE-offset option (non-breaking; default OFF) -------
    % opts.epre absent / [] -> disabled, and every existing output
    % (stats, percentileMaps, the power self-check, and the opts.ssb
    % time-weighted outputs) stays byte-identical for a fixed seed. A
    % struct enables the TS 38.214 Clause 4.1 per-RE EPRE-offset layer,
    % attached to NEW output fields (out.epre) AFTER the streaming
    % aggregator, the power self-check, and the SSB sweep are finalised.
    % The ITU band-integrated baseline (78.3 dBm/100 MHz) is preserved:
    % the EPRE layer only adds a SEPARATE per-RE worst-case density
    % envelope and never mutates the band-integrated path.
    opts.epre = resolveEpreOpts(getOpt(opts, 'epre', []));

    % ---- rank / MU-MIMO layering option (non-breaking; default OFF) --
    % opts.layering absent / [] -> disabled, and every existing output
    % (stats, percentileMaps, the power self-check, opts.ssb, opts.epre)
    % stays byte-identical for a fixed seed because the layer adds NO RNG
    % draws when off (imtAasExpandUeLayers is not called at all). A struct
    % presence enables the layer; opts.layering.enable defaults true. Unlike
    % opts.epre (a post-hoc per-RE envelope), opts.layering changes the
    % per-draw BEAM SET, so when enabled it DOES reshape stats /
    % percentileMaps / the EIRP CDF -- that is the point. Total radiated
    % power is still conserved (L layers at sectorEirp - 10*log10(L) sum to
    % sectorEirp), so the band-integrated sector peak and the self-check are
    % unchanged in BOUND; only the SPATIAL distribution of the power changes.
    % The ITU 3-UE / rank-1 baseline (IMT characteristics Table A-2, Note 1)
    % is recovered exactly by leaving this off. Per-field validation is
    % performed downstream by imtAasExpandUeLayers.
    opts.layering = resolveLayeringOpts(getOpt(opts, 'layering', []));

    % ---- PRB / bandwidth weighting option (non-breaking; default OFF;
    %      SENSITIVITY ONLY -- DEPARTS FROM ITU) ------------------------
    % opts.prbWeighting absent / [] -> disabled, and every existing output
    % (stats, percentileMaps, the power self-check, opts.ssb, opts.epre,
    % opts.layering) stays byte-identical for a fixed seed because the layer
    % adds NO RNG draws when off (imtAasPrbWeights is not called at all). A
    % struct presence enables the layer; opts.prbWeighting.enable defaults
    % true. Unlike opts.layering (which keeps the ITU power-split philosophy)
    % this DEPARTS from the ITU equal-bandwidth ASSUMPTION (Table A-2, Note 1),
    % so it is NOT ITU-compliant and is sensitivity-only: the equal-split ITU
    % baseline is recovered with it off and remains the reference. When on it
    % RESHAPES the per-draw beam set (per-beam power), so stats /
    % percentileMaps / the EIRP CDF change; total power is conserved
    % (sum f_u = 1), so the band-integrated sector peak and self-check are
    % unchanged in BOUND. Per-field validation is performed downstream by
    % imtAasPrbWeights.
    opts.prbWeighting = resolvePrbWeightingOpts(getOpt(opts, 'prbWeighting', []));

    % ---- per-subband / narrowband EIRP density option (default OFF) ---
    % opts.subband absent / [] -> disabled, and every existing output
    % (stats, percentileMaps, the power self-check, opts.ssb, opts.epre,
    % opts.layering, opts.prbWeighting) stays byte-identical for a fixed seed
    % because the layer adds NO RNG draws and never touches the
    % band-integrated path. A struct presence enables the layer;
    % opts.subband.enable defaults true. Like opts.epre it is a SEPARATE
    % output: it surfaces the narrowband (per-subband) worst-case EIRP density
    % [dBm/MHz] (one beam per occupied sub-band at full EPRE, ~10*log10(N)
    % above the band-integrated dBm/MHz density), and is POWER-SPLIT-
    % INDEPENDENT (depends only on the beam directions). The subbandMHz field
    % validation itself is performed downstream by imtAasSubbandEnvelope.
    opts.subband = resolveSubbandOpts(getOpt(opts, 'subband', []));

    % ---- activity-weighted EIRP CDF option (non-breaking; default OFF)
    % opts.activityWeightedCdf absent/false -> disabled, and stats /
    % percentileMaps / gainPercentileMaps / pointing / timeWeighted are
    % byte-identical for a fixed seed. When true, a STATISTICAL activity-
    % weighted EIRP CDF-grid is computed post-hoc from the always-on
    % histogram by treating p = tddActivityFactor * networkLoadingFactor as
    % a PROBABILITY OF TRANSMISSION (M.2101-style activity factor): the
    % sector radiates at its FULL peak EIRP a fraction p of the time and is
    % off the rest. This reshapes the CDF (correct for a "% of time"
    % exceedance criterion) and is NOT a flat dB power-reduction offset. p
    % is geometry-independent, so this applies to any aasGeometryPreset.
    % activityModel selects the activity SOURCE (non-breaking; default
    % 'legacy'). 'legacy' = the standalone p = tdd*load probability-of-
    % transmission factor (byte-identical historical behaviour). 'frame' =
    % the symbol-counted TS 38.214 frame budget (imtAasDlFrameTimeBudget),
    % so this CDF view and the SSB time-weighted grid share ONE model: the
    % on-fraction becomes alphaUe and the off-region radiates the always-on
    % SSB sweep level instead of a scalar floor. activityOffFloorUses
    % selects the sweep levels of the 'frame' model: 'perBeam' (default, one
    % per beam), 'timeAvg' (the mean over beams), or 'envelope' (the largest).
    opts.activityWeightedCdf  = getOpt(opts, 'activityWeightedCdf', false);
    opts.activityModel        = getOpt(opts, 'activityModel',        'legacy');
    opts.activityOffFloorUses = getOpt(opts, 'activityOffFloorUses', 'perBeam');
    opts.tddActivityFactor    = getOpt(opts, 'tddActivityFactor',    nestedParams.bs.tddActivityFactor);
    opts.networkLoadingFactor = getOpt(opts, 'networkLoadingFactor', nestedParams.bs.networkLoadingFactor);
    opts.activityOffFloorDbm  = getOpt(opts, 'activityOffFloorDbm',  -Inf);
    % Flags must be logical or 0/1 scalars (RT-39): a char 'false' or 'no'
    % used to read as true.
    flagNames = {'clampElevation', 'activityWeightedCdf', 'computePointingHeatmap', ...
        'computePointingHistogram', 'pointingWeightedMap', 'splitSectorPower'};
    for iFlag = 1:numel(flagNames)
        if isfield(opts, flagNames{iFlag})
            v = opts.(flagNames{iFlag});
            if ~((islogical(v) || (isnumeric(v) && isreal(v) && ismember(v, [0 1]))) && isscalar(v))
                error('runR23AasEirpCdfGrid:invalidFlag', ...
                    'opts.%s must be a logical scalar (true/false or 1/0).', flagNames{iFlag});
            end
        end
    end
    v = opts.activityOffFloorDbm;
    if ~(isnumeric(v) && isreal(v) && isscalar(v) && ~isnan(v) && v < Inf)
        error('runR23AasEirpCdfGrid:invalidActivityOffFloor', ...
            'opts.activityOffFloorDbm must be a finite scalar or -Inf (RT-39).');
    end
    opts.activityModel        = validateActivityModel(opts.activityModel);
    opts.activityOffFloorUses = validateActivityOffFloorUses(opts.activityOffFloorUses);
    for name = {'tddActivityFactor', 'networkLoadingFactor'}
        if opts.activityWeightedCdf || ismember(name{1}, given)
            validateActivityFactor(opts.(name{1}), name{1});
        end
    end

    % ---- variable per-snapshot UE-count model (non-breaking; default
    %      'fixed') --------------------------------------------------------
    % opts.ueCountModel selects how many co-scheduled UEs (= beams) are
    % DRAWN each Monte Carlo snapshot. 'fixed' (default) uses the NOMINAL
    % numUesPerSector every snapshot and draws NOTHING extra, so the loop's
    % RNG stream (and therefore stats / percentileMaps) is byte-identical to
    % today. 'uniform' draws nUe ~ U{minUes..maxUes} via base-MATLAB randi;
    % 'poisson' draws nUe ~ Poisson(meanUes) via a base-MATLAB Knuth sampler
    % (NO Statistics Toolbox), then clamps to [minUes, maxUes]. The variable
    % models therefore intentionally DIFFER from the fixed RNG stream. The
    % model composes with opts.layering and opts.prbWeighting (everything
    % downstream derives the beam count from numel(beams.steerAzDeg)); the
    % SSB / time-weighted frame budget continues to use the NOMINAL
    % numUesPerSector. The min/max/mean bounds are validated and used ONLY
    % when the model is not 'fixed'.
    opts.ueCountModel     = getOpt(opts, 'ueCountModel', 'fixed');
    opts.minUesPerSector  = getOpt(opts, 'minUesPerSector', 1);
    opts.maxUesPerSector  = getOpt(opts, 'maxUesPerSector', ...
        max(2*double(opts.numUesPerSector), double(opts.numUesPerSector)+1));
    opts.meanUesPerSector = getOpt(opts, 'meanUesPerSector', double(opts.numUesPerSector));
    ueCountModel    = lower(char(opts.ueCountModel));
    ueCountVariable = ~strcmp(ueCountModel, 'fixed');
    if ueCountVariable || any(ismember( ...
            {'minUesPerSector', 'maxUesPerSector', 'meanUesPerSector'}, given))
        validateUeCountModelParams(opts);
    end
    checkOptionsInUse(opts, given, computeGain, ueCountVariable);

    % ---- propagate maxEirpPerSector override into params ------------
    if isnumeric(opts.maxEirpPerSector_dBm) && isscalar(opts.maxEirpPerSector_dBm) ...
            && isfinite(opts.maxEirpPerSector_dBm)
        params.sectorEirpDbm = double(opts.maxEirpPerSector_dBm);
        nestedParams.bs.maxEirpPerSector_dBm = double(opts.maxEirpPerSector_dBm);
    else
        error('runR23AasEirpCdfGrid:badMaxEirp', ...
            'opts.maxEirpPerSector_dBm must be a finite scalar [dBm].');
    end

    % ---- validation -------------------------------------------------
    validateNumUes(opts.numUesPerSector);
    validateNumMc(opts.numMc);
    validateMcChunkSize(opts.mcChunkSize);

    azGrid = double(opts.azGridDeg(:).');
    elGrid = double(opts.elGridDeg(:).');
    edges  = double(opts.binEdgesDbm(:).');
    Naz    = numel(azGrid);
    Nel    = numel(elGrid);
    Nbin   = numel(edges) - 1;

    % ---- sector geometry --------------------------------------------
    sector = imtAasSingleSectorParams(opts.deployment, params);
    % Override sector geometry from nested params (cellRadius, bsHeight,
    % minUeDistance) so user-provided overrides are respected.
    sector.bsHeight_m       = nestedParams.deployment.bsHeight_m;
    sector.cellRadius_m     = nestedParams.deployment.cellRadius_m;
    sector.minUeDistance_m  = nestedParams.deployment.minUeDistance_m;
    sector.ueHeight_m       = nestedParams.ue.height_m;
    if isfield(nestedParams.deployment, 'sectorHalfWidthDeg') && ...
            ~isempty(nestedParams.deployment.sectorHalfWidthDeg)
        hw = double(nestedParams.deployment.sectorHalfWidthDeg);
        sector.azLimitsDeg  = [-hw, hw];
        sector.sectorWidthDeg = 2 * hw;
    end
    % Steering limits follow the coverage range in the nested params, which
    % is what the outputs report (red team RT-402). Horizontal coverage and
    % sector half-width are one setting, so an edit to the coverage alone is
    % an error.
    if isfield(nestedParams.aas, 'horizontalCoverage_deg') && ...
            ~isempty(nestedParams.aas.horizontalCoverage_deg)
        hc = double(nestedParams.aas.horizontalCoverage_deg(:).');
        if isscalar(hc), hc = [-abs(hc), abs(hc)]; end
        if ~isequal(hc, [-60 60]) && max(abs(hc - sector.azLimitsDeg)) > 1e-9
            error('runR23AasEirpCdfGrid:coverageMismatch', ...
                ['aas.horizontalCoverage_deg = [%g %g] disagrees with ' ...
                 'deployment.sectorHalfWidthDeg = %g. Set both; the ' ...
                 'half-width sets the UE sector and the steering limits.'], ...
                hc(1), hc(end), sector.azLimitsDeg(2));
        end
    end
    params.hCoverageDeg = sector.azLimitsDeg(2);
    if isfield(nestedParams.aas, 'verticalCoverageGlobal_deg') && ...
            ~isempty(nestedParams.aas.verticalCoverageGlobal_deg)
        vc = nestedParams.aas.verticalCoverageGlobal_deg;
        if ~(isnumeric(vc) && isreal(vc) && numel(vc) == 2 && all(isfinite(vc(:))) && ...
                all(vc(:) >= 0) && all(vc(:) <= 180) && vc(1) ~= vc(2))
            error('runR23AasEirpCdfGrid:badVerticalCoverage', ...
                ['aas.verticalCoverageGlobal_deg must be two different angles ' ...
                 'from 0 to 180 deg (90 = horizon).']);
        end
        sector.elLimitsDeg = 90 - [params.vCoverageDegGlobalMax, ...
                                   params.vCoverageDegGlobalMin];
    end
    sector.params = params;

    % ---- per-beam peak EIRP for metadata ----------------------------
    numBeams = double(opts.numUesPerSector);
    if opts.splitSectorPower
        perBeamPeakEirpDbm = params.sectorEirpDbm - 10 * log10(numBeams);
    else
        perBeamPeakEirpDbm = params.sectorEirpDbm;
    end

    % ---- init streaming stats ---------------------------------------
    stats = struct();
    stats.azGrid             = azGrid;
    stats.elGrid             = elGrid;
    stats.binEdges           = edges;
    stats.counts             = zeros(Naz, Nel, Nbin, 'uint32');
    stats.sum_lin_mW         = zeros(Naz, Nel);
    stats.min_dBm            =  inf(Naz, Nel);
    stats.max_dBm            = -inf(Naz, Nel);
    stats.numMc              = 0;
    stats.deployment         = sector.deployment;
    stats.environment        = nestedParams.deployment.environment;
    stats.numBeams           = numBeams;
    stats.numUesPerSector    = numBeams;
    stats.sectorEirpDbm      = params.sectorEirpDbm;
    stats.perBeamPeakEirpDbm = perBeamPeakEirpDbm;
    stats.params             = paramsForExport(params);
    stats.opts               = opts;

    % ---- init parallel gain accumulator (only when requested) -------
    % Reuses the generic update_eirp_histograms aggregator. Its field
    % names say _dBm / _mW but the math is unit-agnostic; for gainStats
    % those fields hold dBi values (the realized served-beam composite
    % gain, max over beams). The .units / .aggregation tags document this.
    if computeGain
        gainEdges = double(opts.gainBinEdgesDbi(:).');
        NbinGain  = numel(gainEdges) - 1;
        gainStats = struct('azGrid',azGrid, 'elGrid',elGrid, 'binEdges',gainEdges, ...
            'counts',zeros(Naz,Nel,NbinGain,'uint32'), 'sum_lin_mW',zeros(Naz,Nel), ...
            'min_dBm',inf(Naz,Nel), 'max_dBm',-inf(Naz,Nel), 'numMc',0, ...
            'units','dBi', 'aggregation','max_over_beams_envelope');
    end

    % ---- init pointing aggregator -----------------------------------
    computePointing = logical(opts.computePointingHeatmap);
    if computePointing
        pointAgg = struct();
        pointAgg.sumCosAz   = zeros(Naz, Nel);
        pointAgg.sumSinAz   = zeros(Naz, Nel);
        pointAgg.sumEl      = zeros(Naz, Nel);
        pointAgg.numSamples = zeros(Naz, Nel, 'uint32');
    end

    % ---- init pointing-angle histogram aggregator -------------------
    % Independent of computePointing and of returnPerBeam: it bins the
    % applied beam steering directions only. Fixed-size accumulator (no
    % per-draw cube), in the same streaming spirit as stats.
    computePointingHist = logical(opts.computePointingHistogram);
    azEdges = double(opts.pointingAzBinEdgesDeg(:).');
    elEdges = double(opts.pointingElBinEdgesDeg(:).');
    if computePointingHist
        histAgg = struct();
        histAgg.counts        = zeros(numel(azEdges) - 1, numel(elEdges) - 1);
        histAgg.numSamples    = 0;
        histAgg.numOutOfRange = 0;
    end

    % ---- init probability-weighted pointing-map aggregator -----------
    % Independent of computePointing / computePointingHist / returnPerBeam:
    % it bins the applied beam steering directions onto the OBSERVATION grid
    % (azGrid x elGrid, the same grid as the EIRP / gain heatmaps) so the
    % resulting PMF can scale the peak sector EIRP / peak antenna gain in
    % place. Observation-grid bin edges come from the grid CENTERS. Fixed-size
    % accumulator (no per-draw cube), in the same streaming spirit as stats.
    computePointingWeighted = logical(opts.pointingWeightedMap);
    if computePointingWeighted
        obsAzEdges = centersToEdges(azGrid);   % length Naz+1
        obsElEdges = centersToEdges(elGrid);   % length Nel+1
        pwAgg = struct('counts', zeros(Naz, Nel), 'numSamples', 0, 'numOutOfRange', 0);
    end

    % ---- unknown nested option fields fail closed (RT-16) ------------
    checkNestedOptionNames(opts);

    % ---- seed once and advance the global stream from there --------
    % The caller's global RNG state is restored when the run ends (RT-30),
    % so a script that seeds once and calls the runner between its own
    % draws keeps its own sequence. The run's internal sequence is
    % unchanged, so chunked == unchunked stays bit-exact.
    if ~isempty(opts.seed)
        callerRngState = rng;
        restoreCallerRng = onCleanup(@() rng(callerRngState)); %#ok<NASGU>
        rng(opts.seed, 'twister');   % fixed generator (RT-36)
    end

    sectorOpts = struct( ...
        'splitSectorPower', logical(opts.splitSectorPower), ...
        'returnPerBeam',    computePointing, ...
        'sectorEirpDbm',    params.sectorEirpDbm, ...
        'computeGain',      computeGain);
    % Everything about the pattern that doesn't depend on the beam, once per
    % run ([] for external beam sets, which don't use it).
    sectorOpts.beamPrep = imtAasBeamGridPrep(azGrid, elGrid, params);

    progressEvery = double(opts.progressEvery);
    numMc         = double(opts.numMc);
    chunkSize     = min(double(opts.mcChunkSize), numMc);

    % ---- rank / MU-MIMO layering streaming aggregator ---------------
    % Only created when the layer is enabled, so the OFF path is untouched
    % (and consumes no extra RNG). Accumulates running min/mean/max of the
    % realized total layer count L, a tally of realized ranks, the total
    % clipped-layer count, and the realized per-layer peak EIRP range -- all
    % fixed-size (no per-cell or per-draw cube), in the same streaming spirit
    % as `stats`.
    layeringEnabled = isstruct(opts.layering) && ...
        isfield(opts.layering, 'enable') && opts.layering.enable;
    if layeringEnabled
        layAgg = struct( ...
            'totalLayersMin', inf, 'totalLayersMax', -inf, 'totalLayersSum', 0, ...
            'clipSum', 0, 'exceedSum', 0, 'rankTally', [], 'config', [], ...
            'radMin', inf, 'radMax', -inf, 'radSum', 0, ...
            'numSpread', 0, 'numSpreadEl', 0, 'numSpreadAz', 0, ...
            'perLayerMin', inf, 'perLayerMax', -inf, 'perLayerSum_mW', 0);
        if ~logical(opts.splitSectorPower)
            % Every layer would be at full power, and the total wouldn't be
            % conserved (RT-702).
            error('runR23AasEirpCdfGrid:layeringRequiresSplit', ...
                'opts.layering requires splitSectorPower = true.');
        end
    end

    % ---- PRB / bandwidth weighting streaming aggregator -------------
    % Only created when the layer is enabled, so the OFF path is untouched
    % (and consumes no extra RNG). Accumulates running min/mean/max of the
    % realized per-beam EIRP and of the participation ratio (effective number
    % of UEs), plus the resolved config -- all fixed-size (no per-cell or
    % per-draw cube), in the same streaming spirit as `stats` / `layAgg`.
    prbWeightingEnabled = isstruct(opts.prbWeighting) && ...
        isfield(opts.prbWeighting, 'enable') && opts.prbWeighting.enable;
    if prbWeightingEnabled && ~logical(opts.splitSectorPower)
        % PRB shares split the sector power; with no split every beam is at
        % full power and the weighting would be silently ignored (RT-38).
        error('runR23AasEirpCdfGrid:prbRequiresSplit', ...
            'opts.prbWeighting requires splitSectorPower = true.');
    end
    if prbWeightingEnabled
        prbAgg = struct( ...
            'perBeamMin', inf, 'perBeamMax', -inf, 'perBeamSum_mW', 0, 'perBeamCount', 0, ...
            'prMin', inf, 'prMax', -inf, 'prSum', 0, 'config', []);
        if ueCountVariable && isfield(opts.prbWeighting, 'weights') && ...
                ~isempty(opts.prbWeighting.weights)
            % A draw with another UE count would stop the run midway (RT-706).
            error('runR23AasEirpCdfGrid:prbWeightsNeedFixedUeCount', ...
                ['opts.prbWeighting.weights gives one share per UE, so it needs ' ...
                 'ueCountModel ''fixed''. Use mode ''random'' with a variable count.']);
        end
    end
    % These two options draw from their own random streams. A run with one of
    % them then has the same UE positions as the baseline with the same seed,
    % so a difference map shows the option and not other draws (RT-709).
    if layeringEnabled || prbWeightingEnabled
        optSeed = opts.seed;
        if isempty(optSeed), optSeed = randi(2^31 - 1); end
        layeringRng = seededRngState(double(optSeed) + 1000003);
        prbRng      = seededRngState(double(optSeed) + 2000029);
    end

    % ---- per-subband / narrowband EIRP density streaming aggregator --
    % Only created when the layer is enabled, so the OFF path is untouched
    % (and consumes no extra RNG). The per-subband density [dBm/MHz] is
    % accumulated into its OWN streaming histogram (its own bin edges in the
    % density domain), reusing update_eirp_histograms / eirp_percentile_maps,
    % in the same streaming spirit as `stats`. The band-integrated `stats` is
    % NEVER touched. The subbandMHz field validation is performed downstream
    % by imtAasSubbandEnvelope on the first loop iteration.
    subbandEnabled = isstruct(opts.subband) && ...
        isfield(opts.subband, 'enable') && opts.subband.enable;
    % opts.epre needs the same envelope: one resource element carries one
    % UE's beam at the full power density (RT-801).
    epreEnabled = isstruct(opts.epre) && isfield(opts.epre, 'enable') && opts.epre.enable;
    fullDensityEnabled = subbandEnabled || epreEnabled;
    if fullDensityEnabled
        subbandBwMHz   = double(params.bandwidthMHz);
        subbandBandOff = 10 * log10(subbandBwMHz);
        if subbandEnabled
            subbandMHz = getOpt(opts.subband, 'subbandMHz', 1);
        else
            subbandMHz = min(1, subbandBwMHz);
        end
        subbandPercentiles = getOpt(opts.subband, 'percentiles', opts.percentiles);
        subbandPercentiles = double(subbandPercentiles(:).');
        % Dedicated histogram in the density domain: shift the band-integrated
        % bin edges by -10*log10(bandwidthMHz) so the same relative resolution
        % covers the per-subband density (which sits ~10*log10(N) above the
        % band-integrated dBm/MHz density at a beam center).
        subbandEdges = edges - subbandBandOff;
        NbinSub      = numel(subbandEdges) - 1;
        subbandBeamMin = inf; subbandBeamMax = -inf; subbandBeamSum = 0;   % RT-28
        % UEs per draw, the smallest share of the channel that a UE has, and
        % the most layers that one UE has (RT-810, RT-804).
        subbandUeMin = inf; subbandUeMax = -inf; subbandUeSum = 0;
        subbandMinShare = 1; maxLayersPerUe = 1;
        subbandStats = struct('azGrid',azGrid, 'elGrid',elGrid, 'binEdges',subbandEdges, ...
            'counts',zeros(Naz,Nel,NbinSub,'uint32'), 'sum_lin_mW',zeros(Naz,Nel), ...
            'min_dBm',inf(Naz,Nel), 'max_dBm',-inf(Naz,Nel), 'numMc',0, ...
            'units','dBm/MHz', 'aggregation','max_over_beams_full_epre_density');
        subbandCfg = struct( ...
            'subbandMHz',           subbandMHz, ...
            'bandwidthMHz',         subbandBwMHz, ...
            'sectorEirpDbm',        params.sectorEirpDbm, ...
            'peakCompositeGainDbi', getOpt(params, 'peakGainDbi', NaN));
    end

    % ---- variable per-snapshot UE-count streaming aggregator ---------
    % Only created when the model is NOT 'fixed', so the default path is
    % untouched (and the loop draws no extra RNG). Accumulates the realized
    % per-snapshot UE-count min/max/sum, a tally over 1..maxUesPerSector, and
    % the snapshot count -- all fixed-size, in the streaming spirit of `stats`.
    if ueCountVariable
        ueAgg = struct('countMin', Inf, 'countMax', 0, 'countSum', 0, ...
            'tally', zeros(1, double(opts.maxUesPerSector)), 'numSnapshots', 0);
    end

    % Same mechanical downtilt imtAasCompositeGain applies to the steering
    % direction before evaluating the external patterns (panel frame).
    tiltForCoverage = 0;
    if isfield(params, 'mechanicalDowntiltDeg') && ~isempty(params.mechanicalDowntiltDeg)
        tiltForCoverage = params.mechanicalDowntiltDeg;
    end

    % Progress window, except under matlab -batch: nobody sees it there, and
    % opening it took longer than the draws of a short run.
    showProgress = ~batchStartupOptionUsed;
    if showProgress
        [hWaitbar_ml_mc_chunks,hWaitbarMsgQueue_ml_mc_chunks]= ParForWaitbarCreateMH_time('Number of MC: ',min(numMc,100));    %%%%%%% Create ParFor Waitbar, this one covers points and chunks
        % Close the progress window however the loop exits, including an
        % error inside it (RT-46).
        closeWaitbarOnExit = onCleanup(@() closeProgressWindow( ...
            hWaitbar_ml_mc_chunks, hWaitbarMsgQueue_ml_mc_chunks)); %#ok<NASGU>
    end
    tStart = tic;
    numElClamped = 0; numAzClamped = 0; numUeBeams = 0;   % RT-404
    nDone = 0;
    while nDone < numMc
        nThis = min(chunkSize, numMc - nDone);
        for chunkIt = 1:nThis
        it = nDone + chunkIt;
        % ---- variable per-snapshot UE count (default 'fixed' draws none) -
        % For 'fixed' nUeThis = numBeams with NO draw, so the RNG stream is
        % byte-identical to today. The variable models draw a per-snapshot
        % count (and therefore intentionally diverge from the fixed stream);
        % everything downstream derives the beam count from
        % numel(beams.steerAzDeg), so it adapts automatically.
        switch ueCountModel
            case 'fixed'
                nUeThis = numBeams;                                  % NO draw
            case 'uniform'
                nUeThis = randi([opts.minUesPerSector, opts.maxUesPerSector]);
            case 'poisson'
                nUeThis = poissonSampleBaseMatlab(opts.meanUesPerSector);
                nUeThis = min(max(nUeThis, opts.minUesPerSector), opts.maxUesPerSector);
            otherwise
                error('runR23AasEirpCdfGrid:ueCountModel', ...
                    'Unknown ueCountModel "%s".', ueCountModel);
        end
        beamGenOpts = struct('clampElevation', logical(opts.clampElevation));
        beams = imtAasGenerateBeamSet(nUeThis, sector, beamGenOpts);
        numUeBeams   = numUeBeams + numel(beams.steerAzDeg);
        numElClamped = numElClamped + nnz(beams.wasElClipped);
        numAzClamped = numAzClamped + nnz(beams.wasAzClipped);

        if ueCountVariable
            ueAgg.countMin           = min(ueAgg.countMin, nUeThis);
            ueAgg.countMax           = max(ueAgg.countMax, nUeThis);
            ueAgg.countSum           = ueAgg.countSum + nUeThis;
            ueAgg.tally(nUeThis)     = ueAgg.tally(nUeThis) + 1;
            ueAgg.numSnapshots       = ueAgg.numSnapshots + 1;
        end

        % ---- optional rank / MU-MIMO layer expansion ----------------
        % Gated on opts.layering.enable. When disabled this branch is NOT
        % entered, so imtAasExpandUeLayers consumes ZERO RNG and the loop's
        % RNG stream (and therefore stats) is byte-identical to today. When
        % enabled it expands the N UE beams into L = sum(r_u) layer beams;
        % everything downstream (imtAasSectorEirpGridFromBeams, the pointing
        % histogram, update_eirp_histograms) is unchanged and now sees L
        % layers, with the per-layer power split (sectorEirp - 10*log10(L))
        % and incoherent linear-mW sum falling out automatically.
        if layeringEnabled
            [beams, layeringRng] = drawFromStream(layeringRng, ...
                @() imtAasExpandUeLayers(beams, sector, opts.layering));
            L = double(beams.totalLayers);
            layAgg.totalLayersMin = min(layAgg.totalLayersMin, L);
            layAgg.totalLayersMax = max(layAgg.totalLayersMax, L);
            layAgg.totalLayersSum = layAgg.totalLayersSum + L;
            layAgg.clipSum        = layAgg.clipSum + double(beams.clipped);
            if isfield(beams, 'ueCountExceedsMaxLayers') && beams.ueCountExceedsMaxLayers
                layAgg.exceedSum = layAgg.exceedSum + 1;   % RT-17
            end
            if isempty(layAgg.rankTally)
                layAgg.rankTally = zeros(1, double(beams.config.maxRank));
                layAgg.config    = beams.config;
            end
            rr = beams.realizedRankPerUe;
            for u = 1:numel(rr)
                if rr(u) >= 1 && rr(u) <= numel(layAgg.rankTally)
                    layAgg.rankTally(rr(u)) = layAgg.rankTally(rr(u)) + 1;
                end
            end
            % Clip flags are set for the spread layers only (RT-705).
            layAgg.numSpread   = layAgg.numSpread + L - nnz(rr >= 1);
            layAgg.numSpreadEl = layAgg.numSpreadEl + nnz(beams.wasElClipped);
            layAgg.numSpreadAz = layAgg.numSpreadAz + nnz(beams.wasAzClipped);
            layerDbm = repmat(params.sectorEirpDbm - 10 * log10(L), L, 1);
        end

        % ---- optional PRB / bandwidth weighting (SENSITIVITY ONLY) ---
        % Gated on opts.prbWeighting.enable. Placed AFTER the layering block
        % so it can see beams.layerUeIndex (per-UE composition) when layering
        % is on; without layering each beam is its own UE. When disabled this
        % branch is NOT entered, so imtAasPrbWeights consumes ZERO RNG and the
        % loop's RNG stream (and therefore stats) is byte-identical to today.
        % It attaches a per-beam peak EIRP vector to `beams`, which
        % imtAasSectorEirpGridFromBeams uses INSTEAD of the uniform scalar
        % split (departs from the ITU equal-split baseline). Total power is
        % conserved (sum of the linear power fractions == 1).
        if prbWeightingEnabled
            if isfield(beams, 'layerUeIndex') && ~isempty(beams.layerUeIndex)
                ueIdx = beams.layerUeIndex(:);
            else
                ueIdx = (1:numel(beams.steerAzDeg)).';
            end
            [pw, prbRng] = drawFromStream(prbRng, ...
                @() imtAasPrbWeights(ueIdx, opts.prbWeighting));
            % A beam with a zero PRB share radiates nothing: drop it rather
            % than pass -Inf dBm downstream (RT-26).
            keepBeam = pw.wBeam(:) > 0;
            if ~all(keepBeam)
                beams = keepBeamsSubset(beams, keepBeam);
                pw.wBeam = pw.wBeam(keepBeam);
            end
            beams.perBeamPeakEirpDbm = params.sectorEirpDbm + 10 * log10(pw.wBeam(:));
            pk = beams.perBeamPeakEirpDbm;
            layerDbm = pk;
            prbAgg.perBeamMin   = min(prbAgg.perBeamMin, min(pk));
            prbAgg.perBeamMax   = max(prbAgg.perBeamMax, max(pk));
            prbAgg.perBeamSum_mW = prbAgg.perBeamSum_mW + sum(10.^(pk / 10));
            prbAgg.perBeamCount = prbAgg.perBeamCount + numel(pk);
            prbAgg.prMin = min(prbAgg.prMin, pw.participationRatio);
            prbAgg.prMax = max(prbAgg.prMax, pw.participationRatio);
            prbAgg.prSum = prbAgg.prSum + pw.participationRatio;
            if isempty(prbAgg.config)
                prbAgg.config = pw.config;
            end
        end

        % Per-layer power, after any PRB weighting (RT-701).
        if layeringEnabled
            nRad = numel(layerDbm);
            layAgg.radMin = min(layAgg.radMin, nRad);
            layAgg.radMax = max(layAgg.radMax, nRad);
            layAgg.radSum = layAgg.radSum + nRad;
            layAgg.perLayerMin = min(layAgg.perLayerMin, min(layerDbm));
            layAgg.perLayerMax = max(layAgg.perLayerMax, max(layerDbm));
            layAgg.perLayerSum_mW = layAgg.perLayerSum_mW + sum(10.^(layerDbm / 10));
        end

        % ---- beam-coverage diagnostic (external mode; passive) -------
        % Uses imtAasExternalBeamSelect -- the SAME rule imtAasCompositeGain
        % applies internally -- on this draw's final beam list (after any
        % layering / PRB weighting), so the count reflects the beams actually
        % formed. Cost is one bracketed gather per steering direction; the
        % result is never read back into the gain path.
        if ~isempty(externalBeamSeen)
            [saP_, seP_] = imt_aas_mechanical_tilt_transform( ...
                beams.steerAzDeg(:), beams.steerElDeg(:), tiltForCoverage);
            idx_ = imtAasExternalBeamSelect(saP_, seP_, ...
                params.externalBeamset.beamset, params.externalBeamset.mode);
            externalBeamSeen(idx_) = true;
        end

        sectorOut = imtAasSectorEirpGridFromBeams( ...
            azGrid, elGrid, beams, params, sectorOpts);

        stats = update_eirp_histograms(stats, sectorOut.aggregateEirpDbm);

        % ---- optional per-subband / narrowband EIRP density ----------
        % Gated on opts.subband.enable. Uses the SAME per-draw beam set the
        % band-integrated path used (post layering / prbWeighting), but
        % evaluates every beam at the FULL sector EIRP (no power split) so a
        % narrowband victim sees the best-aligned beam at full EPRE. Accumulates
        % into its OWN streaming histogram; `stats` is NOT touched. No RNG.
        if fullDensityEnabled
            subDrawCfg = subbandCfg;
            subDrawCfg.beamPrep = sectorOpts.beamPrep;
            subDraw = imtAasSubbandEnvelope(azGrid, elGrid, beams, params, subDrawCfg);
            subbandStats = update_eirp_histograms(subbandStats, ...
                subDraw.perSubbandDensityEnvelope_dBmPerMHz);
            % Realized beam count this draw (after layering / PRB / UE
            % count), for the delta reference and validity bound (RT-28).
            nbDraw = numel(beams.steerAzDeg);
            subbandBeamMin = min(subbandBeamMin, nbDraw);
            subbandBeamMax = max(subbandBeamMax, nbDraw);
            subbandBeamSum = subbandBeamSum + nbDraw;
            % The layers of one UE use the same resource blocks, so the
            % channel is divided among the UEs, not among the beams (RT-810).
            [nUeDraw, minShareDraw, maxLayDraw] = ueSharesOfDraw(beams, params.sectorEirpDbm);
            subbandUeMin = min(subbandUeMin, nUeDraw);
            subbandUeMax = max(subbandUeMax, nUeDraw);
            subbandUeSum = subbandUeSum + nUeDraw;
            subbandMinShare = min(subbandMinShare, minShareDraw);
            maxLayersPerUe  = max(maxLayersPerUe, maxLayDraw);
        end

        if computeGain
            % Unit-agnostic accumulator over dBi values (max-over-beams
            % served-beam gain envelope) rather than EIRP dBm.
            gainStats = update_eirp_histograms(gainStats, sectorOut.maxEnvelopeGainDbi);
        end

        if computePointing
            steerAz = double(beams.steerAzDeg(:));
            steerEl = double(beams.steerElDeg(:));
            % Selected beam at each grid cell = argmax along beam axis.
            [~, idx] = max(sectorOut.perBeamEirpDbm, [], 3);
            selAz = steerAz(idx);   % Naz x Nel
            selEl = steerEl(idx);
            pointAgg.sumCosAz   = pointAgg.sumCosAz   + cosd(selAz);
            pointAgg.sumSinAz   = pointAgg.sumSinAz   + sind(selAz);
            pointAgg.sumEl      = pointAgg.sumEl      + selEl;
            pointAgg.numSamples = pointAgg.numSamples + uint32(1);
        end

        if computePointingHist
            % Bin THIS snapshot's applied steering directions (all beams)
            % and fold into the running joint histogram. Reads the beams
            % directly -- no per-beam EIRP grid, no extra RNG.
            hk = imtAasPointingHistogram(beams.steerAzDeg(:), ...
                beams.steerElDeg(:), azEdges, elEdges);
            histAgg.counts        = histAgg.counts + hk.counts;
            histAgg.numSamples    = histAgg.numSamples + numel(beams.steerAzDeg);
            histAgg.numOutOfRange = histAgg.numOutOfRange + hk.numOutOfRange;
        end

        if computePointingWeighted
            % Bin THIS snapshot's applied steering directions onto the
            % observation grid and fold into the running pointing PMF. Reads
            % the beams directly -- no per-beam EIRP grid, no extra RNG.
            saz = beams.steerAzDeg(:);
            sel = beams.steerElDeg(:);
            if strcmp(opts.outputFrame, 'panel')
                % The observation grid is in the panel frame, so the
                % horizon-frame steering angles go there too (RT-501).
                [saz, sel] = imt_aas_mechanical_tilt_transform( ...
                    saz, sel, params.mechanicalDowntiltDeg);
            end
            cc  = histcounts2(saz, sel, obsAzEdges, obsElEdges);   % [Naz x Nel]
            inRange = saz >= obsAzEdges(1) & saz <= obsAzEdges(end) & ...
                      sel >= obsElEdges(1) & sel <= obsElEdges(end);
            pwAgg.counts        = pwAgg.counts + cc;
            pwAgg.numSamples    = pwAgg.numSamples + numel(saz);
            pwAgg.numOutOfRange = pwAgg.numOutOfRange + sum(~inRange);
        end

        if progressEvery > 0 && mod(it, progressEvery) == 0
            tElapsed   = toc(tStart);
            tPerDraw   = tElapsed / it;
            tRemaining = tPerDraw * (numMc - it);
            fprintf(['[R23-MC] %d / %d (%.1f%%) ' ...
                     'elapsed=%.2fs ETA=%.2fs\n'], ...
                it, numMc, 100 * it / numMc, tElapsed, tRemaining);
        end
        % At most 100 progress updates per run: redrawing the window on
        % every draw cost more than a draw on small grids.
        nTicks = min(numMc, 100);
        if showProgress && ...
                floor(it * nTicks / numMc) > floor((it - 1) * nTicks / numMc)
            hWaitbarMsgQueue_ml_mc_chunks.send(0);
        end
        end
        nDone = nDone + nThis;
    end
    clear closeWaitbarOnExit   % runs closeProgressWindow now
    stats.elapsedSeconds = toc(tStart);

    stats.mean_lin_mW = stats.sum_lin_mW ./ max(stats.numMc, 1);
    stats.mean_dBm    = 10 .* log10(stats.mean_lin_mW);

    % ---- pointing summary ------------------------------------------
    tic;
    if computePointing
        ns = double(pointAgg.numSamples);
        nsSafe = max(ns, 1);
        meanCos = pointAgg.sumCosAz ./ nsSafe;
        meanSin = pointAgg.sumSinAz ./ nsSafe;
        meanAz  = atan2d(meanSin, meanCos);
        meanEl  = pointAgg.sumEl ./ nsSafe;
        % Cells with no samples (should be none in this MVP) get NaN.
        noData = (ns == 0);
        meanAz(noData) = NaN;
        meanEl(noData) = NaN;

        pointing = struct();
        pointing.azimuthDegGrid     = meanAz;
        pointing.elevationDegGrid   = meanEl;
        pointing.numSamples         = pointAgg.numSamples;
        pointing.summaryStatistic   = nestedParams.sim.pointingSummaryStatistic;
        pointing.azWrappedConvention = 'circular mean via atan2d(sumSin, sumCos)';
        pointing.azGrid             = azGrid;
        pointing.elGrid             = elGrid;
        pointing.units              = 'degrees';
        pointing.angleFrame         = 'sector (elevation from the horizon) in every outputFrame';
    else
        pointing = struct( ...
            'azimuthDegGrid',   [], ...
            'elevationDegGrid', [], ...
            'numSamples',       [], ...
            'summaryStatistic', 'disabled', ...
            'azGrid',           azGrid, ...
            'elGrid',           elGrid, ...
            'units',            'degrees');
    end
    tic;

    % ---- pointing-angle histogram finalize --------------------------
    % Joint (az, el) pointing PMF over all beams and all snapshots. When
    % disabled, mirror the `pointing` placeholder: counts/pmf/marginals
    % empty, edges/centers still populated. This is NOT time-weighted
    % (consistent with metadata.notes); it is the Monte Carlo distribution
    % of UE-driven beam pointing directions.
    azCenters = azEdges(1:end-1) + diff(azEdges) / 2;
    elCenters = elEdges(1:end-1) + diff(elEdges) / 2;
    if computePointingHist
        total = sum(histAgg.counts(:));
        pmf   = histAgg.counts ./ max(total, 1);
        pointingHistogram = struct( ...
            'counts',           histAgg.counts, ...
            'pmf',              pmf, ...
            'azEdges',          azEdges, ...
            'elEdges',          elEdges, ...
            'azCenters',        azCenters, ...
            'elCenters',        elCenters, ...
            'azMarginalCounts', sum(histAgg.counts, 2), ...
            'elMarginalCounts', sum(histAgg.counts, 1).', ...
            'numSamples',       histAgg.numSamples, ...
            'numInRange',       total, ...
            'numOutOfRange',    histAgg.numOutOfRange, ...
            'units',            'degrees', ...
            'frame',            'azimuth relative to sector boresight; elevation 0 = horizon', ...
            'aggregation',      'count over all beams and all snapshots');
    else
        pointingHistogram = struct( ...
            'counts',           [], ...
            'pmf',              [], ...
            'azEdges',          azEdges, ...
            'elEdges',          elEdges, ...
            'azCenters',        azCenters, ...
            'elCenters',        elCenters, ...
            'azMarginalCounts', [], ...
            'elMarginalCounts', [], ...
            'numSamples',       0, ...
            'numInRange',       0, ...
            'numOutOfRange',    0, ...
            'units',            'degrees', ...
            'frame',            'azimuth relative to sector boresight; elevation 0 = horizon', ...
            'aggregation',      'count over all beams and all snapshots');
    end

    % ---- probability-weighted pointing map finalize -----------------
    % Max-EIRP main beam (peak sector EIRP / peak antenna gain) weighted by
    % the pointing PMF on the observation grid. The peak is constant; only
    % its pointing direction varies, so:
    %   eirpWeightedDbm(az,el) = sectorEirpDbm + 10*log10(P_point(az,el))
    %   gainWeightedDbi(az,el) = peakGainDbi   + 10*log10(P_point(az,el))
    % with P_point = 0 -> -Inf. Scan loss is conservatively neglected. This
    % is NOT the full gain/EIRP percentile heatmap multiplied by the PMF (that
    % map carries sidelobes from beams pointing elsewhere); it is the PEAK
    % scalar only. When disabled, mirror the `pointing` placeholder: azGrid /
    % elGrid and scalars populated, pmf / weighted maps empty.
    peakEirpDbm = params.sectorEirpDbm;             % resolved peak sector EIRP [dBm/100MHz]
    peakGainDbi = geom.calculatedAntennaGainDbi;    % resolved peak antenna gain [dBi]
    pwUnits = ['eirpWeightedDbm = dBm/100MHz + 10log10(P_point); ', ...
        'gainWeightedDbi = dBi + 10log10(P_point)'];
    pwNote = ['Max-EIRP main beam weighted by pointing probability (peak ', ...
        'sector EIRP / peak gain scaled by the pointing PMF on the ', ...
        'observation grid). Conservative single-beam peak; scan loss ', ...
        'neglected. Cells the beam never points to are -Inf.'];
    if computePointingWeighted
        total  = sum(pwAgg.counts(:));
        pmf    = pwAgg.counts ./ max(total, 1);     % [Naz x Nel], sums to 1 over in-range cells
        pmfDb  = 10 * log10(pmf);                   % -Inf where pmf == 0
        pointingWeightedMap = struct( ...
            'azGrid',          azGrid, ...
            'elGrid',          elGrid, ...
            'pmf',             pmf, ...
            'eirpWeightedDbm', peakEirpDbm + pmfDb, ...
            'gainWeightedDbi', peakGainDbi + pmfDb, ...
            'peakEirpDbm',     peakEirpDbm, ...
            'peakGainDbi',     peakGainDbi, ...
            'frame',           opts.outputFrame, ...
            'numSamples',      pwAgg.numSamples, ...
            'numInRange',      total, ...
            'numOutOfRange',   pwAgg.numOutOfRange, ...
            'units',           pwUnits, ...
            'note',            pwNote);
    else
        pointingWeightedMap = struct( ...
            'azGrid',          azGrid, ...
            'elGrid',          elGrid, ...
            'pmf',             [], ...
            'eirpWeightedDbm', [], ...
            'gainWeightedDbi', [], ...
            'peakEirpDbm',     peakEirpDbm, ...
            'peakGainDbi',     peakGainDbi, ...
            'frame',           opts.outputFrame, ...
            'numSamples',      0, ...
            'numInRange',      0, ...
            'numOutOfRange',   0, ...
            'units',           pwUnits, ...
            'note',            pwNote);
    end

    % ---- percentile maps --------------------------------------------
    pmaps = eirp_percentile_maps(stats, opts.percentiles);

    % NOTE: the activity-weighted EIRP percentile maps are computed LATER
    % (after the optional SSB sweep) so that activityModel='frame' can read
    % the always-on per-cell SSB sweep floor from out.ssb. See the
    % "activity-weighted EIRP percentile maps" block near the end.

    pmaps.units = sprintf('dBm/%gMHz', params.bandwidthMHz);      % RT-904

    % ---- gain percentile maps (only when requested) -----------------
    % Same generic percentile machinery; .values come out in dBi because
    % gainStats was accumulated over the dBi gain envelope.
    if computeGain
        gainMaps = eirp_percentile_maps(gainStats, opts.percentiles);
        % Tag units to match the disabled-path placeholder (line ~636) so
        % gainPercentileMaps.units is present regardless of outputDomain.
        gainMaps.units = 'dBi';
    end

    % ---- power-semantics self-check ---------------------------------
    % Continuously validate EIRP normalization to guard against future
    % power double-counting / aggregation / normalization regressions.
    %
    %   - HARD FAIL if the observed grid maximum exceeds the sector
    %     peak EIRP by more than a small numerical tolerance: that
    %     means power is being double-counted somewhere.
    %   - SOFT WARN if the observed peak is well below the expected
    %     per-beam peak: coarse grids / random steering may not land
    %     exactly on the beam peak, so this is informational only.
    %   - PASS otherwise.
    finiteMaxStats = stats.max_dBm(isfinite(stats.max_dBm));
    if isempty(finiteMaxStats)
        observedMax_dBm = -Inf;
    else
        observedMax_dBm = max(finiteMaxStats(:));
    end
    selfCheck = struct();
    noSplitBeams = 1;
    if ~opts.splitSectorPower && ~prbWeightingEnabled      % PRB weights split the power
        noSplitBeams = numBeams;
        if ueCountVariable
            noSplitBeams = double(opts.maxUesPerSector);
        end
    end
    selfCheck.powerSemantics = r23PowerSemanticsSelfCheck( ...
        observedMax_dBm, params.sectorEirpDbm, perBeamPeakEirpDbm, ...
        logical(opts.splitSectorPower), 'NumBeams', noSplitBeams);
    if strcmp(selfCheck.powerSemantics.status, 'fail')
        error('runR23AasEirpCdfGrid:powerSelfCheckFail', ...
            '%s', selfCheck.powerSemantics.message);
    elseif strcmp(selfCheck.powerSemantics.status, 'warn')
        warning('runR23AasEirpCdfGrid:powerSelfCheckWarn', ...
            '%s', selfCheck.powerSemantics.message);
    end

    % ---- metadata ---------------------------------------------------
    metadata = struct();
    metadata.generator             = 'runR23AasEirpCdfGrid';
    metadata.model                 = 'R23 7/8 GHz Extended AAS';
    metadata.scope                 = 'antenna-face EIRP CDF-grid only';
    metadata.aasModel              = nestedParams.metadata.aasModel;
    metadata.environment           = nestedParams.deployment.environment;
    metadata.deployment            = sector.deployment;
    metadata.cellRadius_m          = nestedParams.deployment.cellRadius_m;
    metadata.bsHeight_m            = nestedParams.deployment.bsHeight_m;
    metadata.bandwidthMHz          = params.bandwidthMHz;
    metadata.frequencyMHz          = params.frequencyMHz;
    metadata.numMc                 = double(opts.numMc);
    metadata.numSnapshots          = double(opts.numMc);
    metadata.numBeams              = numBeams;
    metadata.numUesPerSector       = numBeams;
    % ---- variable per-snapshot UE-count model (additive) -----------
    metadata.ueCountModel          = ueCountModel;
    if ueCountVariable
        metadata.ueCountRealizedMean = ueAgg.countSum / max(ueAgg.numSnapshots, 1);
        metadata.ueCountRealizedMin  = ueAgg.countMin;
        metadata.ueCountRealizedMax  = ueAgg.countMax;
    else
        metadata.ueCountRealizedMean = numBeams;   % constant
    end
    metadata.maxEirpPerSector_dBm  = params.sectorEirpDbm;
    metadata.sectorEirpDbm         = params.sectorEirpDbm;
    metadata.perBeamPeakEirpDbm    = perBeamPeakEirpDbm;
    metadata.splitSectorPower      = logical(opts.splitSectorPower);
    metadata.txPowerDbmPer100MHz   = params.txPowerDbmPer100MHz;
    metadata.peakGainDbi           = params.peakGainDbi;
    metadata.numRows               = params.numRows;
    metadata.numColumns            = params.numColumns;
    metadata.mechanicalDowntiltDeg = params.mechanicalDowntiltDeg;
    metadata.subarrayDowntiltDeg   = params.subarrayDowntiltDeg;
    metadata.seed                  = opts.seed;
    metadata.rngGenerator          = 'twister';   % rng(seed, 'twister') (RT-36)
    metadata.randomSeed            = opts.seed;
    metadata.outputFrame           = opts.outputFrame;
    % ---- output domain / gain heatmap (additive) -------------------
    metadata.outputDomain          = lower(char(opts.outputDomain));
    metadata.computeGain           = logical(computeGain);
    metadata.gainAggregation       = 'max_over_beams_envelope';
    metadata.gainBinEdgesDbi       = opts.gainBinEdgesDbi;     % (meaningful when computeGain)
    if computeGain
        metadata.peakRealizedGainDbi = max(gainMaps.values(:));
    else
        metadata.peakRealizedGainDbi = [];
    end
    % ---- activity-weighted CDF (additive; opt-in) ------------------
    % activityActiveFraction is FINALISED in the activity block near the end
    % (the 'frame' model resolves it from the symbol budget alphaUe). It is
    % seeded here with the legacy p = tdd*load so the legacy path is
    % byte-identical; the late block then overwrites out.metadata with the
    % resolved value (a no-op for the legacy model).
    metadata.activityWeightedCdf   = logical(opts.activityWeightedCdf);
    metadata.activityModel         = lower(char(opts.activityModel));
    if opts.activityWeightedCdf
        metadata.activityActiveFraction = opts.tddActivityFactor * opts.networkLoadingFactor;
        metadata.tddActivityFactor      = opts.tddActivityFactor;
        metadata.networkLoadingFactor   = opts.networkLoadingFactor;
    else
        metadata.activityActiveFraction = [];
    end
    metadata.beamSelection         = opts.beamSelection;
    metadata.beamCodebook          = params.beamCodebook;
    % External beam-set provenance. Deliberately LIGHT: the beam tensor
    % itself is never copied into metadata.
    if isfield(params, 'externalBeamset') && ...
            isstruct(params.externalBeamset) && ...
            isfield(params.externalBeamset, 'enable') && ...
            params.externalBeamset.enable
        bsMeta = params.externalBeamset.beamset.meta;
        metadata.externalBeamFile         = bsMeta.sourceFile;
        metadata.externalBeamsetChecksum  = bsMeta.checksum;
        metadata.numExternalBeams         = params.externalBeamset.beamset.numBeams;
        metadata.externalBeamset = struct( ...
            'sourceFile',       bsMeta.sourceFile, ...
            'checksum',         bsMeta.checksum, ...
            'bytes',            bsMeta.bytes, ...
            'type',             params.externalBeamset.beamset.type, ...
            'numBeams',         params.externalBeamset.beamset.numBeams, ...
            'selectionMode',    params.externalBeamset.mode, ...
            'gainFloorDbi',     params.externalBeamset.beamset.gainFloorDbi, ...
            'frequencyHz',      bsMeta.frequencyHz, ...
            'frequencyLabel',   bsMeta.frequencyLabel, ...
            'frequencyNote',    bsMeta.frequencyNote, ...
            'loadSeconds',      bsMeta.loadSeconds, ...
            'uniqueBeamsSelected', sum(externalBeamSeen), ...
            'coverageFraction', sum(externalBeamSeen) / numel(externalBeamSeen), ...
            'notes',            bsMeta.notes, ...
            'metadataRaw',      bsMeta.metadataRaw);
    else
        metadata.externalBeamFile        = '';
        metadata.externalBeamsetChecksum = '';
        metadata.numExternalBeams        = 0;
        metadata.externalBeamset         = [];
    end
    metadata.computePointingHeatmap = computePointing;
    metadata.computePointingHistogram = logical(opts.computePointingHistogram);
    metadata.pointingHistogramAzBinsDeg = opts.pointingAzBinEdgesDeg;
    metadata.pointingHistogramElBinsDeg = opts.pointingElBinEdgesDeg;
    metadata.pointingWeightedMap        = logical(opts.pointingWeightedMap);
    metadata.clampElevation        = logical(opts.clampElevation);
    metadata.elevationLimitsDeg    = sector.elLimitsDeg;   % limits in force
    if ~logical(opts.clampElevation)
        metadata.elevationLimitsDeg = [-Inf Inf];
    end
    % Share of UE beams moved to a steering limit (red team RT-404).
    metadata.elevationClampedFraction = numElClamped / max(numUeBeams, 1);
    metadata.azimuthClampedFraction   = numAzClamped / max(numUeBeams, 1);
    metadata.percentilesAtSampleExtreme = pmaps.percentilesAtSampleExtreme;   % RT-503
    metadata.pointingSummaryStatistic = nestedParams.sim.pointingSummaryStatistic;
    metadata.sourceDefault         = withPowerNote( ...
        nestedParams.metadata.sourceDefault, powerSource, geom.presetName, params);
    % Propagate scenario preset metadata when present (set by
    % r23ScenarioPreset). Stays empty/absent for ad-hoc runs.
    if isfield(nestedParams, 'metadata') && isstruct(nestedParams.metadata)
        nm = nestedParams.metadata;
        if isfield(nm, 'scenarioPreset')
            metadata.scenarioPreset = nm.scenarioPreset;
        end
        if isfield(nm, 'scenarioCategory')
            metadata.scenarioCategory = nm.scenarioCategory;
        end
        if isfield(nm, 'sourceReference')
            metadata.sourceReference = withPowerNote( ...
                nm.sourceReference, powerSource, geom.presetName, params);
        end
        if isfield(nm, 'reproducible')
            metadata.reproducible = logical(nm.reproducible);
        end
        if isfield(nm, 'presetOverrides')
            metadata.presetOverrides = nm.presetOverrides;
        end
        if isfield(nm, 'referenceOnly')
            metadata.referenceOnly = nm.referenceOnly;
        end
    end
    % ---- resolved AAS geometry preset (auditable) -------------------
    geomMeta = struct();
    geomMeta.aasGeometryPreset                          = geom.presetName;
    geomMeta.arrayRows                                  = double(geom.arrayRows);
    geomMeta.arrayCols                                  = double(geom.arrayCols);
    geomMeta.subarrayElementRows                        = double(geom.subarrayElementRows);
    geomMeta.subarrayElementCols                        = double(geom.subarrayElementCols);
    geomMeta.subarrayElementVerticalSpacingLambda       = double(geom.subarrayElementVerticalSpacingLambda);
    geomMeta.radiatingSubarrayHorizontalSpacingLambda   = double(geom.radiatingSubarrayHorizontalSpacingLambda);
    geomMeta.radiatingSubarrayVerticalSpacingLambda     = double(geom.radiatingSubarrayVerticalSpacingLambda);
    geomMeta.subarrayDowntiltDeg                        = double(geom.subarrayDowntiltDeg);
    geomMeta.mechanicalDowntiltDeg                      = double(geom.mechanicalDowntiltDeg);
    geomMeta.elementGainDbi                             = double(geom.elementGainDbi);
    geomMeta.calculatedSubarrayGainDb                   = double(geom.calculatedSubarrayGainDb);
    geomMeta.calculatedArrayGainDb                      = double(geom.calculatedArrayGainDb);
    geomMeta.calculatedAntennaGainDbi                   = double(geom.calculatedAntennaGainDbi);
    geomMeta.totalPhysicalElementsAcrossPolarizations   = double(geom.totalPhysicalElementsAcrossPolarizations);
    if isfield(geom, 'sectorEirpDbm') && ~isempty(geom.sectorEirpDbm)
        geomMeta.sectorEirpDbm = double(geom.sectorEirpDbm);
    end
    if isfield(geom, 'conductedPowerDbm') && ~isempty(geom.conductedPowerDbm)
        geomMeta.totalConductedPowerDbm = double(geom.conductedPowerDbm);
    end
    metadata.aasGeometry                   = geomMeta;
    metadata.aasGeometryPreset             = geom.presetName;

    % The returned params must run the same way again: mark an EIRP that the
    % caller set, so a later channel width change doesn't rescale it.
    eirpSetByCaller = any(strcmp(powerSource, ...
        {'flatOverride', 'geometryOverride', 'nestedOverride'}));
    if eirpSetByCaller
        nestedParams.metadata.eirpIsExplicit = true;
    end
    % At another channel width, report the power that ran, not the 100 MHz
    % preset table value.
    if double(params.bandwidthMHz) ~= 100
        if eirpSetByCaller && ...
                ~any(strcmp(resolveInfo.geomOverrideNames, 'conductedPowerDbm'))
            metadata.txPowerDbmPer100MHz = params.sectorEirpDbm - ...
                double(geom.calculatedAntennaGainDbi);
            nestedParams.bs.conductedPower_dBm = metadata.txPowerDbmPer100MHz;
        end
        metadata.aasGeometry.sectorEirpDbm          = params.sectorEirpDbm;
        metadata.aasGeometry.totalConductedPowerDbm = metadata.txPowerDbmPer100MHz;
    end

    % ---- band option metadata (additive; only when a band resolved) --
    if isfield(opts, 'band') && ~isempty(opts.band)
        metadata.band = opts.band;
        presetBand = '';
        switch geom.presetName
            case 'itu_2p7ghz_4x8'
                presetBand = '2p7ghz';
            case 'itu_4p9ghz_4x8'
                presetBand = '4p9ghz';
            case {'r23_1x3_default', 'ctia_7ghz_1x6', 'r23_micro_8x8'}
                presetBand = '7ghz';
        end
        metadata.bandPresetMismatch = ~isempty(presetBand) && ...
            ~strcmp(presetBand, opts.band);
        nmb = struct();
        if isfield(nestedParams, 'metadata') && isstruct(nestedParams.metadata)
            nmb = nestedParams.metadata;
        end
        bsb = nestedParams.bs;
        if strcmp(opts.band, '2p7ghz')
            metadata.model = '2.7 GHz Extended AAS (ITU 1 710-4 990 MHz table)';
        elseif strcmp(opts.band, '4p9ghz')
            metadata.model = '4.4-4.94 GHz Extended AAS (ITU 4 400-4 800 MHz table)';
        end
        metadata.bandLabel        = getFieldOr(nmb, 'bandLabel', ...
            'R23 7.125-8.4 GHz');
        metadata.powerBasis       = getFieldOr(nmb, 'powerBasis', ...
            'ITU-R R23 7.125-8.4 GHz macro sector EIRP');
        metadata.antennaSource    = getFieldOr(nmb, 'antennaSource', ...
            'ITU-R R23 7.125-8.4 GHz Extended AAS table');
        metadata.deploymentSource = getFieldOr(nmb, 'deploymentSource', ...
            'r23DefaultParams');
        metadata.frequencyRange_MHz = getFieldOr(bsb, 'frequencyRange_MHz', []);
        metadata.duplex             = getFieldOr(bsb, 'duplex', 'TDD');
        metadata.eirpDensityLimit_dBmPerMHz = ...
            getFieldOr(bsb, 'eirpDensityLimit_dBmPerMHz', []);
        metadata.peakEirpDensity_dBmPerMHz = params.sectorEirpDbm - ...
            10 * log10(params.bandwidthMHz);

        % ---- power provenance (band runs only) ----------------------
        % powerSource: 'bandDefault' (nested band params / band default
        % preset), 'preset' (a non-default geometry preset's own power),
        % 'nestedOverride' (edited nested bs.maxEirpPerSector_dBm),
        % 'geometryOverride' (sectorEirpDbm geometry override), or
        % 'flatOverride' (opts.maxEirpPerSector_dBm).
        metadata.powerSource    = powerSource;
        metadata.powerOverridden = any(strcmp(powerSource, ...
            {'nestedOverride', 'geometryOverride', 'flatOverride'}));
        metadata.powerTier      = getFieldOr(nmb, 'powerTier', '');
        if strcmp(powerSource, 'preset')
            metadata.powerTier = '';     % the preset's own power was used
        end
        bandBasis = metadata.powerBasis;
        if metadata.powerOverridden
            metadata.powerBasis = sprintf(['User override (%s): %.4g dBm ' ...
                '/ %g MHz sector EIRP = %.4g dBm/MHz. Not the band default ' ...
                '(band default basis: %s)'], powerSource, ...
                params.sectorEirpDbm, params.bandwidthMHz, ...
                metadata.peakEirpDensity_dBmPerMHz, bandBasis);
        elseif strcmp(powerSource, 'preset')
            metadata.powerBasis = sprintf(['Geometry preset %s sector EIRP ' ...
                '%.4g dBm / %g MHz. Not the band default (band default ' ...
                'basis: %s)'], geom.presetName, params.sectorEirpDbm, ...
                params.bandwidthMHz, bandBasis);
        end
        % The note describes the ITU panel, so it needs that panel's gain.
        calcGainForNote = double(geom.calculatedAntennaGainDbi);
        if isfield(nmb, 'powerAssumptionNote') && ~metadata.powerOverridden && ...
                ~strcmp(powerSource, 'preset')
            if abs(calcGainForNote - double(bsb.peakGain_dBi)) <= 1e-6
                metadata.powerAssumptionNote = imtBandPowerNote(opts.band, ...
                    params.sectorEirpDbm, params.bandwidthMHz, params.txPowerDbmPer100MHz);
            end
        end

        % Power accounting: report the calculated antenna gain, and derive
        % conducted power from EIRP when only the EIRP was overridden, so
        % conducted + gain == EIRP holds in the metadata. Metadata only:
        % EIRP grids are renormalized to the sector EIRP at the beam peak.
        calcGain = double(geom.calculatedAntennaGainDbi);
        metadata.peakGainDbi = calcGain;
        conductedGiven = any(strcmp(resolveInfo.geomOverrideNames, 'conductedPowerDbm'));
        if (strcmp(powerSource, 'flatOverride') || ...
                strcmp(powerSource, 'geometryOverride')) && ~conductedGiven
            metadata.txPowerDbmPer100MHz = params.sectorEirpDbm - calcGain;
        end
        nestedParams.bs.conductedPower_dBm = metadata.txPowerDbmPer100MHz;
        metadata.powerIdentityResidual_dB = metadata.txPowerDbmPer100MHz + ...
            calcGain - params.sectorEirpDbm;
        % Geometry metadata reports the resolved power, not the preset
        % table value, and lists any geometry overrides (a 'custom' preset
        % or overridden fields can't be checked by bandPresetMismatch).
        metadata.aasGeometry.sectorEirpDbm          = params.sectorEirpDbm;
        metadata.aasGeometry.totalConductedPowerDbm = metadata.txPowerDbmPer100MHz;
        metadata.geometryOverrides = resolveInfo.geomOverrideNames;

        % Density above the power tier's density (e.g. a narrower channel
        % with the 100 MHz sector EIRP, or a 7 GHz preset at 2.7 GHz).
        lim = metadata.eirpDensityLimit_dBmPerMHz;
        metadata.eirpDensityExceedsLimit = ~isempty(lim) && ...
            metadata.peakEirpDensity_dBmPerMHz > double(lim) + 1e-9;
        if metadata.eirpDensityExceedsLimit
            warning('runR23AasEirpCdfGrid:eirpDensityExceedsLimit', ...
                ['Peak EIRP density %.4g dBm/MHz (%.4g dBm / %g MHz) ' ...
                 'exceeds the power tier''s density of %.4g dBm/MHz.'], ...
                metadata.peakEirpDensity_dBmPerMHz, params.sectorEirpDbm, ...
                params.bandwidthMHz, double(lim));
        end
    end

    metadata.includesPathLoss              = false;
    metadata.includesReceiverAntenna       = false;
    metadata.includesReceiverGain          = false;
    metadata.includesINMetric              = false;
    metadata.includesPropagation           = false;
    metadata.includesCoordinationDistance  = false;
    metadata.includesMultiSiteAggregation  = false;
    metadata.notes = [imtAasModelLabel(metadata), ' antenna-face EIRP CDF-grid only. ', ...
        'No path loss, no receiver antenna gain, no I / N, ', ...
        'no propagation, no coordination distance, no 19-site laydown. ', ...
        'CDF/percentiles describe Monte Carlo source-side snapshots over ', ...
        'UE-driven beam pointings; they are NOT a time-probability ', ...
        'distribution beyond the Monte Carlo ensemble.'];
    metadata.createdAtIso          = iso8601Now();
    metadata.validationTimestampUtc = metadata.createdAtIso;
    metadata.repoCommitSha         = getRepoCommitSha();
    metadata.matlabVersion         = getMatlabVersion();
    metadata.platform              = getPlatformDescription();

    % ---- assemble output --------------------------------------------
    out = struct();
    % Return the values that the run used, so that a run from
    % out.nestedParams gives the same result (RT-607). Geometry options have
    % to be repeated: the geometry preset isn't a nested field.
    nestedParams.ue.numUesPerSector          = double(opts.numUesPerSector);
    nestedParams.bs.tddActivityFactor        = opts.tddActivityFactor;
    nestedParams.bs.networkLoadingFactor     = opts.networkLoadingFactor;
    nestedParams.sim.numSnapshots            = opts.numMc;
    nestedParams.sim.randomSeed              = opts.seed;
    nestedParams.sim.azGrid_deg              = opts.azGridDeg;
    nestedParams.sim.elGrid_deg              = opts.elGridDeg;
    nestedParams.sim.binEdges_dBm            = opts.binEdgesDbm;
    nestedParams.sim.percentiles             = opts.percentiles;
    nestedParams.sim.splitSectorPower        = opts.splitSectorPower;
    nestedParams.sim.computePointingHeatmap  = opts.computePointingHeatmap;
    params.numUesPerSector = double(opts.numUesPerSector);
    out.params         = paramsForExport(params);
    out.nestedParams   = nestedParams;
    out.sector         = sector;
    out.opts           = opts;
    out.stats          = stats;
    out.percentileMaps = pmaps;
    out.pointing       = pointing;
    out.pointingHistogram = pointingHistogram;
    out.pointingWeightedMap = pointingWeightedMap;
    out.selfCheck      = selfCheck;
    % ---- gain heatmap outputs (always present; empty when not computed)
    % Mirrors the `pointing` disabled-placeholder pattern so the output
    % shape is predictable regardless of opts.outputDomain.
    if computeGain
        out.gainStats          = gainStats;
        out.gainPercentileMaps = gainMaps;          % .values in dBi
    else
        out.gainStats          = [];
        out.gainPercentileMaps = struct('percentiles',opts.percentiles, ...
            'azGrid',azGrid, 'elGrid',elGrid, 'values',[], 'binEdges',[], 'units','dBi');
    end
    % ---- activity-weighted percentile maps (always present; opt-in) -
    % Mirrors the disabled-placeholder pattern (pointing/gain): the field
    % is always populated with a predictable shape so consumers can probe
    % it unconditionally. Seeded empty ([]) here and populated by the
    % activity block AFTER the optional SSB sweep (so activityModel='frame'
    % can read the per-cell sweep floor from out.ssb).
    out.activityWeightedPercentileMaps = [];
    out.metadata       = metadata;

    % ---- optional SSB broadcast sweep + time-weighted EIRP ----------
    % Runs AFTER the streaming aggregator and the power self-check, on
    % NEW output fields only. opts.ssb never mutates stats / percentileMaps
    % (the traffic-only self-check above still validates the traffic path),
    % and the SSB beams are deterministic (no RNG draws), so the OFF path
    % and the fixed-seed traffic outputs are unchanged.
    if isstruct(opts.ssb) && isfield(opts.ssb, 'enable') && opts.ssb.enable
        % With the 'frame' activity model, the SSB time-weighted grid uses
        % the same frame budget as the activity CDF, so the two share one
        % alphaUe (RT-32). An explicit legacy budget is kept, with a warning.
        if opts.activityWeightedCdf && strcmpi(char(opts.activityModel), 'frame')
            tbIn = struct();
            if isfield(opts.ssb, 'timeBudget') && isstruct(opts.ssb.timeBudget)
                tbIn = opts.ssb.timeBudget;
            end
            if ~isfield(tbIn, 'frame')
                if isempty(fieldnames(tbIn))
                    tbIn.frame = struct('csirsUe', ...
                        struct('numUes', double(opts.numUesPerSector)));
                    opts.ssb.timeBudget = tbIn;
                else
                    warning('runR23AasEirpCdfGrid:activityFrameLegacyBudget', ...
                        ['activityModel=''frame'' with a legacy opts.ssb.timeBudget: ' ...
                         'the time-weighted grid uses the legacy budget and the ' ...
                         'activity CDF uses the frame budget, so their duty cycles ' ...
                         'differ. Use opts.ssb.timeBudget.frame for one model.']);
                end
            end
        end
        ssbResult        = imtAasSsbOption(azGrid, elGrid, params, sector, stats, opts.ssb);
        out.ssb          = ssbResult.ssb;
        out.timeWeighted = ssbResult.timeWeighted;
        out.metadata.includesSsbSweep = true;
        out.metadata.ssbConfig        = ssbResult.config;
    else
        out.metadata.includesSsbSweep = false;
    end

    % ---- activity-weighted EIRP percentile maps (opt-in only) --------
    % Statistical "% of time" activity CDF computed POST-HOC from the
    % always-on histogram in `stats` (never mutated). The unconditional CDF
    % is  F(x) = (1-p)*[off floor] + p*F_on(x)  with point mass (1-p) at the
    % off floor. imtAasActivityMixtureQuantile gives its exact quantiles.
    % This block runs AFTER the optional SSB sweep so the 'frame' model can
    % source p and the per-cell sweep off floor from the SAME frame budget /
    % out.ssb used by the time-weighted grid.
    %   activityModel='legacy' (default): p = tdd*load, off floor = the
    %       scalar opts.activityOffFloorDbm (byte-identical historical path).
    %   activityModel='frame'           : p = alphaUe from the TS 38.214
    %       frame budget; the sweep mass sits at the level of each beam.
    if opts.activityWeightedCdf
        activityModel = lower(char(opts.activityModel));
        Pout          = opts.percentiles(:).';
        frameBudget   = [];

        if strcmp(activityModel, 'frame')
            % ONE model: the symbol-counted TS 38.214 frame budget. The
            % on-fraction is the UE-class duty cycle alphaUe (NOT tdd*load).
            sweepBeamCount = resolveSweepBeamCount(out, opts);
            frameCfg       = resolveActivityFrameCfg(opts, double(opts.numUesPerSector), sweepBeamCount);
            frameCfg.channelBandwidth_MHz = double(params.bandwidthMHz);
            frameBudget    = imtAasDlFrameTimeBudget(frameCfg);
            p              = frameBudget.alphaUe;
            % The sweep radiates one beam at a time, and each signal has the
            % power of its own bandwidth (RT-802, RT-803).
            if isfield(out, 'ssb') && isstruct(out.ssb)
                [offFloor, atomLevels, atomWeights] = sweepAtoms(out.ssb, ...
                    frameBudget, opts.activityOffFloorUses);
            else
                offFloor    = opts.activityOffFloorDbm;   % scalar fallback
                atomLevels  = {offFloor};
                atomWeights = frameBudget.alphaSweep;
                warning('runR23AasEirpCdfGrid:activityFrameNoSweepFloor', ...
                    ['activityModel=''frame'' with opts.ssb disabled: no per-cell ', ...
                     'SSB sweep floor is available, so off-region percentiles fall ', ...
                     'back to the scalar opts.activityOffFloorDbm (%g dBm). Enable ', ...
                     'opts.ssb to radiate the always-on sweep level in the off region.'], ...
                    opts.activityOffFloorDbm);
            end
            atomLevels{end+1}  = opts.activityOffFloorDbm;      % idle, last
            atomWeights(end+1) = 1 - p - sum(atomWeights);
            atomWeights(end)   = max(atomWeights(end), 0);
        else
            % Legacy probability-of-transmission factor.
            p        = opts.tddActivityFactor * opts.networkLoadingFactor;
            offFloor = opts.activityOffFloorDbm;       % scalar off floor
            atomLevels  = {offFloor};
            atomWeights = 1 - p;
            % Warn when the traffic share of this CDF isn't the one that the
            % time-weighted grid of the same run uses (RT-806).
            if isfield(out, 'timeWeighted')
                cons   = imtAasActivityFrameConsistency(out.timeWeighted, p);
                if ~cons.consistent
                    warning('runR23AasEirpCdfGrid:activityModelMismatch', ...
                        ['activityModel=''legacy'': the activity-weighted CDF ', ...
                         'on-fraction p = tdd*load = %.4f disagrees with ', ...
                         'timeWeighted.alphaUe = %.4f (delta %.4f). This CDF and the ', ...
                         'SSB time-weighted grid are then sourced from DIFFERENT ', ...
                         'activity factors. Set activityModel=''frame'' to reconcile ', ...
                         'both onto imtAasDlFrameTimeBudget.'], ...
                        p, cons.alphaUe, cons.deltaAlphaUe);
                end
            end
        end

        % The percentile of the traffic-only CDF that each requested
        % percentile maps to when all traffic lies above the off level.
        Pon = 100 - (100 - Pout) ./ p;
        Pon(abs(Pon) < 1e-9) = 0;                                   % RT-37

        % Exact per-cell quantiles of the traffic draws plus point masses for
        % the time without traffic (RT-18, RT-32, RT-803, RT-809).
        %   'legacy': one point mass, 1 - p at the off floor.
        %   'frame' : one per sweep beam and signal bandwidth, plus idle.
        % cellRegion: 1 traffic at or above the off or sweep level, -1
        % traffic below it, 0 the off or sweep level itself, -2 idle.
        [awVals, src] = imtAasActivityMixtureQuantile(stats, Pout, p, atomLevels, atomWeights);
        awRegion = int8(ones(size(awVals)));
        awRegion(src == 0 & awVals < offFloor) = -1;
        awRegion(src > 0) = 0;
        if strcmp(activityModel, 'frame')
            awRegion(src == numel(atomWeights)) = -2;
            onMask = reshape(any(any(src == 0, 1), 2), 1, []);
        else
            onMask = Pon > 0 | p == 1;             % requested pct in "on" region
        end

        awMaps = struct( ...
            'percentiles', Pout, 'azGrid', stats.azGrid, 'elGrid', stats.elGrid, ...
            'values', awVals, ...
            'activeFraction', p, ...
            'activityModel', activityModel, ...
            'tddActivityFactor', opts.tddActivityFactor, 'networkLoadingFactor', opts.networkLoadingFactor, ...
            'onPercentileEquivalent', Pon, 'inOnRegion', onMask, 'offFloorDbm', offFloor, ...
            'cellRegion', awRegion, ...
            'offFloorUses', lower(char(opts.activityOffFloorUses)), ...
            'units', sprintf('dBm/%gMHz', params.bandwidthMHz), ...
            'note', activityModelNote(activityModel));
        if ~isempty(frameBudget)
            awMaps.frameBudget = frameBudget;
        end
        out.activityWeightedPercentileMaps = awMaps;

        % Finalise the activeFraction in metadata (no-op for the legacy
        % model, where it already equals tdd*load).
        out.metadata.activityActiveFraction = p;
        out.metadata.tddActivityFactor      = opts.tddActivityFactor;
        out.metadata.networkLoadingFactor   = opts.networkLoadingFactor;
    end

    % ---- optional per-RE EPRE-offset envelope (non-breaking) --------
    % Runs AFTER the streaming aggregator, the power self-check, and the
    % SSB sweep, on NEW output fields only. opts.epre never mutates stats /
    % percentileMaps / selfCheck / out.ssb / out.timeWeighted: the band-
    % integrated ITU baseline (78.3 dBm/100 MHz) is preserved exactly. The
    % EPRE layer surfaces only the SEPARATE per-RE worst-case density
    % envelope (the largest EIRP of one beam at the full power density, plus
    % hottestBoostDb, RT-801),
    % which is ALLOWED to exceed the band-integrated sector peak by design
    % and is deliberately EXCLUDED from the band-integrated self-check.
    if epreEnabled
        epreOffsets = imtAasEpreOffsets(opts.epre);
        epreApplyOpts = struct('percentiles', opts.percentiles, ...
            'sectorEirpDbm', params.sectorEirpDbm);
        if epreOffsets.config.includePtrs && epreOffsets.config.pdschLayers > maxLayersPerUe
            warning('runR23AasEirpCdfGrid:epreLayersMismatch', ...
                ['opts.epre.pdschLayers = %d, but no UE in this run has more than ' ...
                 '%d layer(s). Set opts.layering to the same number of layers.'], ...
                epreOffsets.config.pdschLayers, maxLayersPerUe);
        end
        if isfield(out, 'ssb') && isstruct(out.ssb) && ...
                isfield(out.ssb, 'envelope_dBm') && ~isempty(out.ssb.envelope_dBm)
            % CSI-RS-class offset rides the sweep-class envelope only.
            epreApplyOpts.sweepEnvelope_dBm = out.ssb.envelope_dBm;
        end
        % The full-density envelope, back in dBm per channel bandwidth.
        fullStats          = subbandStats;
        fullStats.binEdges = edges;
        fullStats.max_dBm  = subbandStats.max_dBm + subbandBandOff;
        epreResult = imtAasApplyEpreEnvelope(fullStats, epreOffsets, epreApplyOpts);

        epre = struct();
        epre.dmrsBoostDb             = epreResult.dmrsBoostDb;
        epre.ptrsBoostDb             = epreResult.ptrsBoostDb;
        epre.ptrsBoostOverTotalDb    = epreResult.ptrsBoostOverTotalDb;
        epre.csirsOffsetDb           = epreResult.csirsOffsetDb;
        epre.hottestBoostDb          = epreResult.hottestBoostDb;
        epre.perRePeakEnvelope_dBm   = epreResult.perRePeakEnvelope_dBm;
        epre.perRePeakPercentileMaps = epreResult.perRePeakPercentileMaps;
        epre.csirsClassEnvelope_dBm  = epreResult.csirsClassEnvelope_dBm;
        epre.notes                   = epreResult.notes;
        epre.specReference           = epreResult.specReference;
        out.epre = epre;

        out.metadata.includesEpre = true;
        out.metadata.epreConfig   = epreOffsets.config;
    else
        out.epre = [];
        out.metadata.includesEpre = false;
    end

    % ---- optional rank / MU-MIMO layering diagnostics ---------------
    % Attaches NEW output fields only. The per-draw layer expansion has
    % already reshaped stats / percentileMaps (when enabled) -- this block
    % only summarises the streaming layering aggregator. When the layer is
    % off, out.layering = [] and metadata.includesLayering = false, and
    % every existing output is byte-identical to a no-layering run.
    %
    % NOTE: with layering on, the scalar metadata.perBeamPeakEirpDbm
    % (computed pre-loop from the FIXED numUesPerSector) is no longer the
    % realized per-layer power; the realized per-layer power DISTRIBUTION is
    % surfaced in out.layering.perLayerPeakEirpDbm. The band-integrated
    % self-check (observed aggregate max <= sector peak) remains valid
    % because total power is conserved regardless of L.
    if layeringEnabled
        layering = struct();
        layering.realizedTotalLayers = struct( ...
            'min',  layAgg.totalLayersMin, ...
            'mean', layAgg.totalLayersSum / max(numMc, 1), ...
            'max',  layAgg.totalLayersMax);
        layering.realizedRankTally = struct( ...
            'rankValues', 1:numel(layAgg.rankTally), ...
            'counts',     layAgg.rankTally);
        layering.perLayerPeakEirpDbm = struct( ...
            'min',  layAgg.perLayerMin, ...
            'mean', 10 * log10(layAgg.perLayerSum_mW / max(layAgg.radSum, 1)), ...
            'max',  layAgg.perLayerMax);
        layering.radiatingLayers = struct( ...
            'min',  layAgg.radMin, ...
            'mean', layAgg.radSum / max(numMc, 1), ...
            'max',  layAgg.radMax);
        layering.spreadLayersClampedElevationFraction = ...
            layAgg.numSpreadEl / max(layAgg.numSpread, 1);
        layering.spreadLayersClampedAzimuthFraction = ...
            layAgg.numSpreadAz / max(layAgg.numSpread, 1);
        layering.clipCount     = layAgg.clipSum;
        % Draws where the UE count alone exceeded maxTotalLayers: every UE
        % kept rank 1 (no UE is dropped), so L exceeded the cap (RT-17).
        layering.ueCountExceedsMaxLayersDraws = layAgg.exceedSum;
        if layAgg.exceedSum > 0
            warning('runR23AasEirpCdfGrid:ueCountExceedsMaxLayers', ...
                ['In %d of %d draws the UE count exceeded maxTotalLayers; ' ...
                 'every UE was kept at rank 1 (L = N > maxTotalLayers).'], ...
                layAgg.exceedSum, numMc);
        end
        layering.config        = layAgg.config;
        layering.notes = ['Rank / MU-MIMO layering scenario (alternative ', ...
            'to the ITU 3-UE / rank-1 baseline). Each UE served with a rank ', ...
            'r_u; sector power split across L = sum(r_u) layers ', ...
            '(perLayer = sectorEirp - 10*log10(L), or by PRB share when ', ...
            'opts.prbWeighting is on); layers summed ', ...
            'incoherently in linear mW. Total power conserved, so the ', ...
            'band-integrated sector peak and self-check are unchanged in ', ...
            'bound; only the spatial distribution of the EIRP changes. The ', ...
            'scalar metadata.perBeamPeakEirpDbm is the FIXED-N pre-loop ', ...
            'value, NOT the realized per-layer power (see ', ...
            'perLayerPeakEirpDbm). realizedTotalLayers and ', ...
            'realizedRankTally count scheduled layers, including a UE ', ...
            'with a zero PRB share. The cap maxTotalLayers is a study ', ...
            'assumption. Statistical gNB-behaviour model, NOT a ', ...
            'normative TS 38.214 scheduling algorithm.'];
        layering.specReference = ['3GPP TS 38.214 V19.2.0 Clauses 5.1.1.1, ', ...
            '5.1.6.2, 5.2.2.5.1, 5.2.2.2.x.'];
        out.layering = layering;
        out.metadata.includesLayering = true;
        out.metadata.layeringConfig   = layAgg.config;
    else
        out.layering = [];
        out.metadata.includesLayering = false;
    end

    % ---- optional PRB / bandwidth weighting diagnostics (SENSITIVITY) -
    % Attaches NEW output fields only. The per-draw PRB weighting has already
    % reshaped stats / percentileMaps (when enabled) -- this block only
    % summarises the streaming PRB aggregator. When the layer is off,
    % out.prbWeighting = [] and metadata.includesPrbWeighting = false, and
    % every existing output is byte-identical to a no-prbWeighting run.
    %
    % NOTE: with PRB weighting on, the scalar metadata.perBeamPeakEirpDbm
    % (computed pre-loop from the FIXED numUesPerSector, equal split) is
    % NOMINAL only; the realized per-beam EIRP DISTRIBUTION is surfaced in
    % out.prbWeighting.perBeamPeakEirpDbm. The band-integrated self-check
    % (observed aggregate max <= sector peak) remains valid because total
    % power is conserved (sum of the per-beam linear power fractions == 1).
    % This is a SENSITIVITY SCENARIO that DEPARTS from the ITU equal-split
    % baseline; the equal-split ITU case remains the reference and is
    % recovered by leaving opts.prbWeighting off.
    if prbWeightingEnabled
        prbWeighting = struct();
        prbWeighting.perBeamPeakEirpDbm = struct( ...
            'min',  prbAgg.perBeamMin, ...
            'mean', 10 * log10(prbAgg.perBeamSum_mW / max(prbAgg.perBeamCount, 1)), ...
            'max',  prbAgg.perBeamMax);
        prbWeighting.participationRatio = struct( ...
            'min',  prbAgg.prMin, ...
            'mean', prbAgg.prSum / max(numMc, 1), ...
            'max',  prbAgg.prMax);
        prbWeighting.config = prbAgg.config;
        prbWeighting.notes = ['PRB / bandwidth weighting scenario ', ...
            '(SENSITIVITY ONLY -- DEPARTS FROM THE ITU M.2101 EQUAL-BANDWIDTH ', ...
            'BASELINE). Each UE gets a fractional bandwidth share f_u ', ...
            '(sum f_u = 1); at constant EPRE its band-integrated power is ', ...
            'proportional to f_u, so perBeamEirp = sectorEirp + 10*log10(f_u) ', ...
            '(divided across a UE''s layers when opts.layering is on). This ', ...
            'is NOT ITU-compliant: the ITU equal-split case (each UE = 1/N of ', ...
            'the bandwidth) remains THE reference and is recovered by leaving ', ...
            'opts.prbWeighting off; weighted results are to be presented ', ...
            'ALONGSIDE, never INSTEAD OF, the baseline. Total power is ', ...
            'conserved (sum f_u = 1), so the band-integrated sector peak and ', ...
            'self-check are unchanged in BOUND; only the SPATIAL distribution ', ...
            'of the EIRP changes. Band-integrated only: narrowband / ', ...
            'per-subband (frequency-selective occupancy) behaviour is a ', ...
            'separate item and is out of scope. The scalar ', ...
            'metadata.perBeamPeakEirpDbm is the FIXED-N equal-split nominal, ', ...
            'NOT the realized per-beam power (see perBeamPeakEirpDbm above). ', ...
            'Statistical PRB-allocation model, NOT a normative TS 38.214 ', ...
            'scheduling algorithm.'];
        prbWeighting.specReference = ['3GPP TS 38.214 V19.2.0 Clauses ', ...
            '5.1.2.2, 5.1.2.2.1 / .2 (PDSCH frequency-domain resource ', ...
            'allocation type 0 / type 1), Clause 4.1 (downlink EPRE).'];
        out.prbWeighting = prbWeighting;
        out.metadata.includesPrbWeighting = true;
        out.metadata.prbWeightingConfig   = prbAgg.config;
    else
        out.prbWeighting = [];
        out.metadata.includesPrbWeighting = false;
    end

    % ---- optional per-subband / narrowband EIRP density (SEPARATE) ---
    % Attaches NEW output fields only. The per-subband density was
    % accumulated into its OWN streaming histogram (subbandStats) inside the
    % loop; the band-integrated `stats` / percentileMaps / self-check are
    % untouched and byte-identical to a no-subband run for a fixed seed. The
    % headline delta is MEASURED from the observed per-subband peak vs the
    % nominal single-served-beam band-integrated density (overlap-immune) and
    % labelled alongside the nominal 10*log10(N). When off, out.subband = [] and
    % metadata.includesSubband = false.
    if subbandEnabled
        subbandStats.mean_lin_mW = subbandStats.sum_lin_mW ./ max(subbandStats.numMc, 1);
        subbandStats.mean_dBm    = 10 .* log10(subbandStats.mean_lin_mW);
        subPmaps = eirp_percentile_maps(subbandStats, subbandPercentiles);
        subPmaps.units = 'dBm/MHz';

        % Headline scalars. The theoretical peak density is exact. The
        % measured delta compares the OBSERVED per-subband peak density (best
        % beam at full EPRE, ~ sectorEirp - 10*log10(BW) minus a tiny
        % grid-miss) against the band-integrated density a narrowband victim
        % would see from ONE served beam at a beam center (the nominal
        % per-beam split, perBeamPeakEirpDbm - 10*log10(BW)). This reference
        % is immune to occasional two-beam overlaps inflating the observed
        % band-integrated aggregate maximum, yet still captures the real
        % (tiny, over many draws) grid-miss, so deltaMeasured ~ 10*log10(N).
        perSubbandPeak_dBmPerMHz = params.sectorEirpDbm - subbandBandOff;
        subMaxVal = max(subbandStats.max_dBm(:));
        % UE-count basis (RT-28, RT-810). With a fixed N, every draw has N
        % UEs and the nominal values are kept exactly. Otherwise the delta
        % reference uses the realized MEAN number of UEs (equal split). The
        % validity bound is the narrowest allocation of any UE in any draw.
        realizedMean = subbandUeSum / max(numMc, 1);
        realizedFixed = (subbandUeMin == numBeams) && (subbandUeMax == numBeams);
        if realizedFixed
            refBeamPeakDbm = perBeamPeakEirpDbm;
            deltaNominal_dB = 10 * log10(numBeams);
            beamBasis = 'nominal (every draw had numBeams UEs)';
        else
            refBeamPeakDbm = params.sectorEirpDbm - 10 * log10(realizedMean);
            deltaNominal_dB = 10 * log10(realizedMean);
            beamBasis = 'realized: delta uses the mean number of UEs over draws';
        end
        if ~isfinite(subMaxVal)
            deltaMeasured_dB = NaN;
        else
            bandServedBeamDensity_dBmPerMHz = refBeamPeakDbm - subbandBandOff;
            deltaMeasured_dB = subMaxVal - bandServedBeamDensity_dBmPerMHz;
        end

        subband = struct();
        subband.subbandMHz                = double(subbandMHz);
        subband.perSubbandPeak_dBmPerMHz  = perSubbandPeak_dBmPerMHz;
        subband.deltaVsBandIntegrated_dB  = deltaMeasured_dB;
        subband.deltaNominal_dB           = deltaNominal_dB;
        subband.percentileMaps            = subPmaps;
        subband.stats                     = subbandStats;
        boundMHz = subbandBwMHz * subbandMinShare;
        subband.realizedNumBeams = struct('min', subbandBeamMin, ...
            'mean', subbandBeamSum / max(numMc, 1), 'max', subbandBeamMax);
        subband.realizedNumUes = struct('min', subbandUeMin, ...
            'mean', realizedMean, 'max', subbandUeMax);
        subband.numBeamsBasis = beamBasis;
        subband.validity = struct( ...
            'subbandMHz',                   double(subbandMHz), ...
            'bandwidthMHz',                 subbandBwMHz, ...
            'numBeams',                     subbandBeamMax, ...
            'numUes',                       subbandUeMax, ...
            'smallestUeShare',              subbandMinShare, ...
            'singleBeamPerSubbandBoundMHz', boundMHz, ...
            'spansMultipleUeAllocations',   double(subbandMHz) > boundMHz + 1e-12, ...
            'note', ['single-beam worst case valid when subbandMHz <= ', ...
                     'the smallest UE allocation (bandwidthMHz x smallestUeShare); ', ...
                     'above it the sub-band spans >1 UE allocation and the ', ...
                     'result overstates the EIRP.']);
        subband.config = struct( ...
            'subbandMHz',           double(subbandMHz), ...
            'bandwidthMHz',         subbandBwMHz, ...
            'percentiles',          subbandPercentiles, ...
            'sectorEirpDbm',        params.sectorEirpDbm, ...
            'peakCompositeGainDbi', getOpt(params, 'peakGainDbi', NaN), ...
            'numBeams',             numBeams, ...
            'binEdges',             subbandEdges);
        subband.notes = ['Narrowband (per-subband) worst-case EIRP DENSITY ', ...
            '[dBm/MHz], a SEPARATE view from the band-integrated ITU result ', ...
            '(which remains THE reference and is byte-identical when this ', ...
            'layer is off). One beam per occupied sub-band at full EPRE under ', ...
            'a frequency-division assumption, so the density is ~10*log10(N) ', ...
            'above the band-integrated dBm/MHz density at a beam center. ', ...
            'Power-split-independent (depends only on beam directions; ', ...
            'unaffected by opts.prbWeighting / the opts.layering power split). ', ...
            'NOT additive with the band-integrated dBm/MHz CDF. Statistical ', ...
            'model consistent with the TS 38.214 framework, NOT a normative ', ...
            'scheduling result.'];
        subband.specReference = ['3GPP TS 38.214 V19.2.0 Clause 5.1.2.2 ', ...
            '(PDSCH frequency-domain resource allocation), Clause 5.1.2.3 ', ...
            '(PRB bundling / PRG), Clause 4.1 (downlink EPRE).'];
        out.subband = subband;
        out.metadata.includesSubband = true;
        out.metadata.subbandConfig   = subband.config;
    else
        out.subband = [];
        out.metadata.includesSubband = false;
    end

    % ---- variable per-snapshot UE-count diagnostics (default 'fixed') -
    % NEW output field only. When the model is 'fixed' (default) the loop
    % drew NOTHING extra and out.ueCount = [] (empty placeholder), so every
    % existing output is byte-identical to a no-ueCount run for a fixed seed.
    % For the variable models out.ueCount reports the realized per-snapshot
    % co-scheduled-UE count distribution (min/max/mean/tally/pmf). Total
    % sector power is conserved per snapshot regardless of the drawn count:
    % the even split / weighting falls out of numel(beams.steerAzDeg)
    % downstream, so the band-integrated sector peak and the power
    % self-check are unchanged in BOUND.
    if ueCountVariable
        ueCount = struct( ...
            'model',         ueCountModel, ...
            'nominalNumUes', numBeams, ...
            'minUes',        double(opts.minUesPerSector), ...
            'maxUes',        double(opts.maxUesPerSector), ...
            'meanUesParam',  double(opts.meanUesPerSector), ...
            'realizedMin',   ueAgg.countMin, ...
            'realizedMax',   ueAgg.countMax, ...
            'realizedMean',  ueAgg.countSum / max(ueAgg.numSnapshots, 1), ...
            'countValues',   1:double(opts.maxUesPerSector), ...
            'countTally',    ueAgg.tally, ...
            'countPmf',      ueAgg.tally / max(sum(ueAgg.tally), 1), ...
            'numSnapshots',  ueAgg.numSnapshots);
        out.ueCount = ueCount;
    else
        out.ueCount = [];
    end

    % ---- optional CSV export ----------------------------------------
    if ~isempty(opts.outputCsvPath)
        out.percentileTable = export_eirp_percentile_table( ...
            stats, opts.outputCsvPath);
    end

    % ---- optional metadata sidecar ----------------------------------
    if ~isempty(opts.outputMetadataPath)
        % out.metadata, not metadata: the optional layers add their fields
        % to it after the loop (RT-605).
        writeMetadataSidecar(out.metadata, opts.outputMetadataPath);
    end
end

% =====================================================================

function [opts, nestedParams, geom, info] = resolveInputs(args)
%RESOLVEINPUTS Normalize varargin to (flat opts, nested params, geometry).
%
%   INFO carries resolution facts the power-provenance logic needs:
%       .nestedSupplied     caller passed nested params (not built here)
%       .geomOverrideNames  geometry override field names (cellstr)
%       .bandDefaultPreset  the default geometry preset of the resolved band

    nestedParams = [];
    opts = struct();
    info = struct('nestedSupplied', false, 'geomOverrideNames', {{}}, ...
        'bandDefaultPreset', 'r23_1x3_default');

    if isempty(args)
        nestedParams = r23DefaultParams();
        geom = aasGeometryPreset('r23_1x3_default');
        return;
    end

    first = args{1};
    rest  = args(2:end);

    if isstruct(first)
        if looksLikeNestedParams(first)
            nestedParams = first;
            info.nestedSupplied = true;
        else
            opts = first;
        end
    elseif (ischar(first) || (isstring(first) && isscalar(first))) && ...
            mod(numel(args), 2) == 0
        % Pure name-value pair invocation.
        rest = args;
    else
        error('runR23AasEirpCdfGrid:badArgs', ...
            ['First argument must be a struct (flat opts or nested ' ...
             'params from r23DefaultParams) or a name/value string.']);
    end

    % ---- band option (non-breaking; default absent == 7 GHz R23) -----
    % An explicit band ('band' name-value pair or opts.band) selects the
    % band's nested defaults (imtBandDefaultParams) and the band's default
    % AAS geometry preset. When no band is given anywhere, the historical
    % r23DefaultParams / 'r23_1x3_default' path is used unchanged.
    bandKey = '';
    bandRaw = peekNameValue(rest, 'band');
    if isempty(bandRaw) && isstruct(opts) && isfield(opts, 'band') && ...
            ~isempty(opts.band)
        bandRaw = opts.band;
    end
    if ~isempty(bandRaw)
        bandKey = imtBandName(bandRaw);
    end
    explicitBandKey = bandKey;

    % Power tier (2.7 and 4.9 GHz only). Applied when this function builds the
    % nested params; checked against supplied nested params below.
    tierRaw = peekNameValue(rest, 'powerTier');
    if isempty(tierRaw) && isstruct(opts) && isfield(opts, 'powerTier') && ...
            ~isempty(opts.powerTier)
        tierRaw = opts.powerTier;
    end
    tierArgs = {};
    if ~isempty(tierRaw)
        % Tiers belong to a band: use the explicit band, else the band of
        % supplied nested params. With 7 GHz or no band the raw tier goes
        % on, and the powerTierRequiresBand checks below reject it.
        tierBand = bandKey;
        if isempty(tierBand)
            tierBand = suppliedParamsBand(nestedParams, opts, rest);
        end
        if isempty(tierBand) || strcmp(tierBand, '7ghz')
            tierArgs = {'powerTier', tierRaw};
        else
            tierArgs = {'powerTier', imtBandPowerTier(tierRaw, tierBand)};
        end
    end

    % If no nested params yet and an "environment" hint may be in the
    % name-value pairs, peek ahead so we can use the right preset.
    if isempty(nestedParams)
        env = peekNameValue(rest, 'environment');
        if isempty(env)
            % 'deployment' names the environment too (red team RT-601).
            env = peekNameValue(rest, 'deployment');
        end
        if isempty(env)
            envFromOpts = '';
            if isstruct(opts) && isfield(opts, 'environment') && ~isempty(opts.environment)
                envFromOpts = opts.environment;
            elseif isstruct(opts) && isfield(opts, 'deployment') && ~isempty(opts.deployment)
                envFromOpts = opts.deployment;
            end
            if ~isempty(bandKey)
                nestedParams = imtBandDefaultParams(bandKey, envFromOpts, tierArgs{:});
            elseif ~isempty(envFromOpts)
                nestedParams = r23DefaultParams(envFromOpts);
            else
                nestedParams = r23DefaultParams();
            end
        else
            if ~isempty(bandKey)
                nestedParams = imtBandDefaultParams(bandKey, env, tierArgs{:});
            else
                nestedParams = r23DefaultParams(env);
            end
        end
    end

    % Strip geometry-related fields out of the flat OPTS struct and
    % convert them to the name-value form the existing geometry path
    % already consumes. They are prepended to `rest` so that any explicit
    % name-value override later in the same call wins (later wins inside
    % extractGeometryNameValues). This keeps the flat-opts and name-value
    % invocation styles bit-equivalent for identical inputs.
    [optsGeomNv, opts] = extractGeometryNvFromOpts(opts);
    rest = [optsGeomNv, rest];

    % Strip geometry-related name-value pairs before storing in opts.
    [geomPresetName, geomOverrides, rest] = extractGeometryNameValues(rest);

    % Apply remaining name-value overrides over the (possibly nested) opts.
    if ~isempty(rest)
        for k = 1:2:numel(rest)
            nm = rest{k};
            if isstring(nm) && isscalar(nm)
                nm = char(nm);
            end
            if ~ischar(nm)
                error('runR23AasEirpCdfGrid:badNV', ...
                    'Name-value names must be char/string scalars.');
            end
            opts.(nm) = rest{k+1};
        end
    end

    % Nested params given as the 'params' option. Anything else in that
    % option used to be ignored, and the run used the defaults (RT-603).
    if isfield(opts, 'params')
        if ~isempty(opts.params)
            if info.nestedSupplied
                error('runR23AasEirpCdfGrid:paramsGivenTwice', ...
                    'Nested params were given twice: as the first input and as the ''params'' option.');
            end
            need = {'deployment', 'ue', 'bs', 'aas', 'sim'};
            if isstruct(opts.params) && isscalar(opts.params)
                need = need(~cellfun(@(s) isfield(opts.params, s) && ...
                    isstruct(opts.params.(s)), need));
            end
            if ~isempty(need)
                error('runR23AasEirpCdfGrid:badParams', ...
                    ['The ''params'' option must be a complete nested params struct ' ...
                     '(start from r23DefaultParams). Missing: %s.'], strjoin(need, ', '));
            end
            nestedParams = opts.params;
            info.nestedSupplied = true;
        end
        opts = rmfield(opts, 'params');
    end
    if info.nestedSupplied && isfield(nestedParams, 'sim') && isstruct(nestedParams.sim)
        % An empty sim value means the default (RT-615).
        simDefault = r23DefaultParams().sim;
        for f = fieldnames(nestedParams.sim).'
            if isempty(nestedParams.sim.(f{1})) && isfield(simDefault, f{1})
                nestedParams.sim.(f{1}) = simDefault.(f{1});
            end
        end
    end

    % Fail closed when an explicit band disagrees with supplied nested
    % params (nested params without metadata.band are 7 GHz R23 params).
    % Otherwise the band would pick the geometry while frequency, BS
    % height, and provenance came from the other band.
    nestedBand = '7ghz';
    if isstruct(nestedParams) && isfield(nestedParams, 'metadata') && ...
            isstruct(nestedParams.metadata) && isfield(nestedParams.metadata, 'band') && ...
            ~isempty(nestedParams.metadata.band)
        nestedBand = imtBandName(nestedParams.metadata.band);
    end
    if info.nestedSupplied && ~isempty(explicitBandKey) && ...
            ~strcmp(explicitBandKey, nestedBand)
        error('runR23AasEirpCdfGrid:bandParamsMismatch', ...
            ['Explicit band ''%s'' disagrees with the supplied nested ' ...
             'params (band ''%s''). Build the nested params for the same ' ...
             'band (imtBandDefaultParams / r23ScenarioPreset) or drop ' ...
             'the band option.'], explicitBandKey, nestedBand);
    end
    if ~isempty(tierArgs)
        if strcmp(nestedBand, '7ghz')
            error('runR23AasEirpCdfGrid:powerTierRequiresBand', ...
                '''powerTier'' applies only to bands ''2p7ghz'' and ''4p9ghz''.');
        end
        if info.nestedSupplied
            nestedTier = imtBandPowerTier('', nestedBand);
            if isfield(nestedParams.metadata, 'powerTier') && ...
                    ~isempty(nestedParams.metadata.powerTier)
                nestedTier = imtBandPowerTier(nestedParams.metadata.powerTier, nestedBand);
            end
            if ~strcmp(nestedTier, tierArgs{2})
                error('runR23AasEirpCdfGrid:powerTierParamsMismatch', ...
                    ['powerTier ''%s'' disagrees with the supplied nested ' ...
                     'params (tier ''%s''). Build the nested params with ' ...
                     'the same tier.'], tierArgs{2}, nestedTier);
            end
        end
    end

    % Band carried by nested params (imtBandDefaultParams /
    % r23ScenarioPreset 2.7 GHz presets) when no explicit band was given.
    if isempty(bandKey) && isstruct(nestedParams) && ...
            isfield(nestedParams, 'metadata') && isstruct(nestedParams.metadata) && ...
            isfield(nestedParams.metadata, 'band') && ~isempty(nestedParams.metadata.band)
        bandKey = imtBandName(nestedParams.metadata.band);
    end

    if strcmp(bandKey, '2p7ghz')
        info.bandDefaultPreset = 'itu_2p7ghz_4x8';
    elseif strcmp(bandKey, '4p9ghz')
        info.bandDefaultPreset = 'itu_4p9ghz_4x8';
    end
    if isempty(geomPresetName)
        geomPresetName = info.bandDefaultPreset;
    end
    geomOverrideArgs = structToNameValueCell(geomOverrides);
    geom = aasGeometryPreset(geomPresetName, geomOverrideArgs{:});
    if isempty(bandKey) && any(strcmp(geom.presetName, {'itu_2p7ghz_4x8', 'itu_4p9ghz_4x8'}))
        % Without its band, the run would use this panel and power under
        % 7 GHz labels, frequency, and heights (red team RT-305).
        error('runR23AasEirpCdfGrid:presetRequiresBand', ...
            ['aasGeometryPreset ''%s'' needs its band. Add band = ''%s''; the ' ...
             'band selects this preset by default.'], geom.presetName, ...
            geom.presetName(5:10));
    end
    if any(strcmp(bandKey, {'2p7ghz', '4p9ghz'})) && ...
            ~any(strcmp(geom.presetName, {info.bandDefaultPreset, 'custom'}))
        % A tier set by name, or a non-default tier carried by nested
        % params, would be dropped silently: another preset doesn't use it.
        % (A custom preset has no power of its own, so it uses the tier.)
        carriedTier = imtBandPowerTier(getFieldOr( ...
            nestedParams.metadata, 'powerTier', ''), bandKey);
        if ~isempty(tierArgs) || ~strcmp(carriedTier, imtBandPowerTier('', bandKey))
            error('runR23AasEirpCdfGrid:tierPresetConflict', ...
                ['powerTier ''%s'' applies only to aasGeometryPreset ' ...
                 '''%s'', not to ''%s''. Drop the tier or the preset; to ' ...
                 'set the power of another preset, use sectorEirpDbm.'], ...
                carriedTier, info.bandDefaultPreset, geom.presetName);
        end
    end
    if isstruct(geomOverrides)
        info.geomOverrideNames = fieldnames(geomOverrides).';
    end

    % Flat names that look like run inputs but are nested-params fields:
    % the runner never reads them, so say so instead of ignoring silently.
    ignoredNames = {'bandwidthMHz', 'channelBandwidth_MHz', 'frequencyMHz', ...
        'frequency_MHz', 'bsHeight_m', 'cellRadius_m'};

    % Unknown flat option names fail closed (red team RT-16): a misspelled
    % name used to be ignored silently, so the run reported results for
    % the defaults under the caller's scenario label.
    checkOptionNames(opts, [knownFlatOptionNames(), ignoredNames], ...
        'runR23AasEirpCdfGrid');
    present = ignoredNames(isfield(opts, ignoredNames));
    if ~isempty(present)
        warning('runR23AasEirpCdfGrid:ignoredFlatOption', ...
            ['Flat option(s) %s are not read by runR23AasEirpCdfGrid and ' ...
             'are ignored. Set them on the nested params ' ...
             '(r23DefaultParams / imtBandDefaultParams / r23ScenarioPreset).'], ...
            strjoin(present, ', '));
    end

    % Record the resolved band on opts ONLY when a band was resolved, so
    % the historical (band-absent) opts / metadata field sets are unchanged.
    if ~isempty(bandKey)
        opts.band = bandKey;
    end
end

function [geomNv, opts] = extractGeometryNvFromOpts(opts)
%EXTRACTGEOMETRYNVFROMOPTS Strip geometry-related fields out of flat opts.
%
%   [GEOMNV, OPTS] = extractGeometryNvFromOpts(OPTS)
%
%   Pulls the AAS geometry preset name and per-field geometry overrides
%   out of the flat OPTS struct, returns them as a {name, value, ...}
%   cell array in canonical order (aasGeometryPreset first), and removes
%   them from OPTS. The cell array is fed into the same
%   extractGeometryNameValues path used for the name-value invocation,
%   so both invocation styles reach identical internal geometry state.
    geomNv = {};
    if ~isstruct(opts)
        return;
    end

    geomFieldNames = { ...
        'aasGeometryPreset', ...
        'arrayRows', 'arrayCols', ...
        'subarrayElementRows', 'subarrayElementCols', ...
        'subarrayElementVerticalSpacingLambda', ...
        'radiatingSubarrayHorizontalSpacingLambda', ...
        'radiatingSubarrayVerticalSpacingLambda', ...
        'subarrayDowntiltDeg', 'mechanicalDowntiltDeg', ...
        'elementGainDbi', ...
        'sectorEirpDbm', 'conductedPowerDbm'};

    for k = 1:numel(geomFieldNames)
        fld = geomFieldNames{k};
        if isfield(opts, fld)
            geomNv{end+1} = fld;          %#ok<AGROW>
            geomNv{end+1} = opts.(fld);   %#ok<AGROW>
            opts = rmfield(opts, fld);
        end
    end
end

function [presetName, overrides, restOut] = extractGeometryNameValues(rest)
%EXTRACTGEOMETRYNAMEVALUES Strip geometry NV pairs out of generic rest.
    presetName = '';
    overrides  = struct();
    keep       = true(1, numel(rest));

    geomFieldNames = { ...
        'arrayRows', 'arrayCols', ...
        'subarrayElementRows', 'subarrayElementCols', ...
        'subarrayElementVerticalSpacingLambda', ...
        'radiatingSubarrayHorizontalSpacingLambda', ...
        'radiatingSubarrayVerticalSpacingLambda', ...
        'subarrayDowntiltDeg', 'mechanicalDowntiltDeg', ...
        'elementGainDbi', ...
        'sectorEirpDbm', 'conductedPowerDbm'};

    for k = 1:2:numel(rest)-1
        nm = rest{k};
        if isstring(nm) && isscalar(nm)
            nm = char(nm);
        end
        if ~ischar(nm)
            continue;
        end
        if strcmpi(nm, 'aasGeometryPreset')
            v = rest{k+1};
            if isstring(v) && isscalar(v)
                v = char(v);
            end
            if isempty(v)
                v = '';                      % the default preset (RT-615)
            end
            if ~ischar(v)
                error('runR23AasEirpCdfGrid:badGeometryPreset', ...
                    'aasGeometryPreset must be a char/string scalar.');
            end
            presetName = v;
            keep(k)   = false;
            keep(k+1) = false;
        else
            for f = 1:numel(geomFieldNames)
                if strcmp(nm, geomFieldNames{f})
                    % An empty value means the default (RT-615).
                    if ~isempty(rest{k+1})
                        overrides.(geomFieldNames{f}) = rest{k+1};
                    elseif isfield(overrides, geomFieldNames{f})
                        overrides = rmfield(overrides, geomFieldNames{f});
                    end
                    keep(k)   = false;
                    keep(k+1) = false;
                    break;
                end
            end
        end
    end

    restOut = rest(keep);
end

function args = structToNameValueCell(s)
%STRUCTTONAMEVALUECELL Flatten a struct into a {name, value, ...} cell.
    if ~isstruct(s)
        args = {};
        return;
    end
    flds = fieldnames(s);
    args = cell(1, 2 * numel(flds));
    for k = 1:numel(flds)
        args{2*k-1} = flds{k};
        args{2*k}   = s.(flds{k});
    end
end

function [nestedParams, powerSource] = applyGeometryPresetToNested(nestedParams, geom, info)
%APPLYGEOMETRYPRESETTONESTED Push resolved geometry into nestedParams.aas/bs.
%
%   Only writes fields that the geometry preset has resolved. The nested
%   params struct is the single source of truth; downstream conversion
%   (r23ToImtAasParams) reads it.
%
%   Sector EIRP / conducted power precedence:
%     1. A sectorEirpDbm / conductedPowerDbm GEOMETRY OVERRIDE wins, each
%        for its own quantity.
%     2. When the preset is the band's default preset, or a custom preset
%        without power, the nested params are authoritative for power (they already carry the band default,
%        a power tier, or a caller edit such as a r23ScenarioPreset
%        maxEirpPerSector_dBm override). For every default construction
%        the nested and preset values are identical, so default runs are
%        unchanged.
%        An EIRP that metadata.eirpIsExplicit marks as set by the caller
%        wins over any preset too.
%     3. Otherwise (a non-default preset, e.g. ctia_7ghz_1x6), the preset's
%        own power applies. Preset tables state it over 100 MHz; in a 7 GHz
%        run at another channel width, it keeps its dBm/MHz.
%   POWERSOURCE reports which rule set the sector EIRP.

    powerSource = 'bandDefault';
    if nargin < 3 || ~isstruct(info)
        info = struct('geomOverrideNames', {{}}, ...
            'bandDefaultPreset', 'r23_1x3_default');
    end
    if ~isstruct(nestedParams) || ~isfield(nestedParams, 'aas') || ...
            ~isstruct(nestedParams.aas)
        return;
    end

    checkNestedGeometry(nestedParams, geom);

    a = nestedParams.aas;

    a.numRows                                    = double(geom.arrayRows);
    a.numColumns                                 = double(geom.arrayCols);
    a.numElementRowsInSubarray                   = double(geom.subarrayElementRows);
    a.verticalElementSeparationInSubarray_lambda = double(geom.subarrayElementVerticalSpacingLambda);
    a.horizontalSpacing_lambda                   = double(geom.radiatingSubarrayHorizontalSpacingLambda);
    a.verticalSubarraySpacing_lambda             = double(geom.radiatingSubarrayVerticalSpacingLambda);
    a.subarrayDowntilt_deg                       = double(geom.subarrayDowntiltDeg);
    a.mechanicalDowntilt_deg                     = double(geom.mechanicalDowntiltDeg);
    a.elementGain_dBi                            = double(geom.elementGainDbi);
    a.aasGeometryPreset                          = geom.presetName;

    nestedParams.aas = a;

    % peakGain_dBi is metadata only (EIRP grids are renormalized to the
    % actual composite-gain peak inside imtAasEirpGrid), so it is left
    % alone here. The calculated antenna gain is surfaced via
    % out.metadata.aasGeometry.calculatedAntennaGainDbi.
    if isfield(nestedParams, 'bs') && isstruct(nestedParams.bs)
        b = nestedParams.bs;
        ovr = info.geomOverrideNames;
        isDefaultPreset = strcmp(geom.presetName, info.bandDefaultPreset);
        hasGeomEirp = isfield(geom, 'sectorEirpDbm') && ~isempty(geom.sectorEirpDbm) && ...
            isfinite(geom.sectorEirpDbm);
        hasGeomCond = isfield(geom, 'conductedPowerDbm') && ~isempty(geom.conductedPowerDbm) && ...
            isfinite(geom.conductedPowerDbm);
        eirpOverridden = any(strcmp(ovr, 'sectorEirpDbm'));
        condOverridden = any(strcmp(ovr, 'conductedPowerDbm'));

        % The preset has its own power unless it is the band's default or a
        % custom preset without power; then the nested params carry it (the
        % band default, a tier, or a caller edit).
        explicitEirp = isfield(nestedParams, 'metadata') && ...
            isequal(getFieldOr(nestedParams.metadata, 'eirpIsExplicit', false), true);
        usesNestedPower = isDefaultPreset || ~hasGeomEirp || explicitEirp;

        if eirpOverridden
            powerSource = 'geometryOverride';
            if hasGeomEirp, b.maxEirpPerSector_dBm = double(geom.sectorEirpDbm); end
            if hasGeomCond, b.conductedPower_dBm   = double(geom.conductedPowerDbm); end
        elseif usesNestedPower
            [b, nestedParams, powerSource] = resolveNestedPower(b, nestedParams, geom);
            if explicitEirp && ~isDefaultPreset
                powerSource = 'nestedOverride';
            end
        else
            powerSource = 'preset';
            if hasGeomEirp, b.maxEirpPerSector_dBm = double(geom.sectorEirpDbm); end
            if hasGeomCond, b.conductedPower_dBm   = double(geom.conductedPowerDbm); end
            if is7GhzParams(nestedParams) && isfield(b, 'channelBandwidth_MHz') && ...
                    ~isequal(double(b.channelBandwidth_MHz), 100)
                at100 = nestedParams;
                at100.bs = b;
                at100.metadata.tierEirpBandwidth_MHz = 100;
                scaled = imtBandSetChannelBandwidth(at100, b.channelBandwidth_MHz);
                b = scaled.bs;
            end
        end
        % A conducted-power override changes conducted power only.
        if condOverridden && hasGeomCond
            b.conductedPower_dBm = double(geom.conductedPowerDbm);
        end
        nestedParams.bs = b;
    end
end

function [b, nestedParams, powerSource] = resolveNestedPower(b, nestedParams, geom)
%RESOLVENESTEDPOWER Sector EIRP and conducted power from the nested params.
%
%   Compares the nested power with the default of the same band, environment,
%   tier, and channel width (red team RT-302):
%     - The default power is a density. When only the channel width was
%       changed, the EIRP follows it (RT-303; 7 GHz since 2026-12-31).
%     - Any other difference is a caller edit ('nestedOverride'). Conducted
%       power follows an edited EIRP unless it was edited too.
    powerSource = 'bandDefault';
    if ~isfield(b, 'maxEirpPerSector_dBm') || isempty(b.maxEirpPerSector_dBm)
        return
    end
    same = @(x, y) abs(double(x) - double(y)) <= 1e-9;
    ref = nestedBandDefault(nestedParams);
    if isempty(ref)
        if isfield(geom, 'sectorEirpDbm') && ~isempty(geom.sectorEirpDbm) && ...
                ~same(b.maxEirpPerSector_dBm, geom.sectorEirpDbm)
            powerSource = 'nestedOverride';
        end
        return
    end
    hasCond = isfield(b, 'conductedPower_dBm') && ~isempty(b.conductedPower_dBm);
    condUnchanged = hasCond && same(b.conductedPower_dBm, ref.bs.conductedPower_dBm);

    md = struct();
    if isfield(nestedParams, 'metadata') && isstruct(nestedParams.metadata)
        md = nestedParams.metadata;
    end
    isTierBand = isfield(ref.metadata, 'band') && ...
        any(strcmp(ref.metadata.band, {'2p7ghz', '4p9ghz'}));
    if isfield(b, 'channelBandwidth_MHz')
        % REF at the width that the EIRP was built for, and at the run's width.
        builtFor = double(getFieldOr(md, 'tierEirpBandwidth_MHz', 100));
        refBuilt = ref;
        if ~same(builtFor, 100), refBuilt = imtBandSetChannelBandwidth(ref, builtFor); end
        if ~isequal(double(b.channelBandwidth_MHz), 100)
            ref = imtBandSetChannelBandwidth(ref, b.channelBandwidth_MHz);
        end
        condUnchanged = hasCond && (same(b.conductedPower_dBm, ref.bs.conductedPower_dBm) || ...
            same(b.conductedPower_dBm, refBuilt.bs.conductedPower_dBm));
        explicit = logical(getFieldOr(md, 'eirpIsExplicit', false));
        if ~same(b.channelBandwidth_MHz, builtFor) && ~explicit && ...
                same(b.maxEirpPerSector_dBm, refBuilt.bs.maxEirpPerSector_dBm)
            b.maxEirpPerSector_dBm = ref.bs.maxEirpPerSector_dBm;
            nestedParams.metadata.tierEirpBandwidth_MHz = double(b.channelBandwidth_MHz);
            if condUnchanged
                b.conductedPower_dBm = ref.bs.conductedPower_dBm;
                nestedParams.aas.conductedPowerPerSubarrayBeforeOhmic_dBm = ...
                    ref.aas.conductedPowerPerSubarrayBeforeOhmic_dBm;
            end
        end
    end
    if ~same(b.maxEirpPerSector_dBm, ref.bs.maxEirpPerSector_dBm)
        powerSource = 'nestedOverride';
        if condUnchanged && isfield(b, 'peakGain_dBi')
            b.conductedPower_dBm = double(b.maxEirpPerSector_dBm) - double(b.peakGain_dBi);
        end
    end
    % Conducted power is EIRP minus the gain of the array that runs. For the
    % band's own panel that is the value above.
    if isTierBand && condUnchanged && isfield(b, 'peakGain_dBi') && ...
            abs(double(geom.calculatedAntennaGainDbi) - double(b.peakGain_dBi)) > 1e-6
        b.conductedPower_dBm = double(b.maxEirpPerSector_dBm) - ...
            double(geom.calculatedAntennaGainDbi);
    end
end

function tf = is7GhzParams(nestedParams)
%IS7GHZPARAMS True for nested params of the 7 GHz band (or with no band).
    tf = ~isfield(nestedParams, 'metadata') || ...
        ~isfield(nestedParams.metadata, 'band') || ...
        isempty(nestedParams.metadata.band) || ...
        strcmp(imtBandName(nestedParams.metadata.band), '7ghz');
end

function checkNestedGeometry(nestedParams, geom)
%CHECKNESTEDGEOMETRY Error when an edited nested antenna field would be dropped.
%   The geometry preset sets these fields, so an edit to the nested params
%   used to vanish without a message (red team RT-310). A value that equals
%   the band default or the resolved geometry is fine.
    ref = nestedBandDefault(nestedParams);
    if isempty(ref)
        return
    end
    map = {'numRows', 'arrayRows'; ...
           'numColumns', 'arrayCols'; ...
           'numElementRowsInSubarray', 'subarrayElementRows'; ...
           'verticalElementSeparationInSubarray_lambda', 'subarrayElementVerticalSpacingLambda'; ...
           'horizontalSpacing_lambda', 'radiatingSubarrayHorizontalSpacingLambda'; ...
           'verticalSubarraySpacing_lambda', 'radiatingSubarrayVerticalSpacingLambda'; ...
           'subarrayDowntilt_deg', 'subarrayDowntiltDeg'; ...
           'mechanicalDowntilt_deg', 'mechanicalDowntiltDeg'; ...
           'elementGain_dBi', 'elementGainDbi'};
    for i = 1:size(map, 1)
        f = map{i, 1};
        if ~isfield(nestedParams.aas, f) || isempty(nestedParams.aas.(f))
            continue
        end
        v = double(nestedParams.aas.(f));
        if ~isequal(v, double(ref.aas.(f))) && ~isequal(v, double(geom.(map{i, 2})))
            error('runR23AasEirpCdfGrid:nestedGeometryIgnored', ...
                ['params.aas.%s = %s would be replaced by the geometry preset ' ...
                 '''%s'' (%g). Pass ''%s'' as an option instead. If the params ' ...
                 'come from an earlier run, repeat its geometry options ' ...
                 '(aasGeometryPreset ''%s'').'], f, mat2str(v), geom.presetName, ...
                double(geom.(map{i, 2})), map{i, 2}, ...
                char(getFieldOr(nestedParams.aas, 'aasGeometryPreset', geom.presetName)));
        end
    end
end

function txt = withPowerNote(txt, powerSource, presetName, params)
%WITHPOWERNOTE Say in the source text when its power isn't the one used (RT-306).
    switch powerSource
        case {'nestedOverride', 'geometryOverride', 'flatOverride'}
            how = 'power overridden';
        case 'preset'
            how = ['power set by geometry preset ' presetName];
        otherwise
            return
    end
    txt = sprintf('%s [%s: %.4g dBm / %g MHz sector EIRP]', char(txt), how, ...
        params.sectorEirpDbm, params.bandwidthMHz);
end

function ref = nestedBandDefault(nestedParams)
%NESTEDBANDDEFAULT Default nested params for the same band / environment /
%   power tier as NESTEDPARAMS, or [] when they can't be rebuilt.
    ref = [];
    try
        band = '7ghz';
        tierArgs = {};
        md = struct();
        if isfield(nestedParams, 'metadata') && isstruct(nestedParams.metadata)
            md = nestedParams.metadata;
        end
        if isfield(md, 'band') && ~isempty(md.band)
            band = imtBandName(md.band);
        end
        if ~strcmp(band, '7ghz') && isfield(md, 'powerTier') && ~isempty(md.powerTier)
            tierArgs = {'powerTier', md.powerTier};
        end
        ref = imtBandDefaultParams(band, nestedParams.deployment.environment, tierArgs{:});
    catch
        ref = [];
    end
end

function band = suppliedParamsBand(nestedParams, opts, rest)
%SUPPLIEDPARAMSBAND Band of nested params given directly or as 'params',
%   or '' when none are given or they carry no band.
    band = '';
    p = nestedParams;
    if isempty(p) && isstruct(opts) && isfield(opts, 'params')
        p = opts.params;
    end
    if isempty(p)
        p = peekNameValue(rest, 'params');
    end
    if isstruct(p) && isfield(p, 'metadata') && isstruct(p.metadata) && ...
            isfield(p.metadata, 'band') && ~isempty(p.metadata.band)
        band = imtBandName(p.metadata.band);
    end
end

function tf = looksLikeNestedParams(s)
    tf = isstruct(s) && ...
         (isfield(s, 'aas') && isstruct(s.aas)) && ...
         (isfield(s, 'bs')  && isstruct(s.bs))  && ...
         (isfield(s, 'ue')  && isstruct(s.ue));
end

function v = peekNameValue(rest, name)
%PEEKNAMEVALUE Value of NAME. The last of a repeated name wins, as for the
%   other options (RT-612).
    v = '';
    for k = 1:2:numel(rest)-1
        nm = rest{k};
        if isstring(nm) && isscalar(nm)
            nm = char(nm);
        end
        if ischar(nm) && strcmpi(nm, name)
            v = rest{k+1};
        end
    end
end

function dep = environmentToDeployment(env)
    if isstring(env) && isscalar(env)
        env = char(env);
    end
    switch lower(env)
        case {'urban', 'macrourban'}
            dep = 'macroUrban';
        case {'suburban', 'macrosuburban'}
            dep = 'macroSuburban';
        case {'micro', 'microurban'}
            dep = 'microUrban';
        case {'microsuburban'}
            dep = 'microSuburban';
        otherwise
            dep = char(env);
    end
end

function validateNumUes(N)
    if ~(isnumeric(N) && isscalar(N) && isfinite(N) && N >= 1 && ...
            N == floor(N))
        error('runR23AasEirpCdfGrid:badNumUesPerSector', ...
            'numUesPerSector must be a positive integer.');
    end
end

function validateNumMc(N)
    if ~(isnumeric(N) && isscalar(N) && isfinite(N) && N >= 1 && ...
            N == floor(N))
        error('runR23AasEirpCdfGrid:badNumMc', ...
            'numMc / numSnapshots must be a positive integer.');
    end
end

function validateMcChunkSize(N)
    if ~(isnumeric(N) && isreal(N) && isscalar(N) && isfinite(N) && ...
            N >= 1 && N == floor(N))
        error('runR23AasEirpCdfGrid:badMcChunkSize', ...
            'mcChunkSize must be a positive integer.');
    end
end

function validateUeCountModelParams(opts)
%VALIDATEUECOUNTMODELPARAMS Validate the variable UE-count bounds.
%   Only invoked when opts.ueCountModel is not 'fixed'. minUesPerSector and
%   maxUesPerSector must be positive integers with maxUesPerSector >=
%   minUesPerSector; meanUesPerSector (the Poisson lambda) must be a finite
%   scalar > 0. The 'fixed' model never consults these fields.
    mn = opts.minUesPerSector;
    mx = opts.maxUesPerSector;
    mu = opts.meanUesPerSector;
    if ~(isnumeric(mn) && isscalar(mn) && isfinite(mn) && mn >= 1 && mn == floor(mn))
        error('runR23AasEirpCdfGrid:badMinUesPerSector', ...
            ['minUesPerSector must be a positive integer (>= 1) when ', ...
             'ueCountModel is not ''fixed''.']);
    end
    if ~(isnumeric(mx) && isscalar(mx) && isfinite(mx) && mx == floor(mx) && mx >= mn)
        error('runR23AasEirpCdfGrid:badMaxUesPerSector', ...
            ['maxUesPerSector must be an integer >= minUesPerSector when ', ...
             'ueCountModel is not ''fixed''.']);
    end
    % exp(-mean) underflows above about 745, and the sampler saturates (RT-708).
    if ~(isnumeric(mu) && isscalar(mu) && isfinite(mu) && mu > 0 && mu <= 700)
        error('runR23AasEirpCdfGrid:badMeanUesPerSector', ...
            ['meanUesPerSector must be a finite scalar > 0 and <= 700 when ', ...
             'ueCountModel is not ''fixed''.']);
    end
end

function s = seededRngState(seed)
%SEEDEDRNGSTATE Random state for SEED, without changing the global stream.
    caller = rng;
    rng(mod(floor(seed), 2^32), 'twister');
    s = rng;
    rng(caller);
end

function [y, state] = drawFromStream(state, f)
%DRAWFROMSTREAM Run F with its own random state, then go back to the main one.
    main = rng;
    rng(state);
    y = f();
    state = rng;
    rng(main);
end

function k = poissonSampleBaseMatlab(lambda)
%POISSONSAMPLEBASEMATLAB Draw one Poisson(lambda) sample using base MATLAB.
%   Knuth's multiplicative algorithm (rand-based), so NO Statistics Toolbox
%   (poissrnd) is required. Consumes a variable number of rand() draws.
    L = exp(-double(lambda));
    k = 0;
    p = 1;
    while true
        k = k + 1;
        p = p * rand;
        if p <= L
            break;
        end
    end
    k = k - 1;
end

function validateActivityFactor(v, name)
%VALIDATEACTIVITYFACTOR Require a finite scalar in (0,1] for the activity-
%   weighted CDF probability factors. Only invoked when
%   opts.activityWeightedCdf is true.
    if ~(isnumeric(v) && isscalar(v) && isfinite(v) && v > 0 && v <= 1)
        error('runR23AasEirpCdfGrid:badActivityFactor', ...
            '%s must be a finite scalar in (0, 1] when activityWeightedCdf is true.', name);
    end
end

function m = validateActivityModel(m)
%VALIDATEACTIVITYMODEL Read + validate opts.activityModel.
%   Default 'legacy' (resolved upstream). Allowed (case-insensitive):
%   'legacy' (standalone p = tdd*load) and 'frame' (TS 38.214 frame budget
%   alphaUe + per-cell SSB sweep off floor). Errors with id
%   'runR23AasEirpCdfGrid:invalidActivityModel'.
    if isstring(m) && isscalar(m)
        m = char(m);
    end
    if ~ischar(m)
        error('runR23AasEirpCdfGrid:invalidActivityModel', ...
            'opts.activityModel must be a char/string scalar (''legacy'' or ''frame'').');
    end
    m = lower(m);
    switch m
        case {'legacy', 'frame'}
            % ok
        otherwise
            error('runR23AasEirpCdfGrid:invalidActivityModel', ...
                'opts.activityModel must be ''legacy'' or ''frame'' (got ''%s'').', m);
    end
end

function u = validateActivityOffFloorUses(u)
%VALIDATEACTIVITYOFFFLOORUSES Read + validate opts.activityOffFloorUses.
%   Default 'perBeam' (one level per sweep beam). Also allowed
%   (case-insensitive): 'timeAvg' (one level, the per-cell mean over the
%   beams) and 'envelope' (one level, the per-cell largest). Only consulted by the 'frame' activity model. Errors with id
%   'runR23AasEirpCdfGrid:invalidActivityOffFloorUses'.
    if isstring(u) && isscalar(u)
        u = char(u);
    end
    if ~ischar(u)
        error('runR23AasEirpCdfGrid:invalidActivityOffFloorUses', ...
            'opts.activityOffFloorUses must be ''perBeam'', ''timeAvg'', or ''envelope''.');
    end
    if strcmpi(u, 'perbeam')
        u = 'perBeam';
    elseif strcmpi(u, 'timeavg')
        u = 'timeAvg';
    elseif strcmpi(u, 'envelope')
        u = 'envelope';
    else
        error('runR23AasEirpCdfGrid:invalidActivityOffFloorUses', ...
            ['opts.activityOffFloorUses must be ''perBeam'', ''timeAvg'', or ' ...
             '''envelope'' (got ''%s'').'], u);
    end
end

function [level, levels, weights] = sweepAtoms(ssb, budget, uses)
%SWEEPATOMS Point masses of the SSB sweep for the 'frame' activity model.
%   'perBeam' gives one point mass per beam and per distinct signal
%   bandwidth: the sweep radiates one beam at a time, so a direction sees
%   the beam that points at it for 1/L of the sweep time, not the average
%   all the time (RT-803). 'timeAvg' and 'envelope' put the whole sweep time
%   at one level. LEVEL is the single level that cellRegion compares with.
    cls = budget.sweepClasses;
    if isempty(cls)
        level = ssb.timeAvg_dBm; levels = {}; weights = [];
        return;
    end
    level = ssb.timeAvg_dBm + 10 * log10(budget.alphaSweepPower / budget.alphaSweep);
    switch lower(uses)
        case 'timeavg'
            levels = {level}; weights = budget.alphaSweep;
        case 'envelope'
            level  = ssb.envelope_dBm + 10 * log10(budget.sweepPeakPowerFraction);
            levels = {level}; weights = budget.alphaSweep;
        otherwise
            % Signals of the same bandwidth share a level.
            [f, ~, k] = unique([cls.powerFraction]);
            a = accumarray(k(:), [cls.alpha].').';
            L = size(ssb.perBeamEirpDbm, 3);
            levels = cell(1, L * numel(f)); weights = zeros(1, L * numel(f));
            for i = 1:numel(f)
                for b = 1:L
                    n = (i - 1) * L + b;
                    levels{n}  = ssb.perBeamEirpDbm(:, :, b) + 10 * log10(f(i));
                    weights(n) = a(i) / L;
                end
            end
    end
end

function [numUes, minShare, maxLayers] = ueSharesOfDraw(beams, sectorEirpDbm)
%UESHARESOFDRAW UE count, smallest share of the channel, and most layers per UE.
    n  = numel(beams.steerAzDeg);
    ue = (1:n).';
    if isfield(beams, 'layerUeIndex') && numel(beams.layerUeIndex) == n
        [~, ~, ue] = unique(beams.layerUeIndex(:));
    end
    layers = accumarray(ue(:), 1);
    numUes = numel(layers);
    maxLayers = max(layers);
    if isfield(beams, 'perBeamPeakEirpDbm') && ~isempty(beams.perBeamPeakEirpDbm)
        % Constant power density: a UE's share of the power is its share of
        % the channel.
        minShare = min(accumarray(ue(:), 10.^((beams.perBeamPeakEirpDbm(:) - sectorEirpDbm) / 10)));
    else
        minShare = 1 / numUes;
    end
end

function n = resolveSweepBeamCount(out, opts)
%RESOLVESWEEPBEAMCOUNT Sweep beam count for the frame budget ssb.L default.
%   Prefers the realised out.ssb.numBeams (when the SSB sweep ran);
%   otherwise mirrors the imtAasSsbOption defaults (coarseConf [3 3 2] -> 8,
%   or an explicit azPointsDeg list) so the frame budget matches the sweep
%   that imtAasSsbOption would build.
    n = 8;   % sum([3 3 2]) -- imtAasSsbOption default coarseConf
    if isfield(out, 'ssb') && isstruct(out.ssb) && isfield(out.ssb, 'numBeams') && ...
            ~isempty(out.ssb.numBeams)
        n = double(out.ssb.numBeams);
        return;
    end
    if isstruct(opts.ssb)
        if isfield(opts.ssb, 'coarseConf') && ~isempty(opts.ssb.coarseConf)
            n = sum(double(opts.ssb.coarseConf(:)));
        elseif isfield(opts.ssb, 'azPointsDeg') && ~isempty(opts.ssb.azPointsDeg)
            n = numel(opts.ssb.azPointsDeg);
        end
    end
end

function frameCfg = resolveActivityFrameCfg(opts, numUes, sweepBeamCount)
%RESOLVEACTIVITYFRAMECFG Build the imtAasDlFrameTimeBudget cfg for the
%   'frame' activity model. Uses opts.ssb.timeBudget.frame when present
%   (so the CDF view, the SSB time-weighted grid, and this share the SAME
%   frame); otherwise a default frame. The sweep beam count and per-UE
%   count default into the frame cfg using the SAME defaults
%   imtAasTimeWeightedGrid applies (frame.ssb.L <- sweep beam count,
%   frame.csirsUe.numUes <- numUesPerSector).
    frameCfg = struct();
    if isstruct(opts.ssb) && isfield(opts.ssb, 'timeBudget') && ...
            isstruct(opts.ssb.timeBudget) && isfield(opts.ssb.timeBudget, 'frame') && ...
            isstruct(opts.ssb.timeBudget.frame)
        frameCfg = opts.ssb.timeBudget.frame;
    end
    if ~isfield(frameCfg, 'ssb') || ~isstruct(frameCfg.ssb)
        frameCfg.ssb = struct();
    end
    if ~isfield(frameCfg.ssb, 'L') || isempty(frameCfg.ssb.L)
        frameCfg.ssb.L = sweepBeamCount;
    end
    if ~isfield(frameCfg, 'csirsUe') || ~isstruct(frameCfg.csirsUe)
        frameCfg.csirsUe = struct();
    end
    if ~isfield(frameCfg.csirsUe, 'numUes') || isempty(frameCfg.csirsUe.numUes)
        frameCfg.csirsUe.numUes = numUes;
    end
end

function s = activityModelNote(model)
%ACTIVITYMODELNOTE Human-readable note describing the activity CDF model.
    if strcmp(model, 'frame')
        s = ['Frame-budget activity model: three-part mixture from ', ...
             'imtAasDlFrameTimeBudget (TS 38.214 symbol counting): ', ...
             'F(x) = alphaIdle*1[x >= idle floor] + alphaSweep*(sweep ', ...
             'levels) + alphaUe*F_on(traffic). By default the sweep has one level ', ...
             'per beam and signal bandwidth. Its linear mean equals ', ...
             'timeWeighted.avg_dBm when the idle floor is -Inf (not with ', ...
             'activityOffFloorUses = ''envelope''). NOT a flat ', ...
             'dB shift.'];
    else
        s = ['Probability-of-transmission activity model (p = tdd*load); ', ...
             'full peak EIRP a fraction p of the time. Percentiles below ', ...
             '100*(1-p) fall in the off region. NOT a time-average dB shift.'];
    end
end

function [mode, cb] = resolveBeamCodebook(opts)
%RESOLVEBEAMCODEBOOK Read + validate opts.beamSelection / codebookOversample.
%   Default 'ideal' (continuous steering; the byte-identical historical
%   path). Allowed (case-insensitive): 'ideal', 'codebook'. 'codebook'
%   selects the 3GPP TS 38.214 v19.2.0 Sec. 5.2.2.2.1 Type I single-panel
%   oversampled-DFT (PMI) beam grid, applied to the panel-frame steering
%   inside imtAasArrayFactor. opts.codebookOversample is a positive
%   integer scalar or an [O_H O_V] pair; default [4 4] (TS 38.214 Table
%   5.2.2.2.1-2 default oversampling O1 = O2 = 4).
%   Errors:
%       runR23AasEirpCdfGrid:invalidBeamSelection
%       runR23AasEirpCdfGrid:invalidCodebookOversample
    mode = 'ideal';
    if isstruct(opts) && isfield(opts, 'beamSelection') && ...
            ~isempty(opts.beamSelection)
        mode = opts.beamSelection;
    end
    if isstring(mode) && isscalar(mode)
        mode = char(mode);
    end
    if ~ischar(mode)
        error('runR23AasEirpCdfGrid:invalidBeamSelection', ...
            'opts.beamSelection must be a char/string scalar.');
    end
    mode = lower(mode);
    switch mode
        case {'ideal', 'codebook', 'external'}
            % ok
        case 'internal'
            % Accepted alias for the historical continuous-steering path.
            % Normalized to 'ideal' so out.metadata.beamSelection keeps
            % reporting the established string (existing regression pin).
            mode = 'ideal';
        otherwise
            error('runR23AasEirpCdfGrid:invalidBeamSelection', ...
                ['opts.beamSelection must be ''ideal'', ''codebook'' or ', ...
                 '''external'' (''internal'' is accepted as an alias for ', ...
                 '''ideal''); got ''%s''.'], mode);
    end

    os = [4 4];
    if isstruct(opts) && isfield(opts, 'codebookOversample') && ...
            ~isempty(opts.codebookOversample)
        os = opts.codebookOversample;
    end
    if ~(isnumeric(os) && isreal(os) && all(isfinite(os(:))) && ...
            any(numel(os) == [1 2]) && all(os(:) >= 1) && ...
            all(os(:) == floor(os(:))))
        error('runR23AasEirpCdfGrid:invalidCodebookOversample', ...
            ['opts.codebookOversample must be a positive integer scalar ', ...
             'or an [O_H O_V] pair of positive integers.']);
    end
    os = double(os(:).');
    if isscalar(os)
        os = [os, os];
    end

    if strcmp(mode, 'codebook')
        cb = struct('enable', true, ...
                    'oversampleH', os(1), ...
                    'oversampleV', os(2));
    else
        % 'ideal' and 'external' both leave the DFT codebook hook off.
        % For 'external' the analytic array factor is not evaluated at
        % all, so snapping its steering would be meaningless.
        cb = struct('enable', false);
    end
end

function p = paramsForExport(p)
%PARAMSFOREXPORT Strip the external beam tensor out of an exported params.
%   params.externalBeamset.beamset carries the full [nAz x nEl x numBeams]
%   gain tensor -- 1.33 GB for the delivered 8x8 file. Copying that into
%   out.params / out.stats.params would make the returned struct (and any
%   save() of it) enormous, so exported copies keep only a light
%   descriptor. The in-flight params used during the run are untouched.
%   No-op when the field is absent, so the default paths are unchanged.
    if ~isfield(p, 'externalBeamset') || ~isstruct(p.externalBeamset) || ...
            ~isfield(p.externalBeamset, 'enable') || ~p.externalBeamset.enable
        return;
    end
    bs = p.externalBeamset.beamset;
    p.externalBeamset = struct( ...
        'enable',       true, ...
        'mode',         p.externalBeamset.mode, ...
        'type',         bs.type, ...
        'numBeams',     bs.numBeams, ...
        'gainFloorDbi', bs.gainFloorDbi, ...
        'sourceFile',   bs.meta.sourceFile, ...
        'checksum',     bs.meta.checksum, ...
        'tensorOmitted', true);
end

function ext = resolveExternalBeamset(opts, geom)
%RESOLVEEXTERNALBEAMSET Load the external beam set for beamSelection='external'.
%   Returns struct('enable', false) for every other beamSelection, which
%   leaves imtAasCompositeGain on its historical analytic path and keeps
%   the default output byte-identical.
%
%   Requires opts.externalBeamFile when beamSelection is 'external'.
%   Errors:
%       runR23AasEirpCdfGrid:missingExternalBeamFile
%       runR23AasEirpCdfGrid:invalidExternalBeamFile
%   Loader failures (missing file, unknown layout, NaN/Inf, geometry
%   mismatch) propagate with their own imtAasLoadExternalBeamset:* ids.
    ext = struct('enable', false);
    if ~isstruct(opts) || ~isfield(opts, 'beamSelection') || ...
            isempty(opts.beamSelection) || ...
            ~strcmp(char(string(opts.beamSelection)), 'external')
        return;
    end

    if ~isfield(opts, 'externalBeamFile') || isempty(opts.externalBeamFile)
        error('runR23AasEirpCdfGrid:missingExternalBeamFile', ...
            ['opts.beamSelection = ''external'' requires ', ...
             'opts.externalBeamFile (path to the delivered PMI beam-set ', ...
             'MAT file).']);
    end
    f = opts.externalBeamFile;
    if ~(ischar(f) || (isstring(f) && isscalar(f)))
        error('runR23AasEirpCdfGrid:invalidExternalBeamFile', ...
            'opts.externalBeamFile must be a char vector or scalar string.');
    end

    loaderOpts = struct();
    if isfield(opts, 'externalBeamsetOpts') && ~isempty(opts.externalBeamsetOpts)
        loaderOpts = opts.externalBeamsetOpts;
    end
    % Cross-check the beam set against the ACTIVE geometry preset unless
    % the caller has supplied its own geometry. A beam set synthesized for a
    % different array is a silent modeling error otherwise.
    if ~isfield(loaderOpts, 'geometry') || isempty(loaderOpts.geometry)
        loaderOpts.geometry = geom;
    end
    beamset = imtAasLoadExternalBeamset(char(f), loaderOpts);

    mode = 'exhaustive';
    if isfield(opts, 'externalBeamSelectionMode') && ...
            ~isempty(opts.externalBeamSelectionMode)
        mode = char(string(opts.externalBeamSelectionMode));
    end

    ext = struct('enable', true, 'beamset', beamset, 'mode', mode);
end

function ssb = resolveSsbOpts(raw)
%RESOLVESSBOPTS Read + normalize the optional opts.ssb struct.
%   [] / absent -> struct('enable', false) (the SSB sweep is OFF and the
%   traffic-only path is byte-identical). A struct presence enables the
%   sweep; opts.ssb.enable defaults to true when the struct is supplied.
    ssb = struct('enable', false);
    if isempty(raw); return; end
    if ~isstruct(raw)
        error('runR23AasEirpCdfGrid:badSsbOpts', ...
            'opts.ssb must be a struct (or empty).');
    end
    ssb = raw;
    if ~isfield(ssb, 'enable') || isempty(ssb.enable); ssb.enable = true; end
    if isfield(ssb, 'timeBudget') && ~isempty(ssb.timeBudget)
        imtAasCheckTimeBudget(ssb.timeBudget);      % sweep on or off (RT-608, RT-807)
    end
    ssb.enable = enableFlag(ssb.enable, 'ssb');
end

function epre = resolveEpreOpts(raw)
%RESOLVEEPREOPTS Read + normalize the optional opts.epre struct.
%   [] / absent -> struct('enable', false) (the per-RE EPRE layer is OFF
%   and every existing output is byte-identical). A struct presence enables
%   the layer; opts.epre.enable defaults to true when the struct is
%   supplied. The TS 38.214 Clause 4.1 field validation itself is performed
%   downstream by imtAasEpreOffsets.
    epre = struct('enable', false);
    if isempty(raw); return; end
    if ~isstruct(raw)
        error('runR23AasEirpCdfGrid:badEpreOpts', ...
            'opts.epre must be a struct (or empty).');
    end
    epre = raw;
    if ~isfield(epre, 'enable') || isempty(epre.enable); epre.enable = true; end
    epre.enable = enableFlag(epre.enable, 'epre');
end

function layering = resolveLayeringOpts(raw)
%RESOLVELAYERINGOPTS Read + normalize the optional opts.layering struct.
%   [] / absent -> struct('enable', false) (the rank / MU-MIMO layering
%   layer is OFF and every existing output is byte-identical for a fixed
%   seed; no extra RNG is drawn). A struct presence enables the layer;
%   opts.layering.enable defaults to true when the struct is supplied. The
%   per-field validation (rank / rank PMF / maxTotalLayers / layerSpreadDeg /
%   clipRule) is performed downstream by imtAasExpandUeLayers.
    layering = struct('enable', false);
    if isempty(raw); return; end
    if ~isstruct(raw)
        error('runR23AasEirpCdfGrid:badLayeringOpts', ...
            'opts.layering must be a struct (or empty).');
    end
    layering = raw;
    if ~isfield(layering, 'enable') || isempty(layering.enable)
        layering.enable = true;
    end
    layering.enable = enableFlag(layering.enable, 'layering');
end

function prbWeighting = resolvePrbWeightingOpts(raw)
%RESOLVEPRBWEIGHTINGOPTS Read + normalize the optional opts.prbWeighting struct.
%   [] / absent -> struct('enable', false) (the PRB / bandwidth weighting
%   layer is OFF and every existing output is byte-identical for a fixed
%   seed; no extra RNG is drawn). A struct presence enables the layer;
%   opts.prbWeighting.enable defaults to true when the struct is supplied.
%   The per-field validation (mode / weights / spread) is performed
%   downstream by imtAasPrbWeights. This layer is SENSITIVITY ONLY and
%   DEPARTS from the ITU equal-bandwidth baseline (see the docstring).
    prbWeighting = struct('enable', false);
    if isempty(raw); return; end
    if ~isstruct(raw)
        error('runR23AasEirpCdfGrid:badPrbWeightingOpts', ...
            'opts.prbWeighting must be a struct (or empty).');
    end
    prbWeighting = raw;
    if ~isfield(prbWeighting, 'enable') || isempty(prbWeighting.enable)
        prbWeighting.enable = true;
    end
    prbWeighting.enable = enableFlag(prbWeighting.enable, 'prbWeighting');
end

function subband = resolveSubbandOpts(raw)
%RESOLVESUBBANDOPTS Read + normalize the optional opts.subband struct.
%   [] / absent -> struct('enable', false) (the per-subband / narrowband
%   density layer is OFF and every existing output is byte-identical for a
%   fixed seed; no extra RNG is drawn and the band-integrated path is never
%   touched). A struct presence enables the layer; opts.subband.enable
%   defaults to true when the struct is supplied. The subbandMHz field
%   validation itself is performed downstream by imtAasSubbandEnvelope.
    subband = struct('enable', false);
    if isempty(raw); return; end
    if ~isstruct(raw)
        error('runR23AasEirpCdfGrid:badSubbandOpts', ...
            'opts.subband must be a struct (or empty).');
    end
    subband = raw;
    if ~isfield(subband, 'enable') || isempty(subband.enable)
        subband.enable = true;
    end
    subband.enable = enableFlag(subband.enable, 'subband');
end

function v = enableFlag(v, name)
%ENABLEFLAG The same rule as for the flat flags: a scalar true/false or 1/0.
    if ~(isscalar(v) && (islogical(v) || (isnumeric(v) && isreal(v) && ismember(v, [0 1]))))
        error('runR23AasEirpCdfGrid:invalidFlag', ...
            'opts.%s.enable must be a logical scalar (true/false or 1/0).', name);
    end
    v = logical(v);
end

function checkOptionsInUse(opts, given, computeGain, ueCountVariable)
%CHECKOPTIONSINUSE Options that need another option (RT-609).
%   A vendor beam file without its mode is an error, because the run would
%   use the analytic pattern. The others warn, after their values pass the
%   same checks as when they're in use.
    external = strcmp(opts.beamSelection, 'external');
    if ismember('externalBeamFile', given) && ~external
        error('runR23AasEirpCdfGrid:externalFileNeedsMode', ...
            ['externalBeamFile is set, but beamSelection is ''%s'', so the file ' ...
             'wouldn''t be used. Add beamSelection = ''external''.'], opts.beamSelection);
    end
    edgeNames = {'gainBinEdgesDbi', 'pointingAzBinEdgesDeg', 'pointingElBinEdgesDeg'};
    for i = 1:numel(edgeNames)
        v = opts.(edgeNames{i});
        if ~(isnumeric(v) && isreal(v) && isvector(v) && numel(v) >= 2 && ...
                all(isfinite(v)) && all(diff(double(v(:))) > 0))
            error('runR23AasEirpCdfGrid:invalidBinEdges', ...
                '%s must be at least two finite, increasing bin edges.', edgeNames{i});
        end
    end
    rules = { ...
        external, 'beamSelection = ''external''', {'externalBeamSelectionMode', 'externalBeamsetOpts'}; ...
        strcmp(opts.beamSelection, 'codebook'), 'beamSelection = ''codebook''', {'codebookOversample'}; ...
        opts.activityWeightedCdf, 'activityWeightedCdf = true', ...
            {'activityModel', 'activityOffFloorDbm'}; ...
        opts.activityWeightedCdf && strcmp(opts.activityModel, 'frame'), ...
            'activityWeightedCdf = true and activityModel = ''frame''', {'activityOffFloorUses'}; ...
        opts.activityWeightedCdf && strcmp(opts.activityModel, 'legacy'), ...
            'activityWeightedCdf = true and activityModel = ''legacy''', ...
            {'tddActivityFactor', 'networkLoadingFactor'}; ...
        ueCountVariable, 'a variable ueCountModel', ...
            {'minUesPerSector', 'maxUesPerSector', 'meanUesPerSector'}; ...
        computeGain, 'outputDomain = ''gain'' or ''both''', {'gainBinEdgesDbi'}; ...
        opts.computePointingHistogram, 'computePointingHistogram = true', ...
            {'pointingAzBinEdgesDeg', 'pointingElBinEdgesDeg'}};
    for i = 1:size(rules, 1)
        unused = intersect(rules{i, 3}, given);
        if ~rules{i, 1} && ~isempty(unused)
            warning('runR23AasEirpCdfGrid:optionHasNoEffect', ...
                '%s has no effect without %s.', strjoin(unused, ', '), rules{i, 2});
        end
    end
end

function checkEnvironmentGeometry(p)
%CHECKENVIRONMENTGEOMETRY Error when the environment was edited but not the
%   geometry (RT-602). The label would say 'suburban' over urban results. The
%   sign is a height and radius that are both another environment's defaults.
    if ~isfield(p, 'deployment') || ~isstruct(p.deployment) || ...
            ~all(isfield(p.deployment, {'environment', 'bsHeight_m', 'cellRadius_m'}))
        return
    end
    pair = @(q) {q.deployment.bsHeight_m, q.deployment.cellRadius_m};
    own  = nestedBandDefault(p);
    if isempty(own) || isequal(pair(p), pair(own))
        return
    end
    for env = {'urban', 'suburban', 'microUrban', 'microSuburban'}
        q = p; q.deployment.environment = env{1};
        ref = nestedBandDefault(q);
        if ~isempty(ref) && isequal(pair(p), pair(ref))
            error('runR23AasEirpCdfGrid:environmentGeometryMismatch', ...
                ['deployment.environment is ''%s'', but the BS height (%g m) and cell ' ...
                 'radius (%g m) are the ''%s'' defaults. Build the params for the ' ...
                 'environment (for example, r23DefaultParams(''%s'')).'], ...
                char(p.deployment.environment), p.deployment.bsHeight_m, ...
                p.deployment.cellRadius_m, env{1}, char(p.deployment.environment));
        end
    end
end

function warnNestedWithoutEffect(p)
%WARNNESTEDWITHOUTEFFECT Warn about edited params that this runner doesn't use (RT-613).
    names = { ...
        'deployment', {'bsDensityPerKm2', 'belowRooftopFraction', 'numSectorsPerSite', ...
                       'sectorAzimuthsDeg', 'sectorAzimuthDeg', 'interSiteDistance_m'}; ...
        'ue',         {'maxOutputPower_dBm', 'antennaGain_dBi', 'bodyLoss_dB', ...
                       'indoorFraction', 'p0Pusch_dBmPerRb', 'alpha'}; ...
        'bs',         {'networkLoadingOptions'}; ...
        'aas',        {'model', 'polarization', 'elementGainIncludesOhmicLoss', ...
                       'arrayOhmicLoss_dB', 'conductedPowerPerSubarrayBeforeOhmic_dBm'}};
    ref = nestedBandDefault(p);
    if isempty(ref)
        return
    end
    % Two of these follow other settings, so compare with what follows.
    w = getFieldOr(p.bs, 'channelBandwidth_MHz', 100);
    if isnumeric(w) && isscalar(w) && isfinite(w) && w > 0 && w ~= 100
        ref = imtBandSetChannelBandwidth(ref, w);
    end
    radius = getFieldOr(p.deployment, 'cellRadius_m', NaN);
    isd    = getFieldOr(p.deployment, 'interSiteDistance_m', NaN);
    if isnumeric(radius) && isnumeric(isd) && isscalar(radius) && isscalar(isd) && ...
            abs(isd - sqrt(3) * radius) <= 1e-9 * abs(isd)
        ref.deployment.interSiteDistance_m = isd;
    end
    edited = {};
    for i = 1:size(names, 1)
        s = names{i, 1};
        for f = names{i, 2}
            if isfield(p.(s), f{1}) && isfield(ref.(s), f{1}) && ...
                    ~isequal(p.(s).(f{1}), ref.(s).(f{1}))
                edited{end+1} = [s '.' f{1}]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(edited)
        warning('runR23AasEirpCdfGrid:nestedParamHasNoEffect', ...
            'This runner doesn''t use the edited params %s. The EIRP doesn''t change.', ...
            strjoin(edited, ', '));
    end
end

function checkNestedNumbers(p)
%CHECKNESTEDNUMBERS Finite real scalars, and the pointing statistic (RT-614, RT-616).
    for f = {'frequency_MHz', 'conductedPower_dBm', 'peakGain_dBi'}
        if isfield(p.bs, f{1}) && ~isempty(p.bs.(f{1}))
            v = p.bs.(f{1});
            if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v)) || ...
                    (strcmp(f{1}, 'frequency_MHz') && v <= 0)
                error('runR23AasEirpCdfGrid:invalidBsValue', ...
                    'params.bs.%s must be a finite real scalar.', f{1});
            end
        end
    end
    if isfield(p.aas, 'horizontalCoverage_deg') && ~isempty(p.aas.horizontalCoverage_deg)
        v = p.aas.horizontalCoverage_deg;
        if ~(isnumeric(v) && isreal(v) && numel(v) <= 2 && all(isfinite(v)))
            error('runR23AasEirpCdfGrid:coverageMismatch', ...
                'params.aas.horizontalCoverage_deg must be one or two finite angles [deg].');
        end
    end
    if isfield(p, 'sim') && isfield(p.sim, 'pointingSummaryStatistic')
        v = p.sim.pointingSummaryStatistic;
        if ~((ischar(v) || (isstring(v) && isscalar(v))) && strcmpi(v, 'meanAcrossSnapshots'))
            error('runR23AasEirpCdfGrid:badPointingStatistic', ...
                'params.sim.pointingSummaryStatistic: only ''meanAcrossSnapshots'' is calculated.');
        end
    end
end

function frame = resolveOutputFrame(opts)
%RESOLVEOUTPUTFRAME Read + validate the optional opts.outputFrame field.
%   Default 'global'. Allowed (case-insensitive): 'global', 'sector'
%   (alias of global), 'panel'. Errors with id
%   'runR23AasEirpCdfGrid:invalidOutputFrame' on any other value.
    frame = 'global';
    if isstruct(opts) && isfield(opts, 'outputFrame') && ~isempty(opts.outputFrame)
        frame = opts.outputFrame;
    end
    if isstring(frame) && isscalar(frame)
        frame = char(frame);
    end
    if ~ischar(frame)
        error('runR23AasEirpCdfGrid:invalidOutputFrame', ...
            'opts.outputFrame must be a char/string scalar.');
    end
    frame = lower(frame);
    switch frame
        case {'global', 'sector', 'panel'}
            % ok
        otherwise
            error('runR23AasEirpCdfGrid:invalidOutputFrame', ...
                ['opts.outputFrame must be one of ''global'', ''sector'', ', ...
                 '''panel'' (got ''%s'').'], frame);
    end
end

function domain = validateOutputDomain(domain)
%VALIDATEOUTPUTDOMAIN Read + validate the optional opts.outputDomain field.
%   Allowed (case-insensitive): 'eirp' (default), 'gain', 'both'. Returns
%   the lowercased value. Errors with id
%   'runR23AasEirpCdfGrid:invalidOutputDomain' on any other value.
    if isstring(domain) && isscalar(domain)
        domain = char(domain);
    end
    if ~ischar(domain)
        error('runR23AasEirpCdfGrid:invalidOutputDomain', ...
            'opts.outputDomain must be a char/string scalar.');
    end
    domain = lower(domain);
    switch domain
        case {'eirp', 'gain', 'both'}
            % ok
        otherwise
            error('runR23AasEirpCdfGrid:invalidOutputDomain', ...
                ['opts.outputDomain must be one of ''eirp'', ''gain'', ', ...
                 '''both'' (got ''%s'').'], domain);
    end
end

function v = getOpt(opts, name, defaultVal)
    if isfield(opts, name) && ~isempty(opts.(name))
        v = opts.(name);
    else
        v = defaultVal;
    end
end

function edges = centersToEdges(centers)
%CENTERSTOEDGES Bin edges from ascending grid centers.
%   Interior edges are the midpoints between adjacent centers; the outer two
%   edges are extended by half the end step. Requires ascending centers
%   (azGrid / elGrid are ascending). For a single center the bin is given
%   unit width so the edges remain strictly ascending.
    c = double(centers(:).');
    if isscalar(c)
        edges = [c - 0.5, c + 0.5];
        return;
    end
    mids  = (c(1:end-1) + c(2:end)) / 2;
    edges = [c(1) - (c(2) - c(1)) / 2, mids, c(end) + (c(end) - c(end-1)) / 2];
end

function s = iso8601Now()
    try
        s = char(datetime('now', 'TimeZone', 'UTC', ...
            'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
    catch
        s = datestr(now, 'yyyy-mm-ddTHH:MM:SS'); %#ok<DATST,TNOW1>
    end
end

function sha = getRepoCommitSha()
%GETREPOCOMMITSHA Best-effort `git rev-parse HEAD` for run provenance.
%   Returns 'unknown' when git or the repo are not available. Never
%   raises -- provenance is observability, not a hard precondition.
    sha = 'unknown';
    thisFile = mfilename('fullpath');
    if isempty(thisFile)
        return;
    end
    matlabDir = fileparts(thisFile);
    repoRoot  = fileparts(matlabDir);
    if isempty(repoRoot) || exist(repoRoot, 'dir') ~= 7
        return;
    end
    try
        cmd = sprintf('git -C "%s" rev-parse HEAD 2>/dev/null', repoRoot);
        [status, raw] = system(cmd);
        if status == 0
            tok = strtrim(raw);
            if ~isempty(tok)
                sha = tok;
            end
        end
    catch
        % Leave as 'unknown' on any failure.
    end
end

function v = getMatlabVersion()
%GETMATLABVERSION Compact MATLAB version string (e.g. '25.2 (R2025b)').
    v = 'unknown';
    try
        relStr = '';
        try
            r = version('-release');
            if ~isempty(r)
                relStr = sprintf(' (R%s)', r);
            end
        catch
        end
        v = sprintf('%s%s', version, relStr);
    catch
    end
end

function p = getPlatformDescription()
%GETPLATFORMDESCRIPTION Compact OS/arch identifier for provenance.
    p = 'unknown';
    try
        archStr = computer('arch');
    catch
        archStr = '';
    end
    try
        if ispc
            osStr = 'pc';
        elseif ismac
            osStr = 'mac';
        elseif isunix
            osStr = 'unix';
        else
            osStr = '';
        end
    catch
        osStr = '';
    end
    parts = {};
    if ~isempty(osStr); parts{end+1} = osStr; end %#ok<AGROW>
    if ~isempty(archStr); parts{end+1} = archStr; end %#ok<AGROW>
    if ~isempty(parts)
        p = strjoin(parts, '-');
    end
end

function writeMetadataSidecar(metadata, sidecarPath)
    [outDir, ~, ~] = fileparts(sidecarPath);
    if ~isempty(outDir) && exist(outDir, 'dir') ~= 7
        mkdir(outDir);
    end
    fid = fopen(sidecarPath, 'w');
    if fid < 0
        warning('runR23AasEirpCdfGrid:cannotOpenSidecar', ...
            'Could not open %s for writing.', sidecarPath);
        return;
    end
    cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
    try
        fprintf(fid, '%s', jsonencode(metadata));
    catch
        flds = fieldnames(metadata);
        for k = 1:numel(flds)
            v = metadata.(flds{k});
            if ischar(v) || isstring(v)
                fprintf(fid, '%s = %s\n', flds{k}, char(v));
            elseif islogical(v)
                fprintf(fid, '%s = %d\n', flds{k}, double(v));
            elseif isnumeric(v) && isscalar(v)
                fprintf(fid, '%s = %.10g\n', flds{k}, double(v));
            else
                fprintf(fid, '%s = <unprintable>\n', flds{k});
            end
        end
    end
end

function v = getFieldOr(s, name, default)
%GETFIELDOR Return s.(name) when present and non-empty, else DEFAULT.
    if isstruct(s) && isfield(s, name) && ~isempty(s.(name))
        v = s.(name);
    else
        v = default;
    end
end

function names = knownFlatOptionNames()
%KNOWNFLATOPTIONNAMES Flat option names runR23AasEirpCdfGrid reads (RT-16).
% Keep in step with the getOpt / isfield(opts, ...) reads in this file;
% test_redteam_20261201 checks that every name read here is listed.
    names = { ...
        'aasGeometryPreset', 'activityModel', 'activityOffFloorDbm', ...
        'activityOffFloorUses', 'activityWeightedCdf', 'arrayCols', ...
        'arrayRows', 'azGridDeg', 'band', 'beamSelection', 'binEdgesDbm', ...
        'clampElevation', 'codebookOversample', 'computePointingHeatmap', ...
        'computePointingHistogram', 'conductedPowerDbm', 'deployment', ...
        'elGridDeg', 'elementGainDbi', 'environment', 'epre', ...
        'externalBeamFile', 'externalBeamSelectionMode', ...
        'externalBeamsetOpts', 'gainBinEdgesDbi', 'layering', ...
        'maxEirpPerSector_dBm', 'maxUesPerSector', 'mcChunkSize', ...
        'meanUesPerSector', 'mechanicalDowntiltDeg', 'minUesPerSector', ...
        'networkLoadingFactor', 'numBeams', 'numMc', 'numUesPerSector', ...
        'outputCsvPath', 'outputDomain', 'outputFrame', 'outputMetadataPath', ...
        'params', 'percentiles', 'pointingAzBinEdgesDeg', ...
        'pointingElBinEdgesDeg', 'pointingWeightedMap', 'powerTier', ...
        'prbWeighting', 'progressEvery', ...
        'radiatingSubarrayHorizontalSpacingLambda', ...
        'radiatingSubarrayVerticalSpacingLambda', 'sectorEirpDbm', 'seed', ...
        'splitSectorPower', 'ssb', 'subarrayDowntiltDeg', ...
        'subarrayElementCols', 'subarrayElementRows', ...
        'subarrayElementVerticalSpacingLambda', 'subband', ...
        'tddActivityFactor', 'ueCountModel'};
end

function checkOptionNames(s, allowed, ctx)
%CHECKOPTIONNAMES Error on a struct field name that is not in ALLOWED.
    if ~isstruct(s) || isempty(fieldnames(s))
        return;
    end
    f = fieldnames(s);
    bad = f(~ismember(f, allowed));
    if isempty(bad)
        return;
    end
    hints = cell(size(bad));
    for i = 1:numel(bad)
        m = allowed(strcmpi(allowed, bad{i}));
        if isempty(m)
            hints{i} = bad{i};
        else
            hints{i} = sprintf('%s (did you mean ''%s''?)', bad{i}, m{1});
        end
    end
    error([ctx ':unknownOption'], ...
        'Unknown option name(s): %s.', strjoin(hints, ', '));
end

function checkNestedOptionNames(opts)
%CHECKNESTEDOPTIONNAMES Error on an unknown field of a nested option struct
% (RT-16). A misspelled field (for example prbWeighting.sigma or
% subband.subbandMhz) used to fall back to the default silently.
    spec = { ...
        'layering',     {'enable', 'rank', 'layerSpreadDeg', 'maxTotalLayers', 'clipRule'}; ...
        'prbWeighting', {'enable', 'mode', 'spread', 'weights'}; ...
        'subband',      {'enable', 'subbandMHz', 'percentiles'}; ...
        'epre',         {'enable', 'csirsPowerOffsetSsDb', 'dmrsCdmGroupsNoData', ...
                         'dmrsConfigType', 'dmrsTypeEnh', 'epreRatioState', ...
                         'includePtrs', 'pdschLayers'}; ...
        'ssb',          {'enable', 'azPointsDeg', 'azRangeDeg', 'coarseConf', ...
                         'elPointsDeg', 'elTiersDeg', 'splitSectorPower', 'timeBudget'}; ...
        'externalBeamsetOpts', {'allowTiltMetadata', 'cachePath', 'computeChecksum', ...
                         'geometry', 'requireGeometryMatch', 'useCache', ...
                         'validateEnvelope', 'verbose'}};   % imtAasLoadExternalBeamset
    for i = 1:size(spec, 1)
        nm = spec{i, 1};
        if isfield(opts, nm) && isstruct(opts.(nm))
            checkOptionNames(opts.(nm), spec{i, 2}, ...
                ['runR23AasEirpCdfGrid:' nm]);
        end
    end
end

function beams = keepBeamsSubset(beams, keep)
%KEEPBEAMSSUBSET Keep only the KEEP beams in every per-beam field (RT-26).
    perBeam = {'steerAzDeg', 'steerElDeg', 'wasAzClipped', 'wasElClipped', ...
        'rawSteerAzDeg', 'rawSteerElDeg', 'azGlobalDeg', 'groundRange_m', ...
        'slantRange_m', 'layerUeIndex', 'perBeamPeakEirpDbm'};
    n = numel(keep);
    for i = 1:numel(perBeam)
        f = perBeam{i};
        if isfield(beams, f) && numel(beams.(f)) == n
            beams.(f) = beams.(f)(keep);
        end
    end
end

function checkNestedParamsNames(p)
%CHECKNESTEDPARAMSNAMES Error on a nested-params field that no default
% params tree has (RT-33). The reference is the union of r23DefaultParams
% and imtBandDefaultParams('2p7ghz') for both environments; fields under
% .metadata are free-form.
    persistent ref
    if isempty(ref)
        ref = r23DefaultParams('urban');
        trees = {r23DefaultParams('suburban'), ...
            imtBandDefaultParams('2p7ghz', 'urban'), ...
            imtBandDefaultParams('2p7ghz', 'suburban')};
        for i = 1:numel(trees)
            ref = mergeTree(ref, trees{i});
        end
    end
    bad = unknownPaths(p, ref, '');
    if ~isempty(bad)
        hints = cell(size(bad));
        for i = 1:numel(bad)
            hints{i} = bad{i};
        end
        error('runR23AasEirpCdfGrid:unknownParamsField', ...
            'Unknown nested params field(s): %s.', strjoin(hints, ', '));
    end
end

function t = mergeTree(t, u)
    f = fieldnames(u);
    for i = 1:numel(f)
        if isfield(t, f{i}) && isstruct(t.(f{i})) && isstruct(u.(f{i})) && ...
                isscalar(t.(f{i})) && isscalar(u.(f{i}))
            t.(f{i}) = mergeTree(t.(f{i}), u.(f{i}));
        elseif ~isfield(t, f{i})
            t.(f{i}) = u.(f{i});
        end
    end
end

function bad = unknownPaths(s, ref, prefix)
    bad = {};
    if ~isstruct(s) || ~isscalar(s)
        return
    end
    f = fieldnames(s);
    for i = 1:numel(f)
        path = [prefix f{i}];
        if ~isfield(ref, f{i})
            m = fieldnames(ref);
            m = m(strcmpi(m, f{i}));
            if isempty(m)
                bad{end+1} = path; %#ok<AGROW>
            else
                bad{end+1} = sprintf('%s (did you mean %s%s?)', path, prefix, m{1}); %#ok<AGROW>
            end
        elseif strcmp(path, 'metadata')
            continue
        elseif isstruct(ref.(f{i})) && isscalar(ref.(f{i}))
            bad = [bad, unknownPaths(s.(f{i}), ref.(f{i}), [path '.'])]; %#ok<AGROW>
        end
    end
end

function checkDeploymentValues(p)
%CHECKDEPLOYMENTVALUES Positive finite deployment geometry (RT-39).
    if ~isstruct(p) || ~isfield(p, 'deployment') || ~isstruct(p.deployment)
        return
    end
    names = {'cellRadius_m', 'bsHeight_m'};
    for i = 1:numel(names)
        if isfield(p.deployment, names{i})
            v = p.deployment.(names{i});
            if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v) && v > 0)
                error('runR23AasEirpCdfGrid:invalidDeployment', ...
                    'params.deployment.%s must be a finite positive scalar.', names{i});
            end
        end
    end
    isNum = @(v) isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v);
    if isfield(p.deployment, 'sectorHalfWidthDeg') && ~isempty(p.deployment.sectorHalfWidthDeg)
        v = p.deployment.sectorHalfWidthDeg;
        if ~isNum(v) || v <= 0 || v > 180                               % RT-604
            error('runR23AasEirpCdfGrid:invalidDeployment', ...
                'params.deployment.sectorHalfWidthDeg must be above 0 and at most 180 deg.');
        end
    end
    % UE geometry (red team RT-403).
    if isfield(p.deployment, 'minUeDistance_m')
        v = p.deployment.minUeDistance_m;
        if ~isNum(v) || v < 0 || (isfield(p.deployment, 'cellRadius_m') && ...
                v > p.deployment.cellRadius_m)
            error('runR23AasEirpCdfGrid:invalidDeployment', ...
                'params.deployment.minUeDistance_m must be from 0 to cellRadius_m.');
        end
    end
    if isfield(p, 'ue') && isstruct(p.ue) && isfield(p.ue, 'height_m') && ...
            (~isNum(p.ue.height_m) || p.ue.height_m < 0)
        error('runR23AasEirpCdfGrid:invalidDeployment', ...
            'params.ue.height_m must be a finite nonnegative scalar.');
    end
end

function closeProgressWindow(hWaitbar, hQueue)
%CLOSEPROGRESSWINDOW Delete the progress queue and close the waitbar (RT-46).
    try
        delete(hQueue);
    catch
    end
    try
        if ~isempty(hWaitbar) && isvalid(hWaitbar)
            close(hWaitbar);
        end
    catch
    end
end
