function results = test_gain_prep()
%TEST_GAIN_PREP The precomputed gain path against the direct formulas.
%
%   V1. imtAasGainPrep + imtAasGainFromPrep equals imtAasElementPattern +
%       imtAasArrayFactor (the direct N_H x N_V sum, kept as the reference)
%       for four arrays, three frames, the codebook (4 x 2 oversampling), and
%       rho = 1 and 0.7 with k = 12 and 8.
%   V2. One prep reused for many beams gives the same result as a new prep
%       for each beam, exactly.
%   V3. Point shapes: scalar, vectors (grid), paired 2-D, paired column.
%   V4. The peak search gives the same peak with and without the supplied
%       coarse grid, and never less than a 1 deg global grid.
%   V5. update_eirp_histograms: counts equal an accumarray reference; a grid
%       of the wrong size errors.
%   V6. imtAasSectorEirpGridFromBeams: supplied and internal prep agree
%       exactly; a prep for another grid or other params errors; an unused
%       NaN parameter doesn't.
%   V7. imtAasEirpGrid at one off-peak point: the same with a prep as
%       without, for four arrays and wide steering. The peak search
%       re-centers to a peak far from every start point.
%   V8. Bad input errors: rho, elevation, frame, external beam set.

    results = struct('passed', true, 'summary', {{}});
    az = -180:7:180; el = -90:5:90;
    [AZ, EL] = ndgrid(az, el);
    steer = [0 -9; 45 -3; -60 -10; 13.7 -5.2; 170 60];

    % ---- V1 -----------------------------------------------------------
    names = {'r23_1x3_default', 'ctia_7ghz_1x6', 'r23_micro_8x8', 'itu_2p7ghz_4x8'};
    worst = 0;
    for k = 1:numel(names)
        p = presetParams(names{k});
        for frame = {'global', 'sector', 'panel'}
            p.observationFrame = frame{1};
            for cb = [false true]
                p.beamCodebook = struct('enable', cb, 'oversampleH', 4, 'oversampleV', 2);
                p.rho = 1 - 0.3 * cb;
                p.k   = 12 - 4 * cb;
                prep = imtAasGainPrep(AZ, EL, p);
                for s = 1:size(steer, 1)
                    G = imtAasGainFromPrep(prep, steer(s, 1), steer(s, 2));
                    R = directGain(AZ, EL, steer(s, 1), steer(s, 2), p);
                    % Compare in linear gain relative to the peak: dB values
                    % in a null are rounding noise near the eps floor.
                    d = max(abs(10.^(G(:)/10) - 10.^(R(:)/10))) / max(10.^(R(:)/10));
                    worst = max(worst, d);
                end
            end
        end
    end
    results = check(results, worst <= 1e-12, sprintf( ...
        'V1: gain matches the direct sum, 4 arrays x 3 frames x codebook / rho / k (worst %.1e of peak)', worst));

    % ---- V2 -----------------------------------------------------------
    p = presetParams('r23_1x3_default');
    prep = imtAasGainPrep(AZ, EL, p);
    ok = true;
    for s = 1:size(steer, 1)
        ok = ok && isequal(imtAasGainFromPrep(prep, steer(s, 1), steer(s, 2)), ...
            imtAasGainFromPrep(imtAasGainPrep(AZ, EL, p), steer(s, 1), steer(s, 2)));
    end
    results = check(results, ok, 'V2: one prep reused for every beam is exact');

    % ---- V3 -----------------------------------------------------------
    gGrid = imtAasCompositeGain(az, el, 10, -6, p);
    gPair = imtAasCompositeGain(AZ, EL, 10, -6, p);
    gCol  = imtAasCompositeGain(AZ(:), EL(:), 10, -6, p);
    gOne  = imtAasCompositeGain(az(5), el(17), 10, -6, p);
    ok = isequal(size(gGrid), size(AZ)) && isequal(size(gCol), [numel(AZ) 1]) && ...
        max(abs(gGrid(:) - gPair(:))) <= 1e-9 && max(abs(gGrid(:) - gCol)) <= 1e-9 && ...
        isscalar(gOne) && abs(gOne - gGrid(5, 17)) <= 1e-9;
    results = check(results, ok, 'V3: grid, paired, column and scalar points agree');

    % ---- V4 -----------------------------------------------------------
    [AZc, ELc] = imtAasPeakCoarseGrid();
    [AZg, ELg] = ndgrid(-180:1:180, -90:1:90);
    prepG = imtAasGainPrep(AZg, ELg, p);
    ok = true; miss = -Inf;
    for s = 1:size(steer, 1)
        f  = @(a, e) imtAasCompositeGain(a, e, steer(s, 1), steer(s, 2), p);
        p1 = imtAasPatternPeakSearch(f, steer(s, 1), steer(s, 2));
        p2 = imtAasPatternPeakSearch(f, steer(s, 1), steer(s, 2), f(AZc, ELc));
        gm = max(max(imtAasGainFromPrep(prepG, steer(s, 1), steer(s, 2))));
        ok = ok && p1 == p2;
        miss = max(miss, gm - p1);
    end
    results = check(results, ok && miss <= 1e-4, sprintf( ...
        'V4: peak search same with a supplied coarse grid; 1 deg grid above it by %.1e dB', miss));

    % ---- V5 -----------------------------------------------------------
    edges = 0:0.5:10; nb = numel(edges) - 1;
    st = struct('binEdges', edges, 'counts', zeros(4, 3, nb, 'uint32'), ...
        'sum_lin_mW', zeros(4, 3), 'min_dBm', inf(4, 3), 'max_dBm', -inf(4, 3), 'numMc', 0);
    ref = zeros(4, 3, nb);
    for d = 1:20
        x = mod((1:12) * 0.83 + d * 1.37, 9.9); x = reshape(x, 4, 3);
        st = update_eirp_histograms(st, x);
        bin = floor(x / 0.5) + 1;                    % 0.5 dB bins from 0
        [i, j] = ndgrid(1:4, 1:3);
        ref = ref + accumarray([i(:) j(:) bin(:)], 1, [4 3 nb]);
    end
    ok = isequal(double(st.counts), ref) && isa(st.counts, 'uint32') && st.numMc == 20 && ...
        throwsId(@() update_eirp_histograms(st, ones(3, 4)), 'update_eirp_histograms:sizeMismatch') && ...
        throwsId(@() update_eirp_histograms(setfield(st, 'counts', zeros(4, 3, nb + 2, 'uint32')), ...
            ones(4, 3)), 'update_eirp_histograms:sizeMismatch'); %#ok<SFLD>
    results = check(results, ok, 'V5: histogram counts equal accumarray; wrong size errors');

    % ---- V6 -----------------------------------------------------------
    beams = struct('steerAzDeg', steer(1:4, 1), 'steerElDeg', steer(1:4, 2));
    bp = imtAasBeamGridPrep(az, el, p);
    o1 = imtAasSectorEirpGridFromBeams(az, el, beams, p);
    o2 = imtAasSectorEirpGridFromBeams(az, el, beams, p, struct('beamPrep', bp));
    pX = p; pX.rho = 0.9;
    pN = p; pN.unusedNote = NaN;
    oN = imtAasSectorEirpGridFromBeams(az, el, beams, pN, ...
        struct('beamPrep', imtAasBeamGridPrep(az, el, pN)));
    ok = isequal(o1.aggregateEirpDbm, o2.aggregateEirpDbm) && ...
        isequal(oN.aggregateEirpDbm, o1.aggregateEirpDbm) && ...
        isequal(o1.maxEnvelopeEirpDbm, o2.maxEnvelopeEirpDbm) && ...
        throwsId(@() imtAasSectorEirpGridFromBeams(az, el(1:end-1), beams, p, ...
            struct('beamPrep', bp)), 'imtAasSectorEirpGridFromBeams:beamPrepMismatch') && ...
        throwsId(@() imtAasSectorEirpGridFromBeams(az, el, beams, pX, ...
            struct('beamPrep', bp)), 'imtAasSectorEirpGridFromBeams:beamPrepMismatch');
    results = check(results, ok, 'V6: supplied prep is exact; a mismatched prep errors');

    % ---- V7 -----------------------------------------------------------
    worst = 0;
    for k = 1:numel(names)
        q  = presetParams(names{k});
        bq = imtAasBeamGridPrep(20, 5, q);
        for s = 1:size(steer, 1)
            e1 = imtAasEirpGrid(20, 5, steer(s, 1), steer(s, 2), 78.3, q);
            e2 = imtAasEirpGrid(20, 5, steer(s, 1), steer(s, 2), 78.3, q, bq);
            worst = max(worst, abs(e1 - e2));
        end
    end
    % Smooth hill with its top at (100.37, 41.21). Local maxima of a coarse
    % grid that is flat (all zero) sit nowhere near it, so only re-centering
    % windows can climb there from the (90, 38) start.
    hill = @(a, e) -((a - 100.37).^2 + (e - 41.21).^2) / 100;
    flat = zeros(size(AZc)) - 1e3;
    [pk, pa, pe] = imtAasPatternPeakSearch(hill, 90, 38, flat);
    ok = worst <= 1e-9 && abs(pk) <= 1e-5 && abs(pa - 100.37) <= 0.01 && abs(pe - 41.21) <= 0.01;
    results = check(results, ok, sprintf( ...
        'V7: off-peak EIRP same with a prep (worst %.1e dB); search climbs to (%.2f, %.2f)', worst, pa, pe));

    % ---- V8 -----------------------------------------------------------
    pR = p; pR.rho = 1.5;
    pF = p; pF.observationFrame = 'world';
    pE = p; pE.externalBeamset = 5;
    pE2 = p; pE2.externalBeamset = struct('enable', [0 0]);
    ok = throwsAny(@() imtAasGainPrep(az, el, pR)) && ...
        throwsAny(@() imtAasBeamGridPrep(az, el, pR)) && ...
        throwsId(@() imtAasGainPrep(0, 95, p), 'imtAasCompositeGain:invalidElevation') && ...
        throwsId(@() imtAasGainPrep(0, 0, pF), 'imtAasCompositeGain:invalidObservationFrame') && ...
        throwsId(@() imtAasGainFromPrep(prep, 0, 95), 'imtAasCompositeGain:invalidSteer') && ...
        throwsId(@() imtAasSectorEirpGridFromBeams(az, el, beams, pE), ...
            'imtAasCompositeGain:invalidExternalBeamset') && ...
        throwsId(@() imtAasSectorEirpGridFromBeams(az, el, beams, pE2), ...
            'imtAasCompositeGain:invalidExternalBeamset');
    pD = p; pD.externalBeamset = struct('enable', true, 'beamset', struct('x', 1));
    ok = ok && isempty(imtAasBeamGridPrep(az, el, pD));
    results = check(results, ok, 'V8: bad rho, elevation, frame, steering and external beam set error');

    fprintf('\n--- test_gain_prep summary ---\n');
    fprintf('  %s\n', results.summary{:});
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end

function G = directGain(AZ, EL, saz, sel, p)
% Element pattern + direct array-factor sum in the panel frame.
    [sa, se] = imt_aas_mechanical_tilt_transform(saz, sel, p.mechanicalDowntiltDeg);
    if ~strcmp(p.observationFrame, 'panel')
        [AZ, EL] = imt_aas_mechanical_tilt_transform(AZ, EL, p.mechanicalDowntiltDeg);
    end
    G = imtAasElementPattern(AZ, EL, p) + imtAasArrayFactor(AZ, EL, sa, se, p);
end

function p = presetParams(name)
    g = aasGeometryPreset(name);
    p = imtAasDefaultParams();
    p.numRows                    = g.arrayRows;
    p.numColumns                 = g.arrayCols;
    p.numElementsPerSubarray     = g.subarrayElementRows;
    p.elementSpacingWavelengths  = g.subarrayElementVerticalSpacingLambda;
    p.hSpacingWavelengths        = g.radiatingSubarrayHorizontalSpacingLambda;
    p.vSubarraySpacingWavelengths = g.radiatingSubarrayVerticalSpacingLambda;
    p.subarrayDowntiltDeg        = g.subarrayDowntiltDeg;
    p.mechanicalDowntiltDeg      = g.mechanicalDowntiltDeg;
end

function results = check(results, ok, msg)
    if ok
        results.summary{end + 1} = ['PASS  ' msg];
    else
        results.summary{end + 1} = ['FAIL  ' msg];
        results.passed = false;
    end
end

function tf = throwsAny(fn)
    tf = false;
    try
        fn();
    catch
        tf = true;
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
