function pmaps = eirp_percentile_maps(stats, percentiles)
%EIRP_PERCENTILE_MAPS Per-angle EIRP percentile maps from streaming stats.
%
%   PMAPS = eirp_percentile_maps(STATS, PERCENTILES)
%
%   STATS       struct produced by run_imt_aas_eirp_monte_carlo.
%   PERCENTILES vector of percentiles in [0,100] (default
%               [1 5 10 50 90 95 99]).
%
%   PMAPS is a struct:
%       .percentiles    1 x P                    (input mirrored)
%       .azGrid         1 x Naz                  (deg)
%       .elGrid         1 x Nel                  (deg)
%       .values         Naz x Nel x P            (dBm)
%       .binEdges       1 x (Nbin+1)             (dBm, source bin edges)
%
%   Bin midpoints are used as the EIRP value for each percentile via the
%   smallest bin whose cumulative probability >= p/100.

    if nargin < 2 || isempty(percentiles)
        percentiles = [1 5 10 50 90 95 99];
    end
    if ~(isnumeric(percentiles) && isreal(percentiles) && ...
            isvector(percentiles) && all(isfinite(percentiles(:))) && ...
            all(percentiles(:) >= 0) && all(percentiles(:) <= 100))
        error('eirp_percentile_maps:badPercentiles', ...
            'percentiles must be a finite real numeric vector in [0, 100].');
    end
    percentiles = double(percentiles(:).');

    edges = stats.binEdges;
    mids  = 0.5 .* (edges(1:end-1) + edges(2:end));   % bin midpoints

    [Naz, Nel, Nbin] = size(stats.counts);
    P = numel(percentiles);

    % Convert uint32 counts to double for cumsum/division arithmetic.
    % A percentile whose nearest rank is the first or last draw is only the
    % sample minimum or maximum (red team RT-503). 0 and 100 mean that.
    % All are listed in the output; only those below 1 or above 99 warn, so
    % a short check run with the usual percentiles stays quiet.
    tail = percentilesAtExtreme(percentiles, stats);
    if any(tail < 1 | tail > 99)
        warning('eirp_percentile_maps:tailPercentile', ...
            ['Percentile(s) %s are the smallest or largest of %d draws, not ' ...
             'an estimate of the tail. Use more draws.'], ...
            strtrim(sprintf('%g ', tail(tail < 1 | tail > 99))), stats.numMc);
    end

    flat = double(reshape(stats.counts, Naz*Nel, Nbin));
    rowSum = sum(flat, 2);
    cdf  = cumsum(flat, 2) ./ max(rowSum, 1);

    values = NaN(Naz*Nel, P);
    for j = 1:P
        target = percentiles(j) ./ 100;
        % First bin with cdf >= target. Positive mass is required so
        % that p0 and tiny percentiles give the lowest occupied bin, not the
        % first configured bin (RT-506).
        % A 1e-9 tolerance absorbs floating-point error in TARGET (for
        % example 99.9/100 > 999/1000), so a percentile that falls exactly
        % on a cumulative count isn't pushed one sample high (RT-37).
        % Integer percentiles with integer counts are unaffected.
        ge = (cdf >= target - 1e-9) & (cdf > 0);
        % handle empty cells (no draws)
        anyGE = any(ge, 2);
        idx = ones(Naz*Nel, 1);
        [~, firstIdx] = max(ge, [], 2);
        idx(anyGE) = firstIdx(anyGE);
        values(:, j) = mids(idx);
        % cells with no data return NaN
        values(rowSum == 0, j) = NaN;
    end

    pmaps.percentiles = percentiles;
    pmaps.azGrid      = stats.azGrid;
    pmaps.elGrid      = stats.elGrid;
    pmaps.values      = reshape(values, Naz, Nel, P);
    pmaps.binEdges    = edges;
    pmaps.percentilesAtSampleExtreme = tail;
end

function tail = percentilesAtExtreme(percentiles, stats)
    tail = [];
    if ~isfield(stats, 'numMc') || ~isscalar(stats.numMc) || ~(stats.numMc > 0)
        return
    end
    rank = max(ceil(percentiles ./ 100 .* double(stats.numMc) - 1e-9), 1);
    tail = percentiles(percentiles > 0 & percentiles < 100 & ...
        (rank == 1 | rank == double(stats.numMc)));
end
