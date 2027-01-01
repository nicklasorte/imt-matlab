function figs = makeBand2p7WorkingPaperFigures(opts)
%MAKEBAND2P7WORKINGPAPERFIGURES Figures 1-5 of the 2.7 GHz IMT AAS working paper.
%
%   figs = makeBand2p7WorkingPaperFigures()
%   figs = makeBand2p7WorkingPaperFigures(opts)
%
%   Builds the figures in docs/2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md
%   from the rev 34 configuration of init_run_imt_matlab_rev4.m (2.7 GHz
%   urban baseline: band '2p7ghz', 65 dBm/MHz rural-tier power,
%   10,000 snapshots, 2 x 1 deg full-sphere grid, panel frame, EIRP and gain
%   domains), and writes the numbers the paper quotes to
%   figure_numbers.json, so no number in the paper's results is typed by
%   hand.
%
%       Figure 1  Horizontal cuts of one 4 x 8 beam (global frame)
%       Figure 2  Vertical cuts at azimuth 0 deg for three steering
%                 elevations, with the vertical grating lobe (global frame)
%       Figure 3  Four steps from one beam's gain to the 50th-percentile
%                 EIRP heatmap (panel frame)
%       Figure 4  Gain-envelope CDF at two grid cells (panel frame)
%       Figure 5  50th-percentile gain-envelope heatmap (panel frame)
%
%   OPTS (all optional; any other field is an error, unknownOption):
%       .numMc    Monte Carlo snapshots. Default 10000 (rev 34). Use a small
%                 value for a smoke run; the JSON records the value used.
%       .outDir   Output folder. Default docs/figures/2p7ghz in the repo.
%       .result   A runR23AasEirpCdfGrid result to reuse instead of running.
%       .seed     RNG seed. Default 34 (rev 34).
%
%   Run from the repo root:
%       addpath('matlab', 'examples');
%       makeBand2p7WorkingPaperFigures();
%
%   Base MATLAB only. Figures follow the NTIA report-figure style: Times New
%   Roman, 6.5 in column width, NTIA blue sequential ramp (no rainbow
%   scales), mid gray context with one light-blue highlight, direct labels.
%   Titles, captions, and source lines live in the paper, not the images.
%
%   See also: runR23AasEirpCdfGrid, imtAasSectorEirpGridFromBeams,
%             eirp_cdf_at_angle, plot_eirp_heatmap_steps.

    arguments
        opts struct = struct()
    end
    imtAasCheckOptionNames(opts, {'numMc', 'outDir', 'result', 'seed'}, ...
        'makeBand2p7WorkingPaperFigures');

    repoRoot = fileparts(fileparts(mfilename('fullpath')));
    numMc  = getOpt(opts, 'numMc', 10000);
    seed   = getOpt(opts, 'seed', 34);
    outDir = getOpt(opts, 'outDir', fullfile(repoRoot, 'docs', 'figures', '2p7ghz'));
    if ~isfolder(outDir)
        mkdir(outDir);
    end

    % ---- NTIA style constants ------------------------------------------
    % Source: slide-design color reference (NTIA palette, July 2026 guide).
    sty.darkBlue  = [22 51 83] / 255;
    sty.lightBlue = [86 116 196] / 255;
    sty.purple    = [110 79 146] / 255;
    sty.midGray   = [138 141 145] / 255;
    sty.gridGray  = [230 230 230] / 255;
    sty.font      = 'Times New Roman';
    sty.fontSize  = 9;
    % Sequential NTIA ramp, light to dark, interpolated to 256 levels.
    % (colormap built-ins such as parula/turbo are rainbow-like; the NTIA
    % guide requires a single-hue blue ramp.)
    ramp = [228 233 246; 180 194 230; 127 150 211; 63 95 168; 22 51 83] / 255;
    sty.cmap = interp1(linspace(0, 1, 5), ramp, linspace(0, 1, 256));

    % ---- rev 34 run (or reuse) -------------------------------------------
    if isfield(opts, 'result') && ~isempty(opts.result)
        result = opts.result;
    else
        runOpts = struct();
        runOpts.band        = '2p7ghz';
        runOpts.environment = 'urban';
        runOpts.numMc       = numMc;
        runOpts.seed        = seed;
        runOpts.azGridDeg   = -180:2:180;
        runOpts.elGridDeg   = -90:1:90;
        runOpts.binEdgesDbm = -100:0.1:120;
        runOpts.percentiles = unique(sort([1:1:99, 0.1:0.1:1, 99:0.1:99.9, 0.01, 99.99]));
        runOpts.outputFrame = 'panel';
        runOpts.computePointingHistogram = true;
        runOpts.outputDomain    = 'both';
        runOpts.gainBinEdgesDbi = -150:0.1:40;
        tRun = tic;
        result = runR23AasEirpCdfGrid(runOpts);
        fprintf('rev 34 run: %d snapshots in %.1f s\n', numMc, toc(tRun));
    end
    md = result.metadata;

    % ---- acceptance checks on the run -------------------------------------
    assertTrue(strcmp(md.band, '2p7ghz') && md.frequencyMHz == 2750, ...
        'run is not the 2.7 GHz band (band=%s, f=%g MHz)', md.band, md.frequencyMHz);
    assertTrue(abs(md.sectorEirpDbm - 85) < 1e-9 && strcmp(md.powerSource, 'bandDefault'), ...
        'run is not the 85 dBm band default (%.4g dBm, %s)', md.sectorEirpDbm, md.powerSource);
    assertTrue(strcmp(md.outputFrame, 'panel'), 'run is not in the panel frame');
    obsMax = max(result.stats.max_dBm(:));
    assertTrue(obsMax <= md.sectorEirpDbm + 1e-6, ...
        'observed max %.4f dBm exceeds the sector EIRP', obsMax);
    cnt = sum(double(result.stats.counts), 3);
    assertTrue(all(cnt(:) == md.numMc), 'histogram counts ~= numMc in some cells');
    calcGain = md.aasGeometry.calculatedAntennaGainDbi;

    nums = struct();
    nums.generator     = 'examples/makeBand2p7WorkingPaperFigures.m';
    nums.repoCommitSha = md.repoCommitSha;
    nums.createdAtIso  = md.createdAtIso;
    nums.matlabVersion = md.matlabVersion;
    nums.configuration = 'rev 34: band 2p7ghz, urban, panel frame, 2 x 1 deg grid, 0.1 dB bins';
    nums.numMc         = md.numMc;
    nums.seed          = md.seed;
    nums.sectorEirpDbm = md.sectorEirpDbm;
    nums.powerTier     = md.powerTier;
    nums.perBeamPeakEirpDbm = md.perBeamPeakEirpDbm;
    nums.calculatedAntennaGainDbi = calcGain;
    nums.observedMaxGridEirpDbm   = obsMax;
    nums.selfCheckStatus          = result.selfCheck.powerSemantics.status;
    % EIRP in dBm/MHz for the working paper (exact offset of 10*log10(BW)).
    bwOff = 10 * log10(md.bandwidthMHz);
    nums.bandwidthMHz                     = md.bandwidthMHz;
    nums.sectorEirp_dBmPerMHz             = md.sectorEirpDbm - bwOff;
    nums.perBeamPeakEirp_dBmPerMHz        = md.perBeamPeakEirpDbm - bwOff;
    nums.observedMaxGridEirp_dBmPerMHz    = obsMax - bwOff;

    params = result.params;
    figs = struct();

    % =====================================================================
    % Figures 1 and 2: single-beam pattern cuts, global frame
    % =====================================================================
    pGlobal = params;
    pGlobal.observationFrame = 'global';
    steerAz = 0;
    steerEl = -2;                                  % typical UE beam (Table 2)
    beam1 = struct('steerAzDeg', steerAz, 'steerElDeg', steerEl);

    azCut = -180:0.05:180;
    hc = imtAasSectorEirpGridFromBeams(azCut, [steerEl 0], beam1, pGlobal, ...
        struct('computeGain', true));
    gH = squeeze(hc.perBeamGainDbi(:, :, 1));      % Naz x 2
    hbw = halfPowerWidth(azCut, gH(:, 1));

    elCut = -90:0.05:90;
    steerEls = [0 -2 -10];
    gV = zeros(numel(elCut), numel(steerEls));
    for k = 1:numel(steerEls)
        vc = imtAasSectorEirpGridFromBeams(0, elCut, ...
            struct('steerAzDeg', 0, 'steerElDeg', steerEls(k)), pGlobal, ...
            struct('computeGain', true));
        gV(:, k) = squeeze(vc.perBeamGainDbi(1, :, 1)).';
    end
    kMain = find(steerEls == steerEl, 1);
    vbw = halfPowerWidth(elCut, gV(:, kMain));
    [peakV, iPk] = max(gV(:, kMain));
    gl = gratingLobe(elCut, gV(:, kMain), elCut(iPk));

    nums.cut.steerAzDeg = steerAz;
    nums.cut.steerElDeg = steerEl;
    nums.cut.frame      = 'global';
    nums.cut.peakGainDbi        = max(gH(:, 1));
    nums.cut.horizontalHpbwDeg  = hbw;
    nums.cut.verticalHpbwDeg    = vbw;
    nums.cut.verticalPeakElDeg  = elCut(iPk);
    nums.cut.gratingLobeElDeg   = gl.elDeg;
    nums.cut.gratingLobeOffsetDeg = gl.elDeg - elCut(iPk);
    nums.cut.gratingLobeRelDb   = gl.gainDbi - peakV;
    % The lobe below the main beam, which is the stronger one (RT-1209).
    lo = gratingLobe(-flip(elCut), flip(gV(:, kMain)), -elCut(iPk));
    lo.elDeg = -lo.elDeg;
    nums.cut.lowerGratingLobeElDeg     = lo.elDeg;
    nums.cut.lowerGratingLobeOffsetDeg = lo.elDeg - elCut(iPk);
    nums.cut.lowerGratingLobeRelDb     = lo.gainDbi - peakV;

    % Figure 1
    f1 = newFig(sty, [6.5 3.0]);
    ax = axes(f1); hold(ax, 'on');
    plot(ax, azCut, gH(:, 2), 'Color', sty.midGray, 'LineWidth', 1.0);
    plot(ax, azCut, gH(:, 1), 'Color', sty.lightBlue, 'LineWidth', 1.5);
    styleAxes(ax, sty);
    xlim(ax, [-180 180]); ylim(ax, [-40 30]);
    set(ax, 'XTick', -180:30:180);
    xlabel(ax, 'Azimuth (deg)'); ylabel(ax, 'Gain (dBi)');
    text(ax, 14, max(gH(:, 1)) - 1, sprintf('Elevation %g%s (through the beam)', steerEl, char(176)), ...
        'Color', sty.lightBlue, 'FontWeight', 'bold', 'FontName', sty.font, 'FontSize', sty.fontSize);
    [~, iz] = min(abs(azCut - 60));
    text(ax, 62, gH(iz, 2) + 6, sprintf('Elevation 0%s (horizon)', char(176)), ...
        'Color', sty.midGray, 'FontName', sty.font, 'FontSize', sty.fontSize);
    figs.fig1 = exportFig(f1, fullfile(outDir, 'fig1_horizontal_cut.png'));

    % Figure 2
    f2 = newFig(sty, [6.5 3.2]);
    ax = axes(f2); hold(ax, 'on');
    for k = 1:numel(steerEls)
        if k == kMain, continue; end
        plot(ax, elCut, gV(:, k), 'Color', sty.midGray, 'LineWidth', 0.9);
    end
    plot(ax, elCut, gV(:, kMain), 'Color', sty.lightBlue, 'LineWidth', 1.5);
    styleAxes(ax, sty);
    xlim(ax, [-90 90]); ylim(ax, [-40 30]);
    set(ax, 'XTick', -90:15:90);
    xlabel(ax, 'Elevation (deg, 0 = horizon)'); ylabel(ax, 'Gain (dBi)');
    text(ax, elCut(iPk) - 4, peakV + 2.5, sprintf('Main beam steered to %g%s', steerEl, char(176)), ...
        'Color', sty.lightBlue, 'FontWeight', 'bold', 'HorizontalAlignment', 'right', ...
        'FontName', sty.font, 'FontSize', sty.fontSize);
    plot(ax, gl.elDeg, gl.gainDbi, 'o', 'Color', sty.darkBlue, 'MarkerSize', 4);
    text(ax, gl.elDeg + 2, gl.gainDbi + 2, sprintf('Grating lobe: +%.1f%s, %.1f dB', ...
        gl.elDeg - elCut(iPk), char(176), gl.gainDbi - peakV), ...
        'Color', sty.darkBlue, 'FontName', sty.font, 'FontSize', sty.fontSize);
    plot(ax, lo.elDeg, lo.gainDbi, 'o', 'Color', sty.darkBlue, 'MarkerSize', 4);
    text(ax, lo.elDeg - 2, lo.gainDbi + 2, sprintf('Grating lobe: %.1f%s, %.1f dB', ...
        lo.elDeg - elCut(iPk), char(176), lo.gainDbi - peakV), ...
        'Color', sty.darkBlue, 'HorizontalAlignment', 'right', ...
        'FontName', sty.font, 'FontSize', sty.fontSize);
    text(ax, -88, 27, sprintf('Gray: beams steered to 0%s and -10%s', char(176), char(176)), ...
        'Color', sty.midGray, 'FontName', sty.font, 'FontSize', sty.fontSize);
    figs.fig2 = exportFig(f2, fullfile(outDir, 'fig2_vertical_cut.png'));

    % =====================================================================
    % Figure 3: four steps to the P50 EIRP heatmap, panel frame
    % =====================================================================
    pm = result.percentileMaps;
    ip50 = find(abs(pm.percentiles - 50) < 1e-9, 1);
    assertTrue(~isempty(ip50), 'P50 not in the percentile list');
    azGrid = pm.azGrid(:).';
    elGrid = pm.elGrid(:).';
    p50 = pm.values(:, :, ip50);

    rDemo  = [60 150 380];                         % urban demo UE ranges [m]
    azDemo = [-35 8 44];                           % demo UE azimuths [deg]
    hBs = md.bsHeight_m;
    hUe = result.nestedParams.ue.height_m;
    elDemo = -atand((hBs - hUe) ./ rDemo(:));
    elDemo = min(max(elDemo, -10), 0);             % macro steering envelope
    fb = imtAasSectorEirpGridFromBeams(azGrid, elGrid, ...
        struct('steerAzDeg', azDemo(:), 'steerElDeg', elDemo), params, ...
        struct('computeGain', true));
    pBeam = fb.sectorEirpDbm - 10 * log10(fb.numBeams);
    assertTrue(abs(fb.perBeamPeakEirpDbm - pBeam) < 1e-9, 'per-beam peak EIRP mismatch');
    for k = 1:fb.numBeams
        pk = max(max(fb.perBeamEirpDbm(:, :, k)));
        % Grid-independent normalization (RT-13): the grid peak is never
        % above the per-beam peak and, on this 2 x 1 deg grid with the
        % 12.7 x 6.0 deg 2.7 GHz beam, within 0.25 dB below it.
        assertTrue(pk <= pBeam + 1e-9 && pk >= pBeam - 0.25, ...
            'beam %d grid peak %.4f not within 0.25 dB below %.4f', k, pk, pBeam);
    end
    [p50Max, iMax] = max(p50(:));
    [iaz, iel] = ind2sub(size(p50), iMax);
    nums.fig3.demoUeRangesM   = rDemo;
    nums.fig3.demoUeAzDeg     = azDemo;
    nums.fig3.demoSteerElDeg  = elDemo.';
    nums.fig3.demoSnapshotPeakEirpDbm = fb.peakAggregateEirpDbm;
    nums.fig3.p50MaxEirpDbm   = p50Max;
    nums.fig3.demoSnapshotPeakEirp_dBmPerMHz = fb.peakAggregateEirpDbm - bwOff;
    nums.fig3.p50MaxEirp_dBmPerMHz           = p50Max - bwOff;
    nums.fig3.p50MaxAzDeg     = azGrid(iaz);
    nums.fig3.p50MaxElDeg     = elGrid(iel);
    nums.fig3.frame           = 'panel';

    % Sampling error: the model is symmetric in azimuth, so a difference
    % between mirrored cells is noise. Steering range only (+/-60, -10 to 0 deg).
    iAz = find(abs(azGrid) <= 60); iEl = find(elGrid >= -10 & elGrid <= 0);
    assertTrue(isequal(azGrid, -flip(azGrid)), 'azimuth grid isn''t symmetric');
    nums.symmetry.region = 'azimuth 0 to 60 deg against 0 to -60 deg, elevation -10 to 0 deg, panel frame';
    for p = [50 95]
        m = pm.values(iAz, iEl, abs(pm.percentiles - p) < 1e-9);
        d = m - flip(m, 1); d = d(azGrid(iAz) > 0, :);
        s = sprintf('p%d', p);
        nums.symmetry.(s).maxAbsDiff_dB = max(abs(d(:)));
        nums.symmetry.(s).rmsDiff_dB    = sqrt(mean(d(:) .^ 2));
        nums.symmetry.(s).p95AbsDiff_dB = prctileNearest(abs(d(:)), 95);
    end
    nums.symmetry.p50At44MinusAtNeg44_dB = p50(azGrid == 44, elGrid == 0) - p50(azGrid == -44, elGrid == 0);

    f3 = newFig(sty, [6.5 5.0]);
    tl = tiledlayout(f3, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
    % EIRP panels in dBm/MHz (dBm per channel minus 10*log10(BW)).
    pans  = {fb.perBeamGainDbi(:, :, 2), fb.perBeamEirpDbm(:, :, 2) - bwOff, ...
             fb.aggregateEirpDbm - bwOff, p50 - bwOff};
    clims = {[-15 30], [5 65], [5 65], [5 65]};
    ttl = {'(1) Gain of one beam (dBi)', ...
           sprintf('(2) Same beam as EIRP, peak %.2f dBm/1 MHz', pBeam - bwOff), ...
           '(3) One snapshot: power sum of 3 beams', ...
           sprintf('(4) 50th percentile over %s snapshots', addComma(md.numMc))};
    for i = 1:4
        ax = nexttile(tl);
        imagesc(ax, azGrid, elGrid, pans{i}.');
        axis(ax, 'xy');
        colormap(ax, sty.cmap);
        clim(ax, clims{i});
        set(ax, 'XTick', -180:90:180, 'YTick', -90:45:90, 'FontName', sty.font, ...
            'FontSize', 8, 'XColor', sty.darkBlue, 'YColor', sty.darkBlue, 'TickDir', 'out');
        box(ax, 'off');
        title(ax, ttl{i}, 'FontSize', 8.5, 'FontWeight', 'normal', 'Color', sty.darkBlue);
        if i >= 3, xlabel(ax, 'Azimuth (deg)'); end
        if mod(i, 2) == 1, ylabel(ax, 'Elevation (deg, panel frame)'); end
        cb = colorbar(ax);
        cb.FontName = sty.font; cb.FontSize = 7.5; cb.Color = sty.darkBlue;
        if i == 1, cb.Label.String = 'dBi'; else, cb.Label.String = 'EIRP [dBm / 1 MHz]'; end
        hold(ax, 'on');
        if i <= 2
            ks = 2;
        elseif i == 3
            ks = 1:3;
        else
            ks = [];
        end
        for k = ks
            [azPk, elPk] = beamPeak(fb, k, azGrid, elGrid);
            plot(ax, azPk, elPk, 'x', 'Color', sty.purple, 'MarkerSize', 7, 'LineWidth', 1.5);
        end
    end
    figs.fig3 = exportFig(f3, fullfile(outDir, 'fig3_eirp_heatmap_steps.png'));

    % =====================================================================
    % Figure 4: gain-envelope CDF at two cells; Figure 5: P50 gain heatmap
    % =====================================================================
    gs = result.gainStats;
    cells = [0 0; 0 30];                           % [az el], panel frame
    f4 = newFig(sty, [6.5 3.0]);
    ax = axes(f4); hold(ax, 'on');
    colors = {sty.lightBlue, sty.midGray};
    labels = {sprintf('Az 0%s, el 0%s (panel boresight)', char(176), char(176)), ...
              sprintf('Az 0%s, el +30%s (upper sidelobes)', char(176), char(176))};
    nums.fig4.frame = 'panel';
    for k = 1:2
        [cdfK, edgesK] = eirp_cdf_at_angle(gs, cells(k, 1), cells(k, 2));
        x = edgesK(2:end);
        stairs(ax, x, cdfK, 'Color', colors{k}, 'LineWidth', 1.4);
        med = x(find(cdfK >= 0.5, 1));
        p95 = x(find(cdfK >= 0.95, 1));
        nums.fig4.cell(k).azDeg = cells(k, 1);
        nums.fig4.cell(k).elDeg = cells(k, 2);
        nums.fig4.cell(k).medianGainDbi = med;
        nums.fig4.cell(k).p95GainDbi    = p95;
        % Direct label beside each curve: boresight to the right of its
        % 30% point, the sidelobe cell to the left of its 80% point.
        if k == 1
            xl = x(find(cdfK >= 0.30, 1)) + 1.5; yl = 0.30; ha = 'left';
        else
            xl = x(find(cdfK >= 0.80, 1)) - 1.5; yl = 0.80; ha = 'right';
        end
        text(ax, xl, yl, labels{k}, 'Color', colors{k}, 'HorizontalAlignment', ha, ...
            'FontWeight', 'bold', 'FontName', sty.font, 'FontSize', sty.fontSize);
    end
    styleAxes(ax, sty);
    xlim(ax, [-40 30]); ylim(ax, [0 1]);
    xlabel(ax, 'Gain envelope over 3 beams (dBi)');
    ylabel(ax, 'Fraction of snapshots at or below');
    figs.fig4 = exportFig(f4, fullfile(outDir, 'fig4_gain_cdf.png'));

    gm = result.gainPercentileMaps;
    ig50 = find(abs(gm.percentiles - 50) < 1e-9, 1);
    g50 = gm.values(:, :, ig50);
    [g50Max, iG] = max(g50(:));
    [igaz, igel] = ind2sub(size(g50), iG);
    assertTrue(g50Max <= calcGain + 0.05, 'P50 gain %.3f dBi exceeds the calculated peak gain', g50Max);
    nums.fig5.p50MaxGainDbi = g50Max;
    nums.fig5.p50MaxAzDeg   = gm.azGrid(igaz);
    nums.fig5.p50MaxElDeg   = gm.elGrid(igel);
    nums.fig5.frame         = 'panel';

    f5 = newFig(sty, [6.5 3.4]);
    ax = axes(f5);
    imagesc(ax, gm.azGrid, gm.elGrid, g50.');
    axis(ax, 'xy');
    colormap(ax, sty.cmap);
    clim(ax, [-15 30]);
    set(ax, 'XTick', -180:30:180, 'YTick', -90:30:90, 'FontName', sty.font, ...
        'FontSize', sty.fontSize, 'XColor', sty.darkBlue, 'YColor', sty.darkBlue, 'TickDir', 'out');
    box(ax, 'off');
    xlabel(ax, 'Azimuth (deg)'); ylabel(ax, 'Elevation (deg, panel frame)');
    cb = colorbar(ax); cb.Label.String = 'Gain (dBi)';
    cb.FontName = sty.font; cb.Color = sty.darkBlue;
    figs.fig5 = exportFig(f5, fullfile(outDir, 'fig5_gain_p50_heatmap.png'));

    % ---- numbers ledger ----------------------------------------------------
    jsonPath = fullfile(outDir, 'figure_numbers.json');
    fid = fopen(jsonPath, 'w');
    assertTrue(fid > 0, 'cannot write %s', jsonPath);
    fwrite(fid, jsonencode(nums, 'PrettyPrint', true));
    fclose(fid);
    figs.numbers = nums;
    figs.numbersPath = jsonPath;

    fprintf(['figures: %s\nobserved max %.2f dBm/MHz; P50 EIRP max %.2f dBm/MHz; ' ...
        'HPBW %.2f x %.2f deg; grating lobe +%.1f deg at %.1f dB\n'], outDir, obsMax - bwOff, ...
        p50Max - bwOff, hbw, vbw, nums.cut.gratingLobeOffsetDeg, nums.cut.gratingLobeRelDb);
    close([f1 f2 f3 f4 f5]);
end

% ======================= local helpers ==================================
function v = getOpt(s, name, dflt)
    if isfield(s, name) && ~isempty(s.(name))
        v = s.(name);
    else
        v = dflt;
    end
end

function v = prctileNearest(x, p)
% Nearest-rank percentile (base MATLAB only).
    x = sort(x(:));
    v = x(ceil(p / 100 * numel(x)));
end

function assertTrue(cond, msg, varargin)
    if ~cond
        error('makeBand2p7WorkingPaperFigures:check', msg, varargin{:});
    end
end

function f = newFig(sty, sizeIn)
    f = figure('Visible', 'off', 'Color', 'w', 'Units', 'inches', ...
        'Position', [1 1 sizeIn]);
    if isprop(f, 'Theme')
        theme(f, 'light');   % R2025b may default to the dark theme
    end
    set(f, 'DefaultAxesFontName', sty.font, 'DefaultTextFontName', sty.font);
end

function styleAxes(ax, sty)
    set(ax, 'Color', 'w', 'FontName', sty.font, 'FontSize', sty.fontSize, 'Box', 'off', ...
        'TickDir', 'out', 'XColor', sty.darkBlue, 'YColor', sty.darkBlue, ...
        'YGrid', 'on', 'GridColor', sty.gridGray, 'GridAlpha', 1, 'LineWidth', 0.75);
end

function p = exportFig(f, path)
    exportgraphics(f, path, 'Resolution', 300);
    d = dir(path);
    assertTrue(~isempty(d) && d.bytes > 10000, 'figure not written: %s', path);
    p = path;
end

function w = halfPowerWidth(x, g)
%HALFPOWERWIDTH 3 dB width of the lobe containing the maximum, linearly
%   interpolated at the crossings. (findpeaks/'WidthReference' needs the
%   Signal Processing Toolbox; the repo is base MATLAB only.)
    x = x(:); g = g(:);
    [pk, i0] = max(g);
    lvl = pk - 3;
    iL = find(g(1:i0) < lvl, 1, 'last');
    iR = i0 - 1 + find(g(i0:end) < lvl, 1, 'first');
    assertTrue(~isempty(iL) && ~isempty(iR), '3 dB crossing not found');
    xL = interp1(g(iL:iL+1), x(iL:iL+1), lvl);
    xR = interp1(g(iR-1:iR), x(iR-1:iR), lvl);
    w = xR - xL;
end

function gl = gratingLobe(el, g, elPeak)
%GRATINGLOBE Highest local maximum more than 10 deg above the main beam.
    el = el(:); g = g(:);
    isMax = islocalmax(g) & el > elPeak + 10;
    assertTrue(any(isMax), 'no lobe found above the main beam');
    cand = find(isMax);
    [~, j] = max(g(cand));
    gl.elDeg = el(cand(j));
    gl.gainDbi = g(cand(j));
end

function [az, el] = beamPeak(fb, k, azGrid, elGrid)
%BEAMPEAK Observation-grid direction of beam k's gain peak (the frame of
%   the grid, here the panel frame).
    g = fb.perBeamGainDbi(:, :, k);
    [~, idx] = max(g(:));
    [iaz, iel] = ind2sub(size(g), idx);
    az = azGrid(iaz);
    el = elGrid(iel);
end

function s = addComma(n)
    s = regexprep(sprintf('%d', round(n)), '(\d)(?=(\d{3})+$)', '$1,');
end
