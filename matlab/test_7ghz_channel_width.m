function results = test_7ghz_channel_width()
%TEST_7GHZ_CHANNEL_WIDTH 7 GHz power holds dBm/MHz when the channel width changes.
%
%   RESULTS = test_7ghz_channel_width()
%
%   Owner decision, 2026-12-31. ITU-R WP 5D Annex 4.15 to Doc. 5D/1191,
%   Tables 4A-2 and 4A-48, Note 3 keep the power density of the 100 MHz
%   channel at other widths. The gain is fixed, so the sector EIRP moves by 10*log10(W/100).
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;
    addpath(fileparts(mfilename('fullpath')));
    callerRng = rng;
    cleanupRng = onCleanup(@() rng(callerRng));
    wState = warning('off', 'all');
    cleanupWarn = onCleanup(@() warning(wState));

    % T1: 78.3 + 10*log10(200/100) = 81.3103; 78.3 + 10*log10(20/100) = 71.3103.
    %     Conducted 46.1 moves the same way: 49.1103 and 39.1103.
    want = [200 81.3103 49.1103; 20 71.3103 39.1103];
    for k = 1:2
        p = r23DefaultParams(); p.bs.channelBandwidth_MHz = want(k, 1);
        s = r23ScenarioPreset('urban-baseline', 'channelBandwidth_MHz', want(k, 1));
        runs = {run(p), run(s), run(p, 'band', '7ghz')};
        for j = 1:3
            m = runs{j}.metadata;
            ok = abs(m.sectorEirpDbm - want(k, 2)) <= 1e-4 && ...
                 abs(m.txPowerDbmPer100MHz - want(k, 3)) <= 1e-4 && ...
                 m.bandwidthMHz == want(k, 1) && ...
                 abs(m.aasGeometry.sectorEirpDbm - want(k, 2)) <= 1e-4;
            results = check(results, ok, sprintf('T1: %g MHz, input %d: %.4f dBm', ...
                want(k, 1), j, m.sectorEirpDbm));
        end
        results = check(results, strcmp(m.powerSource, 'bandDefault') && ...
            ~m.powerOverridden && abs(m.peakEirpDensity_dBmPerMHz - 58.3) <= 1e-9, ...
            'T1: density stays 58.3 dBm/MHz and the run is labeled as the default');
    end

    % T2: every cell moves by 10*log10(2) = 3.0103 dB.
    x = run(r23DefaultParams());
    p = r23DefaultParams(); p.bs.channelBandwidth_MHz = 200;
    y = run(p);
    d = y.stats.max_dBm - x.stats.max_dBm;
    results = check(results, max(abs(d(:) - 10*log10(2))) <= 1e-9, ...
        'T2: the 200 MHz map is 3.0103 dB above the 100 MHz map');
    results = check(results, x.metadata.sectorEirpDbm == 78.3 && ...
        ~isfield(x.nestedParams.metadata, 'tierEirpBandwidth_MHz'), ...
        'T2: the 100 MHz default is unchanged');

    % T3: other 7 GHz geometry presets state their power over 100 MHz.
    %     90.8 + 3.0103 = 93.8103 (conducted 61.6103); 61.5 - 3.0103 = 58.4897.
    m = meta(p, 'aasGeometryPreset', 'ctia_7ghz_1x6');
    results = check(results, abs(m.sectorEirpDbm - 93.8103) <= 1e-4 && ...
        abs(m.txPowerDbmPer100MHz - 61.6103) <= 1e-4 && ...
        abs(m.aasGeometry.sectorEirpDbm - 93.8103) <= 1e-4, ...
        'T3: ctia_7ghz_1x6 at 200 MHz runs at 93.8103 dBm');
    q = r23DefaultParams('micro'); q.bs.channelBandwidth_MHz = 50;
    m = meta(q, 'aasGeometryPreset', 'r23_micro_8x8');
    results = check(results, abs(m.sectorEirpDbm - 58.4897) <= 1e-4, ...
        'T3: r23_micro_8x8 at 50 MHz runs at 58.4897 dBm');

    % T4: an EIRP that the caller sets is a total and isn't rescaled.
    c = {meta(p, 'maxEirpPerSector_dBm', 78.3), ...
         meta(p, 'sectorEirpDbm', 78.3), ...
         meta(r23ScenarioPreset('urban-baseline', 'channelBandwidth_MHz', 200, ...
             'maxEirpPerSector_dBm', 78.3)), ...
         meta(p, 'aasGeometryPreset', 'ctia_7ghz_1x6', 'sectorEirpDbm', 78.3)};
    for k = 1:numel(c)
        results = check(results, abs(c{k}.sectorEirpDbm - 78.3) <= 1e-9, ...
            sprintf('T4: explicit 78.3 dBm at 200 MHz stays 78.3 dBm (case %d)', k));
    end

    % T5: saved params run the same way again, and a later width change works.
    z = run(y.nestedParams);
    results = check(results, isequal(z.stats.max_dBm, y.stats.max_dBm), ...
        'T5: rerun from out.nestedParams gives the same map');
    q = y.nestedParams; q.bs.channelBandwidth_MHz = 50;    % 78.3 - 3.0103
    results = check(results, abs(meta(q).sectorEirpDbm - 75.2897) <= 1e-4, ...
        'T5: 200 MHz params changed to 50 MHz run at 75.2897 dBm');
    o = run(r23DefaultParams(), 'maxEirpPerSector_dBm', 78.3);
    q = o.nestedParams; q.bs.channelBandwidth_MHz = 200;
    results = check(results, abs(meta(q).sectorEirpDbm - 78.3) <= 1e-9, ...
        'T5: an explicit EIRP stays fixed in a later run at another width');

    % T6: a bad width stops the run.
    for v = {0, -1, NaN, Inf, '200', [100 200]}
        for g = {'r23_1x3_default', 'ctia_7ghz_1x6'}
            p = r23DefaultParams(); p.bs.channelBandwidth_MHz = v{1};
            id = '';
            try, run(p, 'aasGeometryPreset', g{1}); catch err, id = err.identifier; end
            results = check(results, strcmp(id, 'imtBandSetChannelBandwidth:badBandwidth'), ...
                sprintf('T6: bad width (%s) errors (%s)', num2str(double(v{1})), g{1}));
        end
    end

    fprintf('\n--- test_7ghz_channel_width summary ---\n');
    fprintf('  %s\n', results.summary{:});
    if results.passed, fprintf('  ALL TESTS PASSED\n'); else, fprintf('  TESTS FAILED\n'); end
end

function o = run(p, varargin)
    o = runR23AasEirpCdfGrid(p, varargin{:}, 'numMc', 2, 'seed', 1, ...
        'azGridDeg', [-5 0 5], 'elGridDeg', [-9 -6 -3], 'numUesPerSector', 1);
end

function m = meta(varargin)
    o = run(varargin{:});
    m = o.metadata;
end

function results = check(results, ok, label)
    if ok
        results.summary{end+1} = ['PASS  ' label];
    else
        results.summary{end+1} = ['FAIL  ' label];
        results.passed = false;
    end
end
