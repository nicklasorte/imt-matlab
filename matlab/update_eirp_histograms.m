function stats = update_eirp_histograms(stats, eirp_dBm)
%UPDATE_EIRP_HISTOGRAMS Streaming per-cell statistics for the EIRP cube.
%
%   STATS = update_eirp_histograms(STATS, EIRP_DBM)
%
%   STATS.binEdges    1 x (Nbin+1) histogram bin edges in dBm (created in
%                     run_imt_aas_eirp_monte_carlo).
%   STATS.counts      [Naz x Nel x Nbin] running histogram bin counts.
%   STATS.sum_lin_mW  [Naz x Nel] running sum of linear EIRP in mW.
%   STATS.min_dBm     [Naz x Nel] running per-cell minimum EIRP.
%   STATS.max_dBm     [Naz x Nel] running per-cell maximum EIRP.
%   STATS.numMc       running count of Monte Carlo draws aggregated.
%   STATS.numBelowRange, STATS.numAboveRange
%                     running counts of cell samples below edges(1) or at
%                     or above edges(end). They are still folded into the
%                     first / last bin (so counts totals stay numMc per
%                     cell), but a nonzero count means percentiles at that
%                     end are capped by the bin range: the first time it
%                     happens in a run, a warning names the counts (RT-21).
%
%   EIRP_DBM is the new EIRP slice [Naz x Nel] from the current draw.

    edges = stats.binEdges;
    Nbin  = numel(edges) - 1;
    if ~(isnumeric(edges) && isreal(edges) && isvector(edges) && ...
            numel(edges) >= 2 && all(isfinite(edges(:))) && all(diff(edges(:)) > 0))
        error('update_eirp_histograms:invalidBinEdges', ...
            'binEdges must be a finite, strictly increasing vector of at least 2 values.');
    end

    if ~(isnumeric(eirp_dBm) && isreal(eirp_dBm))
        error('update_eirp_histograms:invalidEirp', ...
            'eirp_dBm must be a real numeric array.');
    end
    if any(isnan(eirp_dBm(:)))
        error('update_eirp_histograms:nanEirp', ...
            'eirp_dBm must not contain NaN values.');
    end
    if any(eirp_dBm(:) == Inf)
        error('update_eirp_histograms:infEirp', ...
            'eirp_dBm must not contain +Inf values.');
    end

    % --- linear (mW) sum for arithmetic mean of linear power ---------------
    if size(eirp_dBm, 1) ~= size(stats.counts, 1) || ...
            size(eirp_dBm, 2) ~= size(stats.counts, 2) || ...
            size(stats.counts, 3) ~= Nbin || ~ismatrix(eirp_dBm)
        error('update_eirp_histograms:sizeMismatch', ...
            'stats.counts must be Naz x Nel x Nbin for an Naz x Nel eirp_dBm and Nbin bins.');
    end

    stats.sum_lin_mW = stats.sum_lin_mW + 10.^(eirp_dBm ./ 10);

    % --- min / max ---------------------------------------------------------
    stats.min_dBm = min(stats.min_dBm, eirp_dBm);
    stats.max_dBm = max(stats.max_dBm, eirp_dBm);

    % --- histogram (vectorised across all (az,el) cells) -------------------
    % Bin index per cell: 1..Nbin, clipped so out-of-range goes into the
    % first/last bin (matches typical CDF clipping).
    binIdx = discretize(eirp_dBm, edges);
    isBelow = eirp_dBm < edges(1);
    isAbove = eirp_dBm >= edges(end);
    binIdx(isBelow) = 1;
    binIdx(isAbove) = Nbin;

    % Out-of-range bookkeeping (RT-21): warn once per run, on the draw
    % where the first out-of-range sample appears.
    if ~isfield(stats, 'numBelowRange'), stats.numBelowRange = 0; end
    if ~isfield(stats, 'numAboveRange'), stats.numAboveRange = 0; end
    nB = nnz(isBelow);
    nA = nnz(isAbove);
    if (nB + nA) > 0 && (stats.numBelowRange + stats.numAboveRange) == 0
        warning('update_eirp_histograms:outOfRange', ...
            ['%d cell sample(s) fell below %.4g dBm and %d at or above ' ...
             '%.4g dBm, outside the histogram bin edges. They are counted ' ...
             'in the end bins, so percentile and exceedance maps at that ' ...
             'end are capped by the bin range. Widen binEdges.'], ...
            nB, edges(1), nA, edges(end));
    end
    stats.numBelowRange = stats.numBelowRange + nB;
    stats.numAboveRange = stats.numAboveRange + nA;
    if any(isnan(binIdx(:)))
        error('update_eirp_histograms:unbinnedEirp', ...
            'One or more EIRP values could not be assigned to a histogram bin.');
    end

    % Each cell gets exactly one count per draw, so the linear indices are
    % unique and a direct indexed increment is exact. (An accumarray over
    % the whole Naz x Nel x Nbin histogram did the same work on every bin.)
    numCells = numel(eirp_dBm);
    linIdx   = (1:numCells).' + numCells .* (binIdx(:) - 1);
    stats.counts(linIdx) = stats.counts(linIdx) + 1;

    stats.numMc = stats.numMc + 1;
end
