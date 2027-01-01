function results = test_argument_checks()
%TEST_ARGUMENT_CHECKS Bad inputs stop at the function boundary.
%   Each input below used to return a value, or a result for another input. The
%   identifiers come from MATLAB R2025b.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@numbers, @grids, @structsAndText, @settingNames, @moreSettingNames, @lastSettingNames, @power, @stillValid});
end

function r = expect(r, label, id, varargin)
% Each function handle in VARARGIN must raise the identifier ID.
    got = cellfun(@thrownId, varargin, 'UniformOutput', false);
    bad = find(~strcmp(got, id));
    if ~isempty(bad)
        label = sprintf('%s. Call %d gave "%s"', label, bad(1), got{bad(1)});
    end
    r = recordCheck(r, isempty(bad), label);
end

function r = numbers(r)
    real_ = 'MATLAB:validators:mustBeReal'; fin = 'MATLAB:validators:mustBeFinite';
    num = 'MATLAB:validators:mustBeNumeric'; siz = 'MATLAB:validation:IncompatibleSize';
    p = imtAasDefaultParams();
    e = @(G) imt2020_single_element_pattern(0, 0, G, 30, 30, 65, 65);
    r = expect(r, 'imt2020_single_element_pattern: gain is one real finite number', num, @() e('a'));
    r = expect(r, '  not complex', real_, @() e(1+2i));
    r = expect(r, '  not NaN or Inf', fin, @() e(NaN), @() e(Inf));
    r = expect(r, '  not empty or a matrix', siz, @() e([]), @() e([1 2; 3 4]));
    r = expect(r, 'imt_aas_mechanical_tilt_transform: angles are finite', fin, ...
        @() imt_aas_mechanical_tilt_transform(NaN, 0, 6), @() imt_aas_mechanical_tilt_transform(0, Inf, 6));
    r = expect(r, 'imtAasElementPattern: angles are real', real_, ...
        @() imtAasElementPattern(1i, 0, p), @() imtAasElementPattern(0, 1i, p));
    k = 'MATLAB:validators:mustBeInRange';
    r = expect(r, 'imtAasPercentileKey: 0 to 100', k, @() imtAasPercentileKey(-7), @() imtAasPercentileKey(101));
    r = expect(r, '  one finite number', fin, @() imtAasPercentileKey(NaN));
    r = expect(r, 'Memory estimates reject complex sizes', 'estimate_aas_mc_memory:badInput', ...
        @() estimate_aas_mc_memory(1+2i, 2, 2), @() estimate_aas_mc_memory(2, 2, 1+2i));
    r = expect(r, '  in both functions', 'estimate_r23_mvp_cube_memory:badInput', @() estimate_r23_mvp_cube_memory(1+2i, 2, 2));
    r = expect(r, 'compute_cdf_per_grid_point: no +Inf EIRP', 'compute_cdf_per_grid_point:invalidEirp', ...
        @() compute_cdf_per_grid_point(cat(3, 1, Inf)));
    r = expect(r, '  no complex percentile', 'compute_cdf_per_grid_point:badPercentiles', ...
        @() compute_cdf_per_grid_point(rand(2, 2, 3), 50 + 1i));
end

function r = grids(r)
    p = imtAasDefaultParams(); vec = 'MATLAB:validators:mustBeVector'; num = 'MATLAB:validators:mustBeNumeric';
    M = [1 2; 3 4];
    r = expect(r, 'imt_r23_aas_eirp_grid: a grid is a vector', 'mustBeVectorOrEmpty:size', ...
        @() imt_r23_aas_eirp_grid(M, 0), @() imt_r23_aas_eirp_grid(0, M));
    r = expect(r, 'imtAasBeamGridPrep: a grid is a vector', vec, ...
        @() imtAasBeamGridPrep(M, 0, p), @() imtAasBeamGridPrep(0, M, p), @() imtAasBeamGridPrep([], 0, p));
    r = expect(r, '  of numbers', num, @() imtAasBeamGridPrep('abc', 0, p));
    r = expect(r, 'imtAasPointingHistogram: edges are numbers', num, ...
        @() imtAasPointingHistogram(0, 0, 'abc', 0:3), @() imtAasPointingHistogram(0, 0, 0:3, 'abc'));
    f = figure('Visible', 'off'); c = onCleanup(@() close(f)); %#ok<NASGU>
    r = expect(r, 'imtAasDrawMap: angles are finite', 'MATLAB:validators:mustBeFinite', ...
        @() imtAasDrawMap(axes(f), [1 NaN], 1:2, M), @() imtAasDrawMap(axes(f), 1:2, [1 Inf], M));
end

function r = structsAndText(r)
    st = 'mustBeStructOrEmpty:type'; az = -10:10:10; el = -5:5:5; p = imtAasDefaultParams();
    b = struct('steerAzDeg', 0, 'steerElDeg', -5); bs = get_default_bs();
    ue = sample_ue_positions_in_sector(bs, [], 1, 1); g = struct('azGridDeg', az, 'elGridDeg', el);
    r = expect(r, 'A settings input that isn''t a struct is an error', st, ...
        @() imtAasSubbandEnvelope(az, el, b, p, 'abc'), @() imtAasSubbandEnvelope(az, el, b, p, 7), ...
        @() compute_eirp_grid(bs, ue, g, [], 'abc'), @() imtAasSingleSectorParams('macroUrban', 7), ...
        @() imtAasElevationLabel('abc'));
    r = expect(r, 'imtAasPer1MHzDb: a number or a struct', 'imtAasPer1MHzDb:invalidSource', ...
        @() imtAasPer1MHzDb('abc'), @() imtAasPer1MHzDb({1}));
    r = expect(r, 'imtAasPatternCuts: the channel width is one positive number', 'imtAasPer1MHzDb:invalidBandwidth', ...
        @() imtAasPatternCuts(az, el, ones(3), 0, 0, NaN), @() imtAasPatternCuts(az, el, ones(3), 0, 0, -7));
    r = expect(r, 'imtAasElevationLabel: the name is text', 'MATLAB:validators:mustBeTextScalar', @() imtAasElevationLabel([], 7));
    r = expect(r, 'imtAasCheckSavedRun: the file exists', 'MATLAB:validators:mustBeFile', @() imtAasCheckSavedRun('no_such.mat', struct()));
end

function r = settingNames(r)
% A misspelled setting used to be ignored, so the call returned the default result.
    b = struct('steerAzDeg', [0; 10], 'steerElDeg', [-5; -5]); s = imtAasSingleSectorParams();
    prb = @(c) imtAasPrbWeights(1:2, c); lay = @(c) imtAasExpandUeLayers(b, s, c);
    grid = @(c) imtAasCreateDefaultSectorEirpGrid(2, 'macroUrban', c);
    r = expect(r, 'imtAasPrbWeights: a misspelled setting is an error', 'imtAasPrbWeights:unknownOption', ...
        @() prb(struct('sigma', 0.5)), @() prb(struct('mode', 'random', 'Spread', 0)));
    r = expect(r, 'imtAasEpreOffsets: a misspelled setting is an error', 'imtAasEpreOffsets:unknownOption', ...
        @() imtAasEpreOffsets(struct('includePTRS', true)), @() imtAasEpreOffsets(struct('layers', 4)));
    r = expect(r, 'imtAasExpandUeLayers: a misspelled setting is an error', 'imtAasExpandUeLayers:unknownOption', ...
        @() lay(struct('ranks', 4)), @() lay(struct('rank', 1, 'layerSpread', 0)));
    r = expect(r, 'imtAasCreateDefaultSectorEirpGrid: a misspelled setting is an error', ...
        'imtAasCreateDefaultSectorEirpGrid:unknownOption', ...
        @() grid(struct('splitSectorpower', false)), @() grid(struct('azGrid', 0)));
    gen = @(c) imtAasGenerateBeamSet(2, s, c); eirp = @(c) imtAasSectorEirpGridFromBeams(0, -5, b, [], c);
    r = expect(r, 'imtAasGenerateBeamSet: a misspelled setting is an error', 'imtAasGenerateBeamSet:unknownOption', ...
        @() gen(struct('Seed', 1)), @() gen(struct('applyLimit', false)));
    r = expect(r, '  and so is a settings input that isn''t a struct', 'imtAasGenerateBeamSet:invalidOpts', @() gen('abc'), @() gen(7));
    r = expect(r, 'imtAasSectorEirpGridFromBeams: a misspelled setting is an error', ...
        'imtAasSectorEirpGridFromBeams:unknownOption', ...
        @() eirp(struct('splitSectorpower', false)), @() eirp(struct('sectorEirp', 70)));
    msg = '';
    try, prb(struct('Spread', 0)); catch err, msg = err.message; end
    r = recordCheck(r, contains(msg, 'did you mean ''spread''?'), '  and the message gives the right spelling');

    % Every name that the code reads is accepted, by name and by the runner's list.
    read = @(files, pat) unique(string(regexp(strjoin(cellfun(@(f) string(fileread(which(f))), files), newline), pat, 'tokens')));
    want = {imtFieldNames(read({'imtAasPrbWeights'}, '(?:getf|isfield)\(prbCfg, ''(\w+)''')), ...
        imtFieldNames(read({'imtAasEpreOffsets'}, 'getf\(cfg, ''(\w+)''')), ...
        imtFieldNames(read({'imtAasExpandUeLayers'}, 'getf\(layeringCfg, ''(\w+)''')), ...
        imtFieldNames(read({'imtAasCreateDefaultSectorEirpGrid', 'imtAasGenerateBeamSet', ...
            'imtAasSectorEirpGridFromBeams'}, 'isfield\(opts, ''(\w+)''')), ...
        imtFieldNames(read({'imtAasGenerateBeamSet'}, 'isfield\(opts, ''(\w+)''')), ...
        imtFieldNames(read({'imtAasSectorEirpGridFromBeams'}, 'isfield\(opts, ''(\w+)'''))};
    fcn = {prb, @imtAasEpreOffsets, lay, grid, gen, eirp};
    id = cellfun(@(f, w) thrownId(@() f(w)), fcn, want, 'UniformOutput', false);
    r = recordCheck(r, isequal(cellfun(@(w) numel(fieldnames(w)), want), [3 7 4 15 6 7]) && all(strcmp(id, '')), ...
        '  and every name that the code reads is accepted');
    % The wrapper gives each function its own settings: 70 dBm, one beam, no split.
    g = grid(struct('azGridDeg', -60:60, 'elGridDeg', -10:0, 'azRelDeg', [0 0], 'r_m', [200 200], ...
        'sectorEirpDbm', 70, 'splitSectorPower', false, 'returnPerBeam', false));
    r = recordCheck(r, g.perBeamPeakEirpDbm == 70 && isequal(g.ue.r_m(:), [200; 200]) && ~isfield(g, 'perBeamEirpDbm'), ...
        '  and the wrapper passes both functions their settings');
    off = cellfun(@(f) thrownId(@() f(struct('enable', true))), fcn(1:3), 'UniformOutput', false);
    r = recordCheck(r, all(strcmp(off, '')), '  and so is .enable, which the runner passes on');
end

function r = moreSettingNames(r)
% The same check in nine more functions. Each row: function, call, two misspelled
% settings, and the names that the code reads.
    b = struct('steerAzDeg', 0, 'steerElDeg', -5); s = imtAasSingleSectorParams(); bs = get_default_bs();
    ue = sample_ue_positions_in_sector(bs, [], 1, 1); g = struct('azGridDeg', 0, 'elGridDeg', -5);
    raw = struct('rawSteerAzDeg', 0, 'rawSteerElDeg', -20);
    st = struct('max_dBm', 70, 'mean_lin_mW', 1, 'numUesPerSector', 1, 'azGrid', 0, 'elGrid', -5);
    off = imtAasEpreOffsets(); res = struct('metadata', struct());
    mc = struct('azGridDeg', 0, 'elGridDeg', -5, 'numSnapshots', 1); cdf = struct('percentiles', 95, 'percentileEirpDbm', 70);
    c = {'imtAasSubbandEnvelope', @(o) imtAasSubbandEnvelope(0, -5, b, [], o), {'subbandMhz', 'bandwidth'}, 'cfg', 5; ...
        'compute_eirp_grid', @(o) compute_eirp_grid(bs, ue, g, [], o), {'splitSectorpower', 'split'}, 'opts', 1; ...
        'imtAasSsbOption', @(o) imtAasSsbOption(0, -5, [], [], st, o), {'coarseconf', 'elTiers'}, 'ssbOpts', 7; ...
        'imtAasSampleUePositions', @(o) imtAasSampleUePositions(1, s, o), {'Seed', 'range_m'}, 'opts', 4; ...
        'imtAasApplyBeamLimits', @(o) imtAasApplyBeamLimits(raw, s, o), {'clampelevation', 'clampEl'}, 'limitOpts', 1; ...
        'imtAasApplyEpreEnvelope', @(o) imtAasApplyEpreEnvelope(st, off, o), {'Percentiles', 'sweepEnvelope'}, 'applyOpts', 3; ...
        'imtAasLoadExternalBeamset', @(o) imtAasLoadExternalBeamset('no_such.mat', o), {'usecache', 'checksum'}, 'opts', 8; ...
        'imtAasAssumptionsTable', @(o) imtAasAssumptionsTable(res, o), {'Print', 'csv'}, 'opts', 3; ...
        'plot_or_export_results', @(o) plot_or_export_results(mc, cdf, o), {'saveplot', 'csv'}, 'opts', 6};
    for k = 1:size(c, 1)
        r = expect(r, [c{k, 1} ': a misspelled setting is an error'], [c{k, 1} ':unknownOption'], ...
            @() c{k, 2}(struct(c{k, 3}{1}, 1)), @() c{k, 2}(struct(c{k, 3}{2}, 1)));
        code = regexprep(string(fileread(which(c{k, 1}))), '(?m)^\s*%[^\n]*$', '');
        names = regexp(code, "(?:getf|getOpt|getLogicalOpt|isfield)\(" + c{k, 4} + ", *'(\w+)'", 'tokens');
        all_ = imtFieldNames(unique([names{:}])); n = numel(fieldnames(all_));
        if isfield(all_, 'print'), all_.print = false; end
        id = thrownId(@() c{k, 2}(all_));
        if k == 7, want = 'imtAasLoadExternalBeamset:fileNotFound'; else, want = ''; end   % past the name check
        r = recordCheck(r, n == c{k, 5} && strcmp(id, want), ...
            sprintf('  and its %d settings are accepted (found %d, "%s")', c{k, 5}, n, id));
        want = [c{k, 1} ':invalidOpts'];
        if k <= 2, want = 'mustBeStructOrEmpty:type'; end
        r = expect(r, '  and a settings input that isn''t a struct is an error', want, @() c{k, 2}('abc'), @() c{k, 2}(7));
    end
    r = recordCheck(r, strcmp(thrownId(@() imtAasSsbOption(0, -5, [], [], st, struct('enable', true))), ''), ...
        'imtAasSsbOption accepts .enable, which the runner passes on');
end

function r = lastSettingNames(r)
% The same check in the last six functions that read a settings struct.
    unk = @(f) [f ':unknownOption']; inv = @(f) [f ':invalidOpts'];
    f = 'estimate_r23_mvp_cube_memory'; g = @(o) estimate_r23_mvp_cube_memory(2, 2, 2, o);
    r = expect(r, [f ': a misspelled setting is an error'], unk(f), @() g(struct('numUEs', 9)), @() g(struct('threshold', 9)));
    r = expect(r, '  and so is a settings input that isn''t a struct', inv(f), @() g('abc'), @() g(7));
    m = g(struct('numUes', 1, 'perSnapshotMetadataBytes', 100, 'largeThresholdMiB', 1, 'verbose', false));
    r = recordCheck(r, m.estimatedTotalBytes == 2*2*2*8 + 2*100, '  and its 4 settings work');   % 264 bytes

    f = 'imt_aas_dft_codebook'; g = @(o) imt_aas_dft_codebook([], o);
    r = expect(r, [f ': a misspelled setting is an error'], unk(f), @() g(struct('oversample', 2)), @() g(struct('mode', 'nearest')));
    cb = g(struct('oversampleH', 2, 'oversampleV', 1, 'returnWeights', true));
    r = recordCheck(r, cb.MH == 32 && cb.MV == 8 && isfield(cb, 'weights'), '  and its 3 settings work');   % 2*16 and 1*8

    f = 'imt_aas_codebook_select'; g = @(o) imt_aas_codebook_select(10, -5, [], o);
    r = expect(r, [f ': a misspelled setting is an error'], unk(f), @() g(struct('Mode', 'nearest')), @() g(struct('returnWeights', true)));
    s = g(struct('mode', 'exhaustive', 'oversampleH', 2, 'oversampleV', 1));
    r = recordCheck(r, strcmp(s.mode, 'exhaustive') && s.MH == 32 && s.MV == 8, '  and its 3 settings work');

    f = 'imtAasExternalBeamGain'; az = -180:90:180; el = [-90 0 90]; G = repmat(reshape([10 20], 1, 1, 2), 5, 3);
    bs = struct('type', 'patterns', 'azDeg', az, 'elDeg', el, 'gainDbi', G, 'gainFloorDbi', -300, 'numBeams', 2, ...
        'peakGainDbi', [10; 20], 'peakAzDeg', [0; 90], 'peakElDeg', [0; 0]);
    g = @(o) imtAasExternalBeamGain(0, 0, 0, 0, bs, o);
    r = expect(r, [f ': a misspelled setting is an error'], unk(f), @() g(struct('Mode', 'nearestPeak')), @() g(struct('rule', 1)));
    r = expect(r, '  and so is a settings input that isn''t a struct', inv(f), @() g('nearestPeak'), @() g(7));
    r = recordCheck(r, g(struct('mode', 'nearestPeak')) == 10 && g([]) == 20, '  and its setting works');   % nearest beam, then strongest

    % These two would start a full run, so each call also has a saved result
    % that stops the function right after the name check.
    here = fileparts(mfilename('fullpath')); old = addpath(fileparts(here), fullfile(fileparts(here), 'examples'));
    c = onCleanup(@() path(old)); %#ok<NASGU>
    bad = struct('sector', struct('none', 1), 'metadata', struct('band', 'none', 'frequencyMHz', 0));
    f = 'plot_eirp_heatmap_steps'; g = @plot_eirp_heatmap_steps;
    r = expect(r, [f ': a misspelled setting is an error'], unk(f), ...
        @() g(struct('result', bad, 'Percentile', 95)), @() g(struct('result', bad, 'clim', [0 1])));
    all_ = imtFieldNames({'percentile', 'outFile', 'demoAzDeg', 'elClampDeg', 'bsHeightM', 'ueHeightM', 'demoRadiusM', 'eirpClim'});
    all_.result = bad;
    r = expect(r, '  and its 9 settings are accepted', 'MATLAB:nonExistentField', @() g(all_));
    f = 'makeBand2p7WorkingPaperFigures'; g = @makeBand2p7WorkingPaperFigures;
    r = expect(r, [f ': a misspelled setting is an error'], unk(f), ...
        @() g(struct('result', bad, 'nummc', 5)), @() g(struct('result', bad, 'Seed', 5)));
    msg = '';
    try, g(struct('result', bad, 'numMc', 5, 'seed', 5, 'outDir', tempdir)); catch err, msg = err.message; end
    r = recordCheck(r, contains(msg, 'run is not the 2.7 GHz band'), '  and its 4 settings are accepted');
end

function s = imtFieldNames(names)
% A struct with each name, all [], which means the default.
    s = cell2struct(cell(numel(names), 1), cellstr(names(:)), 1);
end

function r = power(r)
    chk = @(varargin) r23PowerSemanticsSelfCheck(varargin{:});
    r = expect(r, 'The power self-check can''t pass on a NaN maximum', 'MATLAB:validators:mustBeNonNan', ...
        @() chk(NaN, 78.3, 73.5, true));
    r = expect(r, '  or on a power that isn''t finite', 'MATLAB:validators:mustBeFinite', ...
        @() chk(70, NaN, 73.5, true), @() chk(70, 78.3, Inf, true));
    r = expect(r, '  and the split is true or false', 'MATLAB:validators:mustBeMember', @() chk(70, 78.3, 73.5, 7));
    n = @(varargin) imtBandPowerNote('2p7ghz', varargin{:});
    r = expect(r, 'imtBandPowerNote: finite powers', 'MATLAB:validators:mustBeFinite', @() n(NaN, 100, 58), @() n(85, 100, Inf));
    r = expect(r, '  positive channel width', 'MATLAB:validators:mustBePositive', @() n(85, -100, 58));
end

function r = stillValid(r)
% Defaults, empty inputs, and text types that callers use keep working.
    a = imt_r23_aas_eirp_grid([], [-5 0]); b = imt_r23_aas_eirp_grid(-180:180, [-5; 0], [], [], -9);
    s = imtAasSingleSectorParams("macroUrban", []);
    c = imtAasPatternCuts(1:3, 1:3, magic(3), 1, 1, []);
    e = imt2020_single_element_pattern([0 65], [0 0], 5, 30, 30, 65, 65, []);   % 12 dB down at the beamwidth
    ok = isequal(a.gain_dBi, b.gain_dBi) && s.bsHeight_m == 18 && isempty(c.bandwidthMHz) && ...
        max(abs(e - [5 -7])) < 1e-12 && imtAasPer1MHzDb([]) == 20 && ...
        strcmp(imtAasElevationLabel(struct(), []), imtAasElevationLabel([], 'Elevation')) && ...
        strcmp(imtAasElevationLabel([], "Elevation"), 'Elevation [deg]   (0 = horizon)') && ...
        strcmp(thrownId(@() imtAasPatternCuts(1:3, 1:3)), 'imtAasPatternCuts:notEnoughInputs');
    q = r23PowerSemanticsSelfCheck(single(73), 78.3, 73.5, 1, 'Tolerance_dB', 1e-6);
    h = imtAasPointingHistogram([0; NaN], [-1; -1], -5:5, -5:5);       % NaN counts as out of range
    r = recordCheck(r, ok && strcmp(q.status, 'pass') && h.numOutOfRange == 1, 'Valid calls still work');
end
