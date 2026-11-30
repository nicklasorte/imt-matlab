function summary = runBand2p7MacroBaseline(varargin)
%RUNBAND2P7MACROBASELINE Baseline 2.7 GHz macro-cell EIRP heatmap in dBm/MHz.
%
%   SUMMARY = runBand2p7MacroBaseline() runs the 2.7 GHz macro baseline:
%   the ITU 1 710-4 990 MHz 4 x 8 AAS (26.22 dBi), three UEs per sector,
%   2,000 Monte Carlo snapshots, a 2 x 1 degree full-sphere grid in the
%   panel frame, and the 65 dBm/MHz rural tier assumed by analogy to
%   47 CFR 27.50. It writes every EIRP output in dBm/MHz.
%
%   Only the two Part 27-analogy tiers are allowed:
%       'rural'     65.00 dBm/MHz (3280 W/MHz, rounded), the default
%       'nonrural'  62.15 dBm/MHz (1640 W/MHz)
%   Part 27 does not cover 2700-2800 MHz; both tiers are study
%   assumptions by analogy.
%
%   Name-value options:
%       'powerTier'    'rural' (default) | 'nonrural'
%       'environment'  'urban' (default, 20 m, 400 m) | 'suburban' (25 m, 800 m)
%       'numMc'        Monte Carlo snapshots (default 2000)
%       'seed'         RNG seed (default 34, the entry script's rev 34)
%       'azGridDeg'    azimuth grid (default -180:2:180)
%       'elGridDeg'    elevation grid (default -90:1:90)
%       'subbandMHz'   narrowband sub-band for the per-subband density
%                      output, or [] to skip it (default 1)
%       'outDir'       output folder (default <repo>/examples/output/band2p7_baseline_<tier>_<env>)
%       'makePlots'    true (default) | false
%
%   Outputs written to outDir:
%       summary.json                  headline numbers, all EIRP in dBm/MHz
%       eirp_percentiles_dBmPerMHz.csv  az, el, P5, P50, P95, P99 per cell
%       baseline_dBmPerMHz.png        P50 and P95 heatmaps and two CDFs
%
%   The runner works in dBm per channel bandwidth (100 MHz). This function
%   converts by subtracting 10*log10(bandwidthMHz) = 20 dB, an exact
%   offset. The per-subband output is already in dBm/MHz.
%
%   Example (smoke test, about a minute):
%       addpath('matlab'); addpath('examples');
%       s = runBand2p7MacroBaseline('numMc', 50, 'azGridDeg', -60:4:60, ...
%           'elGridDeg', -20:2:10, 'makePlots', false);
%
%   See also runR23AasEirpCdfGrid, imtBandPowerTier, eirp_cdf_at_angle.

    repoRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(repoRoot, 'matlab'));

    ip = inputParser;
    ip.FunctionName = 'runBand2p7MacroBaseline';
    ip.addParameter('powerTier', 'rural', @(x) ischar(x) || isStringScalar(x));
    ip.addParameter('environment', 'urban', @(x) ischar(x) || isStringScalar(x));
    ip.addParameter('numMc', 2000, @(x) isscalar(x) && x >= 1 && x == round(x));
    ip.addParameter('seed', 34, @(x) isscalar(x) && x >= 0);
    ip.addParameter('azGridDeg', -180:2:180, @(x) isnumeric(x) && isvector(x));
    ip.addParameter('elGridDeg', -90:1:90, @(x) isnumeric(x) && isvector(x));
    ip.addParameter('subbandMHz', 1, @(x) isempty(x) || (isscalar(x) && x > 0));
    ip.addParameter('outDir', '', @(x) ischar(x) || isStringScalar(x));
    ip.addParameter('makePlots', true, @(x) islogical(x) || isnumeric(x));
    ip.parse(varargin{:});
    in = ip.Results;

    % Part 27-analogy tiers only; the ITU-density tiers are out of scope here.
    tier = validatestring(char(in.powerTier), {'rural', 'nonrural'});
    env  = validatestring(char(in.environment), {'urban', 'suburban'});
    [~, expectedDensity] = imtBandPowerTier(tier);   % 65 or 62.15 dBm/MHz

    outDir = char(in.outDir);
    if isempty(outDir)
        outDir = fullfile(repoRoot, 'examples', 'output', ...
            sprintf('band2p7_baseline_%s_%s', tier, env));
    end
    if ~isfolder(outDir), mkdir(outDir); end

    % ---- configuration (rev 34 settings, plus the tier) ----------------
    opts = struct();
    opts.band        = '2p7ghz';
    opts.powerTier   = tier;
    opts.environment = env;
    opts.numMc       = in.numMc;
    opts.seed        = in.seed;
    opts.azGridDeg   = in.azGridDeg;
    opts.elGridDeg   = in.elGridDeg;
    opts.binEdgesDbm = -100:0.1:120;
    opts.percentiles = [5 50 95 99];
    opts.outputFrame = 'panel';
    if ~isempty(in.subbandMHz)
        opts.subband = struct('subbandMHz', in.subbandMHz);
    end

    result = runR23AasEirpCdfGrid(opts);
    md = result.metadata;

    % ---- unit conversion: dBm per channel -> dBm/MHz (exact offset) ----
    bwOffsetDb = 10 * log10(md.bandwidthMHz);        % 20 dB for 100 MHz
    toMHz = @(x) x - bwOffsetDb;

    sectorPeak  = md.peakEirpDensity_dBmPerMHz;      % already dBm/MHz
    perBeamPeak = toMHz(md.perBeamPeakEirpDbm);
    observedMax = toMHz(max(result.stats.max_dBm(:)));

    % ---- checks (fail loudly) -------------------------------------------
    assert(strcmp(md.band, '2p7ghz'), 'runBand2p7MacroBaseline:band', ...
        'Expected band 2p7ghz, got %s.', md.band);
    assert(abs(sectorPeak - expectedDensity) < 1e-6, ...
        'runBand2p7MacroBaseline:density', ...
        'Sector peak %.4f dBm/MHz does not match the %s tier (%.4f dBm/MHz).', ...
        sectorPeak, tier, expectedDensity);
    assert(strcmp(result.selfCheck.powerSemantics.status, 'pass'), ...
        'runBand2p7MacroBaseline:selfCheck', ...
        'Power self-check status is %s, not pass.', ...
        result.selfCheck.powerSemantics.status);
    assert(observedMax <= sectorPeak + 1e-9, 'runBand2p7MacroBaseline:max', ...
        'Observed max %.4f dBm/MHz exceeds the sector peak %.4f dBm/MHz.', ...
        observedMax, sectorPeak);

    % ---- percentile maps in dBm/MHz ------------------------------------
    pm   = result.percentileMaps;
    vals = toMHz(pm.values);                         % Naz x Nel x P
    az   = pm.azGrid(:);
    el   = pm.elGrid(:);
    iP50 = find(pm.percentiles == 50, 1);
    iP95 = find(pm.percentiles == 95, 1);
    [p50Max, k50] = max(reshape(vals(:, :, iP50), [], 1));
    [i50, j50]    = ind2sub([numel(az) numel(el)], k50);
    [p95Max, k95] = max(reshape(vals(:, :, iP95), [], 1));
    [i95, j95]    = ind2sub([numel(az) numel(el)], k95);

    % ---- summary --------------------------------------------------------
    summary = struct();
    summary.units                       = 'dBm/MHz (EIRP)';
    summary.band                        = md.band;
    summary.frequencyMHz                = md.frequencyMHz;
    summary.bandwidthMHz                = md.bandwidthMHz;
    summary.environment                 = env;
    summary.bsHeight_m                  = md.bsHeight_m;
    summary.cellRadius_m                = md.cellRadius_m;
    summary.powerTier                   = tier;
    summary.powerBasis                  = md.powerBasis;
    summary.peakGainDbi                 = md.aasGeometry.calculatedAntennaGainDbi;
    summary.numUesPerSector             = md.numUesPerSector;
    summary.numMc                       = in.numMc;
    summary.seed                        = in.seed;
    summary.outputFrame                 = 'panel';
    summary.sectorPeakEirp_dBmPerMHz    = sectorPeak;
    summary.perBeamPeakEirp_dBmPerMHz   = perBeamPeak;
    summary.observedMaxEirp_dBmPerMHz   = observedMax;
    summary.p50MaxEirp_dBmPerMHz        = p50Max;
    summary.p50MaxAzDeg                 = az(i50);
    summary.p50MaxElDeg                 = el(j50);
    summary.p95MaxEirp_dBmPerMHz        = p95Max;
    summary.p95MaxAzDeg                 = az(i95);
    summary.p95MaxElDeg                 = el(j95);
    if isfield(result, 'subband') && ~isempty(result.subband)
        summary.narrowbandSubbandMHz        = in.subbandMHz;
        summary.narrowbandPeak_dBmPerMHz    = result.subband.perSubbandPeak_dBmPerMHz;
    end
    summary.selfCheckStatus             = result.selfCheck.powerSemantics.status;
    summary.repoCommitSha               = md.repoCommitSha;
    summary.matlabVersion               = version;
    summary.createdAtIso                = char(datetime('now', ...
        'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));

    writelines(jsonencode(summary, 'PrettyPrint', true), ...
        fullfile(outDir, 'summary.json'));

    % ---- per-cell percentile table in dBm/MHz ---------------------------
    [AZ, EL] = ndgrid(az, el);
    T = table(AZ(:), EL(:), 'VariableNames', {'az_deg', 'el_deg'});
    for k = 1:numel(pm.percentiles)
        v = vals(:, :, k);
        T.(sprintf('P%g_dBmPerMHz', pm.percentiles(k))) = v(:);
    end
    writetable(T, fullfile(outDir, 'eirp_percentiles_dBmPerMHz.csv'));

    % ---- figure ----------------------------------------------------------
    if in.makePlots
        f = figure('Visible', 'off', 'Units', 'inches', 'Position', [0 0 9 6.5], ...
            'Color', 'w');
        tl = tiledlayout(f, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
        title(tl, sprintf(['2.7 GHz macro %s, %s tier (%.2f dBm/MHz sector peak), ' ...
            '%d snapshots'], env, tier, sectorPeak, in.numMc), 'FontSize', 11);
        subtitle(tl, 'EIRP in dBm/MHz, panel frame. DRAFT//PRE-DECISIONAL', 'FontSize', 9);

        cRange = [sectorPeak - 60, sectorPeak];
        maps = {iP50, 'P50 EIRP'; iP95, 'P95 EIRP'};
        for m = 1:2
            ax = nexttile(tl);
            imagesc(ax, az, el, vals(:, :, maps{m, 1}).');
            set(ax, 'YDir', 'normal'); axis(ax, 'tight');
            colormap(ax, parula); clim(ax, cRange);
            cb = colorbar(ax); cb.Label.String = 'dBm/MHz';
            title(ax, maps{m, 2}); xlabel(ax, 'Azimuth (deg)');
            ylabel(ax, 'Elevation (deg, panel frame)');
        end

        cells = [0 0; 0 10];
        names = {'Az 0, el 0 (panel boresight)', 'Az 0, el +10'};
        for c = 1:2
            ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
            [cdf, edges] = eirp_cdf_at_angle(result.stats, cells(c, 1), cells(c, 2));
            stairs(ax, toMHz(edges(2:end)), cdf, 'LineWidth', 1.4);
            xline(ax, sectorPeak, '--', sprintf('%.2f dBm/MHz', sectorPeak), ...
                'LabelVerticalAlignment', 'bottom');
            xlabel(ax, 'EIRP (dBm/MHz)'); ylabel(ax, 'CDF');
            title(ax, names{c}); xlim(ax, cRange); ylim(ax, [0 1]);
        end
        exportgraphics(f, fullfile(outDir, 'baseline_dBmPerMHz.png'), 'Resolution', 200);
        close(f);
    end

    % ---- console report --------------------------------------------------
    fprintf('2.7 GHz macro baseline (%s, %s tier), %d snapshots, seed %g\n', ...
        env, tier, in.numMc, in.seed);
    fprintf('  Sector peak EIRP:     %.2f dBm/MHz\n', sectorPeak);
    fprintf('  Per-beam peak EIRP:   %.2f dBm/MHz\n', perBeamPeak);
    fprintf('  Observed max EIRP:    %.2f dBm/MHz\n', observedMax);
    fprintf('  P50 map max:          %.2f dBm/MHz at az %g, el %g (panel)\n', ...
        p50Max, az(i50), el(j50));
    fprintf('  P95 map max:          %.2f dBm/MHz at az %g, el %g (panel)\n', ...
        p95Max, az(i95), el(j95));
    if isfield(summary, 'narrowbandPeak_dBmPerMHz')
        fprintf('  Narrowband peak:      %.2f dBm/MHz (%g MHz sub-band)\n', ...
            summary.narrowbandPeak_dBmPerMHz, in.subbandMHz);
    end
    fprintf('  Self-check:           %s\n', summary.selfCheckStatus);
    fprintf('  Outputs:              %s\n', outDir);
end
