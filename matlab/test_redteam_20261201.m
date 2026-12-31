function results = test_redteam_20261201()
%TEST_REDTEAM_20261201 Regression checks for red team findings RT-11..RT-31.
%
%   RESULTS = test_redteam_20261201()
%
%   One or more checks per finding in reviews/red-team/2026-12-01-full-repo.md.
%   Each check failed on 7b36f52 / fe7af4c and passes after the fixes.
%   RT-19 (frozen pycraf reference) has its own test,
%   test_imt2020_pycraf_frozen_reference. RT-20 (heatmap test skip) and
%   RT-29 (run_all_tests exit status) are checked by mutation and by a
%   scratch runner, because a check inside the suite would need to run
%   the suite.
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;
    here = fileparts(mfilename('fullpath'));
    addpath(here);
    callerRng = rng;
    cleanupRng = onCleanup(@() rng(callerRng)); %#ok<NASGU>   % RT-45
    wState = warning('off', 'all');
    cleanupWarn = onCleanup(@() warning(wState)); %#ok<NASGU>

    p = imtAasDefaultParams();
    sectorEirp = p.sectorEirpDbm;     % 78.3 dBm / 100 MHz

    % Shared fixtures for the checks below.
    azF = -180:1:180; elF = -90:1:90;
    [AZ, EL] = ndgrid(azF, elF);
    cfg = imt_r23_aas_defaults();
    mc = struct('numMc', 1, 'seed', 1, 'azGrid', -10:1:10, 'elGrid', -20:1:0, ...
        'combineBeams', 'sum_mW', 'beamSampler', ...
        struct('mode', 'fixed', 'azim_i', 0, 'elev_i', -9, 'numBeams', 3));
    base = struct('numMc', 4, 'azGridDeg', -30:15:30, 'elGridDeg', -20:10:0, 'seed', 7);
    ctx = struct('p', p, 'sectorEirp', sectorEirp, 'azF', azF, 'elF', elF, ...
        'AZ', AZ, 'EL', EL, 'cfg', cfg, 'mc', mc, 'base', base, 'here', here);

    % Each finding runs in its own function: an error inside one is
    % recorded as a FAIL for that finding and the other checks still run.
    blocks = {@check_RT13, ...
        @check_RT14, ...
        @check_RT15, ...
        @check_RT16, ...
        @check_RT17, ...
        @check_RT18, ...
        @check_RT21, ...
        @check_RT22, ...
        @check_RT23, ...
        @check_RT25, ...
        @check_RT26, ...
        @check_RT27, ...
        @check_RT28, ...
        @check_RT30, ...
        @check_RT11};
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

    fprintf('\n--- test_redteam_20261201 summary ---\n');
    for k = 1:numel(results.summary)
        fprintf('  %s\n', results.summary{k});
    end
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end

function tf = errorId(fn, id)
    tf = false;
    try
        fn();
    catch err
        tf = strcmp(err.identifier, id);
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

function results = check_RT13(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-13: EIRP does not depend on the observation grid --------
    % Beam (17.3, -6.7), observed at (40, 5). Hand value: about 56 dB
    % below the 78.3 dBm peak, 22.05 dBm (normalized against a 0.01 deg
    % search around the steering direction). Before: 78.30 single point,
    % 22.149 on a 1 deg grid.
    vPoint = imtAasEirpGrid(40, 5, 17.3, -6.7, [], p);
    gFull = imtAasEirpGrid(azF, elF, 17.3, -6.7, [], p);
    v1 = gFull(azF == 40, elF == 5);
    results = check(results, abs(vPoint - 22.05) <= 0.5 && abs(v1 - vPoint) <= 1e-4, ...
        sprintf('RT-13a: single point %.3f, 1 deg grid %.3f dBm (expected 22.05 +/- 0.5, equal)', vPoint, v1));
    elUp = 0:1:90;
    gUp = imtAasEirpGrid(azF, elUp, 0, -9, [], p);
    gRef = imtAasEirpGrid(azF, elF, 0, -9, [], p);
    dUp = max(abs(gUp(:) - reshape(gRef(:, elF >= 0), [], 1)));
    results = check(results, dUp <= 1e-4, ...
        sprintf('RT-13b: above-horizon-only grid equals full grid there (max diff %.2e dB)', dUp));
    rs = RandStream('mt19937ar', 'Seed', 1301);
    worstHi = -Inf; worstLo = Inf;
    for i = 1:8
        sAz = -60 + 120 * rand(rs); sEl = -10 + 10 * rand(rs);
        g = imtAasEirpGrid(azF, elF, sAz, sEl, [], p);
        worstHi = max(worstHi, max(g(:)) - sectorEirp);
        worstLo = min(worstLo, max(g(:)) - sectorEirp);
    end
    % Peak never above 78.3; a 1 deg grid misses the peak by < 0.5 dB.
    results = check(results, worstHi <= 1e-9 && worstLo >= -0.5, ...
        sprintf('RT-13c: 1 deg grid max - 78.3 in [%.3f, %.2e] dB (expected [-0.5, 0])', worstLo, worstHi));
end

function results = check_RT14(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-14: extended pattern never exceeds peakGain -------------
    % 46.1 dBm conducted + 32.2 dBi = 78.3 dBm for any steering. Before:
    % 88.37 dBm at (0, -30).
    e30 = imt_aas_bs_eirp(AZ, EL, 0, -30, cfg);
    e9  = imt_aas_bs_eirp(AZ, EL, 0, -9, cfg);
    results = check(results, max(e30(:)) <= 78.3 + 1e-9 && abs(max(e9(:)) - 78.3) <= 0.01, ...
        sprintf('RT-14: max EIRP steer -30: %.3f, steer -9: %.3f dBm (expected <= 78.3, 78.3)', ...
        max(e30(:)), max(e9(:))));
end

function results = check_RT15(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-15: sum_mW splits the sector power ----------------------
    % 3 x (78.3 - 4.771) summed in mW = 78.3. Before: 83.07.
    st = run_imt_aas_eirp_monte_carlo(cfg, mc);
    results = check(results, abs(max(st.max_dBm(:)) - 78.3) <= 0.01, ...
        sprintf('RT-15: 3 coincident beams, sum_mW max %.3f dBm (expected 78.3)', max(st.max_dBm(:))));
end

function results = check_RT16(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-16: unknown option names fail closed -------------------
    o = base; o.maxEirpPerSector_dbm = 60;
    results = check(results, errorId(@() runR23AasEirpCdfGrid(o), 'runR23AasEirpCdfGrid:unknownOption'), ...
        'RT-16a: flat typo maxEirpPerSector_dbm errors (unknownOption)');
    o = base; o.prbWeighting = struct('enable', true, 'sigma', 0);
    results = check(results, errorId(@() runR23AasEirpCdfGrid(o), 'runR23AasEirpCdfGrid:prbWeighting:unknownOption'), ...
        'RT-16b: nested typo prbWeighting.sigma errors');
    src = fileread(fullfile(here, 'runR23AasEirpCdfGrid.m'));
    tok = [regexp(src, 'getOpt\(\s*opts\s*,\s*''(\w+)''', 'tokens'), ...
        regexp(src, 'isfield\(\s*opts\s*,\s*''(\w+)''', 'tokens')];
    readNames = unique(cellfun(@(c) c{1}, tok, 'UniformOutput', false));
    listBlock = regexp(src, 'function names = knownFlatOptionNames\(\)(.*?)\nend', 'tokens', 'once');
    listed = regexp(listBlock{1}, '''(\w+)''', 'tokens');
    listed = cellfun(@(c) c{1}, listed, 'UniformOutput', false);
    missing = setdiff(readNames, listed);
    results = check(results, isempty(missing), ...
        sprintf('RT-16c: every flat option the runner reads is listed (missing: %s)', strjoin(missing, ', ')));
end

function results = check_RT17(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-17: rank 1 + spread 0 == off for any N ------------------
    o = base; o.numUesPerSector = 12;
    a = runR23AasEirpCdfGrid(o);
    o.layering = struct('enable', true, 'rank', 1, 'layerSpreadDeg', 0);
    c = runR23AasEirpCdfGrid(o);
    results = check(results, isequal(a.stats.counts, c.stats.counts) && ...
        isequal(a.percentileMaps.values, c.percentileMaps.values), ...
        'RT-17: N = 12, layering rank 1 / spread 0 is byte-identical to off');
end

function results = check_RT18(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-18: activity-weighted maps are monotone -----------------
    o = struct('numMc', 20, 'seed', 9, 'azGridDeg', -180:20:180, 'elGridDeg', -90:15:90, ...
        'percentiles', [1 5 10 20 30 40 50 60 70 80 90 95 99], ...
        'activityWeightedCdf', true, 'activityModel', 'frame', ...
        'ssb', struct('enable', true));
    r = runR23AasEirpCdfGrid(o);
    V = r.activityWeightedPercentileMaps.values;
    dv = diff(V, 1, 3);
    nonMono = nnz(any(dv < -1e-9, 3));
    results = check(results, nonMono == 0, ...
        sprintf('RT-18: activity-weighted maps non-monotone cells = %d (expected 0)', nonMono));
end

function results = check_RT21(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-21: out-of-range samples are counted and warned ---------
    s0 = struct('binEdges', 0:1:10, 'counts', zeros(1, 1, 10, 'uint32'), ...
        'sum_lin_mW', 0, 'min_dBm', Inf, 'max_dBm', -Inf, 'numMc', 0);
    warning('on', 'update_eirp_histograms:outOfRange');
    lastwarn('');
    s1 = update_eirp_histograms(s0, 15);
    [~, wid] = lastwarn;
    warning('off', 'all');
    results = check(results, s1.numAboveRange == 1 && strcmp(wid, 'update_eirp_histograms:outOfRange'), ...
        'RT-21a: a sample above the edges is counted and warned');
    sBad = s0; sBad.binEdges = 5;
    results = check(results, errorId(@() update_eirp_histograms(sBad, 3), 'update_eirp_histograms:invalidBinEdges'), ...
        'RT-21b: a scalar bin edge errors clearly');
end

function results = check_RT22(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-22: non-integer / NaN draw counts error -----------------
    mc2 = mc; mc2.combineBeams = 'max';
    mc2.numMc = 2.5;
    okA = errorId(@() run_imt_aas_eirp_monte_carlo(cfg, mc2), 'run_imt_aas_eirp_monte_carlo:badNumMc');
    mc2.numMc = NaN;
    okB = errorId(@() run_imt_aas_eirp_monte_carlo(cfg, mc2), 'run_imt_aas_eirp_monte_carlo:badNumMc');
    mc2.numMc = 5; mc2.mcChunkSize = 2.5;
    okC = errorId(@() run_imt_aas_eirp_monte_carlo(cfg, mc2), 'run_imt_aas_eirp_monte_carlo:badChunkSize');
    results = check(results, okA && okB && okC, 'RT-22: numMc 2.5 / NaN and mcChunkSize 2.5 error');
end

function results = check_RT23(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-23 / RT-24: consumers reject invalid inputs -------------
    sx = struct('azGrid', [0 10], 'elGrid', 0, 'binEdges', [0 1 2 3], ...
        'counts', reshape(uint32([1 1 2 2 1 1]), 2, 1, 3));
    results = check(results, errorId(@() eirp_exceedance_maps(sx, NaN), 'eirp_exceedance_maps:invalidThreshold'), ...
        'RT-23: NaN exceedance threshold errors');
    okA = errorId(@() eirp_cdf_at_angle(sx, 500, -300), 'eirp_cdf_at_angle:angleOutsideGrid');
    okB = errorId(@() eirp_cdf_at_angle(sx, NaN, 0), 'eirp_cdf_at_angle:invalidAngle');
    g3 = 50 + zeros(2, 2, 4); g3(1, 1, 2) = NaN;
    okC = errorId(@() compute_cdf_per_grid_point(g3), 'compute_cdf_per_grid_point:invalidEirp');
    results = check(results, okA && okB && okC, ...
        'RT-24: off-grid / NaN angle and NaN snapshot error');
end

function results = check_RT25(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-25: physical parameter validation ----------------------
    pBad = p; pBad.rho = 1.5;
    okA = hasError(@() imtAasCompositeGain(0, 0, 0, -9, pBad));
    pBad = p; pBad.k = -12;
    okB = hasError(@() imtAasCompositeGain(0, 0, 0, -9, pBad));
    okC = hasError(@() imt2020_single_element_pattern(0, 0, 8, 30, 30, 65, 65, -12));
    results = check(results, okA && okB && okC, 'RT-25: rho 1.5 and k -12 error');
end

function results = check_RT26(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-26: PRB weighting handles zero shares and large spread --
    o = base; o.prbWeighting = struct('enable', true, 'mode', 'fixed', 'weights', [1 0 0]);
    okA = ~hasError(@() runR23AasEirpCdfGrid(o));
    rng(5); w = imtAasPrbWeights((1:3).', struct('enable', true, 'mode', 'random', 'spread', 1000));
    okB = all(isfinite(w.wBeam)) && abs(sum(w.wBeam) - 1) < 1e-12;
    results = check(results, okA && okB, 'RT-26: weights [1 0 0] run; spread 1000 gives finite shares');
end

function results = check_RT27(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-27: impossible frame configurations error ---------------
    okA = errorId(@() imtAasDlFrameTimeBudget(struct('loadFactor', 3)), 'imtAasDlFrameTimeBudget:invalidLoadFactor');
    okB = errorId(@() imtAasDlFrameTimeBudget(struct('ssb', struct('L', 64, 'period_ms', 5))), 'imtAasDlFrameTimeBudget:alwaysOnExceedsDl');
    okC = errorId(@() imtAasDlFrameTimeBudget(struct('scs_kHz', 20)), 'imtAasDlFrameTimeBudget:invalidScs');
    okD = errorId(@() imtAasDlFrameTimeBudget(struct('tdd', struct('dlSlots', 9, 'periodSlots', 5))), 'imtAasDlFrameTimeBudget:invalidTdd');
    d = imtAasDlFrameTimeBudget();
    okE = d.alphaSweep + d.alphaUe <= 1 + 1e-12;
    results = check(results, okA && okB && okC && okD && okE, ...
        'RT-27: loadFactor 3, SSB L 64 / 5 ms, scs 20, TDD 9/5 error; default alphas <= 1');
end

function results = check_RT28(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-28: subband outputs use the realized counts -------------
    % Rank 4 for 3 UEs gives L = 8 after the cap. RT-810 (wave 2) corrected
    % this check: layers of one UE share its resource blocks, so the delta
    % reference is 10*log10(3) = 4.77 dB and the bound is 33.3 MHz.
    o = base; o.layering = struct('enable', true, 'rank', 4, 'layerSpreadDeg', 0);
    o.subband = struct('enable', true, 'subbandMHz', 40);
    r = runR23AasEirpCdfGrid(o);
    sb = r.subband;
    results = check(results, abs(sb.deltaNominal_dB - 10 * log10(3)) < 1e-9 && ...
        sb.validity.numBeams == 8 && sb.validity.numUes == 3 && sb.validity.spansMultipleUeAllocations, ...
        sprintf('RT-28: delta %.4f dB (expected 4.7712), beams %d (expected 8), spans flag %d', ...
        sb.deltaNominal_dB, sb.validity.numBeams, sb.validity.spansMultipleUeAllocations));
end

function results = check_RT30(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-30: the caller's RNG state is restored ------------------
    rng(12345); expected = rand(1);
    rng(12345); runR23AasEirpCdfGrid(base); got = rand(1);
    results = check(results, got == expected, ...
        sprintf('RT-30: rand after a seeded run %.6f (expected %.6f)', got, expected));
end

function results = check_RT11(results, ctx)
    [p, sectorEirp, azF, elF, AZ, EL, cfg, mc, base, here] = deal(ctx.p, ...
        ctx.sectorEirp, ctx.azF, ctx.elF, ctx.AZ, ctx.EL, ctx.cfg, ctx.mc, ...
        ctx.base, ctx.here); %#ok<ASGLU>
    % ---- RT-11: no machine-specific paths in the entry scripts -----
    root = fileparts(here);
    addpath(root);
    scripts = dir(fullfile(root, 'init_run_*.m'));
    bad = {};
    for i = 1:numel(scripts)
        t = fileread(fullfile(root, scripts(i).name));
        if any(imt_has_machine_path(splitlines(string(t))))             % RT-1213
            bad{end+1} = scripts(i).name; %#ok<AGROW>
        end
    end
    results = check(results, isempty(bad), ...
        sprintf('RT-11: entry scripts hold no absolute user paths (bad: %s)', strjoin(bad, ', ')));
end
