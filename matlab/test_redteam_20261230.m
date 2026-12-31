function results = test_redteam_20261230()
%TEST_REDTEAM_20261230 Regression checks for red team wave 1 (parts 1, 3, 4, 5).
%
%   RESULTS = test_redteam_20261230()
%
%   One or more checks per finding in
%   reviews/red-team/2026-12-30-wave-1-summary.md. Expected values are
%   worked by hand in the comments, or come from an independent model
%   (check_RT102). The caller's random state and warnings are restored.
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;
    here = fileparts(mfilename('fullpath'));
    addpath(here);
    callerRng = rng;
    cleanupRng = onCleanup(@() rng(callerRng));
    wState = warning('off', 'all');
    cleanupWarn = onCleanup(@() warning(wState));

    blocks = {@check_RT101, @check_RT102, @check_RT103, @check_RT104, ...
        @check_RT105, @check_RT301, @check_RT302, @check_RT303, @check_RT304, ...
        @check_RT305, @check_RT306, @check_RT307, @check_RT308, @check_RT310, ...
        @check_RT402, @check_RT403, @check_RT404, @check_RT405, @check_RT406, ...
        @check_RT501, @check_RT502, @check_RT503, @check_RT504, @check_RT505, ...
        @check_RT506, @check_RT601, @check_F1F2, @check_F3, @check_F4, ...
        @check_F6F7F8, @check_missedErrors};
    for b = 1:numel(blocks)
        nBefore = numel(results.summary);
        try
            results = blocks{b}(results);
        catch err
            results = check(results, false, sprintf('%s errored: %s (%s)', ...
                func2str(blocks{b}), err.message, err.identifier));
        end
        if numel(results.summary) == nBefore
            results = check(results, false, [func2str(blocks{b}) ' recorded no check']);
        end
    end

    fprintf('\n--- test_redteam_20261230 summary ---\n');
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
function a = tiny()
% Smallest useful run, as name-value pairs.
    a = {'numMc', 2, 'seed', 1, 'azGridDeg', [-5 0 5], ...
         'elGridDeg', [-9 -6 -3], 'numUesPerSector', 1};
end

function m = meta(varargin)
    a = tiny();
    o = runR23AasEirpCdfGrid(varargin{:}, a{:});
    m = o.metadata;
end

% ---- part 1: antenna gain -------------------------------------------
function results = check_RT101(results)
    % Tall array: 11 rows at 3.86 wavelengths. A dense search puts the
    % pattern peak at 27.266 dBi near (-13.21, -4.44).
    p = imtAasDefaultParams();
    p.numRows = 11; p.numColumns = 12; p.hSpacingWavelengths = 0.87;
    p.vSubarraySpacingWavelengths = 3.86; p.numElementsPerSubarray = 1;
    p.subarrayDowntiltDeg = 0; p.mechanicalDowntiltDeg = 10;
    one = imtAasEirpGrid(-10, 0, -15, 28, 78.3, p);
    g   = imtAasCompositeGain(-10, 0, -15, 28, p);
    pk  = 78.3 + g - one;                 % peak the EIRP was normalized to
    five = imtAasEirpGrid(-180:5:180, -90:5:90, -15, 28, 78.3, p);
    results = check(results, abs(pk - 27.266) <= 1e-3 && ...
        abs(five(35, 19) - one) <= 1e-4, sprintf( ...
        'RT-101: tall array peak %.3f dBi (27.266), one point = 5 deg grid', pk));
    % The coarse grid of the arrays in use doesn't change.
    [A, E] = imtAasPeakCoarseGrid();
    results = check(results, isequal(size(A), [91 61]) && isequal(size(E), [91 61]), ...
        'RT-101: default coarse grid is still 91 x 61');
end

function results = check_RT102(results)
    % Columns: az el steerAz steerEl NV NH dH dV L dSub subTilt mechTilt rho
    % k A_m SLA_v phi3dB theta3dB gain_dBi. The gains come from a Python model
    % written from the M.2101 and 5D/989 Table 17 equations, not from this repo.
    T = [ ...
        79.836 -11.246 39.873 -6.349 6 7 0.6 1.4 4 0.7 2.185 9.732 0.5 8 25 40 65 65 -3.539724572;
        -5.209 -37.536 55.272 -7.055 6 16 0.6 2.1 2 0.7 3.912 3.47 0.8 8 25 20 90 65 -2.401549086;
        -44.926 27.277 44.542 -3.307 6 9 0.6 1.4 2 0.7 1.47 5.675 0.5 8 30 30 65 65 -8.353455377;
        -5.414 1.426 56.265 -1.428 4 14 0.6 0.7 2 0.7 0.554 4.92 0.8 12 25 30 90 65 3.448363015;
        -51.151 15.93 -44.914 -7.265 8 11 0.5 1.4 3 0.7 4.647 0.349 0.8 12 30 20 65 80 -6.068478225;
        73.377 -27.538 24.535 -28.989 2 7 0.5 0.7 1 0.7 5.408 7.829 1 8 30 20 90 65 -3.774773217;
        5.059 -1.451 63.156 -11.832 3 13 0.7 2.1 1 0.7 5.114 9.919 0.5 8 25 30 65 65 3.21965973;
        1.689 3.344 -57.142 5.243 5 9 0.6 0.7 1 0.7 4.434 1.134 1 12 25 40 90 65 2.30398789;
        -78.305 9.781 -18.658 -14.746 6 5 0.7 0.7 4 0.7 3.627 5.874 0.5 8 30 30 90 65 -5.327427171;
        19.29 -7.613 -13.516 -26.487 3 14 0.6 0.7 1 0.7 5.412 3.748 1 8 25 20 90 65 -6.184542454;
        -29.079 -37.445 21.643 -26.022 6 6 0.6 1.4 1 0.7 2.175 6.899 0.8 8 25 40 90 80 -1.737960799;
        35.158 -33.817 -16.673 9.891 4 15 0.6 0.7 2 0.7 1.735 0.227 0.5 8 25 40 90 80 -4.031801008;
        -3.694 7.463 -29.54 3.136 2 11 0.6 0.7 1 0.7 2.137 6.707 1 8 30 40 90 80 -4.363647154;
        45.563 24.39 -42.345 -24.285 8 6 0.7 0.7 4 0.7 2.08 1 0.8 12 30 40 90 80 -10.00558364;
        -47.816 -27.608 -0.632 -17.179 6 14 0.5 2.1 1 0.7 2.583 2.226 1 12 30 40 65 65 -21.0393492;
        -47.238 24.965 -18.922 -26.474 6 7 0.5 2.1 2 0.7 5.009 2.267 1 8 30 30 90 80 -15.06624278;
        38.698 -32.938 -64.067 -19.941 5 5 0.7 2.1 2 0.7 3.438 2.852 0.8 8 30 20 90 65 -5.982162547;
        -45.874 -18.633 63.719 6.778 3 10 0.7 2.1 1 0.7 0.171 3.748 0.8 12 30 20 65 65 -7.064654116;
        -61.039 18.733 12.641 9.467 7 6 0.5 1.4 2 0.7 1.629 7.374 0.5 12 30 40 90 80 -4.524280436;
        69.445 13.949 67.494 -2.739 5 6 0.6 2.1 4 0.7 0.475 6.822 0.5 12 25 30 65 65 -18.00309373;
        -0.058 -35.713 -13.202 -8.52 8 6 0.7 2.1 4 0.7 1.143 3.09 0.5 8 25 40 90 65 -3.676635627;
        82.214 0.689 -24.221 5.219 2 6 0.5 0.7 1 0.7 0.113 0.306 0.5 12 30 20 90 80 -5.956404778;
        -26.261 34.24 35.792 9.517 4 13 0.7 2.1 4 0.7 0.718 3.268 1 8 25 20 65 80 -17.32250087;
        7.64 -10.94 -16.255 -26.838 2 7 0.7 1.4 4 0.7 1.914 3.764 0.5 8 25 30 90 80 8.432301117;
        46.163 3.643 -67.826 -26.496 5 6 0.6 0.7 4 0.7 2.566 6.235 0.8 8 30 30 65 65 -1.761902256;
        -12.305 -3.363 57.501 -18.026 4 16 0.5 2.1 2 0.7 4.274 4.771 0.8 12 25 40 65 65 1.824624041;
        77.279 -15.093 60.723 -9.256 2 7 0.7 0.7 3 0.7 1.264 9.971 0.8 8 30 20 65 80 5.872613736;
        10.161 -7.499 -42.188 -16.652 6 14 0.5 0.7 4 0.7 3.857 4.442 0.8 8 25 30 90 80 5.752205603;
        -76.688 -5.38 -58.198 -17.437 7 8 0.7 2.1 4 0.7 0.241 3.012 1 8 25 20 65 80 -21.09204216;
        42.356 3.108 -61.602 -1.573 4 15 0.7 0.7 2 0.7 5.949 6.173 0.8 8 25 20 90 65 8.34471835;
        77.008 24.688 -67.649 -7.515 3 14 0.5 0.7 1 0.7 3.163 1.928 0.8 8 30 30 65 65 -12.53414983;
        -44.959 28.759 7.906 4.147 4 7 0.5 2.1 4 0.7 0.417 3.508 0.5 12 25 30 65 80 -9.63237373;
        -15.217 -34.826 26.726 -16.612 7 11 0.5 2.1 2 0.7 3.453 6.426 0.5 8 30 30 90 65 0.339150165;
        38.077 11.53 -23.947 7.376 4 15 0.7 2.1 4 0.7 4.182 8.308 1 8 25 20 90 80 -18.91370091;
        9.202 -14.019 2.734 -23.556 7 16 0.6 0.7 1 0.7 0.75 8.293 1 8 30 30 65 65 -9.150617393;
        50.861 8.073 27.571 4 8 7 0.5 1.4 1 0.7 3.476 4.749 0.5 8 25 30 90 65 0.911281107;
        -38.672 -25.736 -10.533 -25.764 2 11 0.7 2.1 3 0.7 5.325 9.884 1 12 30 30 90 65 -13.42996391;
        35.967 -2.568 -46.396 -16.122 5 13 0.7 1.4 1 0.7 0.31 6.976 1 8 25 20 90 80 -6.088280765;
        2.474 12.019 -9.599 1.668 3 3 0.7 2.1 3 0.7 0.655 4.78 0.8 12 30 20 90 80 -1.113655688;
        -54 32.042 -67.298 -9.587 8 16 0.5 2.1 2 0.7 4.834 6.096 0.5 8 25 20 90 65 -18.48252466];
    worst = 0;
    for i = 1:size(T, 1)
        r = T(i, :);
        p = imtAasDefaultParams();
        p.numRows = r(5); p.numColumns = r(6);
        p.hSpacingWavelengths = r(7); p.vSubarraySpacingWavelengths = r(8);
        p.numElementsPerSubarray = r(9); p.elementSpacingWavelengths = r(10);
        p.subarrayDowntiltDeg = r(11); p.mechanicalDowntiltDeg = r(12);
        p.rho = r(13); p.k = r(14);
        p.frontToBackDb = r(15); p.sideLobeAttenuationDb = r(16);
        p.hBeamwidthDeg = r(17); p.vBeamwidthDeg = r(18);
        worst = max(worst, abs(imtAasCompositeGain(r(1), r(2), r(3), r(4), p) - r(19)));
    end
    results = check(results, worst <= 1e-6, sprintf( ...
        'RT-102: 40 gains match an independent model (worst %.1e dB)', worst));

    % ITU 8 x 16 table values (5D/989 Annex 4.4, Table 19).
    d = imtAasDefaultParams();
    v = [d.elementGainDbi d.hBeamwidthDeg d.vBeamwidthDeg d.frontToBackDb ...
         d.sideLobeAttenuationDb d.numRows d.numColumns d.hSpacingWavelengths ...
         d.vSubarraySpacingWavelengths d.numElementsPerSubarray ...
         d.elementSpacingWavelengths d.subarrayDowntiltDeg d.mechanicalDowntiltDeg];
    results = check(results, isequal(v, [6.4 90 65 30 30 8 16 0.5 2.1 3 0.7 3 6]), ...
        'RT-102: imtAasDefaultParams equals the ITU table values');

    % A pattern whose peak isn't the first coarse candidate: two narrow
    % lobes, the higher one (10 dB) between coarse points, the lower one
    % (9 dB) on a coarse point. Coarse gain of the 10 dB lobe at 2 deg and
    % 1.5 deg off is 10 - 3*(2^2 + 1.5^2) = -8.75 dB, so it ranks second.
    f = @(a, e) max(10 - 3 * ((a - 42).^2 + (e - 31.5).^2), ...
                     9 - 3 * ((a + 40).^2 + (e + 30).^2));
    pk = imtAasPatternPeakSearch(f, 0, 0);
    results = check(results, abs(pk - 10) <= 1e-3, sprintf( ...
        'RT-102: peak search finds the second candidate lobe (%.4f, 10)', pk));
end

function results = check_RT103(results)
    p = imtAasDefaultParams(); p.observationFrame = 'panel';
    a = imtAasCompositeGain(-60, -5, -50, -5, p);
    b = imtAasCompositeGain(300, -5, -50, -5, p);    % same direction
    results = check(results, abs(a - b) <= 1e-9, sprintf( ...
        'RT-103: panel azimuth 300 equals -60 (%.3f, %.3f dBi)', b, a));
end

function results = check_RT104(results)
    p = imtAasDefaultParams(); q = p; q.numRows = 4;
    bp = imtAasBeamGridPrep(0:3, -3:0, p);
    ok = throwsId(@() imtAasEirpGrid(20:23, -3:0, 0, -5, 78.3, p, bp), 'imtAasEirpGrid:beamPrepMismatch') && ...
         throwsId(@() imtAasEirpGrid(0:3, -3:0, 0, -5, 78.3, q, bp), 'imtAasEirpGrid:beamPrepMismatch') && ...
         isequal(imtAasEirpGrid(0:3, -3:0, 0, -5, 78.3, p, bp), ...
                 imtAasEirpGrid(0:3, -3:0, 0, -5, 78.3, p));
    results = check(results, ok, 'RT-104: beamPrep for another grid or array errors');
end

function results = check_RT105(results)
    t = help('imtAasNormalizeGrid');
    results = check(results, contains(t, 'column'), ...
        'RT-105: imtAasNormalizeGrid help states the paired-column rule');
end

% ---- part 3: power and bands ----------------------------------------
function results = check_RT301(results)
    m = meta('band', '2p7ghz', 'aasGeometryPreset', 'ctia_7ghz_1x6', 'conductedPowerDbm', 50);
    ok = abs(m.sectorEirpDbm - 90.8) <= 1e-9 && strcmp(m.powerSource, 'preset') && ...
         contains(m.powerBasis, 'Geometry preset ctia_7ghz_1x6') && ...
         abs(m.txPowerDbmPer100MHz - 50) <= 1e-9;
    results = check(results, ok, ['RT-301: conducted override on another preset is labeled ' m.powerSource]);
end

function results = check_RT302(results)
    % 85 - 26.2227 = 58.7773 dBm conducted.
    m1 = meta(r23ScenarioPreset('4p9ghz-urban', 'powerTier', 'plus3db', 'maxEirpPerSector_dBm', 85));
    m2 = meta(r23ScenarioPreset('2p7ghz-urban', 'powerTier', 'nonrural', 'maxEirpPerSector_dBm', 85));
    ok = true;
    for m = [pick(m1) pick(m2)]
        ok = ok && strcmp(m.src, 'nestedOverride') && abs(m.eirp - 85) <= 1e-9 && ...
            abs(m.tx - 58.7773) <= 1e-4 && abs(m.res) <= 1e-9 && contains(m.basis, 'User override');
    end
    m3 = meta(r23ScenarioPreset('4p9ghz-urban', 'powerTier', 'plus3db'));
    ok = ok && strcmp(m3.powerSource, 'bandDefault') && abs(m3.sectorEirpDbm - 88) <= 1e-9;
    results = check(results, ok, 'RT-302: a nested 85 dBm EIRP on another tier is an override');
end

function s = pick(m)
    s = struct('src', m.powerSource, 'eirp', m.sectorEirpDbm, ...
        'tx', m.txPowerDbmPer100MHz, 'res', m.powerIdentityResidual_dB, 'basis', m.powerBasis);
end

function results = check_RT303(results)
    % A tier is a density. 65 + 10*log10(200) = 88.0103 dBm; at 20 MHz
    % 78.0103 dBm. Conducted = EIRP - 26.2227.
    for bw = [200 20]
        e = 65 + 10 * log10(bw);
        m = meta(r23ScenarioPreset('2p7ghz-urban', 'channelBandwidth_MHz', bw));
        ok = abs(m.sectorEirpDbm - e) <= 1e-9 && ...
             abs(m.peakEirpDensity_dBmPerMHz - 65) <= 1e-9 && ...
             strcmp(m.powerSource, 'bandDefault') && ~m.eirpDensityExceedsLimit && ...
             abs(m.txPowerDbmPer100MHz - (e - 26.2227)) <= 1e-4 && ...
             abs(m.powerIdentityResidual_dB) <= 1e-9 && ...
             contains(m.powerAssumptionNote, sprintf('/ %g MHz', bw));
        results = check(results, ok, sprintf( ...
            'RT-303: %g MHz channel runs at %.4f dBm (65 dBm/MHz)', bw, m.sectorEirpDbm));
    end
    % Same rule when the bandwidth is edited in the nested params.
    p = imtBandDefaultParams('4p9ghz', 'urban', 'powerTier', 'plus3db');
    p.bs.channelBandwidth_MHz = 50;                 % 68 + 16.9897 = 84.9897
    m = meta(p);
    results = check(results, abs(m.sectorEirpDbm - (68 + 10*log10(50))) <= 1e-9 && ...
        strcmp(m.powerSource, 'bandDefault'), ...
        'RT-303: nested bandwidth edit keeps the plus3db density');
    % An explicit EIRP still wins, and is labeled.
    m = meta(r23ScenarioPreset('2p7ghz-urban', 'channelBandwidth_MHz', 200, 'maxEirpPerSector_dBm', 85));
    results = check(results, abs(m.sectorEirpDbm - 85) <= 1e-9 && ...
        strcmp(m.powerSource, 'nestedOverride') && ...
        abs(m.peakEirpDensity_dBmPerMHz - (85 - 10*log10(200))) <= 1e-9, ...
        'RT-303: explicit EIRP with another bandwidth is an override');
    % A total-power change scales every cell by the same amount.
    a = tiny();
    x = runR23AasEirpCdfGrid(r23ScenarioPreset('2p7ghz-urban'), a{:});
    y = runR23AasEirpCdfGrid(r23ScenarioPreset('2p7ghz-urban', 'channelBandwidth_MHz', 200), a{:});
    d = y.stats.max_dBm - x.stats.max_dBm;
    results = check(results, max(abs(d(:) - 10*log10(2))) <= 1e-9, ...
        'RT-303: 200 MHz map is 3.0103 dB above the 100 MHz map');
end

function results = check_RT304(results)
    % 5D/716 Annex 4.4 Table 10 Note 10: 35 m macro, 5 m micro.
    u = r23DefaultParams('urban'); s = r23DefaultParams('suburban');
    m = r23DefaultParams('micro'); n = r23DefaultParams('microSuburban');
    ok = u.deployment.minUeDistance_m == 35 && s.deployment.minUeDistance_m == 35 && ...
         m.deployment.minUeDistance_m == 5 && n.deployment.minUeDistance_m == 5;
    sm = imtAasSingleSectorParams('microUrban'); sn = imtAasSingleSectorParams('microSuburban');
    su = imtAasSingleSectorParams('macroUrban');
    ok = ok && sm.minUeDistance_m == 5 && sn.minUeDistance_m == 5 && su.minUeDistance_m == 35;
    results = check(results, ok, 'RT-304/401: minimum UE distance 35 m macro, 5 m micro');
    % Table 7-2 small cell P0 and Table 7-1 single sector.
    ok = m.ue.p0Pusch_dBmPerRb == -87.2 && u.ue.p0Pusch_dBmPerRb == -92.2 && ...
         m.deployment.numSectorsPerSite == 1 && isequal(m.deployment.sectorAzimuthsDeg, 0) && ...
         u.deployment.numSectorsPerSite == 3 && ...
         isequal(m.aas.verticalCoverageGlobal_deg, [90 120]) && ...
         isequal(u.aas.verticalCoverageGlobal_deg, [90 100]);
    results = check(results, ok, 'RT-304: micro P0, sectors, and vertical coverage');
end

function results = check_RT305(results)
    a = tiny();
    ok = throwsId(@() runR23AasEirpCdfGrid('aasGeometryPreset', 'itu_2p7ghz_4x8', a{:}), ...
            'runR23AasEirpCdfGrid:presetRequiresBand') && ...
         throwsId(@() runR23AasEirpCdfGrid('aasGeometryPreset', 'itu_4p9ghz_4x8', a{:}), ...
            'runR23AasEirpCdfGrid:presetRequiresBand');
    results = check(results, ok, 'RT-305: a band preset without its band errors');
end

function results = check_RT306(results)
    m = meta('band', '2p7ghz', 'maxEirpPerSector_dBm', 80);
    ok = contains(m.sourceDefault, 'overridden') && contains(m.sourceDefault, '80 dBm');
    m = meta(r23ScenarioPreset('urban-baseline', 'maxEirpPerSector_dBm', 70));
    ok = ok && contains(m.sourceReference, 'overridden') && contains(m.sourceReference, '70 dBm');
    m = meta(r23ScenarioPreset('urban-baseline'));
    ok = ok && ~contains(m.sourceReference, 'overridden') && ~contains(m.sourceDefault, 'overridden');
    results = check(results, ok, 'RT-306: source text reports an overridden power');
    a = tiny();
    ok = throwsId(@() runR23AasEirpCdfGrid('band', '2p7ghz', 'powerTier', 'nonrural', ...
        'aasGeometryPreset', 'r23_1x3_default', a{:}), 'runR23AasEirpCdfGrid:tierPresetConflict');
    m = meta('band', '2p7ghz', 'aasGeometryPreset', 'r23_1x3_default');
    ok = ok && isempty(m.powerTier) && strcmp(m.powerSource, 'preset');
    results = check(results, ok, 'RT-306: a tier with another preset errors; an unused tier is blank');
    m = meta('band', '2p7ghz', 'conductedPowerDbm', 50);
    ok = ~isfield(m, 'powerAssumptionNote') || contains(m.powerAssumptionNote, 'Conducted power 50 dBm');
    results = check(results, ok, 'RT-306: the power note follows a conducted-power override');
    m = meta('band', '2p7ghz', 'powerTier', 'nonrural', 'aasGeometryPreset', 'custom', 'arrayRows', 4, ...
        'arrayCols', 8, 'subarrayElementRows', 3, 'subarrayElementCols', 1, ...
        'subarrayElementVerticalSpacingLambda', 0.7, ...
        'radiatingSubarrayHorizontalSpacingLambda', 0.5, ...
        'radiatingSubarrayVerticalSpacingLambda', 2.1, 'subarrayDowntiltDeg', 3, ...
        'mechanicalDowntiltDeg', 6, 'elementGainDbi', 6.4);
    ok = strcmp(m.powerSource, 'bandDefault') && strcmp(m.powerTier, 'nonrural') && ...
         abs(m.sectorEirpDbm - (10*log10(1640e3) + 20)) <= 1e-9;
    results = check(results, ok, 'RT-306: a custom preset without power uses and reports the tier');
    p = imtBandDefaultParams('2p7ghz', 'urban', 'powerTier', 'itu10mhz');
    q = imtBandDefaultParams('2p7ghz');
    results = check(results, ~contains(p.metadata.notes, 'not the ITU') && ...
        contains(p.metadata.notes, 'ITU') && contains(q.metadata.notes, 'by analogy'), ...
        'RT-306: notes agree with an ITU tier');
end

function results = check_RT307(results)
    a = tiny();
    o = runR23AasEirpCdfGrid('band', '2p7ghz', 'powerTier', 'itu10mhz', a{:});
    t = fileread(which('imtAasAssumptionsTable'));
    w = fileread(which('runR23AasEirpCdfGrid'));
    ok = ~contains(t, 'assumed band limit') && contains(t, 'itu10mhz') && ...
         ~contains(w, 'assumed limit of') && ~isempty(o.metadata.powerTier);
    results = check(results, ok, 'RT-307: study power isn''t printed as a limit');
    ok = ~contains(t, "'dBm/100MHz'");
    results = check(results, ok, 'RT-303: the assumptions table takes its units from the bandwidth');
end

function results = check_RT308(results)
    t = help('aasGeometryPreset');
    results = check(results, contains(lower(t), 'no public source'), ...
        'RT-308: the CTIA preset help says that its source isn''t documented');
end

function results = check_RT310(results)
    p = imtBandDefaultParams('2p7ghz'); p.aas.numRows = 8;
    q = r23DefaultParams('urban'); q.aas.mechanicalDowntilt_deg = 3;
    a = tiny();
    ok = throwsId(@() runR23AasEirpCdfGrid(p, a{:}), 'runR23AasEirpCdfGrid:nestedGeometryIgnored') && ...
         throwsId(@() runR23AasEirpCdfGrid(q, a{:}), 'runR23AasEirpCdfGrid:nestedGeometryIgnored');
    results = check(results, ok, 'RT-310: nested antenna edits error instead of being dropped');
    m = meta(r23DefaultParams('urban'), 'mechanicalDowntiltDeg', 3);
    results = check(results, m.mechanicalDowntiltDeg == 3, ...
        'RT-310: the flat geometry option still sets the tilt');
    % Params returned by a run with another preset can be used again.
    o = runR23AasEirpCdfGrid('aasGeometryPreset', 'ctia_7ghz_1x6', a{:});
    m = meta(o.nestedParams, 'aasGeometryPreset', 'ctia_7ghz_1x6');
    results = check(results, strcmp(m.aasGeometryPreset, 'ctia_7ghz_1x6'), ...
        'RT-310: params from an earlier run can be reused');
    p = r23DefaultParams('urban'); p.bs.feederLoss_dB = 3;
    ws = warning('error', 'runR23AasEirpCdfGrid:feederLossIgnored');
    ok = throwsId(@() meta(p), 'runR23AasEirpCdfGrid:feederLossIgnored');
    warning(ws);
    results = check(results, ok, ...
        'RT-310: a nonzero feeder loss warns that it has no effect');
end

% ---- part 4: UE drops and beams -------------------------------------
function results = check_RT402(results)
    a = {'numMc', 40, 'seed', 1, 'azGridDeg', -20:10:20, 'elGridDeg', -10:5:0, ...
         'computePointingHistogram', true};
    p = r23DefaultParams('urban');
    x = runR23AasEirpCdfGrid(p, a{:});
    p.aas.verticalCoverageGlobal_deg = [90 120];      % elevation -30 to 0
    y = runR23AasEirpCdfGrid(p, a{:});
    ok = isequal(x.metadata.elevationLimitsDeg, [-10 0]) && ...
         isequal(y.metadata.elevationLimitsDeg, [-30 0]) && ...
         ~isequal(x.stats.max_dBm, y.stats.max_dBm);
    results = check(results, ok, 'RT-402: vertical coverage in the nested params sets the limits');
    q = r23DefaultParams('urban'); q.aas.horizontalCoverage_deg = [-45 45];
    ok = throwsId(@() runR23AasEirpCdfGrid(q, a{:}), 'runR23AasEirpCdfGrid:coverageMismatch');
    q.deployment.sectorHalfWidthDeg = 45;
    z = runR23AasEirpCdfGrid(q, a{:});
    ok = ok && isequal(z.sector.azLimitsDeg, [-45 45]) && z.params.hCoverageDeg == 45;
    results = check(results, ok, 'RT-402: horizontal coverage must agree with sectorHalfWidthDeg');
end

function results = check_RT403(results)
    a = tiny();
    ids = 'runR23AasEirpCdfGrid:invalidDeployment';
    p = r23DefaultParams('urban'); p.ue.height_m = NaN;
    ok = throwsId(@() runR23AasEirpCdfGrid(p, a{:}), ids);
    for v = [NaN 500 -300]
        p = r23DefaultParams('urban'); p.deployment.minUeDistance_m = v;
        ok = ok && throwsId(@() runR23AasEirpCdfGrid(p, a{:}), ids);
    end
    s = imtAasSingleSectorParams(); s.cellRadius_m = 20;   % below 35 m
    ok = ok && throwsId(@() imtAasSampleUePositions(5, s), 'imtAasSampleUePositions:badSector');
    s = imtAasSingleSectorParams(); s.ueHeight_m = NaN;
    ok = ok && throwsId(@() imtAasSampleUePositions(5, s), 'imtAasSampleUePositions:badSector');
    b = struct('rawSteerAzDeg', [0; NaN], 'rawSteerElDeg', [-5; -5]);
    ok = ok && throwsId(@() imtAasApplyBeamLimits(b, imtAasSingleSectorParams()), ...
        'imtAasApplyBeamLimits:nonFiniteAngle');
    results = check(results, ok, 'RT-403: bad UE geometry errors');
end

function results = check_RT404(results)
    % Urban 7 GHz: rc = 16.5/tand(10) = 93.576 m; share =
    % (93.576^2 - 35^2)/(400^2 - 35^2) = 4.7438 percent. With 3 x 1000 beams
    % the standard error is 0.39 percent, so allow 1.6 percent.
    a = {'numMc', 1000, 'seed', 4, 'azGridDeg', 0, 'elGridDeg', -5};
    m = runR23AasEirpCdfGrid(a{:}).metadata;
    ok = isfield(m, 'elevationClampedFraction') && ...
         abs(m.elevationClampedFraction - 0.047438) <= 0.016 && ...
         m.azimuthClampedFraction == 0;
    m2 = runR23AasEirpCdfGrid('clampElevation', false, 'numMc', 5, 'seed', 4, ...
        'azGridDeg', 0, 'elGridDeg', -5).metadata;
    ok = ok && m2.elevationClampedFraction == 0 && isequal(m2.elevationLimitsDeg, [-Inf Inf]);
    results = check(results, ok, 'RT-404: metadata reports the clamped share and the limits in force');
end

function results = check_RT405(results)
    % Exact CDFs: range (r^2 - 35^2)/(400^2 - 35^2), azimuth uniform.
    s = imtAasSingleSectorParams();
    n = 2e5;
    u = imtAasSampleUePositions(n, s, struct('seed', 3));
    F = ((1:n).' - 0.5) / n;
    r = sort(u.r_m); z = sort(u.azRelDeg);
    dR = max(abs((r.^2 - 35^2) / (400^2 - 35^2) - F));
    dA = max(abs((z + 60) / 120 - F));
    c  = corrcoef(u.r_m.^2, u.azRelDeg);
    % 1 percent critical value of the KS gap is 1.63/sqrt(n) = 0.0036.
    ok = dR <= 0.0036 && dA <= 0.0036 && abs(c(1, 2)) <= 0.01;
    results = check(results, ok, sprintf( ...
        'RT-405: UE range and azimuth CDF gaps %.4f, %.4f; correlation %.4f', dR, dA, c(1, 2)));
    % Boresight 120: the relative azimuth is what steers the beam.
    s.boresightAzDeg = 120;
    b = imtAasGenerateBeamSet(3, s, struct('azRelDeg', [-50 10 40], 'r_m', [200 200 200]));
    results = check(results, max(abs(b.steerAzDeg - [-50; 10; 40])) <= 1e-9 && ...
        ~any(b.wasAzClipped), 'RT-405: beams are relative to a 120 deg boresight');
    % Per-beam powers stay with their beams.
    bm = struct('steerAzDeg', [-40; 40], 'steerElDeg', [-5; -5], 'perBeamPeakEirpDbm', [70; 60]);
    o = imtAasSectorEirpGridFromBeams(-60:1:60, -10:1:0, bm, imtAasDefaultParams(), ...
        struct('splitSectorPower', true, 'returnPerBeam', true));
    p1 = o.perBeamEirpDbm(:, :, 1); p2 = o.perBeamEirpDbm(:, :, 2);
    [m1, i1] = max(p1(:)); [m2, i2] = max(p2(:));
    results = check(results, m1 > 69.5 && m1 <= 70 && m2 > 59.5 && m2 <= 60 && ...
        o.AZ(i1) < 0 && o.AZ(i2) > 0, 'RT-405: per-beam power order is kept');
    s = imtAasSingleSectorParams('microSuburban');
    results = check(results, isequal(s.elLimitsDeg, [-30 0]), 'RT-405: micro suburban limit is -30 deg');
end

function results = check_RT406(results)
    o = struct('azGridDeg', -20:10:20, 'elGridDeg', -10:5:0, 'applyLimits', false);
    g = imtAasCreateDefaultSectorEirpGrid(2, 'macroUrban', o);
    ok = isequal(size(g.aggregateEirpDbm), [5 3]) && ...
         throwsId(@() imtAasCreateDefaultSectorEirpGrid(2, 'microUrban'), ...
            'imtAasCreateDefaultSectorEirpGrid:macroOnly');
    results = check(results, ok, 'RT-406: applyLimits=false runs; micro errors');
end

% ---- part 5: statistics ---------------------------------------------
function results = check_RT501(results)
    a = {'numMc', 30, 'seed', 2, 'numUesPerSector', 1, 'azGridDeg', -70:5:70, ...
         'elGridDeg', -20:1:20, 'pointingWeightedMap', true};
    el = -20:20;
    g = runR23AasEirpCdfGrid(a{:}, 'outputFrame', 'global').pointingWeightedMap;
    p = runR23AasEirpCdfGrid(a{:}, 'outputFrame', 'panel').pointingWeightedMap;
    mg = sum(sum(g.pmf, 1) .* el); mp = sum(sum(p.pmf, 1) .* el);
    % Panel elevation is asind(cos(el)cos(az)sin(6) + sin(el)cos(6)): between
    % +2.5 and +6 deg above the horizon-frame value inside +/-60 deg azimuth.
    ok = mp - mg > 2.5 && mp - mg < 6.5 && strcmp(p.frame, 'panel') && strcmp(g.frame, 'global');
    results = check(results, ok, sprintf( ...
        'RT-501: weighted map moves %.2f deg into the panel frame', mp - mg));
end

function results = check_RT502(results)
    root = fileparts(fileparts(mfilename('fullpath')));
    f = {fullfile(root, 'init_run_imt_matlab_rev4.m'), ...
         fullfile(root, 'examples', 'makeBand2p7WorkingPaperFigures.m')};
    ok = true;
    for i = 1:2
        t = regexprep(fileread(f{i}), '%[^\n]*', '');   % drop comments
        t = strrep(t, sprintf('\r'), '');
        ok = ok && ~contains(t, '-60:0.1:40') && contains(t, '-150:0.1:40');
    end
    results = check(results, ok, 'RT-502: gain bins start at -150 dBi in the entry and figure scripts');
end

function results = check_RT503(results)
    % N = 2000: ceil(0.9999*2000) = 2000, the maximum. N = 10001 gives rank
    % 10000 (0.9999*10001 = 9999.99), one below the maximum.
    ws = warning('on', 'eirp_percentile_maps:tailPercentile');
    lastwarn(''); eirp_percentile_maps(oneCell(2000), 99.99); [~, a] = lastwarn();
    lastwarn(''); eirp_percentile_maps(oneCell(10001), 99.99); [~, b] = lastwarn();
    lastwarn(''); eirp_percentile_maps(oneCell(2000), [5 50 95 100]); [~, c] = lastwarn();
    warning(ws);
    m = runR23AasEirpCdfGrid('numMc', 20, 'seed', 1, 'azGridDeg', 0, 'elGridDeg', -5, ...
        'percentiles', [1 50 99.9]).metadata;
    ok = strcmp(a, 'eirp_percentile_maps:tailPercentile') && isempty(b) && isempty(c) && ...
         isequal(m.percentilesAtSampleExtreme, [1 99.9]);
    results = check(results, ok, 'RT-503: percentiles that only return the extreme draw are flagged');
end

function s = oneCell(n)
    s = struct('azGrid', 0, 'elGrid', 0, 'binEdges', 0:10, ...
        'counts', zeros(1, 1, 10, 'uint32'), 'numMc', n);
    s.counts(1, 1, 5) = n;
end

function results = check_RT504(results)
    % An edge that floating point puts just above its label. 40 of 100
    % samples lie above it, so P = 0.40.
    s = struct('azGrid', 0, 'elGrid', 0, 'binEdges', [0 1 2+4e-15 3 4], ...
        'counts', reshape(uint32([0 60 40 0]), 1, 1, 4), 'numMc', 100);
    e = eirp_exceedance_maps(s, 2);
    results = check(results, abs(e.prob - 0.40) <= 1e-12, sprintf( ...
        'RT-504: threshold on a rounded edge gives %.2f (0.40)', e.prob));
    % All samples at 20 dBm with edges 0:10. Above the last edge the
    % histogram can't tell, except where the cell maximum decides it.
    s = struct('azGrid', 0, 'elGrid', 0, 'binEdges', 0:10, ...
        'counts', zeros(1, 1, 10, 'uint32'), 'sum_lin_mW', 0, ...
        'min_dBm', Inf, 'max_dBm', -Inf, 'numMc', 0);
    for i = 1:4, s = update_eirp_histograms(s, 20); end
    e = eirp_exceedance_maps(s, [10 25]);
    results = check(results, isnan(e.prob(1)) && e.prob(2) == 0, ...
        'RT-504: exceedance above the last edge is NaN, or 0 above the maximum');
    t = help('eirp_exceedance_maps');
    results = check(results, contains(t, 'P(EIRP >= '), ...
        'RT-504: help says samples on the edge count as exceeding');
end

function results = check_RT505(results)
    % One UE per draw at known angles: compare the pointing outputs with the
    % beam that the same seed gives directly.
    s = imtAasSingleSectorParams();
    rng(15, 'twister');
    b = imtAasGenerateBeamSet(1, s);
    az0 = round(b.steerAzDeg); el0 = round(b.steerElDeg);
    o = runR23AasEirpCdfGrid('numMc', 1, 'seed', 15, 'numUesPerSector', 1, ...
        'azGridDeg', az0-10:5:az0+10, 'elGridDeg', el0-2:1:el0+2, ...
        'computePointingHeatmap', true, 'pointingWeightedMap', true);
    ok = abs(az0) > 5 && max(abs(o.pointing.azimuthDegGrid(:) - b.steerAzDeg)) <= 1e-6 && ...
         max(abs(o.pointing.elevationDegGrid(:) - b.steerElDeg)) <= 1e-6;
    results = check(results, ok, sprintf( ...
        'RT-505: mean pointing equals the beam (%.2f, %.2f)', b.steerAzDeg, b.steerElDeg));
    [~, k] = max(o.pointingWeightedMap.pmf(:));
    [i, j] = ind2sub(size(o.pointingWeightedMap.pmf), k);
    results = check(results, abs(o.pointingWeightedMap.azGrid(i) - b.steerAzDeg) <= 2.5 && ...
        abs(o.pointingWeightedMap.elGrid(j) - b.steerElDeg) <= 0.5, ...
        'RT-505: the weighted map puts the beam in the nearest cell');
    % Two beams far apart: near each beam, the strongest beam is that beam.
    for seed = 1:200
        rng(seed, 'twister');
        b = imtAasGenerateBeamSet(2, s);
        if abs(diff(b.steerAzDeg)) > 30 && abs(diff(b.steerElDeg)) < 1
            break
        end
    end
    o = runR23AasEirpCdfGrid('numMc', 1, 'seed', seed, 'numUesPerSector', 2, ...
        'azGridDeg', sort(b.steerAzDeg).', 'elGridDeg', mean(b.steerElDeg), ...
        'computePointingHeatmap', true);
    ok = abs(diff(b.steerAzDeg)) > 30 && ...
         max(abs(o.pointing.azimuthDegGrid(:) - sort(b.steerAzDeg))) <= 1e-6;
    results = check(results, ok, 'RT-505: the pointing map selects the strongest beam');
end

function results = check_RT506(results)
    v = eirp_percentile_maps(oneCell(100), [0 1e-8 1]).values;   % all in bin 4 to 5
    results = check(results, isequal(v(:).', [4.5 4.5 4.5]), ...
        'RT-506: a tiny percentile returns an occupied bin');
end

% ---- found in part 4, belongs to part 6 -----------------------------
function results = check_RT601(results)
    a = tiny();
    m = meta('deployment', 'macroSuburban');
    ok = m.bsHeight_m == 20 && m.cellRadius_m == 800 && strcmp(m.environment, 'suburban');
    n = meta('deployment', 'microUrban');
    ok = ok && n.bsHeight_m == 6 && n.cellRadius_m == 180;
    k = meta('band', '2p7ghz', 'deployment', 'macroSuburban');
    ok = ok && k.bsHeight_m == 25 && k.cellRadius_m == 800;
    results = check(results, ok, 'RT-601: deployment as a name-value pair sets the geometry');
    ok = throwsId(@() runR23AasEirpCdfGrid('deployment', 'macroSuburban', ...
            'environment', 'urban', a{:}), 'runR23AasEirpCdfGrid:deploymentMismatch') && ...
         throwsId(@() runR23AasEirpCdfGrid(r23DefaultParams('urban'), ...
            'deployment', 'macroSuburban', a{:}), 'runR23AasEirpCdfGrid:deploymentMismatch');
    results = check(results, ok, 'RT-601: a deployment that disagrees with the geometry errors');
end

% ---- findings of the review of these fixes ---------------------------
function results = check_F1F2(results)
    % An explicit 85 dBm survives when the returned params run again.
    a = tiny();
    p = r23ScenarioPreset('2p7ghz-urban', 'channelBandwidth_MHz', 200);
    ok = true;
    for nm = {'maxEirpPerSector_dBm', 'sectorEirpDbm'}
        x = runR23AasEirpCdfGrid(p, nm{1}, 85, a{:});
        y = runR23AasEirpCdfGrid(x.nestedParams, a{:});
        ok = ok && abs(y.metadata.sectorEirpDbm - 85) <= 1e-9 && y.metadata.powerOverridden && ...
            isequal(x.stats.max_dBm, y.stats.max_dBm) && ...
            abs(x.nestedParams.bs.conductedPower_dBm - 58.7773) <= 1e-4;
    end
    results = check(results, ok, 'F1: an explicit EIRP survives a rerun of the returned params');
    % Explicit 85 dBm at 100 MHz equals the tier value, but it's still the
    % caller's: a later width change must not rescale it.
    x = runR23AasEirpCdfGrid('band', '2p7ghz', 'maxEirpPerSector_dBm', 85, a{:});
    q = x.nestedParams; q.bs.channelBandwidth_MHz = 200;
    m = meta(q);
    results = check(results, abs(m.sectorEirpDbm - 85) <= 1e-9 && ...
        strcmp(m.powerSource, 'nestedOverride'), 'F1: an explicit EIRP isn''t rescaled later');
    % A second width change starts from the tier: 65 + 20 = 85, 65 + 16.9897.
    ok = true;
    for bw = [100 50]
        q = p; q.bs.channelBandwidth_MHz = bw;
        m = meta(q);
        x = runR23AasEirpCdfGrid(p, a{:}); q = x.nestedParams; q.bs.channelBandwidth_MHz = bw;
        n = meta(q);
        e = 65 + 10 * log10(bw);
        ok = ok && abs(m.sectorEirpDbm - e) <= 1e-9 && abs(n.sectorEirpDbm - e) <= 1e-9 && ...
            strcmp(m.powerSource, 'bandDefault') && strcmp(n.powerSource, 'bandDefault');
    end
    results = check(results, ok, 'F2: a second bandwidth change keeps the tier density');
end

function results = check_F3(results)
    % 8 x 16: gain 6.4 + 4.7712 + 21.0721 = 32.2433; 85 - 32.2433 = 52.7567.
    m = meta('band', '2p7ghz', 'arrayRows', 8, 'arrayCols', 16);
    ok = ~isfield(m, 'powerAssumptionNote') && abs(m.txPowerDbmPer100MHz - 52.7567) <= 1e-4 && ...
         abs(m.powerIdentityResidual_dB) <= 1e-9 && abs(m.sectorEirpDbm - 85) <= 1e-9;
    results = check(results, ok, 'F3: another array gets its own conducted power and no ITU panel note');
end

function results = check_F4(results)
    cfg = imt_r23_aas_defaults();
    cfg.N_V = 11; cfg.N_H = 12; cfg.d_H = 0.87; cfg.d_V = 3.86;
    cfg.subarray.numVerticalElements = 1; cfg.mechanicalDowntiltDeg = 10; cfg.peakGain_dBi = 30;
    [A, E] = ndgrid(-180:2:180, -10:0.25:2);
    g = imt2020_composite_pattern_extended(A, E, -40, -3, cfg);
    results = check(results, max(g(:)) <= 30 + 1e-3, sprintf( ...
        'F4: the extended pattern stays at or below 30 dBi for a tall array (%.3f)', max(g(:))));
end

function results = check_F6F7F8(results)
    a = tiny(); ok = true;
    for v = {[90 NaN], [90 200], 95}
        p = r23DefaultParams('urban'); p.aas.verticalCoverageGlobal_deg = v{1};
        ok = ok && throwsId(@() runR23AasEirpCdfGrid(p, a{:}), 'runR23AasEirpCdfGrid:badVerticalCoverage');
    end
    results = check(results, ok, 'F6: bad vertical coverage errors');
    p = r23DefaultParams('urban');
    ok = throwsId(@() runR23AasEirpCdfGrid(p, 'environment', 'suburban', a{:}), ...
            'runR23AasEirpCdfGrid:deploymentMismatch') && ...
         throwsId(@() runR23AasEirpCdfGrid(struct('params', p, 'environment', 'suburban')), ...
            'runR23AasEirpCdfGrid:deploymentMismatch');
    m = meta(p, 'environment', 'urban');
    results = check(results, ok && m.bsHeight_m == 18, ...
        'F7: an environment that disagrees with nested params errors');
    m = meta('deployment', 'suburban');
    results = check(results, m.bsHeight_m == 20 && strcmp(m.deployment, 'macroSuburban'), ...
        'F8: deployment accepts the short environment names');
end

function results = check_missedErrors(results)
    % Errors that a reviewer planted and the checks above missed.
    p = imtBandDefaultParams('4p9ghz'); p.bs.channelBandwidth_MHz = 50;
    m = meta(p);
    results = check(results, abs(m.powerIdentityResidual_dB) <= 1e-9 && ...
        abs(m.txPowerDbmPer100MHz - (65 + 10*log10(50) - 26.2227)) <= 1e-4, ...
        'nested bandwidth edit moves conducted power too');
    % 32 ports x 2 polarizations: 58.7773 + 3.0103 - 18.0618 = 43.7258.
    q = imtBandSetChannelBandwidth(imtBandDefaultParams('2p7ghz'), 200);
    results = check(results, ...
        abs(q.aas.conductedPowerPerSubarrayBeforeOhmic_dBm - 43.7258) <= 1e-4, ...
        'power for each sub-array follows the bandwidth');
    m = meta('aasGeometryPreset', 'ctia_7ghz_1x6');
    results = check(results, contains(m.sourceDefault, 'power set by geometry preset ctia_7ghz_1x6: 90.8 dBm'), ...
        'source text names the preset that set the power');
    a = tiny();
    p = imtBandDefaultParams('2p7ghz', 'urban', 'powerTier', 'nonrural');
    ok = throwsId(@() runR23AasEirpCdfGrid(p, 'aasGeometryPreset', 'r23_1x3_default', a{:}), ...
        'runR23AasEirpCdfGrid:tierPresetConflict');
    results = check(results, ok, 'a carried 2.7 GHz tier conflicts with another preset');
    edits = {'numRows', 9; 'numColumns', 9; 'numElementRowsInSubarray', 2; ...
        'verticalElementSeparationInSubarray_lambda', 0.6; 'horizontalSpacing_lambda', 0.6; ...
        'verticalSubarraySpacing_lambda', 1.9; 'subarrayDowntilt_deg', 4; ...
        'mechanicalDowntilt_deg', 5; 'elementGain_dBi', 5};
    ok = true;
    for i = 1:size(edits, 1)
        p = r23DefaultParams('urban'); p.aas.(edits{i, 1}) = edits{i, 2};
        ok = ok && throwsId(@() runR23AasEirpCdfGrid(p, a{:}), 'runR23AasEirpCdfGrid:nestedGeometryIgnored');
    end
    results = check(results, ok, 'every nested geometry field is guarded');
    s = struct('azGrid', 0, 'elGrid', 0, 'binEdges', 0:10, ...
        'counts', zeros(1, 1, 10, 'uint32'), 'sum_lin_mW', 0, ...
        'min_dBm', Inf, 'max_dBm', -Inf, 'numMc', 0);
    s = update_eirp_histograms(s, -5); s = update_eirp_histograms(s, 5);
    e = eirp_exceedance_maps(s, [-2 -5 0]);
    results = check(results, isnan(e.prob(1)) && e.prob(2) == 1 && isnan(e.prob(3)), ...
        'exceedance below the first edge is NaN unless the minimum decides it');
    w = imtAasDefaultParams(); w.numColumns = 64;           % 32 wavelengths wide
    A = imtAasPeakCoarseGrid(w);
    results = check(results, size(A, 1) == 361 && size(A, 2) == 61, ...
        'a wide array refines the azimuth step to 1 deg');
    n = imtBandPowerNote('4p9ghz', 85, 100, 58.7773);
    results = check(results, contains(n, '8.7 to 12.7 dB above'), '4.9 GHz note gives 8.7 to 12.7 dB');
    % Panel frame: one beam, compared with the transform worked by hand.
    o = runR23AasEirpCdfGrid('numMc', 1, 'seed', 15, 'numUesPerSector', 1, 'outputFrame', 'panel', ...
        'azGridDeg', -65:0.05:65, 'elGridDeg', -10:0.5:10, 'pointingWeightedMap', true, ...
        'computePointingHeatmap', true);
    [~, k] = max(o.pointingWeightedMap.pmf(:));
    [i, j] = ind2sub(size(o.pointingWeightedMap.pmf), k);
    sa = o.pointing.azimuthDegGrid(1); se = o.pointing.elevationDegGrid(1);
    x = cosd(se)*cosd(sa); y = cosd(se)*sind(sa); z = sind(se);
    ap = atan2d(y, x*cosd(6) - z*sind(6)); ep = asind(x*sind(6) + z*cosd(6));
    results = check(results, abs(o.pointingWeightedMap.azGrid(i) - ap) <= 0.026 && ...
        abs(o.pointingWeightedMap.elGrid(j) - ep) <= 0.251, ...
        'panel weighted map transforms both angles');
end

% ---------------------------------------------------------------------
function r = check(r, cond, msg)
    if cond
        r.summary{end + 1} = ['PASS  ' msg];
    else
        r.summary{end + 1} = ['FAIL  ' msg];
        r.passed = false;
    end
end

function tf = throwsId(fn, id)
    tf = false;
    try
        fn();
    catch err
        tf = strcmp(err.identifier, id);
    end
end
