function results = test_redteam_w2_part06()
%TEST_REDTEAM_W2_PART06 Checks for red team wave 2, part 6 (RT-602 to RT-618).
%   Findings: reviews/red-team/2026-12-30-part-06.md.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@rt602, @rt603, @rt604, @rt605, @rt606, ...
        @rt606b, @rt607, @rt607b, @rt608, @rt609, @rt610, @rt611, @rt612, @rt613, @rt613b, @rt614, @rt615, ...
        @rt616, @rt617, @rt618});
end

function a = small(varargin)
    a = [{'numMc', 5, 'seed', 3, 'azGridDeg', -60:30:60, 'elGridDeg', -12:6:0}, varargin];
end

function o = run(varargin)
    a = small(varargin{:});
    o = runR23AasEirpCdfGrid(a{:});
end

function o = runP(p, varargin)
    a = small(varargin{:});
    o = runR23AasEirpCdfGrid(p, a{:});
end

function id = idOf(varargin)
    id = thrownId(@() run(varargin{:}));
end

function tf = warns(f, id)
% True when F raises the warning ID. It becomes an error, so a later warning
% can't hide it.
    state = warning;
    warning('error', id); %#ok<CTPCT>
    tf = strcmp(thrownId(f), id);
    warning('on', id);
    warning(state);
end

function r = rt602(r)
    p = r23DefaultParams('urban'); p.deployment.environment = 'suburban';
    r = recordCheck(r, strcmp(thrownId(@() runP(p)), 'runR23AasEirpCdfGrid:environmentGeometryMismatch'), ...
        'RT-602: suburban label on urban height and radius errors');
    p = imtBandDefaultParams('2p7ghz', 'suburban'); p.deployment.environment = 'urban';
    r = recordCheck(r, strcmp(thrownId(@() runP(p)), 'runR23AasEirpCdfGrid:environmentGeometryMismatch'), ...
        'RT-602: same at 2.7 GHz');
    p = r23DefaultParams('urban'); p.deployment.bsHeight_m = 30; p.deployment.cellRadius_m = 500;
    o = runP(p);
    r = recordCheck(r, o.sector.bsHeight_m == 30 && o.sector.cellRadius_m == 500, ...
        'RT-602: a deliberate height and radius edit runs');
end

function r = rt603(r)
    q = r23DefaultParams(); q.bs.maxEirpPerSector_dBm = 50; q.ue_ = q.ue; q = rmfield(q, 'ue');
    bad = {struct('bs', struct('maxEirpPerSector_dBm', 50)), q, NaN, 'text', {1}, true};
    ok = true;
    for i = 1:numel(bad)
        ok = ok && strcmp(thrownId(@() run('params', bad{i})), 'runR23AasEirpCdfGrid:badParams');
    end
    r = recordCheck(r, ok, 'RT-603: a params value that isn''t a complete struct errors');
    p = r23DefaultParams();
    r = recordCheck(r, strcmp(thrownId(@() runP(p, 'params', p)), 'runR23AasEirpCdfGrid:paramsGivenTwice'), ...
        'RT-603: params given twice errors');
    a = run('params', p); b = run('params', []);
    r = recordCheck(r, isequal(a.stats.counts, b.stats.counts), 'RT-603: a complete struct and [] still run');
end

function r = rt604(r)
    ok = true;
    for v = {-60, '60', [60 90 120], -1, 400, 0, NaN}
        p = r23DefaultParams(); p.deployment.sectorHalfWidthDeg = v{1};
        ok = ok && strcmp(thrownId(@() runP(p)), 'runR23AasEirpCdfGrid:invalidDeployment');
    end
    r = recordCheck(r, ok, 'RT-604: a bad sector half-width errors');
end

function r = rt605(r)
    f = [tempname '.json']; c = onCleanup(@() delete(f)); %#ok<NASGU>
    o = run('outputMetadataPath', f, 'prbWeighting', struct(), 'layering', struct('rank', 2), ...
        'epre', struct(), 'ssb', struct(), 'activityWeightedCdf', true, 'activityModel', 'frame');
    m = jsondecode(fileread(f));
    names = {'includesPrbWeighting', 'includesLayering', 'includesEpre', 'includesSsbSweep', ...
        'includesSubband', 'prbWeightingConfig', 'layeringConfig', 'epreConfig', 'ssbConfig'};
    r = recordCheck(r, all(isfield(m, names)) && m.includesPrbWeighting && ~m.includesSubband, ...
        'RT-605: the sidecar file lists the layers that ran');
    r = recordCheck(r, abs(m.activityActiveFraction - o.metadata.activityActiveFraction) <= 1e-9 && ...
        abs(m.activityActiveFraction - 62.016/560) <= 1e-9, 'RT-605: and the activity fraction of the run');
end

function r = rt606(r)
    % Three aligned beams at full power: 78.3 + 10*log10(3) = 83.0712 dBm.
    s = r23PowerSemanticsSelfCheck(81.56, 78.3, 78.3, false, 'NumBeams', 3);
    t = r23PowerSemanticsSelfCheck(83.08, 78.3, 78.3, false, 'NumBeams', 3);
    u = r23PowerSemanticsSelfCheck(78.31, 78.3, 73.53, true, 'NumBeams', 3);
    r = recordCheck(r, strcmp(s.status, 'pass') && strcmp(t.status, 'fail') && strcmp(u.status, 'fail'), ...
        'RT-606: with no split, the limit is the sum of the beams');
    o = runR23AasEirpCdfGrid('splitSectorPower', false, 'numMc', 60, 'seed', 1, 'numUesPerSector', 10, ...
        'azGridDeg', -60:3:60, 'elGridDeg', -12:1:0);
    m = o.selfCheck.powerSemantics.observedMaxGridEirp_dBm;
    r = recordCheck(r, m > 78.3 && m <= 88.3, sprintf('RT-606: a long run without a split finishes (%.2f dBm)', m));
end

function r = rt606b(r)
    % 1 to 6 UEs, no split: the limit is six full beams.
    o = run('splitSectorPower', false, 'ueCountModel', 'uniform', 'maxUesPerSector', 6);
    r = recordCheck(r, abs(o.selfCheck.powerSemantics.limit_dBm - (78.3 + 10*log10(6))) <= 1e-9, ...
        'RT-606: a variable UE count uses its largest count');
end

function r = rt607b(r)
    a = run('splitSectorPower', false);
    b = runR23AasEirpCdfGrid(a.nestedParams);
    r = recordCheck(r, isequal(a.stats.counts, b.stats.counts), 'RT-607: no power split is kept');
    g = {'aasGeometryPreset', 'ctia_7ghz_1x6'};
    a = run(g{:}, 'maxEirpPerSector_dBm', 70);
    b = runR23AasEirpCdfGrid(a.nestedParams, g{:});
    r = recordCheck(r, b.metadata.sectorEirpDbm == 70 && isequal(a.stats.counts, b.stats.counts), ...
        'RT-607: an explicit EIRP is kept when the geometry preset is repeated');
    a = run(g{:}); b = runR23AasEirpCdfGrid(a.nestedParams, g{:});
    r = recordCheck(r, isequal(a.stats.counts, b.stats.counts), ...
        'RT-607: the preset''s own power is kept too');
end

function r = rt607(r)
    a = run('numUesPerSector', 10, 'percentiles', [10 50], 'splitSectorPower', true, ...
        'networkLoadingFactor', 0.4);
    b = runR23AasEirpCdfGrid(a.nestedParams);
    r = recordCheck(r, isequal(a.stats.counts, b.stats.counts) && ...
        isequal(a.percentileMaps.values, b.percentileMaps.values), ...
        'RT-607: a run from out.nestedParams gives the same result');
    r = recordCheck(r, a.params.numUesPerSector == 10 && a.nestedParams.bs.networkLoadingFactor == 0.4, ...
        'RT-607: the returned params hold the flat options');
end

function r = rt608(r)
    tb = struct('fram', struct('loadFactor', 0.6));
    r = recordCheck(r, strcmp(idOf('ssb', struct('enable', false, 'timeBudget', tb), ...
        'activityWeightedCdf', true, 'activityModel', 'frame'), ...
        'imtAasTimeWeightedGrid:unknownTimeBudgetField'), ...
        'RT-608: a misspelled budget errors with the sweep off');
    tb = struct('frame', struct('loadFactr', 0.6));
    r = recordCheck(r, strcmp(idOf('ssb', struct('enable', false, 'timeBudget', tb)), ...
        'imtAasDlFrameTimeBudget:unknownField'), 'RT-608: so does a misspelled frame field');
    tb = struct('frame', 5);
    r = recordCheck(r, strcmp(idOf('ssb', struct('timeBudget', tb)), 'imtAasCheckTimeBudget:badFrame'), ...
        'RT-608: a frame that isn''t a struct errors');
end

function r = rt609(r)
    r = recordCheck(r, strcmp(idOf('externalBeamFile', 'vendor.mat'), ...
        'runR23AasEirpCdfGrid:externalFileNeedsMode'), 'RT-609: a beam file without its mode errors');
    c = {{'codebookOversample', [2 2]}, {'tddActivityFactor', 0.5}, {'networkLoadingFactor', 0.5}, ...
        {'activityModel', 'frame'}, {'activityOffFloorUses', 'envelope'}, {'activityOffFloorDbm', 3}, ...
        {'minUesPerSector', 2}, {'maxUesPerSector', 5}, {'meanUesPerSector', 4}, ...
        {'gainBinEdgesDbi', -50:50}, {'pointingAzBinEdgesDeg', -60:60}, {'pointingElBinEdgesDeg', -50:5}, ...
        {'activityWeightedCdf', true, 'activityOffFloorUses', 'envelope'}, ...
        {'activityWeightedCdf', true, 'activityModel', 'frame', 'networkLoadingFactor', 0.9}, ...
        {'externalBeamSelectionMode', 'exhaustive'}, {'externalBeamsetOpts', struct('verbose', false)}};
    miss = '';
    for i = 1:numel(c)
        if ~warns(@() run(c{i}{:}), 'runR23AasEirpCdfGrid:optionHasNoEffect')
            miss = [miss ' ' c{i}{1}]; %#ok<AGROW>
        end
    end
    r = recordCheck(r, isempty(miss), ['RT-609: an option that isn''t in use warns.' miss]);
    c = {{'tddActivityFactor', 7}, {'networkLoadingFactor', -2}, {'activityModel', 'fram'}, ...
        {'minUesPerSector', NaN}, {'maxUesPerSector', -1}, {'meanUesPerSector', 'x'}, ...
        {'gainBinEdgesDbi', NaN}, {'pointingAzBinEdgesDeg', 'text'}, {'codebookOversample', -1}};
    miss = '';
    for i = 1:numel(c)
        if isempty(thrownId(@() run(c{i}{:}))), miss = [miss ' ' c{i}{1}]; end %#ok<AGROW>
    end
    r = recordCheck(r, isempty(miss), ['RT-609: and a bad value errors.' miss]);
end

function r = rt610(r)
    r = recordCheck(r, strcmp(idOf('externalBeamsetOpts', struct('validateEnvelop', false)), ...
        'runR23AasEirpCdfGrid:externalBeamsetOpts:unknownOption') || ...
        contains(idOf('externalBeamsetOpts', struct('validateEnvelop', false)), 'unknownOption'), ...
        'RT-610: a misspelled loader option errors');
end

function r = rt611(r)
    miss = '';
    for s = {'layering', 'prbWeighting', 'subband', 'epre', 'ssb'}
        for v = {-1, 0.2, 2, Inf, [1 2 3], 'false'}
            if ~strcmp(idOf(s{1}, struct('enable', v{1})), 'runR23AasEirpCdfGrid:invalidFlag')
                miss = [miss ' ' s{1}]; %#ok<AGROW>
            end
        end
    end
    r = recordCheck(r, isempty(miss), ['RT-611: an enable flag must be 0 or 1.' miss]);
end

function r = rt612(r)
    o = run('band', '2p7ghz', 'band', '4p9ghz');
    q = run('band', '2p7ghz', 'powerTier', 'rural', 'powerTier', 'itu20mhz');
    % 59.27 dBm/MHz over 100 MHz.
    r = recordCheck(r, strcmp(o.metadata.band, '4p9ghz') && strcmp(q.metadata.powerTier, 'itu20mhz') && ...
        abs(q.metadata.sectorEirpDbm - 79.27) <= 0.005, 'RT-612: the last of a repeated name wins');
end

function r = rt613(r)
    miss = '';
    c = {'deployment.sectorAzimuthDeg', 'deployment.bsDensityPerKm2', 'deployment.belowRooftopFraction', ...
        'deployment.numSectorsPerSite', 'deployment.sectorAzimuthsDeg', 'deployment.interSiteDistance_m', ...
        'ue.maxOutputPower_dBm', 'ue.antennaGain_dBi', 'ue.bodyLoss_dB', 'ue.indoorFraction', ...
        'ue.p0Pusch_dBmPerRb', 'ue.alpha', 'bs.networkLoadingOptions', 'aas.model', 'aas.polarization', ...
        'aas.elementGainIncludesOhmicLoss', 'aas.arrayOhmicLoss_dB', ...
        'aas.conductedPowerPerSubarrayBeforeOhmic_dBm'};
    for i = 1:numel(c)
        k = strsplit(c{i}, '.');
        p = r23DefaultParams(); p.(k{1}).(k{2}) = 0.123;
        if ~warns(@() runP(p), 'runR23AasEirpCdfGrid:nestedParamHasNoEffect')
            miss = [miss ' ' c{i}]; %#ok<AGROW>
        end
    end
    r = recordCheck(r, isempty(miss), ['RT-613: an edited param with no effect warns.' miss]);
    r = recordCheck(r, ~warns(@() runP(r23DefaultParams()), 'runR23AasEirpCdfGrid:nestedParamHasNoEffect'), 'RT-613: the defaults don''t');
end

function r = rt613b(r)
    ok = true;
    for v = {{'cellRadius_m', 500}, {'channelBandwidth_MHz', 20}}
        p = r23ScenarioPreset('urban-baseline', v{1}{:});
        a = runP(p);
        ok = ok && ~warns(@() runP(p), 'runR23AasEirpCdfGrid:nestedParamHasNoEffect') && ...
            ~warns(@() runR23AasEirpCdfGrid(a.nestedParams), 'runR23AasEirpCdfGrid:nestedParamHasNoEffect');
    end
    r = recordCheck(r, ok, 'RT-613: params from a scenario preset, or a rerun, don''t warn');
end

function r = rt614(r)
    miss = '';
    c = {{'azGridDeg', 'text'}, {'elGridDeg', [0 NaN]}, {'azGridDeg', {1}}, {'progressEvery', NaN}, ...
        {'progressEvery', -1}, {'progressEvery', 'ten'}};
    for i = 1:numel(c)
        if isempty(thrownId(@() run(c{i}{:}))), miss = [miss ' ' c{i}{1}]; end %#ok<AGROW>
    end
    for f = {'frequency_MHz', 'conductedPower_dBm', 'peakGain_dBi', 'channelBandwidth_MHz'}
        for v = {NaN, 'text'}
            p = r23DefaultParams(); p.bs.(f{1}) = v{1};
            if isempty(thrownId(@() runP(p))), miss = [miss ' ' f{1}]; end %#ok<AGROW>
        end
    end
    p = r23DefaultParams(); p.aas.horizontalCoverage_deg = NaN;
    if isempty(thrownId(@() runP(p))), miss = [miss ' horizontalCoverage_deg']; end
    r = recordCheck(r, isempty(miss), ['RT-614: a value of the wrong type or range errors.' miss]);
end

function r = rt615(r)
    b = run();
    miss = '';
    for f = {'elementGainDbi', 'arrayRows', 'sectorEirpDbm', 'aasGeometryPreset', 'mechanicalDowntiltDeg'}
        o = [];
        try, o = run(f{1}, []); catch, end %#ok<NOCOM>
        if isempty(o) || ~isequal(o.stats.counts, b.stats.counts), miss = [miss ' ' f{1}]; end %#ok<AGROW>
    end
    r = recordCheck(r, isempty(miss), ['RT-615: an empty geometry option gives the default.' miss]);
    p = r23DefaultParams(); p.sim.percentiles = []; p.sim.randomSeed = [];
    a = runR23AasEirpCdfGrid(p, 'numMc', 5, 'azGridDeg', -60:30:60, 'elGridDeg', -12:6:0);
    c = runR23AasEirpCdfGrid('numMc', 5, 'azGridDeg', -60:30:60, 'elGridDeg', -12:6:0);
    r = recordCheck(r, isequal(a.percentileMaps.percentiles, [1 5 10 20 50 80 90 95 99]) && ...
        isequal(a.stats.counts, c.stats.counts), 'RT-615: so does an empty nested sim value');
end

function r = rt616(r)
    p = r23DefaultParams(); p.sim.pointingSummaryStatistic = 'median';
    r = recordCheck(r, strcmp(thrownId(@() runP(p)), 'runR23AasEirpCdfGrid:badPointingStatistic'), ...
        'RT-616: a pointing statistic that isn''t calculated errors');
end

function [names, code, helpText] = runnerSource()
    t = regexprep(fileread(which('runR23AasEirpCdfGrid')), '\r', '');
    i = strfind(t, 'function names = knownFlatOptionNames()');
    j = i + strfind(t(i:end), '};'); j = j(1);
    names = regexp(t(i:j), '''(\w+)''', 'tokens');
    names = cellfun(@(c) c{1}, names, 'UniformOutput', false);
    lines = strsplit([t(1:i) t(j:end)], sprintf('\n'));
    isNote = ~cellfun(@isempty, regexp(lines, '^\s*%', 'once'));
    code = strjoin(lines(~isNote), sprintf('\n'));
    k = find(~isNote, 2);                       % function line, then the first code line
    helpText = strjoin(lines(2:k(2)-1), sprintf('\n'));
end

function r = rt617(r)
    [names, ~, h] = runnerSource();
    miss = names(cellfun(@(n) isempty(regexp(h, ['\<opts\.' n '\>'], 'once')), names));
    r = recordCheck(r, numel(names) > 50 && isempty(miss), ...
        ['RT-617: the help names every option. ' strjoin(miss, ' ')]);
end

function r = rt618(r)
    [names, code] = runnerSource();
    extra = names(cellfun(@(n) isempty(regexp(code, ['(''' n '''|\.' n '\>)'], 'once')), names));
    r = recordCheck(r, isempty(extra), ['RT-618: every name on the allow-list is read. ' strjoin(extra, ' ')]);
    miss = '';
    for c = {'layering', 'prbWeighting', 'subband', 'epre', 'ssb'}
        if ~contains(idOf(c{1}, struct('enabel', true)), 'unknownOption'), miss = [miss ' ' c{1}]; end %#ok<AGROW>
    end
    r = recordCheck(r, isempty(miss), ['RT-618: a misspelled field in each option struct errors.' miss]);
    o = run();
    want = {'clampElevation', true; 'splitSectorPower', true; 'computePointingHeatmap', true; ...
        'activityWeightedCdf', false; 'numUesPerSector', 3; 'numBeams', 3; 'ueCountModel', 'fixed'; ...
        'outputDomain', 'eirp'; 'outputFrame', 'global'; 'beamSelection', 'ideal'; ...
        'maxEirpPerSector_dBm', 78.3; 'deployment', 'macroUrban'; 'tddActivityFactor', 0.75; ...
        'networkLoadingFactor', 0.2; 'percentiles', [1 5 10 20 50 80 90 95 99]};
    miss = '';
    for i = 1:size(want, 1)
        if ~isequal(o.opts.(want{i, 1}), want{i, 2}), miss = [miss ' ' want{i, 1}]; end %#ok<AGROW>
    end
    r = recordCheck(r, isempty(miss), ['RT-618: defaults.' miss]);
    a = run('numUesPerSector', 5); b = run('numBeams', 2, 'numUesPerSector', 5);
    r = recordCheck(r, isequal(a.stats.counts, b.stats.counts) && b.metadata.numUesPerSector == 5, ...
        'RT-618: numUesPerSector wins over numBeams');
    s = run('environment', 'suburban');
    r = recordCheck(r, strcmp(s.stats.deployment, 'macroSuburban') && s.sector.bsHeight_m == 20 && ...
        s.sector.cellRadius_m == 800, 'RT-618: suburban runs with its own label, height, and radius');
    p = r23DefaultParams(); p.deployment.bsHeight_m = 25;
    h = runP(p);
    r = recordCheck(r, h.sector.bsHeight_m == 25 && ~isequal(h.stats.counts, o.stats.counts), ...
        'RT-618: a nested height edit reaches the result');
end
