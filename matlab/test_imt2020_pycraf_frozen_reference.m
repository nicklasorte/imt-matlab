function results = test_imt2020_pycraf_frozen_reference()
%TEST_IMT2020_PYCRAF_FROZEN_REFERENCE M.2101 path vs a frozen pycraf reference.
%
%   RESULTS = test_imt2020_pycraf_frozen_reference()
%
%   Compares imt2020_single_element_pattern and imt2020_composite_pattern
%   with pycraf.antenna output frozen in
%   references/pycraf/imt2020_pycraf_reference.mat (pycraf 2.1.0). Unlike
%   test_against_pycraf_strict, this test needs no Python and NEVER skips,
%   so the M.2101 path is checked on every machine (red team RT-19: without
%   pycraf, a flipped tilt sign, swapped steering axes, or a dropped A_m
%   cap passed the whole suite).
%
%   The two frozen configurations are deliberately asymmetric
%   (A_m ~= SLA_nu, phi_3db ~= theta_3db, N_H ~= N_V, d_H ~= d_V,
%   rho < 1 and k = 8 in one), on a 5 deg ndgrid with six steering
%   directions, including steering above the horizon and behind the panel
%   side.
%
%   F1. Single-element pattern matches within 1e-6 dB (both configs).
%   F2. Composite pattern matches within 1e-6 dB for every steering.
%   F3. NaN / Inf masks match exactly.
%   F4. The reference file records the pycraf version that produced it.
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;
    tol = 1e-6;

    here = fileparts(mfilename('fullpath'));
    refFile = fullfile(fileparts(here), 'references', 'pycraf', ...
        'imt2020_pycraf_reference.mat');
    if exist(refFile, 'file') ~= 2
        error('test_imt2020_pycraf_frozen_reference:missingReference', ...
            'Frozen pycraf reference not found: %s', refFile);
    end
    ref = load(refFile);
    [AZ, EL] = ndgrid(double(ref.azGrid(:).'), double(ref.elGrid(:).'));
    steer = double(ref.steerAzEl);

    results = check(results, isfield(ref, 'pycrafVersion') && ...
        ~isempty(ref.pycrafVersion), ...
        sprintf('F4: reference records pycraf version %s', char(ref.pycrafVersion)));

    maskOk = true;
    for i = 1:2
        c = ref.(sprintf('cfg%d', i));
        se = imt2020_single_element_pattern(AZ, EL, c.G, c.Am, c.SLA, ...
            c.phi, c.th, c.k);
        P = ref.(sprintf('element%d', i));
        [e, okMask] = maxErr(se, P);
        maskOk = maskOk && okMask;
        results = check(results, e <= tol, sprintf( ...
            'F1: cfg%d single element max|err| = %.2e dB (tol %.0e)', i, e, tol));

        C = ref.(sprintf('composite%d', i));
        worst = 0;
        for s = 1:size(steer, 1)
            M = imt2020_composite_pattern(AZ, EL, steer(s, 1), steer(s, 2), ...
                c.G, c.Am, c.SLA, c.phi, c.th, c.dH, c.dV, c.NH, c.NV, ...
                c.rho, c.k);
            [e, okMask] = maxErr(M, C(:, :, s));
            maskOk = maskOk && okMask;
            worst = max(worst, e);
        end
        results = check(results, worst <= tol, sprintf( ...
            'F2: cfg%d composite, %d steerings, max|err| = %.2e dB (tol %.0e)', ...
            i, size(steer, 1), worst, tol));
    end
    results = check(results, maskOk, 'F3: NaN / Inf masks match exactly');

    fprintf('\n--- test_imt2020_pycraf_frozen_reference summary ---\n');
    for k = 1:numel(results.summary)
        fprintf('  %s\n', results.summary{k});
    end
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end

function [e, maskOk] = maxErr(M, P)
    maskOk = isequal(isnan(M), isnan(P)) && isequal(isinf(M), isinf(P));
    fin = isfinite(M) & isfinite(P);
    if any(fin(:))
        e = max(abs(M(fin) - P(fin)));
    else
        e = Inf;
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
