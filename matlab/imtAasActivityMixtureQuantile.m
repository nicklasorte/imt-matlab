function [values, source] = imtAasActivityMixtureQuantile(stats, percentiles, pOn, atomValues, atomWeights)
%IMTAASACTIVITYMIXTUREQUANTILE Per-cell quantiles of a traffic + point-mass mixture.
%
%   [VALUES, SOURCE] = imtAasActivityMixtureQuantile(STATS, PERCENTILES, ...
%                          PON, ATOMVALUES, ATOMWEIGHTS)
%
%   Exact quantiles of the per-cell mixture CDF
%
%       F(x) = PON * F_on(x) + sum_k ATOMWEIGHTS(k) * 1[x >= ATOMVALUES{k}]
%
%   where F_on is the always-on traffic histogram in STATS (bin mids, as in
%   eirp_percentile_maps) and each atom is a point mass at a scalar or
%   per-cell (Naz x Nel) level. Used by runR23AasEirpCdfGrid for the
%   'frame' activity model, whose three parts are idle (no emission, at
%   opts.activityOffFloorDbm), the always-on SSB sweep (one point mass per
%   beam and signal bandwidth, red team RT-803), and UE traffic (RT-32), and
%   for the 'legacy' model, with one point mass at the off floor (RT-809).
%
%   STATS        struct with .counts (Naz x Nel x Nbin) and .binEdges.
%   PERCENTILES  vector in [0, 100].
%   PON          traffic mass in [0, 1].
%   ATOMVALUES   cell array; each entry a scalar or an Naz x Nel array
%                (-Inf allowed, NaN not).
%   ATOMWEIGHTS  vector, one weight per atom, >= 0. PON + sum(ATOMWEIGHTS)
%                must equal 1 (within 1e-9).
%
%   VALUES  Naz x Nel x P. The quantile at q is the smallest candidate
%           value x (a bin mid or an atom level) with F(x) >= q - 1e-9;
%           F is a right-continuous step function that jumps only at
%           candidates, so this is inf{x : F(x) >= q}. Cells with no draws
%           and no atom mass reaching q are NaN.
%   SOURCE  Naz x Nel x P int8: 0 = traffic bin, k = atom k.
%
%   The computation runs over blocks of 8192 cells, so memory stays
%   bounded on the full 361 x 181 grid.

    validateattributes(percentiles, {'numeric'}, {'vector', 'real', '>=', 0, '<=', 100});
    validateattributes(pOn, {'numeric'}, {'scalar', 'real', '>=', 0, '<=', 1});
    if ~iscell(atomValues) || numel(atomValues) ~= numel(atomWeights)
        error('imtAasActivityMixtureQuantile:badAtoms', ...
            'atomValues must be a cell array with one entry per atom weight.');
    end
    atomWeights = double(atomWeights(:).');
    if any(atomWeights < 0) || abs(pOn + sum(atomWeights) - 1) > 1e-9
        error('imtAasActivityMixtureQuantile:badWeights', ...
            'pOn + sum(atomWeights) must be 1 with nonnegative weights (got %.12g).', ...
            pOn + sum(atomWeights));
    end

    [Naz, Nel, Nbin] = size(stats.counts);
    nCell = Naz * Nel;
    nAtom = numel(atomValues);
    edges = double(stats.binEdges(:).');
    mids  = 0.5 .* (edges(1:end-1) + edges(2:end));
    % A quantile is a value with mass on it, so the target stays above 0:
    % percentile 0 is the smallest value that occurs.
    q     = max(double(percentiles(:).') ./ 100 - 1e-9, realmin);
    P     = numel(q);

    atomCol = zeros(nCell, nAtom);
    for k = 1:nAtom
        a = double(atomValues{k});
        if isscalar(a)
            atomCol(:, k) = a;
        elseif isequal(size(a), [Naz Nel])
            atomCol(:, k) = a(:);
        else
            error('imtAasActivityMixtureQuantile:badAtomSize', ...
                'Atom %d must be a scalar or %d x %d.', k, Naz, Nel);
        end
        if any(isnan(atomCol(:, k)))
            error('imtAasActivityMixtureQuantile:nanAtom', 'Atom %d contains NaN.', k);
        end
    end

    flat   = double(reshape(stats.counts, nCell, Nbin));
    values = NaN(nCell, P);
    source = zeros(nCell, P, 'int8');
    block  = 8192;
    for c0 = 1:block:nCell
        rows = c0:min(c0 + block - 1, nCell);
        cnt  = flat(rows, :);
        tot  = sum(cnt, 2);
        cumOn = cumsum(cnt, 2) ./ max(tot, 1);          % F_on at each mid
        aC   = atomCol(rows, :);
        % F at each bin mid: traffic part plus atoms at or below the mid.
        Fm = pOn .* cumOn;
        for k = 1:nAtom
            Fm = Fm + atomWeights(k) .* (aC(:, k) <= mids);
        end
        Fm(tot == 0, :) = -Inf;                         % no traffic mass to land on
        % F at each atom level.
        Fa = zeros(numel(rows), nAtom);
        for k = 1:nAtom
            onAt = sum(cnt .* (mids <= aC(:, k)), 2) ./ max(tot, 1);
            Fa(:, k) = pOn .* onAt;
            for j = 1:nAtom
                Fa(:, k) = Fa(:, k) + atomWeights(j) .* (aC(:, j) <= aC(:, k));
            end
        end
        for j = 1:P
            % Traffic candidate: first mid with F >= q.
            ge = Fm >= q(j);
            hasMid = any(ge, 2);
            [~, kMid] = max(ge, [], 2);
            vMid = mids(kMid).';
            vMid(~hasMid) = Inf;
            best = vMid;
            src  = zeros(numel(rows), 1, 'int8');
            src(~hasMid) = -1;
            for k = 1:nAtom
                okA = Fa(:, k) >= q(j) & atomWeights(k) > 0;
                take = okA & aC(:, k) < best;
                best(take) = aC(take, k);
                src(take)  = k;
            end
            best(src == -1) = NaN;
            src(src == -1)  = 0;
            values(rows, j) = best;
            source(rows, j) = src;
        end
    end
    values = reshape(values, Naz, Nel, P);
    source = reshape(source, Naz, Nel, P);
end
