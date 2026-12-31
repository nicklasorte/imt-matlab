function results = test_redteam_w2_part09()
%TEST_REDTEAM_W2_PART09 Checks for red team wave 2, part 9 (RT-901 to RT-913).
%   Findings: reviews/red-team/2026-12-30-part-09.md. Uses small synthetic
%   beam files made from the analytic panel-frame gain.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@rt901, @rt902, @rt902b, @rt903, @rt904, ...
        @rt905, @rt906, @rt907, @rt908, @rt909, @rt910, @rt911, @rt912, @rt913});
end

% ---- helpers ----------------------------------------------------------
function [B, az, el, p] = panelBeams(S, azStep, elStep)
% Beams in the file layout [beam x el x az], in the panel frame.
    p = imtAasDefaultParams();
    p.mechanicalDowntiltDeg = 0;
    az = -180:azStep:180; el = -90:elStep:90;
    B = zeros(size(S, 1), numel(el), numel(az));
    for k = 1:size(S, 1)
        G = reshape(imtAasCompositeGain(az, el, S(k, 1), S(k, 2), p), numel(az), numel(el));
        B(k, :, :) = G.';
    end
end

function f = writeSet(beams, az, el, md) %#ok<INUSL>
    if nargin < 4, md = '{}'; end
    metadata = md; %#ok<NASGU>
    f = [tempname '.mat'];
    save(f, 'beams', 'az', 'el', 'metadata', '-v7');
end

function bs = loadSet(f, varargin)
    o = struct('useCache', false, 'computeChecksum', false);
    for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end
    bs = imtAasLoadExternalBeamset(f, o);
end

function id = loadId(beams, az, el, md)
    if nargin < 4, md = '{}'; end
    f = writeSet(beams, az, el, md);
    c = onCleanup(@() delete(f));
    id = thrownId(@() loadSet(f));
end

% ---- checks -----------------------------------------------------------
function r = rt901(r)
    [B, az, el] = panelBeams([0 -6; 30 -3], 5, 5);
    k = abs(az) <= 45;
    f = writeSet(B(:, :, k), az(k), el); c = onCleanup(@() delete(f)); %#ok<NASGU>
    bs = loadSet(f);
    ok = true;
    for m = {'exhaustive', 'nearestPeak'}
        ok = ok && strcmp(thrownId(@() imtAasExternalBeamSelect(55, -3, bs, m{1})), ...
            'imtAasExternalBeamSelect:steerOutsideDomain');
    end
    r = recordCheck(r, ok, 'RT-901: steering 10 deg outside the file''s azimuths errors');
    p = imtAasDefaultParams();
    p.externalBeamset = struct('enable', true, 'beamset', bs, 'mode', 'exhaustive');
    r = recordCheck(r, strcmp(thrownId(@() imtAasEirpGrid(-60:10:60, -20:5:5, 55, -3, 78.3, p)), ...
        'imtAasExternalBeamSelect:steerOutsideDomain'), ...
        'RT-901: the EIRP grid stops instead of using beam 1');
    [i1, g1] = imtAasExternalBeamSelect(47, -3, bs);      % less than one 5 deg step
    [i2, g2] = imtAasExternalBeamSelect(45, -3, bs);
    r = recordCheck(r, i1 == i2 && g1 == g2, ...
        'RT-901: steering within one step of the edge uses the edge');
end

function r = rt902(r)
    [B, az, el] = panelBeams([0 -6; -30 -3; 35 0], 5, 5);
    full = loadBeams(B, az, el);
    q = [-179 -97.5 -30 0 12 179];
    want = imtAasExternalBeamGain(q, -3, -30, -3, full);
    % 0:355: the same samples from 0 up, without the repeated end point.
    n = numel(az) - 1;
    [a2, i] = sort(mod(az(1:n), 360));
    g = imtAasExternalBeamGain(q, -3, -30, -3, loadBeams(B(:, :, i), a2, el));
    r = recordCheck(r, max(abs(g(:) - want(:))) <= 1e-9, ...
        'RT-902: azimuth 0 to 355 gives the same gain as -180 to 180');
    g = imtAasExternalBeamGain(q, -3, -30, -3, loadBeams(B(:, :, 1:n), az(1:n), el));
    r = recordCheck(r, max(abs(g(:) - want(:))) <= 1e-9, ...
        'RT-902: azimuth -180 to 175 has no gap at 179 degrees');
    bad = 'imtAasLoadExternalBeamset:invalidAxis';
    r = recordCheck(r, strcmp(loadId(B, az, el + 90), bad), ...
        'RT-902: elevation as a polar angle errors');
    r = recordCheck(r, strcmp(loadId(B, az + 200, el), bad), ...
        'RT-902: azimuth beyond 360 degrees errors');
    r = recordCheck(r, strcmp(loadId(permute(B, [1 3 2]), el, az), bad), ...
        'RT-902: exchanged az and el axes error');
    f = writeSet(B, az * pi / 180, el * pi / 180); c = onCleanup(@() delete(f)); %#ok<NASGU>
    warning('on', 'imtAasLoadExternalBeamset:axisMayBeRadians'); lastwarn('');
    evalc('loadSet(f);');
    [~, id] = lastwarn;
    warning('off', 'all');
    r = recordCheck(r, strcmp(id, 'imtAasLoadExternalBeamset:axisMayBeRadians'), ...
        'RT-902: axes in radians warn');
end

function bs = loadBeams(B, az, el)
    f = writeSet(B, az, el);
    c = onCleanup(@() delete(f)); %#ok<NASGU>
    bs = loadSet(f);
end

function r = rt903(r)
    [B, az, el] = panelBeams([0 -9], 10, 10);
    bad = 'imtAasLoadExternalBeamset:tiltInPatterns';
    r = recordCheck(r, strcmp(loadId(B, az, el, '{"mechanical_downtilt_deg":6}'), bad) && ...
        strcmp(loadId(B, az, el, '{"array_electrical_tilt_deg":2}'), bad), ...
        'RT-903: a mechanical or electrical tilt in the metadata errors');
    md = '{"mechanical_downtilt_deg":6,"array_electrical_tilt_deg":0,"subarray_downtilt_deg":3}';
    f = writeSet(B, az, el, md); c = onCleanup(@() delete(f));
    n = loadSet(f, 'allowTiltMetadata', true).meta.notes;
    r = recordCheck(r, contains(n, 'mechanical_downtilt_deg = 6') && ...
        contains(n, 'subarray_downtilt_deg = 3') && ~contains(n, 'fields are 0'), ...
        'RT-903: with the override, the note states the file''s tilts');
    delete(f); f = writeSet(B, az, el); c = onCleanup(@() delete(f)); %#ok<NASGU>
    r = recordCheck(r, contains(loadSet(f).meta.notes, 'not stated'), ...
        'RT-903: the note says when the file doesn''t state its tilts');
    g = aasGeometryPreset('r23_1x3_default');
    ids = cell(1, 3);
    m = {'{"element_spacing_v_wavelengths":0.5,"element_spacing_h_wavelengths":0.5}', ...
         '{"element_spacing_v_wavelengths":0.7,"element_spacing_h_wavelengths":0.65}', ...
         '{"element_spacing_v_wavelengths":0.7,"element_spacing_h_wavelengths":0.5}'};
    for k = 1:3
        h = writeSet(B, az, el, m{k});
        ids{k} = thrownId(@() loadSet(h, 'geometry', g));
        delete(h);
    end
    want = 'imtAasLoadExternalBeamset:geometryMismatch';
    r = recordCheck(r, isequal(ids, {want, want, ''}), ...
        'RT-903: element spacing is part of the geometry check');
end

function pm = pmap(units)
    pm = struct('values', 60 + reshape(1:30, 5, 3, 2), 'azGrid', -10:5:10, ...
        'elGrid', -10:5:0, 'percentiles', [50 95]);
    if nargin, pm.units = units; end
end

function r = rt904(r)
    f = @(a, b, varargin) comparePercentileMaps(a, b, 'Print', false, varargin{:});
    bad = 'comparePercentileMaps:unitMismatch';
    r = recordCheck(r, strcmp(thrownId(@() f(pmap('dBm/100MHz'), pmap('dBm/MHz'))), bad) && ...
        strcmp(thrownId(@() f(pmap('dBm'), pmap('dBi'))), bad), ...
        'RT-904: different units error');
    r = recordCheck(r, isempty(thrownId(@() f(pmap('dBm/100MHz'), pmap('dBm / 100 MHz')))), ...
        'RT-904: spacing in the unit text doesn''t matter');
    warning('on', 'comparePercentileMaps:missingUnits'); lastwarn('');
    evalc('f(pmap(''dBm''), pmap());'); [~, id] = lastwarn; warning('off', 'all');
    r = recordCheck(r, strcmp(id, 'comparePercentileMaps:missingUnits'), ...
        'RT-904: units on one side only warn');
    a = {'numMc', 2, 'seed', 1, 'azGridDeg', -10:10:10, 'elGridDeg', -10:5:0, 'percentiles', [50 95]};
    x = runR23AasEirpCdfGrid(a{:}, 'subband', struct());
    r = recordCheck(r, strcmp(x.percentileMaps.units, 'dBm/100MHz') && ...
        strcmp(thrownId(@() f(x.percentileMaps, x.subband.percentileMaps)), bad), ...
        'RT-904: a runner EIRP map can''t be compared with its sub-band map');
    y = runR23AasEirpCdfGrid(a{:}, 'outputFrame', 'panel');
    r = recordCheck(r, strcmp(thrownId(@() f(x, y, 'Field', 'eirp')), ...
        'comparePercentileMaps:frameMismatch') && ...
        isempty(thrownId(@() f(x, x, 'Field', 'eirp'))), ...
        'RT-904: runs in different output frames error');
    p = r23DefaultParams(); p.bs.channelBandwidth_MHz = 20;
    z = runR23AasEirpCdfGrid(p, a{:});
    r = recordCheck(r, strcmp(z.percentileMaps.units, 'dBm/20MHz') && ...
        strcmp(thrownId(@() f(x, z, 'Field', 'eirp')), bad), ...
        'RT-904: runs with different channel widths error');
end

function r = rt905(r)
    f = @(a, b) comparePercentileMaps(a, b, 'Print', false);
    bad = 'comparePercentileMaps:gridMismatch';
    b = pmap('dBm'); b.azGrid(2) = NaN;
    c = pmap('dBm'); c.azGrid(:) = NaN;
    d = pmap('dBm'); d.elGrid = d.elGrid + 0.5;          % elevation axis only
    r = recordCheck(r, strcmp(thrownId(@() f(pmap('dBm'), b)), bad) && ...
        strcmp(thrownId(@() f(pmap('dBm'), c)), bad), 'RT-905: a NaN axis errors');
    r = recordCheck(r, strcmp(thrownId(@() f(pmap('dBm'), d)), bad), ...
        'RT-913: a shifted elevation axis errors');
end

function r = rt906(r)
    % Array response of the DFT weights, with the documented element order:
    % column n1 = 0 is at the +azimuth end of the row.
    p = imtAasDefaultParams(); NH = p.numColumns; NV = p.numRows;
    cb = imt_aas_dft_codebook(p, struct('returnWeights', true));
    resp = @(w, az, el) abs(sum(w .* reshape(exp(1j * 2 * pi * ( ...
        (0:NV-1).' * p.vSubarraySpacingWavelengths * sind(el) + ...
        (NH-1:-1:0) * p.hSpacingWavelengths * cosd(el) * sind(az))), [], 1))) / (NH * NV);
    S = [30 -5; -41 3; 12 -9];
    ok = true;
    for k = 1:3
        s = imt_aas_codebook_select(S(k, 1), S(k, 2), p);
        w = cb.weights(:, s.kH + 1, s.kV + 1);
        ok = ok && resp(w, S(k, 1), S(k, 2)) > 0.9 && resp(w, -S(k, 1), S(k, 2)) < 0.3 && ...
            resp(w, S(k, 1), S(k, 2) + 8) < 0.5;
    end
    r = recordCheck(r, ok && contains(cb.weightOrdering, '+azimuth'), ...
        'RT-906: the selected weights point at the request in the documented element order');
end

function r = rt907(r)
    a = -20:20; ref = 70 - 0.11 * a.^2;
    act = ref; act(abs(a) > 2) = -Inf;
    c = imtAasComparePatternCut(a, act, a, ref);
    r = recordCheck(r, ~c.pass && any(contains(c.failReasons, 'non-finite')), ...
        'RT-907: -Inf in only one cut fails');
    c = imtAasComparePatternCut(-180:180, 50 * ones(1, 361), [-1 0 1], [50 50 50]);
    r = recordCheck(r, c.numExtrapolated == 358 && ~c.pass, ...
        'RT-907: a reference that covers 2 of 360 degrees fails and reports 358 points');
    % Peak at 180, 0.8 dB error at -175, which is 5 degrees from the peak.
    az = -180:5:180; d = min(abs(az - 180), 360 - abs(az - 180));
    ref = 70 - 0.01 * d.^2; act = ref; act(az == -175) = act(az == -175) + 0.8;
    act(az == 180) = 70.01;
    c = imtAasComparePatternCut(az, act, az, ref);
    r = recordCheck(r, ~c.pass && abs(c.maxAbsErrorMainLobeDb - 0.8) <= 1e-9, ...
        'RT-907: the main-lobe window wraps at 180 degrees');
    % errorDb is actual - reference; a sloped reference is interpolated.
    c = imtAasComparePatternCut([0 1 2], [10.3 10.8 11.3], [0 2], [10 11]);
    r = recordCheck(r, max(abs(c.errorDb - 0.3)) <= 1e-12 && abs(c.meanErrorDb - 0.3) <= 1e-12, ...
        'RT-913: errorDb is +0.3 dB, with linear interpolation between points');
end

function r = rt908(r)
    % Two files of the same size, one after the other at one path. The cache
    % is used only with a checksum, so a plain load recomputes the peaks.
    f = [tempname '.mat'];
    c = onCleanup(@() cellfun(@deleteIf, {f, [f '.peakcache.mat']})); %#ok<NASGU>
    az = -10:10:10; el = -10:10:0; metadata = '{}'; %#ok<NASGU>
    for k = 1:2
        beams = zeros(2, 2, 3);
        if k == 1, beams(1, 1, 1) = 9; beams(2, 2, 3) = 8;
        else, beams(1, 1, 1) = 7; beams(2, 2, 3) = 6; end
        save(f, 'beams', 'az', 'el', 'metadata', '-v7');
        for sum5 = [false true]
            bs = imtAasLoadExternalBeamset(f, struct('useCache', true, 'computeChecksum', sum5));
            r = recordCheck(r, isequal(bs.peakGainDbi(:).', max(max(beams, [], 3), [], 2).'), ...
                sprintf('RT-908: file %d, checksum %d: peaks match the data', k, sum5));
        end
    end
end

function deleteIf(f)
    if exist(f, 'file') == 2, delete(f); end
end

function r = rt909(r)
    f = [tempname '.csv'];
    E = [1 2; 3 4; 5 6];                              % 3 azimuths x 2 elevations
    evalc('o = imtAasExportEirpGridCsv([-10 0 10], [-5 0], E, f);');
    L = regexp(strtrim(fileread(f)), '\r?\n', 'split');
    T = cell2mat(cellfun(@(s) str2num(s), L(2:end).', 'UniformOutput', false)); %#ok<ST2NM>
    want = [-10 -5 1; 0 -5 3; 10 -5 5; -10 0 2; 0 0 4; 10 0 6];
    r = recordCheck(r, isequal(T, want), 'RT-909: azimuth varies fastest, with the right values');
    h = fileread(which('imtAasExportEirpGridCsv'));
    r = recordCheck(r, contains(h, 'azimuth varying fastest') && ~contains(h, 'az slowest'), ...
        'RT-909: the help says so');
    delete(f); m = strrep(f, '.csv', '_metadata.json'); deleteIf(m);
end

function r = rt910(r)
    v = {'70 dBW', '6O.5', '1.2.3', 'NaN'}; ok = true;
    for k = 1:numel(v)
        ok = ok && ~isempty(cutId(sprintf('0,70\n1,%s\n', v{k})));
    end
    r = recordCheck(r, ok, 'RT-910: malformed numbers error');
    r = recordCheck(r, strcmp(cutId(sprintf('0,70\n0,10\n')), ...
        'imtAasLoadReferenceCutCsv:duplicateAngle'), 'RT-910: duplicate angles error');
    r = recordCheck(r, isempty(cutId(sprintf('0,70\n-1.5,6.05e1\n'))), ...
        'RT-910: a good file still loads');
end

function id = cutId(body)
    f = [tempname '.csv'];
    h = fopen(f, 'w'); fprintf(h, 'angle_deg,eirp_dbm_per_100mhz\n%s', body); fclose(h);
    id = thrownId(@() imtAasLoadReferenceCutCsv(f));
    delete(f);
end

function r = rt911(r)
    p = imtAasDefaultParams(); p.numRows = 1;
    cb = imt_aas_dft_codebook(p);
    r = recordCheck(r, cb.numBeams == 64 && cb.oversampleV == 1, ...
        'RT-911: a one-row array has 64 beams (O2 = 1 when N2 = 1)');
    cb = imt_aas_dft_codebook(p, struct('oversampleV', 4));
    r = recordCheck(r, cb.numBeams == 256, 'RT-911: an explicit oversampling still wins');
end

function r = rt912(r)
    [B, az, el] = panelBeams([0 -6], 10, 5);
    k = abs(az) <= 60;
    B = max(B(:, :, k), 18);                          % no null value in the file
    bs = loadBeams(B, az(k), el);
    [g, sel] = imtAasExternalBeamGain([0 170], -6, 0, -6, bs);
    r = recordCheck(r, bs.gainFloorDbi <= -100 && g(2) <= -100 && g(1) > 25, ...
        'RT-912: gain outside the file isn''t the file''s smallest value');
    r = recordCheck(r, sel.numOutOfDomain == 1, 'RT-912: directions outside the file are counted');
    B(1, 1, 1) = -300;
    r = recordCheck(r, loadBeams(B, az(k), el).gainFloorDbi == -300, ...
        'RT-912: a delivered null value is kept as the floor');
end

function r = rt902b(r)
    a = loadBeams(ones(2, 2, 71), 0:5:350, [-10 0]);     % 10 deg open at the end
    b = loadBeams(ones(2, 2, 72), 0:5:355, [-10 0]);     % a full circle
    r = recordCheck(r, a.azDeg(end) == 350 && b.azDeg(end) == 360, ...
        'RT-902: only a gap of one step closes the circle');
end

function r = rt913(r)
    % Tilt and frame: an asymmetric beam through the file against the
    % analytic gain, 0.5 degree file steps.
    S = [20 -5];
    [B, az, el, q] = panelBeams(S, 0.5, 0.5);
    bs = loadBeams(B, az, el);
    p = imtAasDefaultParams();
    % Sector direction that lands on the panel direction S.
    [sa, se] = imt_aas_mechanical_tilt_transform(S(1), S(2), -p.mechanicalDowntiltDeg);
    p.externalBeamset = struct('enable', true, 'beamset', bs, 'mode', 'exhaustive');
    A = sa + (-4:2:4); E = se + (-1.5:0.5:1.5);
    g = imtAasCompositeGain(A, E, sa, se, p);
    [AA, EE] = ndgrid(A, E);
    [Ap, Ep] = imt_aas_mechanical_tilt_transform(AA, EE, p.mechanicalDowntiltDeg);
    w = zeros(size(AA));
    for k = 1:numel(AA), w(k) = imtAasCompositeGain(Ap(k), Ep(k), S(1), S(2), q); end
    use = w > max(w(:)) - 6;
    r = recordCheck(r, max(abs(g(use) - w(use))) <= 0.4 && nnz(use) >= 10, ...
        'RT-913: external gain matches the analytic beam, tilted once');
    % Selection halfway between grid points. Beam 1: 10, 0. Beam 2: 6, 6.
    % At the middle, 5 against 6; at the nearest point, 10 against 6.
    B = zeros(2, 2, 2); B(1, :, 1) = 10; B(2, :, :) = 6;
    bs = loadBeams(B, [0 10], [-10 0]);
    [i, v] = imtAasExternalBeamSelect(5, -5, bs);
    r = recordCheck(r, i == 2 && abs(v - 6) <= 1e-12, ...
        'RT-913: selection interpolates between grid points');
end
