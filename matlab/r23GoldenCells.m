function cells = r23GoldenCells(params, nv, out)
%R23GOLDENCELLS Every cell of a golden run, for a cell-by-cell comparison.
%
%   CELLS = r23GoldenCells(PARAMS, NV, OUT)
%
%   PARAMS is from r23GoldenReferenceScenario, NV holds the golden run options
%   as name-value pairs, and OUT is the result of that run. The columns of CELLS
%   are the grid (1 or 2), azimuth, elevation, mean, maximum, and percentiles.
%
%   Grid 1 is the grid of the golden. Grid 2 is a second run with the same
%   beams on uneven angles that include cells above the horizon and behind the
%   panel. The per-map minimum, median, and maximum in percentile_summary.csv
%   can't see a mirrored map or two swapped cells (red team RT-1101).
%
%   See also: freezeR23GoldenReference, verifyR23GoldenReference.

    wide = params;
    wide.sim.azGrid_deg = [-150 -90 -30 0 45 100 170];
    wide.sim.elGrid_deg = [-60 -30 5 10 30 60];
    cells = [rowsOf(1, out); rowsOf(2, runR23AasEirpCdfGrid(wide, nv{:}))];
end

function rows = rowsOf(id, out)
    [AZ, EL] = ndgrid(out.stats.azGrid, out.stats.elGrid);
    n = numel(AZ);
    rows = [repmat(id, n, 1), AZ(:), EL(:), out.stats.mean_dBm(:), out.stats.max_dBm(:), ...
        reshape(out.percentileMaps.values, n, [])];
end
