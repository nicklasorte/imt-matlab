function results = test_redteam_w2_part02()
%TEST_REDTEAM_W2_PART02 Checks for red team wave 2, part 2 (RT-201 to RT-209).
%   Findings: reviews/red-team/2026-12-30-part-02.md.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@rt201, @rt202, @rt203, @rt204, ...
        @rt205, @rt206, @rt207, @rt209});
end

function r = rt201(r)
    % The same three directions as a row and along dimension 3.
    f = @(a, e, NH) imt2020_composite_pattern(a, e, 0, 0, 6, 30, 30, 90, 65, ...
        .5, .5, NH, 8, 1, 12);
    el = [0 10 25];
    row = f(zeros(1, 3), el, 1);
    r = recordCheck(r, isequal(squeeze(f(zeros(1, 1, 3), reshape(el, 1, 1, 3), 1)).', row), ...
        'RT-201: composite pattern, 1 x 1 x 3 input equals the row input');
    rng(1); az = 60 * rand(2, 2, 16) - 30; el = -30 * rand(2, 2, 16);
    G = f(az, el, 16);
    r = recordCheck(r, isequal(size(G), [2 2 16]) && ...
        max(abs(G(:) - f(az(:), el(:), 16))) <= 1e-9, ...
        'RT-201: composite pattern, 2 x 2 x 16 input equals the column input');
    c = imt_r23_aas_defaults();
    [g, raw] = imt2020_composite_pattern_extended(az, el, 0, -9, c);
    [g1, raw1] = imt2020_composite_pattern_extended(az(:), el(:), 0, -9, c);
    r = recordCheck(r, isequal(size(g), [2 2 16]) && isequal(size(raw), [2 2 16]) && ...
        max(abs(g(:) - g1)) <= 1e-9 && max(abs(raw(:) - raw1)) <= 1e-9, ...
        'RT-201: extended pattern, 2 x 2 x 16 input equals the column input');
end

function r = rt202(r)
    % Raw extended pattern against pycraf 2.1.0, steering off both axes.
    here = fileparts(mfilename('fullpath'));
    ref = load(fullfile(fileparts(here), 'references', 'pycraf', ...
        'imt2020_extended_pycraf_reference.mat'));
    [AZ, EL] = ndgrid(double(ref.azGrid(:)), double(ref.elGrid(:)));
    for i = 1:2
        q = ref.(sprintf('cfg%d', i));
        P = ref.(sprintf('extended%d', i));
        c = struct('G_Emax', q.G, 'A_m', q.Am, 'SLA_nu', q.SLA, 'phi_3db', q.phi, ...
            'theta_3db', q.th, 'k', q.k, 'd_H', q.dH, 'd_V', q.dV, ...
            'N_H', double(q.NH), 'N_V', double(q.NV), 'rho', 1, 'mechanicalDowntiltDeg', 0, ...
            'peakGain_dBi', 0, 'normalizeToPeakGain', false, ...
            'subarray', struct('numVerticalElements', double(q.L), 'd_V', q.dSub, ...
                'downtiltDeg', q.subTilt));
        worst = 0; n = 0;
        for s = 1:size(ref.steerAzEl, 1)
            [~, raw] = imt2020_composite_pattern_extended(AZ, EL, ...
                double(ref.steerAzEl(s, 1)), double(ref.steerAzEl(s, 2)), c);
            p = P(:, :, s);
            use = p > q.G - 60;      % nulls are floored differently
            n = n + nnz(use);
            worst = max(worst, max(abs(raw(use) - p(use))));
        end
        r = recordCheck(r, worst <= 1e-6 && n > 1000, sprintf( ...
            'RT-202: extended cfg%d matches pycraf, max|err| %.1e dB over %d points', i, worst, n));
    end
end

function r = rt203(r)
    c = imt_r23_aas_defaults();
    r = recordCheck(r, isequal([c.A_m c.SLA_nu c.k c.rho], [30 30 12 1]), ...
        'RT-203: default A_m, SLA_nu, k, rho are 30, 30, 12, 1');
    [~, ~, pk] = imt2020_composite_pattern_extended(0, -9, 0, -9, c);
    r = recordCheck(r, abs(pk - 32.218) <= 1e-3, ...
        sprintf('RT-203: raw peak at (0, -9) is 32.218 dBi (got %.4f)', pk));
    d = c; d.feederLoss_dB = 1;                         % 78.3 - 1
    r = recordCheck(r, abs(imt_aas_bs_eirp(0, -9, 0, -9, d) - 77.3) <= 1e-3, ...
        'RT-203: 1 dB feeder loss lowers EIRP to 77.3 dBm');
    % The raw linear gain is (1-rho)*g(0) + rho*g(1), and with rho = 0 the
    % 128-element array gain (21.0721 dB) is gone at the beam.
    raw = @(rho, a, e) nthout2(@() imt2020_composite_pattern_extended(a, e, 20, -9, ...
        setfield(c, 'rho', rho))); %#ok<SFLD>
    a = [-40 0 20 21 35]; e = [-3 -15 -9 -7 2];
    g = @(x) 10.^(x / 10);
    want = 0.2 * g(raw(0, a, e)) + 0.8 * g(raw(1, a, e));
    r = recordCheck(r, max(abs(g(raw(0.8, a, e)) ./ want - 1)) <= 1e-9, ...
        'RT-203: rho = 0.8 is the 0.2 / 0.8 mix of the uncorrelated and correlated gain');
    r = recordCheck(r, abs(raw(1, 20, -9) - raw(0, 20, -9) - 10*log10(128)) <= 0.05, ...
        'RT-203: rho = 0 removes the 21.07 dB array gain');
end

function y = nthout2(f)
    [~, y] = f();
end

function r = rt204(r)
    a = zeros(3, 4); b = a; b(1, 1) = 1e-7;
    [e, ~, ok] = patternError(a, b);
    r = recordCheck(r, ok && abs(e - 1e-7) <= 1e-12, 'RT-204: finite patterns give the largest error');
    b = a; b(2, :) = NaN;
    [~, ~, ok1] = patternError(a, b);
    b = a; b(2, 2) = -Inf;
    [~, ~, ok2] = patternError(a, b);
    r = recordCheck(r, ~ok1 && ~ok2, 'RT-204: NaN or Inf on one side only is a mismatch');
    a(2, 2) = Inf;
    [~, ~, ok3] = patternError(a, b);
    r = recordCheck(r, ~ok3, 'RT-204: Inf against -Inf is a mismatch');
end

function r = rt205(r)
    c = rmfield(imt_r23_aas_defaults(), 'peakGain_dBi');
    r = recordCheck(r, strcmp(thrownId(@() imt_aas_bs_eirp(0, -9, 0, -9, c)), ...
        'imt2020_composite_pattern_extended:missingPeakGain'), ...
        'RT-205: normalization without peakGain_dBi errors');
    c.normalizeToPeakGain = false;
    r = recordCheck(r, isempty(thrownId(@() imt_aas_bs_eirp(0, -9, 0, -9, c))), ...
        'RT-205: peakGain_dBi isn''t needed without normalization');
    c = imt_r23_aas_defaults(); c.subarray = rmfield(c.subarray, 'd_V');
    r = recordCheck(r, strcmp(thrownId(@() imt_aas_bs_eirp(0, -9, 0, -9, c)), ...
        'imt2020_composite_pattern_extended:missingSubarraySpacing'), ...
        'RT-205: a 3-element sub-array without d_V errors');
end

function r = rt206(r)
    % 78.3 dBm over 20 MHz is 78.3 + 10*log10(100/20) = 85.2897 dBm/100 MHz.
    c = imt_r23_aas_defaults(); c.bandwidthMHz = 20;
    o = imt_r23_aas_eirp_grid(0, -9, c);
    r = recordCheck(r, abs(o.eirp_dBm_per100MHz - 85.2897) <= 1e-3 && ...
        abs(o.eirp_dBm - 78.3) <= 1e-3, ...
        'RT-206: 20 MHz run reports 85.29 dBm/100 MHz and 78.3 dBm total');
    % -30 dB for dBW, -80 dB from 100 MHz to 1 Hz.
    r = recordCheck(r, abs(o.eirp_dBW_perHz - (o.eirp_dBm_per100MHz - 110)) <= 1e-9 && ...
        abs(o.eirp_dBW_perHz - (-24.7103)) <= 1e-3, ...
        'RT-206: the two density fields agree');
    ok = true;
    for v = {0, -100, NaN, '20'}
        c.bandwidthMHz = v{1};
        ok = ok && strcmp(thrownId(@() imt_r23_aas_eirp_grid(0, -9, c)), ...
            'imt_r23_aas_eirp_grid:badBandwidth');
    end
    r = recordCheck(r, ok, 'RT-206: bad bandwidths error');
end

function r = rt207(r)
    c = imt_r23_aas_defaults();
    p = c; p.observationFrame = 'panel';
    r = recordCheck(r, ~isempty(thrownId(@() imt_r23_aas_eirp_grid([0 30], 99, c))) && ...
        ~isempty(thrownId(@() imt_r23_aas_eirp_grid(0, -90.5, c))) && ...
        ~isempty(thrownId(@() imt_r23_aas_eirp_grid(0, 99, p))), ...
        'RT-207: elevations outside +/-90 error in both frames');
    r = recordCheck(r, isempty(thrownId(@() imt_r23_aas_eirp_grid(0, [-90 90], c))), ...
        'RT-207: +/-90 still runs');
end

function r = rt209(r)
    here = fileparts(mfilename('fullpath'));
    r = recordCheck(r, exist(fullfile(fileparts(here), 'references', 'pycraf', ...
        'make_pycraf_references.py'), 'file') == 2, ...
        'RT-209: the generator of the pycraf references is in the repo');
end
