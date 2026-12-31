function results = test_redteam_w3_part10()
%TEST_REDTEAM_W3_PART10 Checks for red team wave 3, part 10 (RT-1001 to RT-1011).
%   Findings: reviews/red-team/2026-12-31-part-10.md. Expected values are
%   worked out by hand in the comments.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@sectorAzimuth, @wrap, @sectorWidth, @suburban, ...
        @samplerFields, @demoOptions, @memory, @minusInf, @runtime, @handValues});
end

function s = beam1(ctr, az)
    q = struct('numMc', 1, 'azGrid', az, 'elGrid', -9, 'beamSampler', struct('mode', 'sector', ...
        'sector_az', ctr, 'sector_az_width', 0, 'elev_range', [-9 -9]));
    s = run_imt_aas_eirp_monte_carlo(imt_r23_aas_defaults(), q);
end

function r = sectorAzimuth(r)
    % A beam on the boresight of its own panel peaks at 78.3 dBm at the sector
    % azimuth, whichever way the sector faces.
    ok = true;
    for a = [120 240 -150]
        s = beam1(a, -180:179); [m, k] = max(s.max_dBm); s0 = beam1(0, -180:179);
        w = mod(a + 180, 360) - 180;
        ok = ok && abs(m - 78.3) < 0.01 && s.azGrid(k) == w && ...
            max(abs(s.max_dBm - circshift(s0.max_dBm, w))) < 1e-9;
    end
    r = recordCheck(r, ok, 'RT-1001: a sector azimuth turns the panel, not only the beam');
    q = struct('numMc', 5, 'seed', 3, 'azGrid', -180:5:175, 'elGrid', -20:5:0, 'combineBeams', 'sum_mW');
    q.beamSampler = struct('mode', 'ue_sector', 'numBeams', 3);
    a = run_imt_aas_eirp_monte_carlo(imt_r23_aas_defaults(), q);
    q.beamSampler.sector_az_deg = 240;                      % 240 deg is 48 cells of 5 deg
    b = run_imt_aas_eirp_monte_carlo(imt_r23_aas_defaults(), q);
    r = recordCheck(r, max(max(abs(b.mean_dBm - circshift(a.mean_dBm, 48, 1)))) < 1e-6, ...
        'RT-1001: the map of a sector at 240 deg is the 0 deg map turned by 240 deg');
end

function r = wrap(r)
    % A 120 deg sector at 240 deg covers 180 to 300, which is -180 to -60.
    [a, ~, d] = sample_aas_beam_direction(struct('mode', 'ue_sector', 'sector_az_deg', 240, 'numBeams', 2000), 1);
    b = sample_aas_beam_direction(struct('mode', 'list', 'azim_list', 190, 'elev_list', -3));
    c = sample_aas_beam_direction(struct('mode', 'fixed', 'azim_i', 180, 'elev_i', -3));
    r = recordCheck(r, min(a) >= -180 && max(a) <= -60 && std(a) > 30 && b == -170 && c == 180 && ...
        isequal(a, d.ueAz_deg), 'RT-1002: azimuths past 180 deg wrap');
    e = thrownId(@() sample_aas_beam_direction(struct('mode', 'fixed', 'azim_i', 0, 'elev_i', -95)));
    r = recordCheck(r, strcmp(e, 'sample_aas_beam_direction:badElevation'), 'RT-1002: an elevation past 90 deg errors');
end

function r = sectorWidth(r)
    b = get_default_bs(); b.sector_width_deg = 60;
    u = sample_ue_positions_in_sector(b, [], 1, 5000);
    w = get_default_bs(); w.sector_width_deg = 360;          % the panel still covers +/-60
    v = sample_ue_positions_in_sector(w, [], 1, 5000);
    r = recordCheck(r, max(abs(u.azRelDeg)) <= 30 && max(abs(u.azRelDeg)) > 29 && ...
        max(abs(v.azRelDeg)) <= 60 && max(abs(v.azRelDeg)) > 59, 'RT-1003: UEs stay inside bs.sector_width_deg');
end

function r = suburban(r)
    az = -60:20:60; el = -20:5:0;
    m = run_monte_carlo_snapshots(get_default_bs('suburban'), struct('azGridDeg', az, 'elGridDeg', el), [], ...
        struct('numSnapshots', 60, 'seed', 7));
    o = runR23AasEirpCdfGrid(struct('numMc', 60, 'seed', 7, 'azGridDeg', az, 'elGridDeg', el, 'deployment', 'macroSuburban'));
    c = compute_cdf_per_grid_point(m.eirpGrid);
    r = recordCheck(r, max(max(abs(c.meanEirpDbm - o.stats.mean_dBm))) < 1e-9 && m.bs.height_m == 20 && ...
        m.bs.position_m(3) == 20 && isequal(get_default_bs(), get_default_bs('urban')), ...
        'RT-1004: the suburban station is at 20 m, and matches the main runner');
    b = get_default_bs(); b.environment = 'suburban';
    s = warning('error', 'run_monte_carlo_snapshots:heightOfOtherEnvironment');
    g = struct('azGridDeg', 0, 'elGridDeg', 0);
    e = thrownId(@() run_monte_carlo_snapshots(b, g, [], struct('numSnapshots', 1)));
    b.height_m = 25; b.position_m(3) = 25;
    f = thrownId(@() run_monte_carlo_snapshots(b, g, [], struct('numSnapshots', 1)));
    warning('on', 'run_monte_carlo_snapshots:heightOfOtherEnvironment'); warning(s);
    o = run_single_sector_eirp_demo(struct('bsOverrides', struct('environment', 'suburban'), ...
        'gridPoints', g, 'numSnapshots', 1, 'verbose', false));
    r = recordCheck(r, strcmp(e, 'run_monte_carlo_snapshots:heightOfOtherEnvironment') && isempty(f) && ...
        o.bs.height_m == 20, 'RT-1004: the urban height with the suburban environment warns');
end

function r = samplerFields(r)
    f = @(varargin) thrownId(@() sample_aas_beam_direction(struct(varargin{:})));
    [a, ~] = sample_aas_beam_direction(struct('mode', 'sector', 'sector_az_deg', 30, 'sector_width_deg', 10, 'numBeams', 5000), 1);
    r = recordCheck(r, min(a) >= 25 && max(a) <= 35 && max(a) > 34.9, 'RT-1006: sector mode reads both name styles');
    ids = {f('mode', 'ue_sector', 'r_max', 200), f('mode', 'uniform', 'sector_az', 3), ...
        f('mode', 'sector', 'sector_az', 1, 'sector_az_deg', 2)};
    r = recordCheck(r, all(strcmp(ids, 'sample_aas_beam_direction:badField')), 'RT-1006: unknown or conflicting fields error');
    [a, e] = sample_aas_beam_direction(struct('mode', 'fixed', 'azim_i', [0; 10], 'elev_i', [-5 -9], 'numBeams', 2));
    r = recordCheck(r, isequal(a, [0; 10]) && isequal(e, [-5; -9]), 'RT-1006: fixed beams keep their own elevation');
    ids = {f('mode', 'uniform', 'azim_range', [NaN 10]), f('mode', 'fixed', 'azim_i', [1 2 3], 'elev_i', 0, 'numBeams', 2), ...
        f('mode', 'uniform', 'numBeams', 2.5), f('mode', 'ue_sector', 'bs_height_m', Inf)};
    r = recordCheck(r, all(strcmp(ids, 'sample_aas_beam_direction:badValue')), 'RT-1006: wrong values error');
    % RT-1005: the documented settings reproduce the main runner.
    S = struct('mode', 'ue_sector', 'r_min_m', 35, 'r_max_m', 400, 'bs_height_m', 18, 'elev_clip_deg', [-10 0], 'numBeams', 3);
    s = run_imt_aas_eirp_monte_carlo(imt_r23_aas_defaults(), struct('numMc', 20, 'seed', 7, 'azGrid', -60:20:60, ...
        'elGrid', -20:5:0, 'combineBeams', 'sum_mW', 'beamSampler', S));
    o = runR23AasEirpCdfGrid(struct('numMc', 20, 'seed', 7, 'azGridDeg', -60:20:60, 'elGridDeg', -20:5:0));
    h = help('sample_aas_beam_direction');
    r = recordCheck(r, max(max(abs(s.mean_dBm - o.stats.mean_dBm))) < 1e-4 && contains(h, 'elev_clip_deg = [-10 0]'), ...
        'RT-1005: the help gives the settings that match the main runner');
end

function r = demoOptions(r)
    g = struct('azGridDeg', 0:1, 'elGridDeg', 0:1);
    f = @(varargin) thrownId(@() run_single_sector_eirp_demo(struct('gridPoints', g, 'verbose', false, varargin{:})));
    r = recordCheck(r, strcmp(f('numSnapshot', 7), 'run_single_sector_eirp_demo:unknownOption') && ...
        strcmp(f('bsOverrides', struct('azimut_deg', 30)), 'run_single_sector_eirp_demo:unknownBsField'), ...
        'RT-1007: unknown options and station fields error');
    a = f('numSnapshots', 50, 'maxCubeMiB', 1e-3);
    b = f('numSnapshots', 2, 'maxCubeMiB', 1e-3, 'allowLargeCube', true);
    r = recordCheck(r, strcmp(a, 'run_monte_carlo_snapshots:cubeTooLarge') && isempty(b), 'RT-1007: the memory guard options pass through');
    p = [tempname '.csv']; c = onCleanup(@() delete(p)); %#ok<NASGU>
    a = f('numSnapshots', 2, 'percentiles', 50, 'saveCsv', true, 'csvPath', p);
    b = f('numSnapshots', 2, 'percentiles', 50, 'savePlot', true);
    r = recordCheck(r, isempty(a) && isfile(p) && strcmp(b, 'run_single_sector_eirp_demo:plotPercentileMissing'), ...
        'RT-1007: a CSV needs no plot percentile, and a missing one stops before the run');
end

function r = memory(r)
    a = estimate_r23_mvp_cube_memory(2, 2, 10); b = estimate_r23_mvp_cube_memory(2, 2, 10, struct('numUes', 100));
    % 2 x 2 x 10 doubles = 320 bytes, plus the structs.
    o = run_monte_carlo_snapshots(get_default_bs(), struct('azGridDeg', 0:1, 'elGridDeg', 0:1), [], struct('numSnapshots', 1, 'numUes', 100));
    x = o.perSnapshotBeams; y = o.perSnapshotUes; wx = whos('x'); wy = whos('y'); %#ok<NASGU>
    need = wx.bytes + wy.bytes;
    r = recordCheck(r, a.eirpCubeBytes == 320 && a.estimatedTotalBytes == 320 + a.perSnapshotMetadataBytes && ...
        b.perSnapshotMetadataBytes / 10 >= need && b.perSnapshotMetadataBytes / 10 < 1.5 * need && ...
        a.perSnapshotMetadataBytes < b.perSnapshotMetadataBytes && ...
        o.memoryEstimate.perSnapshotMetadataBytes == b.perSnapshotMetadataBytes / 10, ...
        'RT-1008, RT-1011: the cube estimate covers the structs, for the number of UEs');
    m = estimate_aas_mc_memory(1, 1, 1);
    % counts: 1 uint32 = 4. Sum, min, max: 3 doubles = 24. Two mean maps = 16.
    r = recordCheck(r, m.histCountsBytes == 4 && m.streamingSumsBytes == 24 && m.perCellExtrasBytes == 16, ...
        'RT-1011: aggregator bytes for one cell');
    m = estimate_aas_mc_memory(361, 181, 170);
    % 361*181 cells * 128 elements * 16 bytes (complex) = 133,818,368 bytes.
    r = recordCheck(r, m.workingArrayBytes == 133818368 && m.peakRunningBytes == m.totalRunningBytes + 133818368 && ...
        contains(m.summary, 'aggregator RAM') && ~contains(m.summary, 'total running'), ...
        'RT-1008: the run estimate includes the working array');
end

function r = minusInf(r)
    c = compute_cdf_per_grid_point(cat(3, -Inf, 10, 20), [0 10 50 100]);
    % 50% of 3 samples is position 1.5, halfway from -Inf to 10: -Inf.
    d = compute_cdf_per_grid_point(cat(3, -Inf, -Inf, -Inf), 50);
    r = recordCheck(r, isequal(squeeze(c.percentileEirpDbm).', [-Inf -Inf -Inf 20]) && d.percentileEirpDbm == -Inf, ...
        'RT-1009: a beam that is off (-Inf dBm) gives -Inf, not NaN');
    c = compute_cdf_per_grid_point(cat(3, 50, 70, 45));
    % (1e5 + 1e7 + 10^4.5) / 3 = 3377207.6 mW = 65.2856 dBm. The dB mean is 55.
    r = recordCheck(r, abs(c.meanEirpDbm - 65.2856) < 1e-4, 'RT-1102: the mean is the mean power');
end

function r = runtime(r)
    p = profile_aas_monte_carlo_runtime(struct('cases', {{'small'}}, 'cfg', imt_r23_aas_defaults(), 'verbose', false, ...
        'quiet', true, 'runFullGrid', true, 'fullGridNumMc', 2));
    x = p.extrapolation; q = (x.numMc1e3 / 1e3) / (x.measuredFullGridSeconds / 2);
    h = help('profile_aas_monte_carlo_runtime');
    n = 361 * 181;
    sumOk = abs(x.numMc1e3 / 1e3 - (x.fixedSecondsPerDraw + n * x.secondsPerCellPerDraw)) < 1e-9 && x.fixedSecondsPerDraw > 0;
    r = recordCheck(r, sumOk && q > 0.2 && q < 5 && contains(h, 'numMc1e4') && ~contains(h, 'fullGridSeconds '), ...
        sprintf('RT-1010: the full-grid time estimate is within a factor of 5 (%.2f)', q));
end

function r = handValues(r)
    [~, ~, d] = sample_aas_beam_direction(struct('mode', 'ue_sector', 'r_min_m', 35, 'r_max_m', 400, 'numBeams', 50000), 1);
    % Uniform area: mean range = 2/3 (400^3 - 35^3)/(400^2 - 35^2) = 268.54 m. SE is 0.42 m.
    r = recordCheck(r, min(d.ueRange_m) >= 35 && max(d.ueRange_m) <= 400 && abs(mean(d.ueRange_m) - 268.54) < 2, ...
        'RT-1011: UE range limits and mean');
    [a, e] = sample_aas_beam_direction(struct('mode', 'list', 'azim_list', 1:5, 'elev_list', -(1:5), 'numBeams', 50), 1);
    r = recordCheck(r, isequal(a, -e) && numel(unique(a)) == 5, 'RT-1011: list mode keeps the pairs');
    u = sample_ue_positions_in_sector(get_default_bs(), [], 1, 20);
    % The station is 18 m up and the UE 1.5 m: 16.5 m apart in height.
    r = recordCheck(r, max(abs(u.slantRange_m - sqrt(u.r_m.^2 + 16.5^2))) < 1e-9, 'RT-1011: slant range');
    % Three equal beams that share the power add up to one full beam: 78.3 dBm.
    s = run_imt_aas_eirp_monte_carlo(imt_r23_aas_defaults(), struct('numMc', 1, 'azGrid', 0, 'elGrid', -12:0.05:-6, ...
        'combineBeams', 'sum_mW', 'beamSampler', struct('mode', 'fixed', 'azim_i', 0, 'elev_i', -9, 'numBeams', 3)));
    r = recordCheck(r, abs(max(s.max_dBm) - 78.3) < 1e-3, 'RT-1011: three equal beams give the sector EIRP');
    p = [tempname '.csv']; c = onCleanup(@() delete(p)); %#ok<NASGU>
    o = run_single_sector_eirp_demo(struct('gridPoints', struct('azGridDeg', 0:1, 'elGridDeg', -5:-4), ...
        'numSnapshots', 5, 'verbose', false, 'saveCsv', true, 'csvPath', p));
    T = readtable(p); lo = o.cdfOut.minEirpDbm.'; hi = o.cdfOut.maxEirpDbm.';
    r = recordCheck(r, max(abs(T.min_dBm - lo(:))) < 1e-3 && max(abs(T.max_dBm - hi(:))) < 1e-3 && all(T.min_dBm < T.max_dBm), ...
        'RT-1011: the CSV minimum and maximum columns');
end
