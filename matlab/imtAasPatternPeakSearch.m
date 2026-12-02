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
%     1. Coarse global pass: azimuth -180:4:180, elevation -90:3:90.
%     2. Candidates: the steering direction plus the six highest LOCAL
%        MAXIMA of the coarse grid (cells >= their 8 neighbours, azimuth
%        wrapping). Every lobe wider than about one coarse step shows up as
%        a local maximum, so a grating or sub-array lobe enters the
%        candidate list by rank among lobes even when it is sampled off its
%        peak; sidelobes are far below the main and grating lobes.
%     3. Three nested local passes refine every candidate at once, each a
%        13 x 13 window centered on that candidate's best point so far:
%        half-widths 3, 0.5, 0.05 deg (steps 0.5, 0.083, 0.0083 deg).
%        Elevation is clamped to [-90, 90] and azimuth wrapped to
%        [-180, 180].
%     4. PEAKDBI is the maximum of every evaluated point.
%   The narrowest lobes in this repo are the R23 8x16 vertical lobes
%   (8 rows at 2.1 wavelengths, half-power width about 3 deg); azimuth
%   lobes are at least about 6 deg wide. The final local step leaves a
%   peak error well below 1e-5 dB.

    if ~isa(gainFcn, 'function_handle')
        error('imtAasPatternPeakSearch:invalidGainFcn', ...
            'gainFcn must be a function handle.');
    end
    validateattributes(steerAzDeg, {'numeric'}, {'real', 'scalar', 'finite'});
    validateattributes(steerElDeg, {'numeric'}, {'real', 'scalar', 'finite'});

    [AZc, ELc] = ndgrid(-180:4:180, -90:3:90);
    Gc = evalPaired(gainFcn, AZc, ELc);

    % Local maxima of the coarse grid (azimuth wraps; az = 180 duplicates
    % -180, so it is dropped before the comparison).
    Gm = Gc(1:end-1, :);
    isMax = true(size(Gm));
    for da = -1:1
        for de = -1:1
            if da == 0 && de == 0
                continue
            end
            nb = circshift(Gm, da, 1);
            if de ~= 0
                nb = circshift(nb, de, 2);
                if de == 1
                    nb(:, 1) = -Inf;
                else
                    nb(:, end) = -Inf;
                end
            end
            isMax = isMax & (Gm >= nb);
        end
    end
    idx = find(isMax);
    [~, ord] = sort(Gm(idx), 'descend');
    idx = idx(ord(1:min(6, numel(idx))));
    AZm = AZc(1:end-1, :);
    ELm = ELc(1:end-1, :);
    candAz = [steerAzDeg; AZm(idx)];
    candEl = [steerElDeg; ELm(idx)];
    nCand  = numel(candAz);

    [peakDbi, kc] = max(Gc(:));
    peakAzDeg = AZc(kc);
    peakElDeg = ELc(kc);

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
