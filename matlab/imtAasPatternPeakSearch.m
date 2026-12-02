function [peakDbi, peakAzDeg, peakElDeg] = imtAasPatternPeakSearch(gainFcn, steerAzDeg, steerElDeg)
%IMTAASPATTERNPEAKSEARCH Grid-independent maximum of an antenna pattern.
%
%   [PEAKDBI, PEAKAZDEG, PEAKELDEG] = imtAasPatternPeakSearch(GAINFCN, ...
%                                         STEERAZDEG, STEERELDEG)
%
%   Finds the maximum of a steered antenna pattern over the whole sphere,
%   independent of any observation grid a caller later evaluates. Used to
%   peak-normalize a beam so that its EIRP in a given direction does not
%   depend on which other directions were evaluated (red team RT-13) and
%   so that a grating or sub-array lobe above the main lobe can never push
%   EIRP above the stated peak (RT-14).
%
%   GAINFCN     function handle G = GAINFCN(AZ, EL) returning the gain
%               [dBi] at the PAIRED points of two same-size 2-D arrays AZ
%               and EL (each with at least 2 rows), in the same angular
%               frame as STEERAZDEG / STEERELDEG. Output size = size(AZ).
%   STEERAZDEG, STEERELDEG   scalar steering direction [deg], the first
%               candidate location of the peak.
%
%   Method (deterministic, no RNG; 4 calls to GAINFCN):
%     1. Coarse global pass: azimuth -180:3:180, elevation -90:3:90.
%     2. Candidates: the steering direction plus the three highest coarse
%        cells.
%     3. Three nested local passes refine every candidate at once, each a
%        13 x 13 window centered on that candidate's best point so far:
%        half-widths 3, 0.5, 0.05 deg (steps 0.5, 0.083, 0.0083 deg).
%        Elevation is clamped to [-90, 90] and azimuth wrapped to
%        [-180, 180].
%     4. PEAKDBI is the maximum of every evaluated point.
%   A 3 deg coarse spacing is narrower than any main or grating lobe of
%   the M.2101 / R23 arrays in this repo (half-power widths >= 6 deg), so
%   the lobe holding the global maximum is always sampled; the final local
%   step leaves a peak error well below 1e-5 dB.

    if ~isa(gainFcn, 'function_handle')
        error('imtAasPatternPeakSearch:invalidGainFcn', ...
            'gainFcn must be a function handle.');
    end
    validateattributes(steerAzDeg, {'numeric'}, {'real', 'scalar', 'finite'});
    validateattributes(steerElDeg, {'numeric'}, {'real', 'scalar', 'finite'});

    [AZc, ELc] = ndgrid(-180:3:180, -90:3:90);
    Gc = evalPaired(gainFcn, AZc, ELc);

    [~, order] = sort(Gc(:), 'descend');
    nTop = min(3, numel(order));
    candAz = [steerAzDeg; AZc(order(1:nTop))];
    candEl = [steerElDeg; ELc(order(1:nTop))];
    nCand  = numel(candAz);

    peakDbi   = Gc(order(1));
    peakAzDeg = AZc(order(1));
    peakElDeg = ELc(order(1));

    best = -Inf(nCand, 1);
    u = linspace(-1, 1, 13);
    [U, V] = ndgrid(u, u);                         % 13 x 13 window offsets
    for h = [3, 0.5, 0.05]
        % All candidate windows side by side: 13 x (13*nCand) paired points.
        A = zeros(13, 13 * nCand);
        E = zeros(13, 13 * nCand);
        for c = 1:nCand
            cols = (c - 1) * 13 + (1:13);
            A(:, cols) = wrapAz(candAz(c) + h .* U);
            E(:, cols) = min(max(candEl(c) + h .* V, -90), 90);
        end
        G = evalPaired(gainFcn, A, E);
        for c = 1:nCand
            cols = (c - 1) * 13 + (1:13);
            Gw = G(:, cols);
            [gmax, k] = max(Gw(:));
            if gmax > best(c)
                best(c) = gmax;
                Aw = A(:, cols);
                Ew = E(:, cols);
                candAz(c) = Aw(k);
                candEl(c) = Ew(k);
            end
        end
    end
    [bmax, cBest] = max(best);
    if bmax > peakDbi
        peakDbi   = bmax;
        peakAzDeg = candAz(cBest);
        peakElDeg = candEl(cBest);
    end

    if ~isfinite(peakDbi)
        error('imtAasPatternPeakSearch:nonFinitePeak', ...
            'Pattern maximum is not finite; check the antenna parameters.');
    end
end

function G = evalPaired(gainFcn, A, E)
    G = gainFcn(A, E);
    if ~isequal(size(G), size(A))
        error('imtAasPatternPeakSearch:badGainShape', ...
            'gainFcn must return an array the size of its paired inputs.');
    end
    G(~isfinite(G)) = -Inf;
end

function az = wrapAz(az)
    az = mod(az + 180, 360) - 180;
end
