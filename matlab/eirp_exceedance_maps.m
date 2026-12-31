function emaps = eirp_exceedance_maps(stats, thresholds_dBm)
%EIRP_EXCEEDANCE_MAPS Per-angle P(EIRP >= threshold) maps.
%
%   EMAPS = eirp_exceedance_maps(STATS, THRESHOLDS_DBM)
%
%   STATS         struct from run_imt_aas_eirp_monte_carlo
%   THRESHOLDS_DBM vector of EIRP thresholds [dBm]
%
%   EMAPS struct:
%       .thresholds_dBm   1 x T
%       .azGrid           1 x Naz
%       .elGrid           1 x Nel
%       .prob             Naz x Nel x T   (probability of exceedance)
%       .numMc            scalar (Monte Carlo runs)
%
%   Probability is computed as 1 - CDF evaluated at the highest bin upper
%   edge at or below each threshold, i.e. P(EIRP >= that edge): bins are
%   closed on the left, so a sample exactly on the edge counts as
%   exceeding it. An edge within 1e-9 dB of the threshold counts as equal
%   to it, so -100:0.1:120 works for decimal thresholds (RT-504). For a
%   threshold that is not on a bin edge this is conservative: it can
%   overstate the exceedance probability by up to one bin's mass. Put
%   thresholds on bin edges for an exact value. Thresholds outside the
%   histogram support saturate to 0 or 1 with a warning. When samples fell
%   outside the edges (stats.numBelowRange / numAboveRange), such a cell is
%   0 or 1 only if its recorded min_dBm / max_dBm proves it, and NaN
%   otherwise; non-finite
%   thresholds are an error. (The text before 2026-12-01 said "nearest
%   edge"; red team RT-23.)

    edges = stats.binEdges;
    [Naz, Nel, Nbin] = size(stats.counts);
    if ~(isnumeric(thresholds_dBm) && isreal(thresholds_dBm) && ...
            ~isempty(thresholds_dBm) && all(isfinite(thresholds_dBm(:))))
        error('eirp_exceedance_maps:invalidThreshold', ...
            'thresholds_dBm must be a non-empty finite real numeric vector.');
    end
    thresholds_dBm = double(thresholds_dBm(:).');
    T = numel(thresholds_dBm);

    % Convert uint32 counts to double for cumsum/division arithmetic.
    flat = double(reshape(stats.counts, Naz*Nel, Nbin));
    total = sum(flat, 2);
    cdf  = cumsum(flat, 2) ./ max(total, 1);

    prob = NaN(Naz*Nel, T);
    edgeTol = 1e-9;
    saturatedHi = thresholds_dBm >= edges(end) - edgeTol;
    saturatedLo = thresholds_dBm <  edges(1) - edgeTol;
    anyAbove = isfield(stats, 'numAboveRange') && stats.numAboveRange > 0;
    anyBelow = isfield(stats, 'numBelowRange') && stats.numBelowRange > 0;

    if any(saturatedHi)
        warning('eirp_exceedance_maps:thresholdHigh', ...
            'Some thresholds exceed histogram support; clipping to 0.');
    end
    if any(saturatedLo)
        warning('eirp_exceedance_maps:thresholdLow', ...
            'Some thresholds below histogram support; clipping to 1.');
    end

    for j = 1:T
        thr = thresholds_dBm(j);
        if saturatedHi(j)
            prob(:, j) = 0;
            if anyAbove
                prob(stats.max_dBm(:) >= thr, j) = NaN;
            end
        elseif saturatedLo(j)
            prob(:, j) = 1;
            if anyBelow
                prob(stats.min_dBm(:) < thr, j) = NaN;
            end
        else
            % find the largest bin upper edge that is <= thr
            % so cdf at that bin = P(EIRP <= upper_edge) ~ P(EIRP <= thr)
            upper = edges(2:end);
            mask  = upper <= thr + edgeTol;
            if ~any(mask)
                prob(:, j) = 1;
                if anyBelow
                    prob(stats.min_dBm(:) < edges(1), j) = NaN;
                end
                continue
            end
            kIdx = find(mask, 1, 'last');
            prob(:, j) = 1 - cdf(:, kIdx);
        end
    end

    prob(total == 0, :) = NaN;

    emaps.thresholds_dBm = thresholds_dBm;
    emaps.azGrid         = stats.azGrid;
    emaps.elGrid         = stats.elGrid;
    emaps.prob           = reshape(prob, Naz, Nel, T);
    emaps.numMc          = stats.numMc;
end
