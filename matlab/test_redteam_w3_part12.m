function results = test_redteam_w3_part12()
%TEST_REDTEAM_W3_PART12 Checks for red team wave 3, part 12 (RT-1201 to RT-1213).
%   Findings: reviews/red-team/2026-12-31-part-12.md. Every EIRP plot is in
%   dBm per 1 MHz (owner decision, 2026-12-31): the values change with the
%   label. 100 MHz is -20 dB, 200 MHz is -23.01 dB.
    addpath(fileparts(mfilename('fullpath')));
    if ~usejava('jvm')
        results = struct('passed', true, 'skipped', true, 'reason', 'no JVM for graphics');
        return
    end
    old = get(groot, 'defaultFigureVisible'); set(groot, 'defaultFigureVisible', 'off');
    c = onCleanup(@() set(groot, 'defaultFigureVisible', old)); %#ok<NASGU>
    results = runCheckBlocks(mfilename, {@units, @hotCells, @frameLabels, @steps, @stepsExport, ...
        @savedRun, @keys, @staticText});
    close all force
end

function s = str(h)
    s = h.String; if iscell(s), s = strjoin(s(:).', ' / '); end
    s = char(strjoin(string(s), ' / '));
end

function [ax, cb] = axesOf(fig)
    cb = findobj(fig, 'Type', 'colorbar');
    ax = findobj(fig, 'Type', 'axes');
    ax = ax(end);
end

function [x, y, v] = hottest(fig)
% Center and value of the hottest cell, from an image or a surface.
    im = findobj(fig, 'Type', 'image');
    im = im(arrayfun(@(h) isa(ancestor(h, 'axes'), 'matlab.graphics.axis.Axes'), im));
    if ~isempty(im)
        C = im(end).CData; xd = im(end).XData; yd = im(end).YData;
        X = linspace(xd(1), xd(end), size(C, 2)); Y = linspace(yd(1), yd(end), size(C, 1));
    else
        s = findobj(fig, 'Type', 'surface');
        C = s(end).CData(1:end-1, 1:end-1);
        xe = unique(s(end).XData(:)).'; ye = unique(s(end).YData(:)).';
        X = (xe(1:end-1) + xe(2:end)) / 2; Y = (ye(1:end-1) + ye(2:end)) / 2;
    end
    [v, k] = max(C(:)); [i, j] = ind2sub(size(C), k); x = X(j); y = Y(i);
end

function r = units(r)
    az = -20:10:20; el = -10:5:5;
    for W = [100 200]
        p = imtBandSetChannelBandwidth(r23DefaultParams(), W);
        o = runR23AasEirpCdfGrid(p, 'numMc', 5, 'seed', 1, 'azGridDeg', az, 'elGridDeg', el, ...
            'percentiles', [50 95], 'pointingWeightedMap', true);
        off = 10 * log10(W);
        f = plotR23AasEirpCdfGrid(o, 95);
        [~, ~, a] = hottest(f.mean); [~, ~, b] = hottest(f.percentiles.p095);
        [ax, cb] = axesOf(f.mean);
        ok = abs(a - (max(o.stats.mean_dBm(:)) - off)) < 1e-9 && ...
            abs(b - (max(max(o.percentileMaps.values(:, :, 2))) - off)) < 1e-9;
        % The sector EIRP is 58.30 dBm/1 MHz at any channel width.
        r = recordCheck(r, ok && contains(str(cb.Label), 'dBm / 1 MHz') && ...
            contains(str(ax.Title), '58.30 dBm/1 MHz'), ...
            sprintf('RT-1202: EIRP maps are in dBm/1 MHz for a %d MHz channel', W));
        g = plotR23AasPointingHeatmap(o);
        [ax, ~] = axesOf(g);
        w = plotR23AasPointingWeightedMap(o);
        [~, cb] = axesOf(w); [~, ~, v] = hottest(w);
        r = recordCheck(r, contains(str(ax.Title), '58.30 dBm/1 MHz') && ...
            contains(str(cb.Label), 'dBm / 1 MHz') && ...
            abs(v - (max(o.pointingWeightedMap.eirpWeightedDbm(:)) - off)) < 1e-9, ...
            sprintf('RT-1202: so are the pointing titles and the weighted map (%d MHz)', W));
    end
    M = 40 * ones(5, 4); M(4, 2) = 70;
    f = plotImtAasEirpGrid(az, el, M); [~, ~, a] = hottest(f);
    g = plotImtAasEirpGrid(az, el, M, 20); [~, ~, b] = hottest(g);
    r = recordCheck(r, abs(a - 50) < 1e-9 && abs(b - (70 - 10*log10(20))) < 1e-9, ...
        'RT-1202: plotImtAasEirpGrid takes the channel width');
    cuts = imtAasPatternCuts(-60:60, -30:10, imtAasEirpGrid(-60:60, -30:10, 0, -9, 78.3, imtAasDefaultParams()), 0, -9);
    f = plotImtAasPatternCuts(cuts); ax = axesOf(f.horizontal); l = findobj(ax, 'Type', 'line');
    r = recordCheck(r, abs(max([l.YData]) - max([max(cuts.horizontalCutAtSteerElDbm) - 20, ax.YLim])) < 1 && ...
        contains(str(ax.YLabel), 'dBm/1 MHz'), 'RT-1202: pattern cuts are in dBm/1 MHz');
    cuts = imtAasPatternCuts(-60:60, -30:10, zeros(121, 41) + 80, 0, -9, 200);
    f = plotImtAasPatternCuts(cuts); l = findobj(axesOf(f.vertical), 'Type', 'line');
    m = arrayfun(@(h) h.YData(1), l(arrayfun(@(h) numel(h.YData) == 41, l)));
    r = recordCheck(r, abs(m - (80 - 10*log10(200))) < 1e-9, 'RT-1202: pattern cuts use the channel width');
    c = struct('angleDeg', 1:3, 'actualDbm', [60 70 65], 'referenceDbm', [60 70 65], 'errorDb', [0 0 0], ...
        'maxAbsErrorDb', 0, 'rmsErrorDb', 0, 'bandwidthMHz', 200, 'pass', true);
    f = plotImtAasReferenceComparison(c); l = findobj(f, 'Type', 'line');
    m = max(arrayfun(@(h) max(h.YData), l(arrayfun(@(h) numel(h.YData) == 3, l))));
    p = [tempname '.png']; d = onCleanup(@() delete(p)); %#ok<NASGU>
    o = run_single_sector_eirp_demo(struct('gridPoints', struct('azGridDeg', 0:10:20, 'elGridDeg', -10:5:0), ...
        'numSnapshots', 3, 'verbose', false, 'savePlot', true, 'show', true, 'plotPath', p));
    [~, ~, v] = hottest(gcf);
    r = recordCheck(r, abs(m - (70 - 10*log10(200))) < 1e-9 && ...
        abs(v - (max(max(o.cdfOut.percentileEirpDbm(:, :, o.cdfOut.percentiles == 95))) - 20)) < 1e-9, ...
        'RT-1202: the comparison plot and the demo plot are in dBm/1 MHz');
    close all force
end

function r = hotCells(r)
    G = {-60:10:60, -20:5:10, 11, 3; [-60 -20 -10 0 10 20 60], [-20 -5 0 10], 5, 2};
    for g = 1:2
        [az, el, i, j] = G{g, :};
        M = 40 * ones(numel(az), numel(el)); M(i, j) = 70;
        mp = struct('azGrid', az, 'elGrid', el, 'percentiles', 50, 'values', M);
        o = struct('metadata', struct('environment', 'urban', 'peakGainDbi', 32.2));
        o.stats = struct('azGrid', az, 'elGrid', el, 'mean_dBm', M, 'numMc', 1, 'numBeams', 1, 'sectorEirpDbm', 78.3);
        o.percentileMaps = mp; o.gainPercentileMaps = mp;
        o.pointing = struct('azGrid', az, 'elGrid', el, 'azimuthDegGrid', M, 'elevationDegGrid', M);
        o.pointingHistogram = struct('azCenters', az, 'elCenters', el, 'counts', M, 'pmf', M / sum(M(:)), ...
            'azMarginalCounts', sum(M, 2), 'elMarginalCounts', sum(M, 1));
        o.pointingWeightedMap = struct('azGrid', az, 'elGrid', el, 'eirpWeightedDbm', M, ...
            'gainWeightedDbi', M, 'frame', 'global');
        s = struct('azGridDeg', az, 'elGridDeg', el, 'aggregateEirpDbm', M, 'maxEnvelopeEirpDbm', M, ...
            'numBeams', 1, 'perBeamEirpDbm', M);
        a = plotR23AasEirpCdfGrid(o, 50); b = plotR23AasGainHeatmap(o, 50);
        p = plotR23AasPointingHeatmap(o, 'both'); h = plotR23AasPointingHistogram(o);
        q = plotImtAasSectorEirpGrid(s);
        F = {a.mean, a.percentiles.p050, b.percentiles.p050, p.azimuth, p.elevation, h.joint, ...
            plotR23AasPointingWeightedMap(o), plotImtAasEirpGrid(az, el, M), q.aggregate, q.envelope, q.perBeam{1}};
        want = [50 50 70 70 70 NaN 50 50 50 50 50];            % EIRP less 20 dB; gain and angle unchanged
        bad = 0;
        for k = 1:numel(F)
            [x, y, v] = hottest(F{k}); ax = axesOf(F{k});
            bad = bad + (isfinite(want(k)) && abs(v - want(k)) > 1e-9);
            inCell = abs(x - el(j)) < 3 && abs(y - az(i)) < 1e-6 || abs(x - el(j)) < 1e-6 && abs(y - az(i)) < 1e-6;
            bad = bad + ~(inCell && strcmp(ax.YDir, 'normal') && strcmp(ax.XDir, 'normal') && ...
                contains(lower(str(ax.XLabel)), 'elevation') && contains(lower(str(ax.YLabel)), 'azimuth'));
        end
        r = recordCheck(r, bad == 0, sprintf('RT-1206, RT-1207: hot cell in the right place, grid %d (%d of %d wrong)', g, bad, numel(F)));
        close all force
    end
    f = figure; imtAasDrawMap(axes(f), -20:10:20, -10:5:10, double((1:5).' == 2 & (1:5) == 4));
    [x, y] = hottest(f);
    r = recordCheck(r, x == 10 && y == -5, 'RT-1210: the map helper centers cells on their angles');
end

function r = frameLabels(r)
    a = {'numMc', 4, 'seed', 1, 'azGridDeg', -20:10:20, 'elGridDeg', -10:5:5, 'percentiles', 95, 'outputDomain', 'both'};
    for fr = {'panel', 'global'}
        o = runR23AasEirpCdfGrid(a{:}, 'outputFrame', fr{1});
        f = plotR23AasEirpCdfGrid(o, 95); g = plotR23AasGainHeatmap(o, 95);
        F = {f.mean, f.percentiles.p095, g.percentiles.p095, plotR23AasPointingHeatmap(o)};
        ok = true;
        for k = 1:numel(F)
            ax = axesOf(F{k}); t = str(ax.XLabel);
            if strcmp(fr{1}, 'panel')
                % 6 deg downtilt: the horizon is at +6 deg in the panel frame.
                ok = ok && contains(t, '0 = panel boresight') && contains(t, 'horizon at +6');
            else
                ok = ok && contains(t, '0 = horizon');
            end
        end
        r = recordCheck(r, ok, ['RT-1201: elevation axes name the ' fr{1} ' frame']);
    end
    close all force
end

function r = steps(r)
    addpath(fileparts(fileparts(mfilename('fullpath'))));
    g = {'numMc', 2, 'azGridDeg', -180:2:180, 'elGridDeg', -90:90, 'percentiles', 50};
    c = {{}, {'band', '2p7ghz', 'outputFrame', 'panel'}, {'aasGeometryPreset', 'ctia_7ghz_1x6'}};
    want = [58.30 65 70.80] - 10*log10(3);
    ok = true;
    for k = 1:numel(c)
        o = runR23AasEirpCdfGrid(g{:}, c{k}{:});
        evalc('plot_eirp_heatmap_steps(struct(''result'', o, ''outFile'', ''''))');
        t = findall(gcf, 'Type', 'textboxshape'); s = '';
        for i = 1:numel(t), s = [s ' ' str(t(i))]; end %#ok<AGROW>
        cb = findobj(gcf, 'Type', 'colorbar'); l = arrayfun(@(h) str(h.Label), cb, 'UniformOutput', false);
        % Markers must be on the beams: panel 2, value within 1 dB of its peak.
        a = findobj(gcf, 'Type', 'axes'); a = a(end-1); m = findobj(a, 'Type', 'line'); im = findobj(a, 'Type', 'image');
        X = linspace(im.XData(1), im.XData(end), size(im.CData, 2)); Y = linspace(im.YData(1), im.YData(end), size(im.CData, 1));
        ok = ok && interp2(X, Y, im.CData, m(1).XData, m(1).YData) > max(im.CData(:)) - 1;
        ok = ok && contains(s, sprintf('%.1f dBm/1 MHz', want(k))) && sum(contains(l, 'dBm / 1 MHz')) == 3;
        close all force
    end
    f = imtAasFigure('Name', 'x'); a = axes(f);
    ok = ok && isequal(f.Color, [1 1 1]) && max(a.XColor) < 0.5;       % dark text on white
    r = recordCheck(r, ok, 'RT-1204: the steps figure runs, with the power, band, and frame of the result');
end

function r = stepsExport(r)
% '' turns the image off. It used to write the default file instead.
    addpath(fileparts(fileparts(mfilename('fullpath'))));
    o = runR23AasEirpCdfGrid('numMc', 2, 'azGridDeg', -180:2:180, 'elGridDeg', -90:90, 'percentiles', 50);
    d = tempname; mkdir(d); old = cd(d); c = onCleanup(@() cd(old)); %#ok<NASGU>
    n = @() {dir(fullfile(d, '*.png')).name};
    evalc('plot_eirp_heatmap_steps(struct(''result'', o, ''outFile'', ''''))');
    evalc('plot_eirp_heatmap_steps(struct(''result'', o, ''outFile'', ""))');
    r = recordCheck(r, isempty(n()), 'plot_eirp_heatmap_steps: outFile '''' writes no image');
    evalc('plot_eirp_heatmap_steps(struct(''result'', o, ''outFile'', ''mine.png''))');
    r = recordCheck(r, isequal(n(), {'mine.png'}), '  a path writes that file');
    evalc('plot_eirp_heatmap_steps(struct(''result'', o, ''outFile'', []))');
    r = recordCheck(r, isequal(n(), {'eirp_heatmap_steps.png', 'mine.png'}), '  and [] writes the default file');
    close all force
end

function r = savedRun(r)
    f = [tempname '.mat']; c = onCleanup(@() delete(f)); %#ok<NASGU>
    opts = struct('numMc', 3, 'seed', 1, 'azGridDeg', -20:10:20, 'elGridDeg', -10:5:0, ...
        'aasGeometryPreset', 'r23_1x3_default', 'sectorEirpDbm', 90.8);
    result = runR23AasEirpCdfGrid(opts);
    save(f, 'result', 'opts');
    a = imtAasCheckSavedRun(f, opts);
    o2 = opts; o2.sectorEirpDbm = 78.3; [b, why] = imtAasCheckSavedRun(f, o2);
    o3 = rmfield(opts, 'sectorEirpDbm'); d = imtAasCheckSavedRun(f, o3);
    r = recordCheck(r, a && ~b && ~d && contains(why, 'sectorEirpDbm'), ...
        'RT-1205: a saved run with other settings is found');
    save(f, 'result');                          % a file from before the check
    a = imtAasCheckSavedRun(f, opts); b = imtAasCheckSavedRun(f, o2);
    o4 = opts; o4.numMc = 4; d = imtAasCheckSavedRun(f, o4);
    o5 = opts; o5.aasGeometryPreset = 'ctia_7ghz_1x6'; e = imtAasCheckSavedRun(f, o5);
    r = recordCheck(r, a && ~b && ~d && ~e, 'RT-1205: also for a file without the saved options');
    q = r23ScenarioPreset('urban-baseline'); q.sim.numSnapshots = 3; q.sim.azGrid_deg = -20:10:20; q.sim.elGrid_deg = -10:5:0;
    result = runR23AasEirpCdfGrid(struct('params', q)); save(f, 'result');
    s = r23ScenarioPreset('suburban-baseline'); s.sim = q.sim;
    a = imtAasCheckSavedRun(f, struct('params', q)); b = imtAasCheckSavedRun(f, struct('params', s));
    [~, why] = imtAasCheckSavedRun(f, struct('seed', 1));
    r = recordCheck(r, a && ~b && contains(why, 'numMc'), 'RT-1205: it compares nested params, and names what it can''t check');
end

function r = keys(r)
    p = [0.1 0.4 95 99.5 99.9 99.99];
    o = runR23AasEirpCdfGrid('numMc', 3, 'azGridDeg', -10:10:10, 'elGridDeg', -10:5:0, ...
        'percentiles', p, 'outputDomain', 'both');
    f = plotR23AasEirpCdfGrid(o, p); g = plotR23AasGainHeatmap(o, p);
    r = recordCheck(r, isequal(sort(fieldnames(f.percentiles)), sort(fieldnames(g.percentiles))) && ...
        all(isfield(f.percentiles, {'p000_1', 'p000_4', 'p095', 'p099_5', 'p099_9', 'p099_99'})), ...
        'RT-1212: every percentile has its own figure');
end

function r = staticText(r)
    root = fileparts(fileparts(mfilename('fullpath')));
    d = [dir(fullfile(root, 'matlab', '*.m')); dir(fullfile(root, '*.m')); dir(fullfile(root, 'examples', '*.m'))];
    d = d(~startsWith({d.name}, 'test_'));
    bad = '';
    for k = 1:numel(d)
        L = splitlines(string(fileread(fullfile(d(k).folder, d(k).name))));
        L = L(~startsWith(strtrim(L), "%"));
        lab = contains(L, ["label(", "title(", "cbl ", "cbLabel", "Label.String"]) & contains(L, 'EIRP');
        hit = (lab & contains(L, 'dBm') | contains(L, "'EIRP [dBm")) & ~contains(L, "1 MHz");
        if any(hit), bad = [bad ' ' d(k).name]; end %#ok<AGROW>
    end
    r = recordCheck(r, isempty(bad), ['RT-1202: no plot label has another EIRP unit.' bad]);
    ok = true;
    for n = {'init_run_imt_matlab_rev4.m', 'init_run_itm_matlab_rev1.m', 'init_run_itm_matlab_rev3.m'}
        t = fileread(fullfile(root, n{1}));
        t = strjoin(cellstr(regexprep(splitlines(string(t)), '^\s*%.*', '')), newline);
        ok = ok && contains(t, 'imtAasCheckSavedRun(') && ~contains(t, 'surf(') && ~contains(t, 'ITU_heatmap');
    end
    r = recordCheck(r, ok, 'RT-1205, RT-1210: entry scripts check the saved run and use the map helper');
    bad = '';
    for n = {'runAasBeamDrivenEirp', 'runAasEirpGridExample', 'runAasEirpValidationExport', ...
            'runAasUeDrivenSectorEirpGrid', 'runR23AasEirpCdfGridExample', 'runR23AasMorphologyHeatmaps'}
        if ~contains(fileread(fullfile(root, 'examples', [n{1} '.m'])), ["addpath('matlab', 'examples'); " + n{1}]), bad = [bad ' ' n{1}]; end %#ok<AGROW>
    end
    r = recordCheck(r, isempty(bad), ['RT-1211: the example help sets the path.' bad]);
    p = {'x=''C:\Users\me\a'';', 'x=''/Users/me/a'';', 'x=''/home/me/a'';', 'x=''D:\work\a'';', ...
         'x=''\\srv\share\a'';', 'x=''/Volumes/d/a'';'};
    ok = all(cellfun(@imt_has_machine_path, p)) && ~imt_has_machine_path('x=fullfile(root,''matlab'');');
    r = recordCheck(r, ok, 'RT-1213: the path check finds paths from any computer');
end
