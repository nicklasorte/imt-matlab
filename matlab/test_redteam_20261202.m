function results = test_redteam_20261202()
%TEST_REDTEAM_20261202 Regression checks for red team findings RT-32..RT-47.
%
%   RESULTS = test_redteam_20261202()
%
%   One or more checks per finding in
%   reviews/red-team/2026-12-02-fable-independent.md. Each check failed on
%   03c270a (unless marked static) and passes after the fixes. Each finding
%   runs in its own function: an error inside one is recorded as a FAIL
%   for that finding and the other checks still run. The caller's global
%   RNG state is restored on exit (RT-45).
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;
    here = fileparts(mfilename('fullpath'));
    addpath(here);
    callerRng = rng;
    cleanupRng = onCleanup(@() rng(callerRng)); %#ok<NASGU>
    wState = warning('off', 'all');
    cleanupWarn = onCleanup(@() warning(wState)); %#ok<NASGU>

    ctx = struct('here', here, 'root', fileparts(here), ...
        'base', struct('numMc', 6, 'azGridDeg', -60:20:60, ...
                       'elGridDeg', -30:10:10, 'seed', 7));

    blocks = {@check_RT32, @check_RT33, @check_RT34, @check_RT35, ...
        @check_RT36, @check_RT37, @check_RT38, @check_RT39, @check_RT40, ...
        @check_RT41, @check_RT42, @check_RT43, @check_RT44, @check_RT45, ...
        @check_RT46, @check_RT47};
    for b = 1:numel(blocks)
        nBefore = numel(results.summary);
        try
            results = blocks{b}(results, ctx);
        catch err
            results = check(results, false, sprintf('%s errored: %s (%s)', ...
                func2str(blocks{b}), err.message, err.identifier));
        end
        if numel(results.summary) == nBefore
            results = check(results, false, [func2str(blocks{b}) ' recorded no check']);
        end
    end

    fprintf('\n--- test_redteam_20261202 summary ---\n');
    for k = 1:numel(results.summary)
        fprintf('  %s\n', results.summary{k});
    end
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end

% ---------------------------------------------------------------------
function results = check_RT32(results, ctx)
    % Frame activity model: three-part mixture. Idle mass at the off floor
    % (default -Inf), sweep mass at the per-cell sweep level, UE mass on
    % the traffic distribution. Hand: alphaIdle = 0.6421 at loadFactor 0.2,
    % so P50 is in the idle atom -> -Inf in every cell (was the sweep level).
    o = ctx.base; o.numMc = 20;
    o.activityWeightedCdf = true; o.activityModel = 'frame';
    o.percentiles = [10 50 80 85 90 95 99];
    o.ssb = struct('enable', true);
    % One sweep level. test_redteam_w2_part08 has the per-beam default.
    o.activityOffFloorUses = 'timeAvg';
    r = runR23AasEirpCdfGrid(o);
    A = r.activityWeightedPercentileMaps;
    fb = A.frameBudget;
    p50 = A.values(:, :, A.percentiles == 50);
    results = check(results, all(isinf(p50(:)) & p50(:) < 0), ...
        sprintf('RT-32a: frame P50 is the idle floor in every cell (alphaIdle %.4f)', fb.alphaIdle));
    % SSB time-weighted grid uses the SAME frame budget (one model).
    results = check(results, strcmp(r.timeWeighted.timeBudget.path, 'frame') && ...
        abs(r.timeWeighted.alphaUe - A.activeFraction) < 1e-12, ...
        sprintf('RT-32b: timeWeighted path %s, alphaUe %.6f vs activeFraction %.6f', ...
        r.timeWeighted.timeBudget.path, r.timeWeighted.alphaUe, A.activeFraction));
    % Brute-force three-part mixture quantile, independent of the runner.
    S = r.ssb.timeAvg_dBm + 10*log10(fb.alphaSweepPower / fb.alphaSweep);   % RT-802
    V = bruteMixture(r.stats, A.percentiles, fb.alphaUe, ...
        {S, -Inf}, [fb.alphaSweep, fb.alphaIdle]);
    d = abs(A.values - V); d(isinf(A.values) & isinf(V) & sign(A.values) == sign(V)) = 0;
    results = check(results, max(d(:)) < 1e-9, ...
        sprintf('RT-32c: frame map equals brute-force 3-part mixture (max diff %.3g dB)', max(d(:))));
end

function results = check_RT33(results, ctx)
    % Misspelled nested names fail closed.
    p = r23DefaultParams(); p.bs.maxEirpPerSector_dbm = 60;
    o = ctx.base; o.params = p;
    ok1 = errorIdLike(@() runR23AasEirpCdfGrid(o), 'unknownParamsField');
    o = ctx.base; o.ssb = struct('enable', true, 'timeBudget', struct('fram', struct()));
    ok2 = errorIdLike(@() runR23AasEirpCdfGrid(o), 'unknown');
    ok3 = errorIdLike(@() imtAasDlFrameTimeBudget(struct('tdd', struct('dlSlot', 4))), 'unknownField');
    bs = get_default_bs(); pm = get_r23_aas_params();
    grid = struct('azGridDeg', -30:10:30, 'elGridDeg', -10:5:10);
    ok4 = errorIdLike(@() run_monte_carlo_snapshots(bs, grid, pm, ...
        struct('numSnapshot', 2, 'numUes', 3, 'seed', 1)), 'unknownOption');
    mc = struct('numMC', 2, 'numMc', 2, 'seed', 1, 'azGrid', -10:5:10, 'elGrid', -10:5:0);
    ok5 = errorIdLike(@() run_imt_aas_eirp_monte_carlo(imt_r23_aas_defaults(), mc), 'unknownOption');
    results = check(results, ok1 && ok2 && ok3 && ok4 && ok5, sprintf( ...
        'RT-33: nested bs typo %d, ssb.timeBudget typo %d, frame sub-struct typo %d, MVP runner typo %d, snake runner typo %d', ...
        ok1, ok2, ok3, ok4, ok5));
end

function results = check_RT34(results, ~)
    % Steering (90, -6), 7 GHz: true peak 22.6396 dBi near (76.75, -7.30)
    % from a 0.05 deg grid; the search used to stop at 22.3429 dBi.
    p = imtAasDefaultParams();
    fn = @(a, e) imtAasCompositeGain(a, e, 90, -6, p);
    pk = imtAasPatternPeakSearch(fn, 90, -6);
    [A, E] = ndgrid(70:0.05:95, -12:0.05:0);
    G = fn(A, E);
    results = check(results, pk >= max(G(:)) - 1e-4, ...
        sprintf('RT-34: search %.4f dBi vs 0.05 deg grid %.4f dBi (expected search >= grid - 1e-4)', ...
        pk, max(G(:))));
end

function results = check_RT35(results, ~)
    ok1 = hasError(@() imtAasTimeWeightedGridLegacy(struct('loadFactor', 3)));
    ok2 = hasError(@() imtAasTimeWeightedGridLegacy(struct('numSSB', -5)));
    ok3 = hasError(@() imtAasDlFrameTimeBudget(struct('ssb', struct('L', -100))));
    ok4 = hasError(@() imtAasDlFrameTimeBudget(struct('ssb', struct('period_ms', NaN))));
    ok5 = hasError(@() imtAasDlFrameTimeBudget(struct('trs', struct('mapClass', 'bogus'))));
    results = check(results, ok1 && ok2 && ok3 && ok4 && ok5, sprintf( ...
        'RT-35: legacy loadFactor 3 %d, numSSB -5 %d, frame L -100 %d, period NaN %d, mapClass bogus %d', ...
        ok1, ok2, ok3, ok4, ok5));
end

function results = check_RT36(results, ctx)
    % Same seed under a different caller generator gives the same run.
    rng(0, 'twister'); a = runR23AasEirpCdfGrid(ctx.base);
    rng(0, 'philox');  b = runR23AasEirpCdfGrid(ctx.base);
    rng(0, 'twister');
    gen = '';
    if isfield(b.metadata, 'rngGenerator'), gen = b.metadata.rngGenerator; end
    results = check(results, isequal(a.stats.sum_lin_mW, b.stats.sum_lin_mW) && ...
        strcmp(gen, 'twister'), ...
        sprintf('RT-36: twister vs philox caller give identical stats; metadata.rngGenerator = "%s"', gen));
end

function results = check_RT37(results, ctx)
    % 999 samples in bin [0,5) and 1 in [5,10): F(2.5) = 0.999, so the
    % 99.9th percentile is the first bin mid, 2.5 (was 7.5).
    s = struct('azGrid', 0, 'elGrid', 0, 'binEdges', [0 5 10], ...
        'counts', reshape(uint32([999 1]), 1, 1, 2), 'numMc', 1000);
    m = eirp_percentile_maps(s, 99.9);
    % Legacy activity: p = 0.75 * 0.2 = 0.15; P85 = 100*(1-p) sits exactly
    % at the off mass, so it is the off floor (-Inf), not a traffic bin.
    o = ctx.base; o.activityWeightedCdf = true; o.percentiles = [50 85 90];
    r = runR23AasEirpCdfGrid(o);
    v85 = r.activityWeightedPercentileMaps.values(:, :, 2);
    results = check(results, m.values == 2.5 && all(isinf(v85(:)) & v85(:) < 0), ...
        sprintf('RT-37: p99.9 = %.1f (expected 2.5); legacy P85 off floor in %d of %d cells', ...
        m.values, nnz(isinf(v85(:))), numel(v85)));
end

function results = check_RT38(results, ctx)
    % weights without mode -> fixed: [10 1 1]/12.
    pw = imtAasPrbWeights((1:3).', struct('enable', true, 'weights', [10 1 1]));
    ok1 = strcmp(pw.config.mode, 'fixed') && max(abs(pw.wBeam(:).' - [10 1 1] / 12)) < 1e-12;
    ok2 = hasError(@() imtAasPrbWeights((1:3).', struct('enable', true, ...
        'mode', 'random', 'weights', [10 1 1])));
    o = ctx.base; o.splitSectorPower = false;
    o.prbWeighting = struct('enable', true, 'mode', 'fixed', 'weights', [10 1 1]);
    ok3 = hasError(@() runR23AasEirpCdfGrid(o));
    results = check(results, ok1 && ok2 && ok3, sprintf( ...
        'RT-38: weights infer fixed %d; random+weights errors %d; PRB with no split errors %d', ok1, ok2, ok3));
end

function results = check_RT39(results, ctx)
    o = ctx.base; o.clampElevation = 'false';       ok1 = hasError(@() runR23AasEirpCdfGrid(o));
    o = ctx.base; o.activityWeightedCdf = 'no';     ok2 = hasError(@() runR23AasEirpCdfGrid(o));
    o = ctx.base; o.activityWeightedCdf = true; o.activityOffFloorDbm = NaN;
    ok3 = hasError(@() runR23AasEirpCdfGrid(o));
    o.activityOffFloorDbm = Inf;                    ok4 = hasError(@() runR23AasEirpCdfGrid(o));
    o = ctx.base; o.elGridDeg = [80 100];           ok5 = hasError(@() runR23AasEirpCdfGrid(o));
    ok6 = hasError(@() imtAasCompositeGain(0, 95, 0, -9, imtAasDefaultParams()));
    ok7 = hasError(@() imtAasEpreOffsets(struct('csirsPowerOffsetSsDb', 100)));
    p = r23DefaultParams(); p.deployment.cellRadius_m = NaN;
    o = ctx.base; o.params = p;                     ok8 = hasError(@() runR23AasEirpCdfGrid(o));
    results = check(results, ok1 && ok2 && ok3 && ok4 && ok5 && ok6 && ok7 && ok8, sprintf( ...
        'RT-39: char flags %d %d, floor NaN %d / +Inf %d, el 100 %d / 95 %d, CSI-RS offset 100 %d, radius NaN %d', ...
        ok1, ok2, ok3, ok4, ok5, ok6, ok7, ok8));
end

function results = check_RT40(results, ~)
    cfg = imt_r23_aas_defaults();
    f = @(c) imt_aas_bs_eirp(0, -9, 0, -9, c);
    bad = {}; okAll = true;
    tries = {'rho', 1.5; 'rho', NaN; 'rho', -1; 'd_H', NaN; 'd_V', -2.1; 'peakGain_dBi', NaN};
    for i = 1:size(tries, 1)
        c = cfg; c.(tries{i, 1}) = tries{i, 2};
        if ~hasError(@() f(c)), okAll = false; bad{end+1} = sprintf('%s=%g', tries{i, :}); end %#ok<AGROW>
    end
    c = cfg; c.subarray.downtiltDeg = NaN;
    if ~hasError(@() f(c)), okAll = false; bad{end+1} = 'subarray.downtiltDeg=NaN'; end
    c = cfg; c.subarray.d_V = -0.7;
    if ~hasError(@() f(c)), okAll = false; bad{end+1} = 'subarray.d_V=-0.7'; end
    okM = hasError(@() imt2020_composite_pattern(0, 0, 0, -9, 8, 30, 30, 65, 65, 0.5, -2.1, 8, 8, 1, 12));
    results = check(results, okAll && okM, sprintf( ...
        'RT-40: extended pattern rejects bad params (accepted: %s); m2101 d_V -2.1 errors %d', ...
        strjoin(bad, ', '), okM));
end

function results = check_RT41(results, ctx)
    % Legacy activity with a finite floor inside the traffic range:
    % brute-force two-part mixture, independent of the runner.
    o = ctx.base; o.numMc = 20; o.activityWeightedCdf = true;
    o.activityOffFloorDbm = 30; o.percentiles = [1 5 10 50 84 86 90 99];
    r = runR23AasEirpCdfGrid(o);
    A = r.activityWeightedPercentileMaps;
    p = A.activeFraction;
    V = bruteMixture(r.stats, A.percentiles, p, {30}, 1 - p);
    d = max(abs(A.values(:) - V(:)));
    % Time-weighted average formula: Pbar = aS*S + aU*T (linear), with the
    % SSB in 7.2 of the 100 MHz (RT-802).
    o2 = ctx.base; o2.ssb = struct('enable', true);
    r2 = runR23AasEirpCdfGrid(o2);
    tw = r2.timeWeighted;
    Pbar = 0.072 * tw.alphaSweep .* 10.^(r2.ssb.timeAvg_dBm ./ 10) + tw.alphaUe .* r2.stats.mean_lin_mW;
    dTw = max(abs(tw.avg_dBm(:) - 10 * log10(Pbar(:))));
    results = check(results, d < 1e-9 && dTw < 1e-9, sprintf( ...
        'RT-41: legacy finite-floor map vs brute force %.3g dB; time-weighted formula %.3g dB', d, dTw));
end

function results = check_RT42(results, ~)
    % 10 samples, one per 1 dB bin on [0,10): P(X > 2) = 0.8, P(X > 5) =
    % 0.5, P(X > 8) = 0.2.
    s = struct('azGrid', 0, 'elGrid', 0, 'binEdges', 0:10, ...
        'counts', reshape(uint32(ones(1, 10)), 1, 1, 10), 'numMc', 10);
    e = eirp_exceedance_maps(s, [2 5 8]);
    v = squeeze(e.prob).';
    results = check(results, max(abs(v - [0.8 0.5 0.2])) < 1e-12, ...
        sprintf('RT-42: exceedance [%s] (expected [0.8 0.5 0.2])', num2str(v)));
end

function results = check_RT43(results, ~)
    p = imtAasDefaultParams();
    % (a) Off-boresight steering lands on the correct side: steer az +30.
    gPos = imtAasCompositeGain(30, -5, 30, -5, p);
    gNeg = imtAasCompositeGain(-30, -5, 30, -5, p);
    okA = gPos - gNeg > 10;
    % (b) rho at the steering direction: AF = N = 128 (8 x 16), so
    %     G(rho) - G(1) = 10*log10((1 + rho*(N-1)) / N);
    %     rho = 0.8 -> 10*log10(102.6/128) = -0.96063 dB.
    p8 = p; p8.rho = 0.8;
    dRho = imtAasCompositeGain(0, -9, 0, -9, p8) - imtAasCompositeGain(0, -9, 0, -9, p);
    okB = abs(dRho - 10 * log10(102.6 / 128)) < 1e-9;
    % (c) 2.7 GHz preset literal values (Doc. 5D/716 Table 9).
    g = aasGeometryPreset('itu_2p7ghz_4x8');
    okC = g.arrayRows == 4 && g.arrayCols == 8 && g.subarrayElementRows == 3 && ...
        g.subarrayElementVerticalSpacingLambda == 0.7 && ...
        g.radiatingSubarrayHorizontalSpacingLambda == 0.5 && ...
        g.radiatingSubarrayVerticalSpacingLambda == 2.1 && ...
        g.subarrayDowntiltDeg == 3 && g.mechanicalDowntiltDeg == 6 && ...
        g.elementGainDbi == 6.4;
    % (d) Preset and band params agree.
    b = imtBandDefaultParams('2p7ghz', 'urban'); a = b.aas;
    okD = a.numRows == g.arrayRows && a.numColumns == g.arrayCols && ...
        a.numElementRowsInSubarray == g.subarrayElementRows && ...
        a.verticalElementSeparationInSubarray_lambda == g.subarrayElementVerticalSpacingLambda && ...
        a.horizontalSpacing_lambda == g.radiatingSubarrayHorizontalSpacingLambda && ...
        a.verticalSubarraySpacing_lambda == g.radiatingSubarrayVerticalSpacingLambda && ...
        a.subarrayDowntilt_deg == g.subarrayDowntiltDeg && ...
        a.mechanicalDowntilt_deg == g.mechanicalDowntiltDeg && ...
        a.elementGain_dBi == g.elementGainDbi;
    results = check(results, okA && okB && okC && okD, sprintf( ...
        'RT-43: az side %d (%.1f dB), rho 0.8 delta %.5f dB (expected -0.96063), preset literals %d, preset == band %d', ...
        okA, gPos - gNeg, dRho, okC, okD));
end

function results = check_RT44(results, ctx)
    % Static: stale statements removed.
    paper = fileread(fullfile(ctx.root, 'docs', '2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md'));
    readme = fileread(fullfile(ctx.root, 'README.md'));
    ok1 = ~contains(paper, '64.10 dBm/MHz maximum');
    ok2 = ~contains(readme, 'the peak is `78.3 dBm / 100 MHz` for every beam') && ...
          ~contains(readme, 'The peak EIRP of the grid is **78.3 dBm');
    files = {'matlab/aasGeometryPreset.m', 'matlab/r23ScenarioPreset.m', ...
        'matlab/runR23AasEirpCdfGrid.m', 'matlab/r23GoldenReferenceScenario.m', ...
        'docs/PLAN_2p7GHz_band_option.md'};
    stale = {};
    for i = 1:numel(files)
        t = fileread(fullfile(ctx.root, files{i}));
        if ~isempty(regexpi(t, 'Part 27 (base-station )?(EIRP )?limit', 'once'))
            stale{end+1} = files{i}; %#ok<AGROW>
        end
    end
    ok3 = isempty(stale);
    results = check(results, ok1 && ok2 && ok3, sprintf( ...
        'RT-44 (static): paper 64.10 removed %d; README overclaims removed %d; "Part 27 limit" wording in: %s', ...
        ok1, ok2, strjoin(stale, ', ')));
end

function results = check_RT45(results, ctx)
    % Static: no CRLF in tracked .m files; no global rand in the verifier;
    % the 2026-12-01 test restores the caller's RNG.
    d = [dir(fullfile(ctx.root, '*.m')); dir(fullfile(ctx.root, 'matlab', '*.m')); ...
         dir(fullfile(ctx.root, 'examples', '*.m'))];
    crlf = {};
    for i = 1:numel(d)
        t = fileread(fullfile(d(i).folder, d(i).name));
        if contains(t, char([13 10])), crlf{end+1} = d(i).name; end %#ok<AGROW>
    end
    v = fileread(fullfile(ctx.here, 'verifyR23GoldenReference.m'));
    t1 = fileread(fullfile(ctx.here, 'test_redteam_20261201.m'));
    ok2 = isempty(regexp(v, '\<rand\s*\(', 'once'));
    ok3 = contains(t1, 'callerRng = rng');
    results = check(results, isempty(crlf) && ok2 && ok3, sprintf( ...
        'RT-45 (static): CRLF files: %s; verifier global rand removed %d; 12-01 test restores RNG %d', ...
        strjoin(crlf, ', '), ok2, ok3));
end

function results = check_RT46(results, ctx)
    % Static: the progress window is closed by an onCleanup, so a run that
    % errors inside the Monte Carlo loop doesn't leave it open. (No public
    % option makes the loop throw on demand, so this is checked in code.)
    src = fileread(fullfile(ctx.here, 'runR23AasEirpCdfGrid.m'));
    ok = contains(src, 'closeWaitbarOnExit = onCleanup');
    results = check(results, ok, sprintf( ...
        'RT-46 (static): progress window closed by onCleanup %d', ok));
end

function results = check_RT47(results, ctx)
    % Static: after a successful pycraf import, a call error is a SKIP
    % (decision 2026-12-02), and IMT_REQUIRE_PYCRAF=1 still fails it.
    % (The live gate can't run on a machine without pycraf.)
    src = fileread(fullfile(ctx.here, 'test_against_pycraf_strict.m'));
    ok = contains(src, 'pycrafCallSkipped') && ~contains(src, 'pycrafCallFailed') ...
        && contains(src, 'IMT_REQUIRE_PYCRAF');
    results = check(results, ok, sprintf( ...
        'RT-47 (static): strict gate skips on pycraf call errors, opt-in still fails %d', ok));
end

% ---------------------------------------------------------------------
function V = bruteMixture(stats, pct, pOn, atoms, atomW)
% Mixture quantile by sorting, one cell at a time. Traffic bin mids carry
% pOn * count / total; atom k carries atomW(k) at atoms{k} (scalar or per
% cell). Quantile q = first sorted value with cumulative weight >= q.
    mids = 0.5 .* (stats.binEdges(1:end-1) + stats.binEdges(2:end));
    [Naz, Nel, Nb] = size(stats.counts);
    V = NaN(Naz, Nel, numel(pct));
    for i = 1:Naz
        for j = 1:Nel
            c = double(reshape(stats.counts(i, j, :), 1, Nb));
            if sum(c) == 0, continue; end
            vals = mids; w = pOn .* c ./ sum(c);
            for k = 1:numel(atoms)
                a = atoms{k};
                if ~isscalar(a), a = a(i, j); end
                vals(end+1) = a; w(end+1) = atomW(k); %#ok<AGROW>
            end
            [vals, ord] = sort(vals); w = w(ord);
            cw = cumsum(w);
            for q = 1:numel(pct)
                kq = find(cw >= pct(q) / 100 - 1e-9, 1, 'first');
                V(i, j, q) = vals(kq);
            end
        end
    end
end

function out = imtAasTimeWeightedGridLegacy(tb)
% Drive the legacy time-budget path with a minimal consistent stats/ssb.
    stats = struct('azGrid', 0, 'elGrid', 0, 'mean_lin_mW', 1, 'max_dBm', 0);
    ssb = struct('azGrid', 0, 'elGrid', 0, 'timeAvg_dBm', 0, 'envelope_dBm', 0, 'numBeams', 8);
    out = imtAasTimeWeightedGrid(stats, ssb, tb);
end

function tf = errorIdLike(fn, idPart)
    tf = false;
    try
        fn();
    catch err
        tf = contains(err.identifier, idPart);
        if ~tf
            fprintf('    (got error %s: %s)\n', err.identifier, err.message);
        end
    end
end

function tf = hasError(fn)
    tf = false;
    try
        fn();
    catch
        tf = true;
    end
end

function r = check(r, cond, msg)
    if cond
        r.summary{end+1} = ['PASS  ' msg];
    else
        r.summary{end+1} = ['FAIL  ' msg];
        r.passed = false;
    end
end
