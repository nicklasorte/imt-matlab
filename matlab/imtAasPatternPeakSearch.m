function [peakDbi, peakAzDeg, peakElDeg] = imtAasPatternPeakSearch(gainFcn, steerAzDeg, steerElDeg, coarseGainDbi, params)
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
%   [...] = imtAasPatternPeakSearch(..., COARSEGAINDBI) uses the supplied
%   gain on the coarse grid of step 1 (same size as imtAasPeakCoarseGrid)
%   instead of evaluating GAINFCN there.
%
%   [...] = imtAasPatternPeakSearch(..., COARSEGAINDBI, PARAMS) sizes the
%   coarse grid for the array in PARAMS (red team RT-101). COARSEGAINDBI can
%   be []. Without PARAMS the default 4 x 3 deg grid is used.
%
%   Method (deterministic, no RNG):
%     1. Coarse global pass: azimuth -180:4:180, elevation -90:3:90.
%     2. Candidates: the steering direction plus the six highest LOCAL
%        MAXIMA of the coarse grid (cells >= their 8 neighbours, azimuth
%        wrapping). Every lobe wider than about one coarse step shows up as
%        a local maximum, so a grating or sub-array lobe enters the
%        candidate list by rank among lobes even when it is sampled off its
%        peak; sidelobes are far below the main and grating lobes.
%     3. Three window sizes refine every candidate at once, each a 13 x 13
%        window centered on that candidate's best point so far: half-widths
%        3, 0.5, 0.05 deg (steps 0.5, 0.083, 0.0083 deg). At each size the
%        window re-centers and repeats until the best point stops moving
%        (at most 60 repeats), so a candidate can travel any distance along
%        a lobe. Elevation is clamped to [-90, 90] and azimuth wrapped to
%        [-180, 180].
%     4. PEAKDBI is the maximum of every evaluated point.
%   Measured accuracy (red team RT-34 sweep, 2026-12-02): 429 steerings per
%   array, azimuth -116:6:116 and elevation -40:6:20, against dense
%   reference grids (0.05 deg around the found peak, 0.02 deg around the
%   1 deg global maximum). Worst miss: 1.9e-5 dB (R23 8x16), 2.0e-5 dB
%   (CTIA 1x6), 3.8e-6 dB (2.7 GHz 4x8). The final window
%   step (0.0083 deg) bounds the residual for a smooth peak. Larger arrays
%   (more than about 16 rows at 2 wavelengths) need PARAMS, which refines
%   the coarse grid; see imtAasPeakCoarseGrid.

    if ~isa(gainFcn, 'function_handle')
        error('imtAasPatternPeakSearch:invalidGainFcn', ...
            'gainFcn must be a function handle.');
    end
    validateattributes(steerAzDeg, {'numeric'}, {'real', 'scalar', 'finite'});
    validateattributes(steerElDeg, {'numeric'}, {'real', 'scalar', 'finite'});

    if nargin < 5
        params = [];
    end
    [AZc, ELc, numCandidates] = imtAasPeakCoarseGrid(params);
    if nargin >= 4 && ~isempty(coarseGainDbi)
        if ~isequal(size(coarseGainDbi), size(AZc))
            error('imtAasPatternPeakSearch:badCoarseGain', ...
                'coarseGainDbi must match the imtAasPeakCoarseGrid size.');
        end
        Gc = coarseGainDbi;
        Gc(~isfinite(Gc)) = -Inf;
    else
        Gc = evalPaired(gainFcn, AZc, ELc);
    end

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
    idx = idx(ord(1:min(numCandidates, numel(idx))));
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
        % At each window size, re-center and repeat until no candidate's
        % best point moves, so a candidate can climb any distance along a
        % lobe before the window shrinks (RT-34: a single pass per size
        % limited travel to 3.55 deg and missed peaks by up to 0.30 dB for
        % steering beyond about +/-64 deg azimuth). Each repeat is one call
        % to GAINFCN; at most 60 repeats per size.
        active = true(nCand, 1);
        for rep = 1:60
            ia = find(active);
            if isempty(ia)
                break
            end
            % One column of 169 points per active candidate.
            A = wrapAz(candAz(ia).' + h .* U(:));
            E = min(max(candEl(ia).' + h .* V(:), -90), 90);
            G = evalPaired(gainFcn, A, E);

            [gmax, k] = max(G, [], 1);
            lin    = sub2ind(size(G), k, 1:numel(ia));
            better = gmax.' > best(ia);
            moved  = A(lin).' ~= candAz(ia) | E(lin).' ~= candEl(ia);
            up       = ia(better);
            best(up)   = gmax(better).';
            candAz(up) = A(lin(better)).';
            candEl(up) = E(lin(better)).';
            active(ia) = better & moved;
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
