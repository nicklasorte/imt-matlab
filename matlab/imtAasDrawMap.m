function h = imtAasDrawMap(ax, x, y, values)
%IMTAASDRAWMAP Draw a color map with each cell on its own angle.
%
%   H = imtAasDrawMap(AX, X, Y, VALUES) draws VALUES (numel(Y) x numel(X))
%   on the axes AX. Row i is Y(i), and column j is X(j).
%
%   On an evenly spaced grid, this is an image. On an uneven grid, an image
%   would space the cells evenly and put them at the wrong angles (red team
%   RT-1206), so each cell is drawn as a tile that ends halfway to its
%   neighbors. surf(X, Y, VALUES) isn't used, because it draws each cell half
%   a step off (RT-1210).
%
%   See also: plotR23AasEirpCdfGrid, imtAasHeatmapStyle.

    arguments (Input)
        ax (1,1)                                                        % axes
        x {mustBeNumeric, mustBeReal, mustBeFinite, mustBeVector}   % deg
        y {mustBeNumeric, mustBeReal, mustBeFinite, mustBeVector}   % deg
        values {mustBeNumericOrLogical}
    end

    x = double(x(:).');
    y = double(y(:).');
    if ~isequal(size(values), [numel(y), numel(x)])
        error('imtAasDrawMap:sizeMismatch', ...
            'values must be numel(y) x numel(x) (%d x %d).', numel(y), numel(x));
    end
    if any(diff(x) <= 0) || any(diff(y) <= 0)
        error('imtAasDrawMap:notIncreasing', 'x and y must increase.');
    end
    if isEven(x) && isEven(y)
        h = imagesc(ax, x, y, values);
    else
        C = double(values);
        C = C([1:end end], [1:end end]);        % the last row and column aren't drawn
        h = surface(ax, edgesOf(x), edgesOf(y), zeros(size(C)), C, ...
            'EdgeColor', 'none', 'FaceColor', 'flat');
        view(ax, 2);
    end
    set(ax, 'YDir', 'normal', 'Layer', 'top');
    axis(ax, 'tight');
end

function tf = isEven(v)
    d = diff(v);
    tf = numel(v) < 3 || max(d) - min(d) <= 1e-6 * max(d);
end

function e = edgesOf(v)
    if isscalar(v)
        e = v + [-0.5 0.5];
        return
    end
    m = (v(1:end-1) + v(2:end)) / 2;
    e = [2 * v(1) - m(1), m, 2 * v(end) - m(end)];
end
