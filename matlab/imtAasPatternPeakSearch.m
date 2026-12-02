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
%   GAINFCN     function handle G = GAINFCN(AZVEC, ELVEC) returning the
%               gain [dBi] on the ndgrid of the two row vectors (size
%               numel(AZVEC) x numel(ELVEC)), in the same angular frame as
%               STEERAZDEG / STEERELDEG.
%   STEERAZDEG, STEERELDEG   scalar steering direction [deg], the first
%               candidate location of the peak.
%
%   Method (deterministic, no RNG):
%     1. Coarse global pass: azimuth -180:3:180, elevation -90:3:90.
%     2. Candidates: the steering direction plus the three highest coarse
%        cells.
%     3. Each candidate is refined with three nested local passes of
%        13 x 13 points: half-widths 3, 0.5, 0.05 deg (steps 0.5, 0.083,
%        0.0083 deg), each centered on the best point so far. Elevation is
%        clamped to [-90, 90] and azimuth wrapped to [-180, 180].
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

    azC = -180:3:180;
    elC = -90:3:90;
    Gc  = gainFcn(azC, elC);
    if ~isequal(size(Gc), [numel(azC) numel(elC)])
        error('imtAasPatternPeakSearch:badGainShape', ...
            'gainFcn must return numel(az) x numel(el) values.');
    end
    Gc(~isfinite(Gc)) = -Inf;

    [~, order] = sort(Gc(:), 'descend');
    nTop = min(3, numel(order));
    [ia, ie] = ind2sub(size(Gc), order(1:nTop));

    candAz = [steerAzDeg; azC(ia(:)).'];
    candEl = [steerElDeg; elC(ie(:)).'];

    peakDbi   = max(Gc(:));
    [ia0, ie0] = ind2sub(size(Gc), order(1));
    peakAzDeg = azC(ia0);
    peakElDeg = elC(ie0);

    halfWidths = [3, 0.5, 0.05];
    for c = 1:numel(candAz)
        az0 = candAz(c);
        el0 = candEl(c);
        best = -Inf;
        for h = halfWidths
            azv = wrapAz(az0 + linspace(-h, h, 13));
            elv = min(max(el0 + linspace(-h, h, 13), -90), 90);
            G   = gainFcn(azv, elv);
            G(~isfinite(G)) = -Inf;
            [gmax, k] = max(G(:));
            if gmax > best
                best = gmax;
                [ka, ke] = ind2sub(size(G), k);
                az0 = azv(ka);
                el0 = elv(ke);
            end
        end
        if best > peakDbi
            peakDbi   = best;
            peakAzDeg = az0;
            peakElDeg = el0;
        end
    end

    if ~isfinite(peakDbi)
        error('imtAasPatternPeakSearch:nonFinitePeak', ...
            'Pattern maximum is not finite; check the antenna parameters.');
    end
end

function az = wrapAz(az)
    az = mod(az + 180, 360) - 180;
end
