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

    % ---- write the Python data module ---------------------------------------------
    enc = @(M) sprintf('%02X', min(255, max(0, round((M(:)' + 20) * 2))));
    encD = @(M) sprintf('%02X', min(255, max(0, round(M(:)' * 20))));
    num = @(v) strtrim(sprintf('%.1f ', v));
    pyList = @(v) ['[' strjoin(compose('%g', v(:)'), ',') ']'];
    outDir = fileparts(outFile);
    if ~isempty(outDir) && ~isfolder(outDir), mkdir(outDir); end
    fid = fopen(outFile, 'w');
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, '"""Data for make_graphics.py. Generated by examples/exportBand2p7GraphicsData.m.\n\n');
    fprintf(fid, 'Rev 34 settings, rural tier, urban macro, seed 34, 3 x 2 degree grid, dBm/MHz.\n"""\n');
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
    fprintf('Wrote %s\n', outFile);
end
