function fig = imtAasFigure(varargin)
%IMTAASFIGURE New white figure with dark text, whatever the desktop theme is.
%
%   FIG = imtAasFigure('Name', VALUE, ...) takes the options of FIGURE. MATLAB
%   R2025a and later draw pale text when the desktop uses the dark theme, and
%   that text can't be read on the white background of a saved plot.

    fig = figure('Color', 'w', varargin{:});
    if isprop(fig, 'Theme')
        theme(fig, 'light');
    end
end
