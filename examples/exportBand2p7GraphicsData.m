function exportBand2p7GraphicsData(outFile)
%EXPORTBAND2P7GRAPHICSDATA Write the data behind the 10 example graphics.
%
%   exportBand2p7GraphicsData() writes graphics_data.py next to the Python
%   figure script (docs/figures/2p7ghz_graphics/). The Python script
%   make_graphics.py reads that file and draws the 10 example graphics for
%   docs/2p7GHz_Working_Paper_Graphics_Ideas.md.
%
%   exportBand2p7GraphicsData(OUTFILE) writes to OUTFILE instead.
%
%   Every number is produced by repo code at the rev 34 settings: band
%   '2p7ghz', rural tier (65 dBm/MHz), urban macro, 3 UEs per sector, 2,000
%   snapshots, seed 34. The runs use a reduced 3 x 2 degree grid
%   (azimuth -90:3:90, elevation -30:2:30), so the export takes seconds.
%   Percentile maps are stored in dBm/MHz as hexadecimal pairs: each pair is
%   round((value + 20) * 2), column-major (azimuth varies fastest).
%
%   Data blocks (names match make_graphics.py):
%       P50PANEL, P50GLOBAL   50th-percentile maps, panel and global frame
%       SM10, SM100, SM500    50th-percentile maps after 10, 100, 500
%                             snapshots, subsampled to 6 x 4 degrees
%       CONV_N/MAX/MEAN       change in the 50th-percentile map between
%                             successive checkpoints (dB)
%       AZ_COUNTS, EL_COUNTS  steering-angle histograms (6,000 beams)
%       CDF_Q                 EIRP quantiles (5th to 95th, 5% steps) at
%                             three cells, dBm/MHz
%       S1BAND, S1DIFF        one snapshot with three fixed UEs: band-
%                             integrated map and narrowband-minus-band gap
%       EL_DB, AF_DB, CMP_DB  vertical cut at azimuth 0, steered to -2 deg
%       DELTA_RUN_DB          out.subband.deltaVsBandIntegrated_dB
%
%   Data blocks for ideas 11-20 (6 x 4 degree maps are subsampled):
%       SMP05, SMP95, SMP99   5th, 95th, 99th percentile maps, 6 x 4 deg
%       CUTEL, CUTAZ          percentile cuts: elevation at azimuth 0 and
%                             45 deg; azimuth at elevation 0 (dBm/MHz)
%       EXC55                 probability EIRP > 55 dBm/MHz, 6 x 4 deg,
%                             hex pairs of round(p * 250)
%       MEANDIFF              linear-power mean minus median (dB), 6 x 4
%                             deg, hex pairs of round(dB * 20)
%       EL10_URB, EL10_SUB    steering elevation counts, 1 deg bins from
%                             -10 to 0, urban and suburban
%       SNAP1..SNAP3          band-integrated maps of three snapshots
%       PEAK_EDGES, PEAK_COUNTS  per-snapshot grid peak of the aggregate
%                             EIRP (dBm/MHz), 2,000 snapshots
%       GPROF                 global frame: max over azimuth of the 50th
%                             and 95th percentile, per elevation
%       UECUT                 azimuth cut at elevation 0 of the 50th and
%                             95th percentile for 1, 3, and 6 UEs
%
%   See also runR23AasEirpCdfGrid, eirp_cdf_at_angle,
%   imtAasSectorEirpGridFromBeams.

    if nargin < 1 || isempty(outFile)
        here = fileparts(mfilename('fullpath'));
        outFile = fullfile(here, '..', 'docs', 'figures', '2p7ghz_graphics', 'graphics_data.py');
    end
    azg = -90:3:90;
    elg = -30:2:30;
    cellsAzEl = [0 0; 45 0; 0 30];

    base = struct('band', '2p7ghz', 'powerTier', 'rural', 'environment', 'urban', ...
        'seed', 34, 'azGridDeg', azg, 'elGridDeg', elg, ...
        'binEdgesDbm', -100:0.1:120, 'percentiles', [5 50 95 99], ...
        'computePointingHistogram', true, 'subband', struct('subbandMHz', 1));
    bwOff = 20;                                   % 10*log10(100 MHz)

    % ---- panel and global runs, 2,000 snapshots ---------------------------
    o = base; o.numMc = 2000; o.outputFrame = 'panel';
    rp = runR23AasEirpCdfGrid(o);
    o.outputFrame = 'global';
    rg = runR23AasEirpCdfGrid(o);
    p50 = @(r) r.percentileMaps.values(:, :, find(r.percentileMaps.percentiles == 50, 1)) - bwOff;
    assert(strcmp(rp.selfCheck.powerSemantics.status, 'pass'));

    % ---- convergence checkpoints -------------------------------------------
    ns = [10 20 50 100 200 500 1000 2000];
    maps = cell(size(ns));
    o = base; o.outputFrame = 'panel';
    for i = 1:numel(ns)
        o.numMc = ns(i);
        maps{i} = p50(runR23AasEirpCdfGrid(o));
    end
    cMax = zeros(1, numel(ns) - 1);
    cMean = cMax;
    for i = 2:numel(ns)
        d = abs(maps{i} - maps{i - 1});
        cMax(i - 1) = max(d(:));
        cMean(i - 1) = mean(d(:));
    end
    pick = @(n) maps{ns == n}(1:2:end, 1:2:end);  % 6 x 4 degree subsample

    % ---- steering-angle histograms -------------------------------------------
    ph = rp.pointingHistogram;
    lowBins = ph.elEdges(1:end - 1) >= -10 & ph.elEdges(1:end - 1) < -2;
    azCounts = ph.azMarginalCounts(:)';
    elCounts = ph.elMarginalCounts(lowBins);
    assert(sum(azCounts) == 6000 && sum(elCounts(:)) == 6000);

    % ---- EIRP quantiles at three cells -----------------------------------------
    q = zeros(size(cellsAzEl, 1), 19);
    for c = 1:size(cellsAzEl, 1)
        [cdf, ed] = eirp_cdf_at_angle(rp.stats, cellsAzEl(c, 1), cellsAzEl(c, 2));
        for k = 1:19
            i = find(cdf >= (5 * k) / 100, 1, 'first');
            q(c, k) = ed(i + 1) - bwOff;
        end
    end

    % ---- one snapshot, three fixed UEs (the working paper's Figure 3) ----------
    pp = rp.params; pp.observationFrame = 'panel';
    beams = struct('steerAzDeg', [-35 8 44], ...
        'steerElDeg', [-10 -7.0309732991517571 -2.7871991532521618]);
    o1 = imtAasSectorEirpGridFromBeams(azg, elg, beams, pp, struct('splitSectorPower', true));
    o2 = imtAasSectorEirpGridFromBeams(azg, elg, beams, pp, struct('splitSectorPower', false));
    s1Band = o1.aggregateEirpDbm - bwOff;
    s1Diff = (o2.maxEnvelopeEirpDbm - bwOff) - s1Band;

    % ---- vertical pattern cut ---------------------------------------------------
    pg = rp.params; pg.observationFrame = 'global';
    tilt = pg.mechanicalDowntiltDeg;
    elCut = -40:0.5:40;
    [sa, se] = imt_aas_mechanical_tilt_transform(0, -2, tilt);
    [A, E] = imt_aas_mechanical_tilt_transform(zeros(size(elCut)), elCut, tilt);
    elDb = imtAasElementPattern(A(:), E(:), pg);
    afDb = imtAasArrayFactor(A(:), E(:), sa, se, pg);
    cmpDb = squeeze(imtAasCompositeGain(0, elCut, 0, -2, pg));
    assert(max(abs(elDb(:) + afDb(:) - cmpDb(:))) < 1e-9);

    % ---- ideas 11-20 ----------------------------------------------------------
    pctMap = @(r, pc) r.percentileMaps.values(:, :, find(r.percentileMaps.percentiles == pc, 1)) - bwOff;
    sub = @(M) M(1:2:end, 1:2:end);
    p05 = pctMap(rp, 5); p95 = pctMap(rp, 95); p99 = pctMap(rp, 99); p50m = p50(rp);
    iAz0 = find(azg == 0); iAz45 = find(azg == 45); iEl0 = find(elg == 0);
    cutEl = {p05(iAz0, :), p50m(iAz0, :), p95(iAz0, :), p05(iAz45, :), p50m(iAz45, :), p95(iAz45, :)};
    cutAz = {p50m(:, iEl0)', p95(:, iEl0)'};
    em = eirp_exceedance_maps(rp.stats, 55 + bwOff);
    exc55 = em.prob(:, :, 1);
    meanDb = 10 * log10(rp.stats.sum_lin_mW / double(rp.stats.numMc)) - bwOff;
    meanDiff = meanDb - p50m;
    el10 = @(r) r.pointingHistogram.elMarginalCounts( ...
        r.pointingHistogram.elEdges(1:end - 1) >= -10 & r.pointingHistogram.elEdges(1:end - 1) < 0);
    o = base; o.numMc = 2000; o.outputFrame = 'panel'; o.environment = 'suburban';
    rs = runR23AasEirpCdfGrid(o);
    % three single snapshots and the per-snapshot grid peak
    rng(34);
    snaps = cell(1, 3);
    peaks = zeros(1, 2000);
    for k = 1:2000
        b = imtAasGenerateBeamSet(3, rp.sector);
        g = imtAasSectorEirpGridFromBeams(azg, elg, b, pp, struct('splitSectorPower', true));
        a = g.aggregateEirpDbm - bwOff;
        peaks(k) = max(a(:));
        if k <= 3, snaps{k} = a; end
    end
    peakEdges = 50:0.5:65.5;
    peakCounts = histcounts(peaks, peakEdges);
    assert(max(peaks) <= 65 + 1e-9);
    g95 = pctMap(rg, 95); g50 = p50(rg);
    gProf = {max(g50, [], 1), max(g95, [], 1)};
    ueN = [1 3 6];
    ueCut = cell(2, numel(ueN));
    for i = 1:numel(ueN)
        o = base; o.numMc = 2000; o.outputFrame = 'panel'; o.numUesPerSector = ueN(i);
        ru = runR23AasEirpCdfGrid(o);
        m50 = p50(ru); m95 = pctMap(ru, 95);
        ueCut{1, i} = m50(:, iEl0)'; ueCut{2, i} = m95(:, iEl0)';
    end

    % ---- write the Python data module ---------------------------------------------
    enc = @(M) sprintf('%02X', min(255, max(0, round((M(:)' + 20) * 2))));
    encD = @(M) sprintf('%02X', min(255, max(0, round(M(:)' * 20))));
    num = @(v) strtrim(sprintf('%.1f ', v));
    pyList = @(v) ['[' strjoin(compose('%g', v(:)'), ',') ']'];
    outDir = fileparts(outFile);
    if ~isempty(outDir) && ~isfolder(outDir), mkdir(outDir); end
    [sha, modified] = imtRepoCommit();          % before the tracked file changes
    fid = fopen(outFile, 'w');
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, '"""Data for make_graphics.py. Generated by examples/exportBand2p7GraphicsData.m.\n\n');
    if isempty(sha), sha = 'unknown'; elseif modified, sha = [sha ' plus uncommitted changes']; end
    fprintf(fid, 'Rev 34 settings, rural tier, urban macro, seed 34, 3 x 2 degree grid, dBm per 1 MHz.\n');
    fprintf(fid, 'Code commit: %s\n"""\n', sha);
    fprintf(fid, 'P50PANEL = "%s"\n', enc(p50(rp)));
    fprintf(fid, 'P50GLOBAL = "%s"\n', enc(p50(rg)));
    fprintf(fid, 'SM10 = "%s"\n', enc(pick(10)));
    fprintf(fid, 'SM100 = "%s"\n', enc(pick(100)));
    fprintf(fid, 'SM500 = "%s"\n', enc(pick(500)));
    fprintf(fid, 'CONV_N = %s\n', pyList(ns(2:end)));
    fprintf(fid, 'CONV_MAX = %s\n', pyList(round(cMax, 2)));
    fprintf(fid, 'CONV_MEAN = %s\n', pyList(round(cMean, 3)));
    fprintf(fid, 'AZ_COUNTS = %s\n', pyList(azCounts));
    fprintf(fid, 'EL_COUNTS = %s\n', pyList(elCounts));
    fprintf(fid, 'CDF_Q = {"A": [%s], "B": [%s], "C": [%s]}\n', ...
        strjoin(strsplit(num(q(1, :))), ', '), strjoin(strsplit(num(q(2, :))), ', '), ...
        strjoin(strsplit(num(q(3, :))), ', '));
    fprintf(fid, 'S1BAND = "%s"\n', enc(s1Band));
    fprintf(fid, 'S1DIFF = "%s"\n', encD(s1Diff));
    fprintf(fid, 'EL_DB = "%s"\n', num(elDb));
    fprintf(fid, 'AF_DB = "%s"\n', num(afDb));
    fprintf(fid, 'CMP_DB = "%s"\n', num(cmpDb));
    fprintf(fid, 'DELTA_RUN_DB = %.4f\n', rp.subband.deltaVsBandIntegrated_dB);
    lst = @(v) ['[' strjoin(compose('%.1f', v(:)'), ',') ']'];
    fprintf(fid, 'SMP05 = "%s"\n', enc(sub(p05)));
    fprintf(fid, 'SMP95 = "%s"\n', enc(sub(p95)));
    fprintf(fid, 'SMP99 = "%s"\n', enc(sub(p99)));
    fprintf(fid, 'CUTEL = {"0": {"p5": %s, "p50": %s, "p95": %s}, "45": {"p5": %s, "p50": %s, "p95": %s}}\n', ...
        lst(cutEl{1}), lst(cutEl{2}), lst(cutEl{3}), lst(cutEl{4}), lst(cutEl{5}), lst(cutEl{6}));
    fprintf(fid, 'CUTAZ = {"p50": %s, "p95": %s}\n', lst(cutAz{1}), lst(cutAz{2}));
    fprintf(fid, 'EXC55 = "%s"\n', sprintf('%02X', round(sub(exc55) * 250)));
    fprintf(fid, 'MEANDIFF = "%s"\n', encD(sub(meanDiff)));
    fprintf(fid, 'EL10_URB = %s\n', pyList(el10(rp)));
    fprintf(fid, 'EL10_SUB = %s\n', pyList(el10(rs)));
    for k = 1:3, fprintf(fid, 'SNAP%d = "%s"\n', k, enc(sub(snaps{k}))); end
    fprintf(fid, 'PEAK_EDGES = %s\n', pyList(peakEdges));
    fprintf(fid, 'PEAK_COUNTS = %s\n', pyList(peakCounts));
    fprintf(fid, 'GPROF = {"p50": %s, "p95": %s}\n', lst(gProf{1}), lst(gProf{2}));
    fprintf(fid, 'UECUT = {%s}\n', strjoin(arrayfun(@(i) sprintf('"%d": {"p50": %s, "p95": %s}', ...
        ueN(i), lst(ueCut{1, i}), lst(ueCut{2, i})), 1:numel(ueN), 'UniformOutput', false), ', '));
    fprintf('Wrote %s\n', outFile);
end
