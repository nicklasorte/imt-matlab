function plot_eirp_heatmap_steps(opts)
%PLOT_EIRP_HEATMAP_STEPS Working-paper figure: composite gain -> EIRP heatmap.
%
%   plot_eirp_heatmap_steps()
%   plot_eirp_heatmap_steps(OPTS)
%
%   Renders the 4-panel "steps to the EIRP heatmap" figure for the working
%   paper (insert after Section 3, AAS Composite Gain Pattern):
%
%       (1) Composite gain, one beam steered to a UE          [Step 3]
%           ABSOLUTE dBi from imtAasCompositeGain (via
%           imtAasSectorEirpGridFromBeams computeGain path).
%       (2) The same beam converted to per-beam EIRP          [Step 4]
%           Peak-normalized: EIRP_b = P_beam + G_b - max(G_b) with
%           P_beam = sectorEirp - 10*log10(N). Every beam peaks at
%           exactly P_beam at its steering direction (repo convention;
%           scan loss conservatively neglected, see imtAasEirpGrid).
%       (3) One Monte Carlo snapshot                          [Step 5]
%           Linear-mW sum of the N = 3 simultaneous per-beam grids
%           (imtAasSectorEirpGridFromBeams, aggregationMode 'sum_mW').
%       (4) Percentile EIRP heatmap                           [Step 6]
%           out.percentileMaps from the BASELINE bare call
%           runR23AasEirpCdfGrid(struct()) (macroUrban, 10k snapshots,
%           1 deg grid), or from a caller-supplied result.
%
%   All EIRP values are in dBm per 1 MHz.
%
%   OPTS (all optional; any other field is an error, unknownOption):
%       .result       out struct from a previous runR23AasEirpCdfGrid run.
%                     When supplied, panel (4) and the observation grid are
%                     taken from it and the 10k baseline is NOT re-run. The
%                     band, geometry, power, and frame of all four panels
%                     come from this result (red team RT-1204).
%       .percentile   percentile for panel (4). Default 50. Must be a
%                     member of result.percentileMaps.percentiles.
%       .outFile      output PNG path. Default 'eirp_heatmap_steps.png'
%                     in the current folder. '' writes no image; [] means
%                     the default.
%       .demoRadiusM  1x3 UE ground ranges for the demo snapshot [m].
%                     Default [60 150 380] (urban macro), or 0.15, 0.375,
%                     and 0.95 of the cell radius of the result.
%       .demoAzDeg    1x3 UE azimuths [deg]. Default [-35 8 44].
%       .bsHeightM    BS antenna height [m].  Default: from the result.
%       .ueHeightM    UE height [m].          Default: from the result.
%       .elClampDeg   steering elevation clamp [deg]. Default [-10 0]
%                     (R23 coverage envelope, cf. clamp_beam_to_r23_coverage).
%       .eirpClim     EIRP color limits [dBm per 1 MHz]. Default: 53 dB
%                     below the sector EIRP up to the sector EIRP.
%
%   Console acceptance prints:
%       per-beam peak EIRP vs sectorEirp - 10*log10(N)
%       demo-snapshot aggregate peak
%       panel-4 percentile map max
%
%   Example:
%       out = runR23AasEirpCdfGrid(struct());          % baseline, reusable
%       plot_eirp_heatmap_steps(struct('result', out));
%
%   See also: imtAasSectorEirpGridFromBeams, imtAasEirpGrid,
%             imtAasCompositeGain, runR23AasEirpCdfGrid.

    if nargin < 1 || isempty(opts); opts = struct(); end
    if ~isstruct(opts)
        error('plot_eirp_heatmap_steps:invalidOpts', ...
            'OPTS must be a struct (or omitted).');
    end
    imtAasCheckOptionNames(opts, {'result', 'percentile', 'outFile', 'demoRadiusM', 'demoAzDeg', ...
        'bsHeightM', 'ueHeightM', 'elClampDeg', 'eirpClim'}, 'plot_eirp_heatmap_steps');

    pctWanted  = getOpt(opts, 'percentile', 50);
    outFile    = getOpt(opts, 'outFile', fullfile(pwd, 'eirp_heatmap_steps.png'));
    if isfield(opts, 'outFile') && (ischar(opts.outFile) || isstring(opts.outFile)) ...
            && all(strlength(opts.outFile) == 0)
        outFile = '';                                % no export; [] is the default file
    end
    azDemo     = getOpt(opts, 'demoAzDeg',  [-35 8 44]);
    elClamp    = getOpt(opts, 'elClampDeg', [-10 0]);

    % ---- panel (4): baseline percentile heatmap ------------------------
    if isfield(opts, 'result') && ~isempty(opts.result)
        out = opts.result;
    else
        fprintf('plot_eirp_heatmap_steps: running baseline runR23AasEirpCdfGrid(struct()) ...\n');
        out = runR23AasEirpCdfGrid(struct());   %#ok<*NASGU> baseline bare call
    end
    hBs    = getOpt(opts, 'bsHeightM',   out.sector.bsHeight_m);
    hUe    = getOpt(opts, 'ueHeightM',   out.sector.ueHeight_m);
    rDemo  = getOpt(opts, 'demoRadiusM', [0.15 0.375 0.95] * out.sector.cellRadius_m);
    perMHz = imtAasPer1MHzDb(out);

    pm = out.percentileMaps;
    ip = find(abs(pm.percentiles - pctWanted) < 1e-9, 1);
    if isempty(ip)
        error('plot_eirp_heatmap_steps:percentileUnavailable', ...
            ['Percentile %g not in result.percentileMaps.percentiles ', ...
             '[%s]. Re-run with opts.percentiles including it.'], ...
            pctWanted, num2str(pm.percentiles));
    end
    azGrid = pm.azGrid(:).';
    elGrid = pm.elGrid(:).';
    if ~(size(pm.values,1) == numel(azGrid) && size(pm.values,2) == numel(elGrid))
        error('plot_eirp_heatmap_steps:unexpectedShape', ...
            'percentileMaps.values must be Naz x Nel x P.');
    end
    pan4 = pm.values(:, :, ip);                      % Naz x Nel

    nMc = NaN;
    if isfield(out, 'metadata') && isfield(out.metadata, 'numSnapshots')
        nMc = out.metadata.numSnapshots;
    end

    % ---- panels (1)-(3): demo snapshot via the repo EIRP path ----------
    params = out.params;                             % same antenna, power, and frame
    params.sectorEirpDbm = out.stats.sectorEirpDbm;
    elDemo = -atand((hBs - hUe) ./ rDemo(:));
    elDemo = min(max(elDemo, elClamp(1)), elClamp(2));   % R23 steering envelope
    beams  = struct('steerAzDeg', azDemo(:), 'steerElDeg', elDemo);

    fb = imtAasSectorEirpGridFromBeams(azGrid, elGrid, beams, params, ...
        struct('computeGain', true));

    kMid = 2;                                        % middle-range demo UE
    pan1 = fb.perBeamGainDbi(:, :, kMid);            % ABSOLUTE composite gain [dBi]
    pan2 = fb.perBeamEirpDbm(:, :, kMid);            % peak-normalized per-beam EIRP
    pan3 = fb.aggregateEirpDbm;                      % sum_mW over N = 3 beams

    % ---- acceptance checks ---------------------------------------------
    pBeamExpect = fb.sectorEirpDbm - 10 * log10(fb.numBeams);
    assert(abs(fb.perBeamPeakEirpDbm - pBeamExpect) < 1e-9, ...
        'per-beam peak EIRP mismatch');
    for k = 1:fb.numBeams
        pk = max(max(fb.perBeamEirpDbm(:, :, k)));
        % A grid that misses the pattern peak reads below it, never above.
        assert(pk <= fb.perBeamPeakEirpDbm + 1e-6, ...
            'beam %d grid peak %.4f is above perBeamPeakEirpDbm %.4f', ...
            k, pk, fb.perBeamPeakEirpDbm);
        if pk < fb.perBeamPeakEirpDbm - 3
            warning('plot_eirp_heatmap_steps:coarseGrid', ...
                'The grid misses the peak of beam %d by %.1f dB. Use a finer grid.', ...
                k, fb.perBeamPeakEirpDbm - pk);
        end
    end
    % From here on, EIRP is in dBm per 1 MHz.
    pan2 = pan2 - perMHz; pan3 = pan3 - perMHz; pan4 = pan4 - perMHz;
    pSector = fb.sectorEirpDbm - perMHz;
    pBeam   = fb.perBeamPeakEirpDbm - perMHz;
    fprintf('per-beam peak EIRP       = %.2f dBm/1 MHz (%.2f - 10log10(%d))\n', ...
        pBeam, pSector, fb.numBeams);
    fprintf('demo aggregate peak      = %.2f dBm/1 MHz\n', max(pan3(:)));
    fprintf('panel-4 p%g map max      = %.2f dBm/1 MHz\n', ...
        pm.percentiles(ip), max(pan4(:)));

    % ---- figure ---------------------------------------------------------
    fig = imtAasFigure('Units', 'inches', 'Position', [1 1 11.2 7.6]);
    tl  = tiledlayout(fig, 2, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

    eClim = getOpt(opts, 'eirpClim', pSector + [-53 0]);   % shared EIRP color limits
    if isnan(nMc); mcStr = 'baseline'; else; mcStr = addComma(nMc); end
    ttl = { ...
        '(1) Composite gain - one beam steered to a UE   [Step 3]', ...
        '(2) Per-beam EIRP: peak-normalized to P_{beam}   [Step 4]', ...
        '(3) One Monte Carlo snapshot - \Sigma of N = 3 beams   [Step 5]', ...
        sprintf('(4) %g^{th}-percentile heatmap - %s snapshots   [Step 6]', ...
                pm.percentiles(ip), mcStr)};
    pans  = {pan1, pan2, pan3, pan4};
    clims = {[-15 max(35, ceil(max(pan1(:))))], eClim, eClim, eClim};
    cbl   = {'Gain (dBi)', 'EIRP [dBm / 1 MHz]', 'EIRP [dBm / 1 MHz]', ...
             'EIRP [dBm / 1 MHz]'};
    elLabel = strrep(strsplit(imtAasElevationLabel(out), '   '), '; ', [';' newline]);
    ax = gobjects(1, 4);
    for i = 1:4
        ax(i) = nexttile(tl);
        imtAasDrawMap(ax(i), azGrid, elGrid, pans{i}.');
        colormap(ax(i), turbo);
        clim(ax(i), clims{i});
        title(ax(i), ttl{i}, 'FontSize', 10);
        xlabel(ax(i), 'Azimuth (deg)', 'FontSize', 9);
        set(ax(i), 'XTick', -180:60:180, 'YTick', -90:30:90, 'FontSize', 8);
        if mod(i, 2) == 1                            % the right panels share this axis
            ylabel(ax(i), elLabel);
        end
        cb = colorbar(ax(i));
        cb.Label.String = cbl{i};
        cb.FontSize = 7.5;
        hold(ax(i), 'on');
    end

    % Mark each beam where it peaks on the grid. The steering angles are in the
    % sector frame, and the maps can be in the panel frame.
    azMark = zeros(1, fb.numBeams); elMark = azMark;
    for k = 1:fb.numBeams
        [~, m] = max(reshape(fb.perBeamEirpDbm(:, :, k), [], 1));
        [ia, ie] = ind2sub([numel(azGrid) numel(elGrid)], m);
        azMark(k) = azGrid(ia); elMark(k) = elGrid(ie);
    end
    plot(ax(1), azMark(kMid), elMark(kMid), 'wx', 'MarkerSize', 8, 'LineWidth', 2);
    plot(ax(2), azMark(kMid), elMark(kMid), 'wx', 'MarkerSize', 8, 'LineWidth', 2);
    plot(ax(3), azMark, elMark, 'wx', 'MarkerSize', 8, 'LineWidth', 2);
    text(ax(3), -165, -55, 'UE beam directions', 'Color', 'w', 'FontSize', 8);
    line(ax(3), [-100 azMark(1)], [-50 elMark(1)], 'Color', 'w', 'LineWidth', 0.6);

    title(tl, {sprintf(['From composite gain to the EIRP heatmap ', ...
        '(%s, %s, %.1f dBm/1 MHz, N = %d UEs)'], ...
        imtAasModelLabel(out), out.stats.deployment, pSector, fb.numBeams), ' ', ' '}, 'FontSize', 12);

    % ---- flow arrows + labels (normalized figure coordinates) ----------
    drawnow;
    p = arrayfun(@(a) get(a, 'Position'), ax, 'UniformOutput', false);

    yTop = p{1}(2) + p{1}(4) / 2;                    % (1) -> (2)
    arrowWithLabel(fig, [p{1}(1) + p{1}(3) + 0.055, yTop], ...
                        [p{2}(1) - 0.006,           yTop], ...
        {'peak-normalize each beam:', ...
         sprintf('P_{beam} = %.1f - 10log_{10}(%d)', pSector, fb.numBeams), ...
         sprintf('= %.1f dBm/1 MHz', pBeam)}, p{1}(2) + p{1}(4) + 0.036 - yTop);

    arrowWithLabel(fig, ...                          % (2) -> (3), diagonal
        [p{2}(1) + 0.30 * p{2}(3), p{2}(2) - 0.012], ...
        [p{3}(1) + 0.80 * p{3}(3), p{3}(2) + p{3}(4) + 0.050], ...
        {'sum N = 3 simultaneous beams', '(linear mW) \rightarrow one snapshot'}, 0.012);

    yBot = p{3}(2) + p{3}(4) / 2;                    % (3) -> (4)
    arrowWithLabel(fig, [p{3}(1) + p{3}(3) + 0.055, yBot], ...
                        [p{4}(1) - 0.006,           yBot], ...
        {sprintf('repeat \\times %s \\rightarrow', mcStr), 'per-cell percentile'}, p{3}(2) + p{3}(4) + 0.026 - yBot);

    % ---- export ----------------------------------------------------------
    if ~isempty(outFile)
        exportgraphics(fig, outFile, 'Resolution', 300);
        fprintf('figure written: %s\n', outFile);
    end
end

% ======================= local helpers ==================================
function v = getOpt(s, name, dflt)
    if isfield(s, name) && ~isempty(s.(name))
        v = s.(name);
    else
        v = dflt;
    end
end

function arrowWithLabel(fig, xy1, xy2, str, dy)
    annotation(fig, 'arrow', [xy1(1) xy2(1)], [xy1(2) xy2(2)], ...
        'LineWidth', 1.5, 'Color', [0.25 0.25 0.25], 'HeadLength', 9, ...
        'HeadWidth', 9);
    cx = (xy1(1) + xy2(1)) / 2;
    cy = (xy1(2) + xy2(2)) / 2 + dy;
    b = annotation(fig, 'textbox', [cx - 0.10, cy - 0.02, 0.20, 0.04], ...
        'String', str, 'FitBoxToText', 'on', 'BackgroundColor', 'w', ...
        'EdgeColor', [0.6 0.6 0.6], 'FontSize', 8, ...
        'HorizontalAlignment', 'center', 'Margin', 2);
    drawnow;                                 % the box now has its fitted size
    b.Position(1:2) = [cx cy] - b.Position(3:4) / 2;
end

function s = addComma(n)
    s = regexprep(sprintf('%d', round(n)), '(\d)(?=(\d{3})+$)', '$1,');
end