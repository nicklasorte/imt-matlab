function params = imtBandDefaultParams(band, environment, varargin)
%IMTBANDDEFAULTPARAMS Nested IMT AAS parameters for a named frequency band.
%
%   PARAMS = imtBandDefaultParams(BAND)
%   PARAMS = imtBandDefaultParams(BAND, ENVIRONMENT)
%   PARAMS = imtBandDefaultParams(BAND, ENVIRONMENT, 'powerTier', TIER)
%
%   Returns the nested parameter struct consumed by runR23AasEirpCdfGrid
%   (same layout as r23DefaultParams) for the requested band.
%
%   BAND (case-insensitive):
%       '7ghz'    | 'r23' | '7.125-8.4ghz' | '8ghz'
%           Returns r23DefaultParams(ENVIRONMENT) UNCHANGED (isequal).
%       '2p7ghz'  | '2.7ghz' | '2700-2800mhz'
%           2.7 GHz TDD macro case, 2700-2800 MHz, centre 2750 MHz,
%           100 MHz channel.
%       '4p9ghz'  | '4.9ghz' | '4.4-4.94ghz' | '4400-4940mhz'
%           4.4-4.94 GHz TDD macro case, 4400-4940 MHz, centre 4670 MHz,
%           100 MHz channel.
%
%   ENVIRONMENT: as for r23DefaultParams. The 2.7 and 4.9 GHz bands support
%   only
%   'urban' / 'macroUrban' and 'suburban' / 'macroSuburban'.
%
%   'powerTier' (see imtBandPowerTier):
%       2.7 GHz: 'rural' (default), 'nonrural', 'itu10mhz', 'itu20mhz'.
%       4.9 GHz: 'baseline' (default, 65 dBm/MHz), 'plus3db' (68 dBm/MHz).
%   Passing it with BAND '7ghz'
%   raises imtBandDefaultParams:powerTierRequiresBand.
%
%   2.7 GHz parameter sources:
%     * Antenna: ITU-R WP 5D, Annex 4.4 to Doc. 5D/716, Table 9
%       "Beamforming antenna characteristics for IMT in 1 710-4 990 MHz",
%       urban and suburban macro columns (checked against the document
%       2026-11-30; every row matches): 4x8 sub-arrays,
%       3 elements per sub-array, 0.5/2.1 lambda sub-array spacing,
%       0.7 lambda element spacing, 3 deg sub-array tilt, 6 deg mechanical
%       tilt, 6.4 dBi element gain (2 dB ohmic loss absorbed).
%     * Power: a study assumption by analogy to the 47 CFR 27.50
%       base-station EIRP limits. Part 27 does NOT cover 2700-2800 MHz.
%       'powerTier' selects the tier (see imtBandPowerTier):
%         'rural' (default): 3280 W/MHz tier for counties with <= 100
%           persons per sq mi, rounded to 65 dBm/MHz -> 85 dBm / 100 MHz,
%           conducted 85 - 26.22 dBi = 58.78 dBm. This is an UPPER BOUND
%           for the urban and suburban presets, which aren't rural.
%         'nonrural': 1640 W/MHz tier, 62.15 dBm/MHz -> 82.15 dBm /
%           100 MHz, conducted 55.93 dBm.
%         'itu10mhz' / 'itu20mhz': the ITU density. Table 9 gives 72.28 dBm
%           over the Table 5-1 typical channel for 1-3 GHz, "10 or 20 MHz"
%           (Note 6): 62.28 or 59.27 dBm/MHz -> 82.28 or 79.27 dBm/100 MHz.
%       Mixed assumption: the ITU 4x8 panel at 85 dBm needs ~755 W
%       conducted at boresight, and more at wide steering angles because
%       every beam is held at the sector EIRP at its own peak.
%     * Deployment: BS height and cell radius ONLY, from Table 5-1 of
%       Annex 4.4 to Doc. 5D/716, rows for bands between 2 and 3 GHz
%       (urban 20 m / 0.4 km, suburban 25 m / 0.8 km). Every other
%       deployment field is inherited from r23DefaultParams.
%     * TDD activity factor 0.75 and network loading 0.20 are unchanged.
%
%   4.9 GHz parameter sources:
%     * Antenna: the same 4x8 panel. ITU-R WP 5D, Annex 4.4 to Doc.
%       5D/989, Table 18 (4 400-4 800 MHz, macro); Annex 4.4 to Doc.
%       5D/716, Table 9 (1 710-4 990 MHz) has the same values and covers
%       the whole band.
%     * Power: study assumptions, 65 dBm/MHz (85 dBm / 100 MHz) or +3 dB.
%       The ITU density is 72.28 dBm over a 40 to 100 MHz channel =
%       56.26 to 52.28 dBm/MHz (5D/716 Table 9 row 1.13 and Note 6,
%       Table 6-1).
%     * Deployment: urban 20 m / 0.4 km, suburban 25 m / 0.8 km (5D/989
%       Table 11; 5D/716 Table 6-1, AAS row).
%     With the same antenna, heights, radii and power, the 4.9 GHz
%     baseline EIRP is identical to the 2.7 GHz 'rural' EIRP for the same
%     seed. Carrier frequency is metadata only in this model.
%
%   The antenna geometry written here matches aasGeometryPreset(
%   'itu_2p7ghz_4x8') or 'itu_4p9ghz_4x8', which runR23AasEirpCdfGrid
%   selects by default for the band.
%
%   Antenna-face EIRP only: no path loss, clutter, receiver, I/N, or
%   multi-site aggregation.
%
%   Example:
%       params = imtBandDefaultParams('2p7ghz', 'suburban');
%       out    = runR23AasEirpCdfGrid(params);
%
%   See also: r23DefaultParams, aasGeometryPreset, runR23AasEirpCdfGrid,
%             imtBandName.

    if nargin < 1 || isempty(band)
        band = '7ghz';
    end
    if nargin < 2 || isempty(environment)
        environment = 'urban';
    end
    if isstring(environment) && isscalar(environment)
        environment = char(environment);
    end

    bandKey = imtBandName(band);

    powerTier = '';
    if ~isempty(varargin)
        if mod(numel(varargin), 2) ~= 0
            error('imtBandDefaultParams:badArgs', ...
                'Options must be Name, Value pairs.');
        end
        for k = 1:2:numel(varargin)
            nm = varargin{k};
            if isstring(nm) && isscalar(nm), nm = char(nm); end
            if ischar(nm) && strcmpi(nm, 'powerTier')
                powerTier = varargin{k+1};
            else
                error('imtBandDefaultParams:unknownOption', ...
                    'Unknown option. Supported: ''powerTier''.');
            end
        end
    end

    params = r23DefaultParams(environment);

    if strcmp(bandKey, '7ghz')
        if ~isempty(powerTier)
            error('imtBandDefaultParams:powerTierRequiresBand', ...
                '''powerTier'' applies only to bands ''2p7ghz'' and ''4p9ghz''.');
        end
        return;
    end

    [powerTier, eirpDensityLimit_dBmPerMHz, powerBasis] = ...
        imtBandPowerTier(powerTier, bandKey);

    % ---- 2.7 and 4.9 GHz: same ITU macro panel, heights and radii ------
    switch lower(params.deployment.environment)
        case 'urban'
            bsHeight_m   = 20;
            cellRadius_m = 400;
        case 'suburban'
            bsHeight_m   = 25;
            cellRadius_m = 800;
        otherwise
            error('imtBandDefaultParams:unsupportedEnvironment', ...
                ['Environment "%s" is not defined for band ''%s''. ' ...
                 'Supported: ''urban'', ''suburban''.'], environment, bandKey);
    end

    channelBandwidth_MHz       = 100;
    numRows    = 4;
    numColumns = 8;
    numElementRowsInSubarray = 3;
    elementGain_dBi = 6.4;
    peakGain_dBi = elementGain_dBi + 10 * log10(numElementRowsInSubarray) + ...
                   10 * log10(numRows * numColumns);
    sectorEirp_dBm = eirpDensityLimit_dBmPerMHz + 10 * log10(channelBandwidth_MHz);
    conducted_dBm  = sectorEirp_dBm - peakGain_dBi;
    numPolarizations = 2;

    % deployment: height and radius only
    params.deployment.bsHeight_m          = bsHeight_m;
    params.deployment.cellRadius_m        = cellRadius_m;
    params.deployment.interSiteDistance_m = sqrt(3) * cellRadius_m;

    % BS power / band
    params.bs.maxEirpPerSector_dBm       = sectorEirp_dBm;
    params.bs.conductedPower_dBm         = conducted_dBm;
    params.bs.peakGain_dBi               = peakGain_dBi;
    params.bs.channelBandwidth_MHz       = channelBandwidth_MHz;
    switch bandKey
        case '2p7ghz'
            params.bs.frequency_MHz      = 2750;
            params.bs.frequencyRange_MHz = [2700 2800];
            geometryPreset               = 'itu_2p7ghz_4x8';
        case '4p9ghz'
            params.bs.frequency_MHz      = 4670;
            params.bs.frequencyRange_MHz = [4400 4940];
            geometryPreset               = 'itu_4p9ghz_4x8';
        otherwise
            error('imtBandDefaultParams:bandNotImplemented', ...
                'Band ''%s'' has no parameter set.', bandKey);
    end
    params.bs.duplex                     = 'TDD';
    params.bs.eirpDensityLimit_dBmPerMHz = eirpDensityLimit_dBmPerMHz;

    % AAS antenna table (ITU 1 710-4 990 MHz)
    params.aas.elementGain_dBi                          = elementGain_dBi;
    params.aas.numRows                                  = numRows;
    params.aas.numColumns                               = numColumns;
    params.aas.horizontalSpacing_lambda                 = 0.5;
    params.aas.verticalSubarraySpacing_lambda           = 2.1;
    params.aas.numElementRowsInSubarray                 = numElementRowsInSubarray;
    params.aas.verticalElementSeparationInSubarray_lambda = 0.7;
    params.aas.subarrayDowntilt_deg                     = 3;
    params.aas.mechanicalDowntilt_deg                   = 6;
    params.aas.conductedPowerPerSubarrayBeforeOhmic_dBm = conducted_dBm - ...
        10 * log10(numRows * numColumns * numPolarizations);
    params.aas.aasGeometryPreset                        = geometryPreset;

    % metadata / provenance
    params.metadata.band             = bandKey;
    params.metadata.powerBasis       = powerBasis;
    params.metadata.powerTier        = powerTier;
    if strcmp(bandKey, '4p9ghz')
        params.metadata = metadata4p9(params.metadata, ...
            eirpDensityLimit_dBmPerMHz, sectorEirp_dBm, conducted_dBm);
        return
    end
    params.metadata.bandLabel        = '2.7 GHz (2700-2800 MHz, TDD)';
    params.metadata.sourceDefault    = sprintf(['2.7 GHz macro: ITU-R 5D/716 ' ...
        'Annex 4.4 Table 9 AAS antenna (1 710-4 990 MHz); power %.4g dBm/MHz ' ...
        '(%s tier, see powerBasis); Table 5-1 2-3 GHz BS height ' ...
        'and cell radius'], eirpDensityLimit_dBmPerMHz, powerTier);
    params.metadata.antennaSource    = ['ITU-R WP 5D, Annex 4.4 to Doc. 5D/716, ' ...
        'Table 9, Beamforming antenna characteristics for IMT in ' ...
        '1 710-4 990 MHz (urban/suburban macro)'];
    params.metadata.powerAssumptionNote = sprintf(['Mixed assumption: ' ...
        'ITU 1 710-4 990 MHz 4x8 panel (sized for 72.28 dBm over 10 or 20 MHz) ' ...
        'driven to %.4g dBm / 100 MHz. Conducted power %.4g dBm (%.0f W) ' ...
        'at boresight; holding the sector EIRP at wide steering angles ' ...
        'implies more. ITU table density is 59.27-62.28 dBm/MHz.'], ...
        sectorEirp_dBm, conducted_dBm, 10^((conducted_dBm - 30) / 10));
    params.metadata.deploymentSource = ['ITU 5D/716 Annex 4.4 Table 5-1, 2-3 GHz macro ' ...
        '(height, radius); other deployment fields inherited'];
    params.metadata.notes = ['antenna-face EIRP only; ' ...
        'no path loss / no clutter / no receiver / no aggregation; ' ...
        'one-site / one-sector; sector EIRP set by an assumed power ' ...
        'tier by analogy to 47 CFR 27.50, not the ITU table value of ' ...
        '72.28 dBm over 10 or 20 MHz'];
end

function md = metadata4p9(md, density_dBmPerMHz, sectorEirp_dBm, conducted_dBm)
%METADATA4P9 Labels and provenance for the 4.9 GHz band.
    md.bandLabel        = '4.4-4.94 GHz (4400-4940 MHz, TDD)';
    md.sourceDefault    = sprintf(['4.4-4.94 GHz macro: ITU-R 5D/989 Annex ' ...
        '4.4 Table 18 AAS antenna (4 400-4 800 MHz; same values in 5D/716 ' ...
        'Table 9, 1 710-4 990 MHz); power %.4g dBm/MHz (%s tier, see ' ...
        'powerBasis); Table 11 BS height and cell radius'], ...
        density_dBmPerMHz, md.powerTier);
    md.antennaSource    = ['ITU-R WP 5D, Annex 4.4 to Doc. 5D/989, Table 18 ' ...
        '(4 400-4 800 MHz, macro); Annex 4.4 to Doc. 5D/716, Table 9 ' ...
        '(1 710-4 990 MHz, macro) has the same values'];
    % ITU density: 72.28 dBm over 100 or 40 MHz = 52.28 or 56.26 dBm/MHz.
    ituDensity = 72.28 - 10 * log10([100 40]);
    md.powerAssumptionNote = sprintf(['Mixed assumption: ITU 4x8 panel ' ...
        '(72.28 dBm over a 40 to 100 MHz channel, %.2f-%.2f dBm/MHz) ' ...
        'driven to %.4g dBm / 100 MHz, %.1f to %.1f dB above the ITU ' ...
        'density. Conducted power %.4g dBm (%.0f W) at boresight; holding ' ...
        'the sector EIRP at wide steering angles implies more.'], ...
        ituDensity(1), ituDensity(2), sectorEirp_dBm, ...
        density_dBmPerMHz - ituDensity(2), density_dBmPerMHz - ituDensity(1), ...
        conducted_dBm, 10^((conducted_dBm - 30) / 10));
    md.deploymentSource = ['ITU-R 5D/989 Annex 4.4 Table 11, 4.4-4.8 GHz ' ...
        'macro (height, radius; same values in 5D/716 Table 6-1, 3-6 GHz); ' ...
        'other deployment fields inherited'];
    md.notes = ['antenna-face EIRP only; ' ...
        'no path loss / no clutter / no receiver / no aggregation; ' ...
        'one-site / one-sector; EIRP per 100 MHz channel, not for the ' ...
        'whole band; sector EIRP is a study assumption; the baseline ' ...
        'heatmap equals the 2.7 GHz rural-tier heatmap because the ' ...
        'antenna, geometry and power are the same'];
end
