function [cdf, edges] = eirp_cdf_at_angle(stats, az_deg, el_deg)
%EIRP_CDF_AT_ANGLE Empirical CDF of EIRP at one (az, el) cell.
%
%   [CDF, EDGES] = eirp_cdf_at_angle(STATS, AZ_DEG, EL_DEG)
%
%   STATS is the streaming-stats struct produced by
%   run_imt_aas_eirp_monte_carlo. The CDF is built from STATS.counts at the
%   grid cell nearest to (az_deg, el_deg).
%
%   CDF(k) = P( EIRP < EDGES(k+1) ): a sample exactly on an edge belongs to
%   the bin above it.
%   The last value is guaranteed to be 1 (numerical floor 1.0).
%
%   AZ_DEG / EL_DEG must be finite and within half a grid step of the grid
%   (1 deg for a single-point grid dimension); otherwise the function
%   errors instead of returning an edge cell's CDF (RT-24).

    [iAz, iEl] = locateCell(stats, az_deg, el_deg);

    % double(): stats.counts is uint32 in the streaming aggregator, and
    % cumsum(uint32) ./ uint32 is integer division, which rounds every CDF
    % value to 0 or 1.
    h     = double(squeeze(stats.counts(iAz, iEl, :)));
    total = sum(h);
    if total <= 0
        edges = stats.binEdges;
        cdf   = zeros(size(h));
        return
    end

    cdf   = cumsum(h) ./ total;
    cdf(end) = 1;          % enforce by-construction CDF endpoint
    edges = stats.binEdges;
end

function [iAz, iEl] = locateCell(stats, az_deg, el_deg)
    iAz = nearestIndex(stats.azGrid, az_deg, 'az_deg');
    iEl = nearestIndex(stats.elGrid, el_deg, 'el_deg');
end

function i = nearestIndex(grid, v, name)
    if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v))
        error('eirp_cdf_at_angle:invalidAngle', ...
            '%s must be a finite real scalar.', name);
    end
    grid = double(grid(:));
    [d, i] = min(abs(grid - v));
    if numel(grid) > 1
        tol = 0.5 * max(diff(sort(grid)));
    else
        tol = 1;
    end
    if d > tol + 1e-9
        error('eirp_cdf_at_angle:angleOutsideGrid', ...
            '%s = %g is %g deg from the nearest grid point (limit %g).', ...
            name, v, d, tol);
    end
end
