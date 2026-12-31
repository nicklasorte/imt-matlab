function params = r23ScenarioPreset(presetName, varargin)
%R23SCENARIOPRESET Named, source-grounded R23 scenario preset builder.
%
%   PARAMS = r23ScenarioPreset(PRESETNAME)
%   PARAMS = r23ScenarioPreset(PRESETNAME, 'Name', Value, ...)
%
%   Lightweight reproducibility / configuration layer on top of
%   r23DefaultParams. Returns a nested params struct ready to pass to
%   runR23AasEirpCdfGrid, with explicit scenario metadata so named R23
%   study scenarios can be run consistently and compared safely.
%
%   This is NOT a new propagation model, scheduler, or network-loading
%   implementation. It is a thin wrapper that selects baseline geometry,
%   stamps scenario / source metadata, and forwards optional field
%   overrides into the existing r23DefaultParams struct.
%
%   Supported PRESETNAME values:
%       "urban-baseline"
%           - environment             = "urban"
%           - cellRadius_m            = 400
%           - bsHeight_m              = 18
%           - bsDensityPerKm2         = 10
%           - numUesPerSector         = 3
%           - maxEirpPerSector_dBm    = 78.3
%           - channelBandwidth_MHz    = 100
%           - randomSeed              = 20260101 (stable, reproducible)
%
%       "suburban-baseline"
%           - environment             = "suburban"
%           - cellRadius_m            = 800
%           - bsHeight_m              = 20
%           - bsDensityPerKm2         = 2.4
%           - numUesPerSector         = 3
%           - maxEirpPerSector_dBm    = 78.3
%           - channelBandwidth_MHz    = 100
%           - randomSeed              = 20260102 (stable, reproducible)
%
%       "2p7ghz-urban"
%           2.7 GHz band option (built on imtBandDefaultParams('2p7ghz')):
%           ITU 1 710-4 990 MHz 4x8 AAS antenna; power per powerTier (default
%           rural tier, by analogy to 47 CFR 27.50).
%           - environment             = "urban"
%           - cellRadius_m            = 400   (ITU 2-3 GHz table)
%           - bsHeight_m              = 20    (ITU 2-3 GHz table)
%           - bsDensityPerKm2         = 10    (inherited)
%           - numUesPerSector         = 3
%           - maxEirpPerSector_dBm    = 85    (65 dBm/MHz x 100 MHz)
%           - channelBandwidth_MHz    = 100   (2700-2800 MHz)
%           - randomSeed              = 20261101
%
%       "2p7ghz-suburban"
%           - environment             = "suburban"
%           - cellRadius_m            = 800
%           - bsHeight_m              = 25
%           - bsDensityPerKm2         = 2.4   (inherited)
%           - numUesPerSector         = 3
%           - maxEirpPerSector_dBm    = 85
%           - channelBandwidth_MHz    = 100
%           - randomSeed              = 20261102
%
%       "4p9ghz-urban", "4p9ghz-suburban"
%           4.4-4.94 GHz band option (imtBandDefaultParams('4p9ghz')):
%           ITU 4x8 AAS antenna, 65 dBm/MHz = 85 dBm / 100 MHz (study
%           assumption), 4400-4940 MHz.
%           - urban: 400 m, 20 m, 10 BS/km2, randomSeed 20261231
%           - suburban: 800 m, 25 m, 2.4 BS/km2, randomSeed 20261232
%
%   Optional name-value overrides (forwarded into the corresponding
%   nested params field; unknown names raise an error):
%       'numUesPerSector'        -> params.ue.numUesPerSector
%       'maxEirpPerSector_dBm'   -> params.bs.maxEirpPerSector_dBm
%       'channelBandwidth_MHz'   -> params.bs.channelBandwidth_MHz. The 2.7
%                                   and 4.9 GHz presets keep the tier's
%                                   dBm/MHz, so the sector EIRP changes too
%                                   (65 dBm/MHz: 85 dBm over 100 MHz, 88.01
%                                   dBm over 200 MHz), unless
%                                   maxEirpPerSector_dBm is also given.
%       'cellRadius_m'           -> params.deployment.cellRadius_m
%       'bsHeight_m'             -> params.deployment.bsHeight_m
%       'randomSeed'             -> params.sim.randomSeed
%       'numSnapshots'           -> params.sim.numSnapshots
%       'powerTier'              -> 2.7 GHz presets only: 'rural'
%                                   (default, 65 dBm/MHz = 85 dBm),
%                                   'nonrural' (62.15 dBm/MHz = 82.15 dBm),
%                                   'itu10mhz' (82.28 dBm), 'itu20mhz'
%                                   (79.27 dBm);
%                                   4.9 GHz presets: 'baseline' (default,
%                                   85 dBm), 'plus3db' (88 dBm);
%                                   see imtBandPowerTier. A maxEirpPerSector_dBm
%                                   override still wins over the tier.
%
%   Source-grounding:
%       Both presets share the R23 7.125-8.4 GHz Extended AAS macro
%       antenna table (8x16 sub-array, 6.4 dBi element gain, 90/65 deg
%       beamwidths, 30 dB front-to-back, 0.5/2.1/0.7 lambda spacings,
%       3 deg sub-array downtilt, 6 deg mechanical downtilt) and the
%       78.3 dBm / 100 MHz sector peak EIRP (46.1 dBm conducted +
%       32.2 dBi peak gain).
%
%   Reference-only metadata (NOT active in EIRP-grid computation):
%       params.metadata.referenceOnly.networkLoadingFactor = 0.20
%       params.metadata.referenceOnly.bsTddActivityFactor  = 0.75
%
%       These are stamped for traceability against R23 study assumptions.
%       The current MVP does not model network loading, TDD activity,
%       clutter, rooftop, or scheduler behaviour. Rooftop / clutter /
%       below-rooftop values are NOT exposed at the preset layer.
%
%   Antenna-face EIRP only. No path loss, no clutter, no receiver
%   antenna, no I/N, no multi-site aggregation, no 19-site / 57-sector
%   deployment.
%
%   Examples:
%       params = r23ScenarioPreset("urban-baseline");
%       out    = runR23AasEirpCdfGrid(params);
%
%       params = r23ScenarioPreset("suburban-baseline");
%       out    = runR23AasEirpCdfGrid(params);
%
%       params = r23ScenarioPreset("urban-baseline", ...
%                                  "numUesPerSector", 10);
%       out    = runR23AasEirpCdfGrid(params);
%
%   See also: r23DefaultParams, runR23AasEirpCdfGrid,
%             compareR23ScenarioMetadata, runR23ScenarioPresetExample.

    if nargin < 1 || isempty(presetName)
        error('r23ScenarioPreset:missingPreset', ...
            ['PRESETNAME is required. Supported presets: ' ...
             '"urban-baseline", "suburban-baseline", "2p7ghz-urban", ' ...
             '"2p7ghz-suburban", "4p9ghz-urban", "4p9ghz-suburban".']);
    end
    if isstring(presetName) && isscalar(presetName)
        presetName = char(presetName);
    end
    if ~ischar(presetName)
        error('r23ScenarioPreset:badPreset', ...
            'PRESETNAME must be a char or scalar string.');
    end

    presetKey = lower(strtrim(presetName));

    band = '7ghz';
    switch presetKey
        case {'urban-baseline', 'urban_baseline', 'urbanbaseline'}
            canonicalName     = 'urban-baseline';
            scenarioCategory  = 'baseline';
            environment       = 'urban';
            cellRadius_m      = 400;
            bsHeight_m        = 18;
            bsDensityPerKm2   = 10;
            numUesPerSector   = 3;
            maxEirpDbm        = 78.3;
            channelBwMHz      = 100;
            randomSeed        = 20260101;
            sourceReference   = ['ITU-R R23 7.125-8.4 GHz macro urban ' ...
                                 'baseline assumptions (Extended AAS, ' ...
                                 '8x16 sub-array, 78.3 dBm sector EIRP / ' ...
                                 '100 MHz)'];

        case {'suburban-baseline', 'suburban_baseline', 'suburbanbaseline'}
            canonicalName     = 'suburban-baseline';
            scenarioCategory  = 'baseline';
            environment       = 'suburban';
            cellRadius_m      = 800;
            bsHeight_m        = 20;
            bsDensityPerKm2   = 2.4;
            numUesPerSector   = 3;
            maxEirpDbm        = 78.3;
            channelBwMHz      = 100;
            randomSeed        = 20260102;
            sourceReference   = ['ITU-R R23 7.125-8.4 GHz macro suburban ' ...
                                 'baseline assumptions (Extended AAS, ' ...
                                 '8x16 sub-array, 78.3 dBm sector EIRP / ' ...
                                 '100 MHz)'];

        case {'2p7ghz-urban', '2p7ghz_urban', '2p7ghzurban'}
            band              = '2p7ghz';
            canonicalName     = '2p7ghz-urban';
            scenarioCategory  = 'band-2p7ghz';
            environment       = 'urban';
            cellRadius_m      = 400;
            bsHeight_m        = 20;
            bsDensityPerKm2   = 10;
            numUesPerSector   = 3;
            maxEirpDbm        = 65 + 10 * log10(100);
            channelBwMHz      = 100;
            randomSeed        = 20261101;
            sourceReference   = ['2.7 GHz macro urban: ITU-R 5D/716 Annex ' ...
                                 '4.4 Table 9 AAS antenna (4x8 sub-array), ' ...
                                 'power per powerTier (default 65 dBm/MHz ' ...
                                 '= 85 dBm / 100 MHz, rural tier by analogy ' ...
                                 'to 47 CFR 27.50), Table 5-1 2-3 GHz BS ' ...
                                 'height / cell radius'];

        case {'2p7ghz-suburban', '2p7ghz_suburban', '2p7ghzsuburban'}
            band              = '2p7ghz';
            canonicalName     = '2p7ghz-suburban';
            scenarioCategory  = 'band-2p7ghz';
            environment       = 'suburban';
            cellRadius_m      = 800;
            bsHeight_m        = 25;
            bsDensityPerKm2   = 2.4;
            numUesPerSector   = 3;
            maxEirpDbm        = 65 + 10 * log10(100);
            channelBwMHz      = 100;
            randomSeed        = 20261102;
            sourceReference   = ['2.7 GHz macro suburban: ITU-R 5D/716 ' ...
                                 'Annex 4.4 Table 9 AAS antenna (4x8 ' ...
                                 'sub-array), power per powerTier (default ' ...
                                 '65 dBm/MHz = 85 dBm / 100 MHz, rural tier ' ...
                                 'by analogy to 47 CFR 27.50), Table 5-1 ' ...
                                 '2-3 GHz BS height / cell radius'];

        case {'4p9ghz-urban', '4p9ghz_urban', '4p9ghzurban'}
            band              = '4p9ghz';
            canonicalName     = '4p9ghz-urban';
            scenarioCategory  = 'band-4p9ghz';
            environment       = 'urban';
            cellRadius_m      = 400;
            bsHeight_m        = 20;
            bsDensityPerKm2   = 10;
            numUesPerSector   = 3;
            maxEirpDbm        = 65 + 10 * log10(100);
            channelBwMHz      = 100;
            randomSeed        = 20261231;
            sourceReference   = ['4.4-4.94 GHz macro urban: ITU-R 5D/989 ' ...
                                 'Annex 4.4 Table 18 AAS antenna (4x8 ' ...
                                 'sub-array), power per powerTier (default ' ...
                                 '65 dBm/MHz = 85 dBm / 100 MHz, study ' ...
                                 'assumption), Table 11 BS height / cell ' ...
                                 'radius'];

        case {'4p9ghz-suburban', '4p9ghz_suburban', '4p9ghzsuburban'}
            band              = '4p9ghz';
            canonicalName     = '4p9ghz-suburban';
            scenarioCategory  = 'band-4p9ghz';
            environment       = 'suburban';
            cellRadius_m      = 800;
            bsHeight_m        = 25;
            bsDensityPerKm2   = 2.4;
            numUesPerSector   = 3;
            maxEirpDbm        = 65 + 10 * log10(100);
            channelBwMHz      = 100;
            randomSeed        = 20261232;
            sourceReference   = ['4.4-4.94 GHz macro suburban: ITU-R 5D/989 ' ...
                                 'Annex 4.4 Table 18 AAS antenna (4x8 ' ...
                                 'sub-array), power per powerTier (default ' ...
                                 '65 dBm/MHz = 85 dBm / 100 MHz, study ' ...
                                 'assumption), Table 11 BS height / cell ' ...
                                 'radius'];

        otherwise
            error('r23ScenarioPreset:unknownPreset', ...
                ['Unknown scenario preset "%s". Supported presets: ' ...
                 '"urban-baseline", "suburban-baseline", "2p7ghz-urban", ' ...
                 '"2p7ghz-suburban", "4p9ghz-urban", "4p9ghz-suburban".'], presetName);
    end

    % ---- caller overrides (parsed first: powerTier shapes the base) ---
    overrides = parseOverrides(varargin);

    % ---- build base nested params from r23DefaultParams ---------------
    if strcmp(band, '7ghz')
        if isfield(overrides, 'powerTier')
            error('r23ScenarioPreset:powerTierRequiresBand', ...
                '''powerTier'' applies only to the 2.7 and 4.9 GHz presets.');
        end
        params = r23DefaultParams(environment);
    elseif isfield(overrides, 'powerTier')
        params = imtBandDefaultParams(band, environment, ...
            'powerTier', overrides.powerTier);
        maxEirpDbm = params.bs.maxEirpPerSector_dBm;
    else
        params = imtBandDefaultParams(band, environment);
    end

    % ---- pin baseline canonical fields --------------------------------
    params.deployment.cellRadius_m       = cellRadius_m;
    params.deployment.bsHeight_m         = bsHeight_m;
    params.deployment.bsDensityPerKm2    = bsDensityPerKm2;
    params.deployment.interSiteDistance_m = sqrt(3) * cellRadius_m;

    params.ue.numUesPerSector            = numUesPerSector;
    params.bs.maxEirpPerSector_dBm       = maxEirpDbm;
    params.bs.channelBandwidth_MHz       = channelBwMHz;
    params.sim.randomSeed                = randomSeed;

    % ---- apply caller overrides ---------------------------------------
    overrideRecord = struct();
    if isfield(overrides, 'powerTier')
        overrideRecord.powerTier = params.metadata.powerTier;
    end
    if isfield(overrides, 'numUesPerSector')
        params.ue.numUesPerSector = overrides.numUesPerSector;
        overrideRecord.numUesPerSector = overrides.numUesPerSector;
    end
    if isfield(overrides, 'maxEirpPerSector_dBm')
        params.bs.maxEirpPerSector_dBm = overrides.maxEirpPerSector_dBm;
        overrideRecord.maxEirpPerSector_dBm = overrides.maxEirpPerSector_dBm;
    end
    if isfield(overrides, 'channelBandwidth_MHz')
        if ~strcmp(band, '7ghz') && ~isfield(overrides, 'maxEirpPerSector_dBm')
            % A power tier is a density: the EIRP follows the bandwidth.
            params = imtBandSetChannelBandwidth(params, overrides.channelBandwidth_MHz);
        end
        params.bs.channelBandwidth_MHz = overrides.channelBandwidth_MHz;
        overrideRecord.channelBandwidth_MHz = overrides.channelBandwidth_MHz;
    end
    if isfield(overrides, 'cellRadius_m')
        params.deployment.cellRadius_m = overrides.cellRadius_m;
        params.deployment.interSiteDistance_m = ...
            sqrt(3) * overrides.cellRadius_m;
        overrideRecord.cellRadius_m = overrides.cellRadius_m;
    end
    if isfield(overrides, 'bsHeight_m')
        params.deployment.bsHeight_m = overrides.bsHeight_m;
        overrideRecord.bsHeight_m = overrides.bsHeight_m;
    end
    if isfield(overrides, 'randomSeed')
        params.sim.randomSeed = overrides.randomSeed;
        overrideRecord.randomSeed = overrides.randomSeed;
    end
    if isfield(overrides, 'numSnapshots')
        params.sim.numSnapshots = overrides.numSnapshots;
        overrideRecord.numSnapshots = overrides.numSnapshots;
    end

    % ---- stamp scenario metadata --------------------------------------
    if ~isfield(params, 'metadata') || ~isstruct(params.metadata)
        params.metadata = struct();
    end
    params.metadata.scenarioPreset    = canonicalName;
    params.metadata.scenarioCategory  = scenarioCategory;
    params.metadata.sourceReference   = sourceReference;
    params.metadata.reproducible      = true;
    params.metadata.presetOverrides   = overrideRecord;
    if isfield(overrides, 'maxEirpPerSector_dBm')
        params.metadata.eirpIsExplicit = true;   % don't rescale it with bandwidth
    end

    % Reference-only metadata for traceability. These fields are NOT
    % active in the current EIRP-grid computation: the runner does not
    % apply network loading or TDD activity. Rooftop / clutter /
    % below-rooftop values are intentionally NOT exposed here -- the
    % MVP is antenna-face EIRP only.
    refOnly = struct();
    refOnly.notes                  = ['reference-only metadata; ' ...
                                       'NOT active in current ' ...
                                       'antenna-face EIRP-grid run'];
    refOnly.networkLoadingFactor   = params.bs.networkLoadingFactor;
    refOnly.bsTddActivityFactor    = params.bs.tddActivityFactor;
    params.metadata.referenceOnly  = refOnly;
end

% =====================================================================

function overrides = parseOverrides(args)
%PARSEOVERRIDES Validate and collect supported name-value overrides.
    overrides = struct();
    if isempty(args)
        return;
    end
    if mod(numel(args), 2) ~= 0
        error('r23ScenarioPreset:badOverrides', ...
            'Overrides must be supplied as Name, Value pairs.');
    end

    supported = { ...
        'numUesPerSector', ...
        'maxEirpPerSector_dBm', ...
        'channelBandwidth_MHz', ...
        'cellRadius_m', ...
        'bsHeight_m', ...
        'randomSeed', ...
        'numSnapshots', ...
        'powerTier'};

    for k = 1:2:numel(args)
        name = args{k};
        if isstring(name) && isscalar(name)
            name = char(name);
        end
        if ~ischar(name)
            error('r23ScenarioPreset:badOverrideName', ...
                'Override names must be char/string scalars.');
        end
        match = '';
        for s = 1:numel(supported)
            if strcmpi(name, supported{s})
                match = supported{s};
                break;
            end
        end
        if isempty(match)
            error('r23ScenarioPreset:unknownOverride', ...
                ['Unsupported override "%s". Supported overrides: %s'], ...
                name, strjoin(supported, ', '));
        end
        value = args{k+1};
        validateOverrideValue(match, value);
        overrides.(match) = value;
    end
end

function validateOverrideValue(name, value)
    switch name
        case {'numUesPerSector', 'numSnapshots'}
            if ~(isnumeric(value) && isscalar(value) && isfinite(value) && ...
                    value >= 1 && value == floor(value))
                error('r23ScenarioPreset:badOverrideValue', ...
                    '%s must be a positive integer.', name);
            end
        case {'maxEirpPerSector_dBm', 'channelBandwidth_MHz', ...
              'cellRadius_m', 'bsHeight_m'}
            if ~(isnumeric(value) && isscalar(value) && isfinite(value) && ...
                    value > 0)
                error('r23ScenarioPreset:badOverrideValue', ...
                    '%s must be a finite positive scalar.', name);
            end
        case 'powerTier'
            % Checked against the preset's band by imtBandDefaultParams.
            % Empty selects the band's default tier.
            if ~(isempty(value) || ischar(value) || (isstring(value) && isscalar(value)))
                error('imtBandPowerTier:badTier', ...
                    'POWERTIER must be a char or scalar string.');
            end
        case 'randomSeed'
            if ~(isnumeric(value) && isscalar(value) && isfinite(value))
                error('r23ScenarioPreset:badOverrideValue', ...
                    '%s must be a finite numeric scalar.', name);
            end
    end
end
