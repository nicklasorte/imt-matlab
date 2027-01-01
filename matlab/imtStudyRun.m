function out = imtStudyRun(opts)
%IMTSTUDYRUN Run one study workbook and save the results.
%
%   OUT = imtStudyRun('workbook', FILE, 'rev_number', N, 'folder', FOLDER)
%
%   Name-value options:
%       workbook         the input workbook (see imtStudyInputs)
%       rev_number       the results go in FOLDER/runs/Rev<N>
%       folder           the study folder
%       check_only       true: check the workbook, print the job, and stop
%       code_version     commit of this code, for the record. Default: what
%                        the runner finds with Git, or 'unknown'
%
%   Files in the Rev folder:
%       result.mat                     RESULT and OPTS of runR23AasEirpCdfGrid.
%                                      EIRP is in dBm per 100 MHz channel
%       eirp_percentiles_dBm_per_MHz.csv   one row per direction
%       eirp_heatmaps.png              50th and 95th percentile, dBm/1 MHz
%       summary.csv                    the main results, in dBm/MHz
%       the workbook, and record.json  written last, with the inputs
%
%   A Rev folder with a record is finished: the same inputs and code version
%   return it (OUT.reused is true), and others are an error
%   (imtStudy:revInUse). A Rev folder with no record is run again.
%
%   OUT has .job (table), .summary (table), .compare (table: the Expected
%   sheet against this run), .files (struct), and .reused.
%
%   See also: imtStudyReadWorkbook, runR23AasEirpCdfGrid.

    arguments (Input)
        opts.workbook {mustBeTextScalar, mustBeFile}
        opts.rev_number (1,1) {mustBeNumeric, mustBeInteger, mustBePositive}
        opts.folder {mustBeTextScalar, mustBeFolder}
        opts.check_only (1,1) {mustBeNumericOrLogical} = false
        opts.code_version {mustBeTextScalar} = ''
    end
    [in, expected] = imtStudyReadWorkbook(opts.workbook);

    % ---- the options of the runner ---------------------------------------
    o = struct('band', imtBandName(in.band), 'powerTier', in.power_tier, 'environment', in.environment, ...
        'numMc', in.num_draws, 'seed', in.seed, 'numUesPerSector', in.ues_per_sector, 'outputFrame', in.output_frame, ...
        'azGridDeg', -180:in.az_step_deg:180, 'elGridDeg', -90:in.el_step_deg:90, ...
        'binEdgesDbm', -100:in.bin_width_db:120, 'percentiles', imtStudyPercentiles(), ...
        'computePointingHistogram', true, 'outputDomain', 'both', 'gainBinEdgesDbi', -150:in.bin_width_db:40);
    if ~isempty(in.narrowband_mhz), o.subband = struct('subbandMHz', in.narrowband_mhz); end

    % ---- the job: a one-draw run on a small grid resolves every value -----
    small = o; small.numMc = 1; small.azGridDeg = [-60 0 60];
    small.elGridDeg = [-10 0]; small.percentiles = 50; %#ok<STRNU> used in evalc
    [~, r1] = evalc('runR23AasEirpCdfGrid(small)'); md = r1.metadata; off = imtAasPer1MHzDb(r1);
    job = {'center_frequency_mhz', md.frequencyMHz; 'channel_mhz', md.bandwidthMHz; 'sector_eirp_dbm_mhz', md.sectorEirpDbm - off; ...
        'beam_eirp_dbm_mhz', md.perBeamPeakEirpDbm - off; 'peak_gain_dbi', md.aasGeometry.calculatedAntennaGainDbi; ...
        'bs_height_m', md.bsHeight_m; 'cell_radius_m', md.cellRadius_m; 'ues_per_sector', in.ues_per_sector; ...
        'num_draws', in.num_draws; 'seed', in.seed; 'directions', numel(o.azGridDeg) * numel(o.elGridDeg); ...
        'histogram_mb', numel(o.azGridDeg) * numel(o.elGridDeg) * (numel(o.binEdgesDbm) + numel(o.gainBinEdgesDbi)) * 4 / 1e6};
    out = struct('job', table(string(job(:, 1)), cell2mat(job(:, 2)), 'VariableNames', {'item', 'value'}), ...
        'summary', [], 'compare', [], 'files', struct(), 'reused', false);
    fprintf('%s: band %s, %s, %s, %s frame\n', opts.workbook, in.band, in.power_tier, in.environment, in.output_frame);
    disp(out.job)
    if opts.check_only, return, end

    % ---- the Rev folder ----------------------------------------------------
    d = fullfile(opts.folder, 'runs', sprintf('Rev%d', opts.rev_number));
    [~, name, ext] = fileparts(char(opts.workbook)); at = @(f) fullfile(d, f);
    out.files = struct('result', at('result.mat'), 'csv', at('eirp_percentiles_dBm_per_MHz.csv'), ...
        'heatmaps', at('eirp_heatmaps.png'), 'summary', at('summary.csv'), 'workbook', at([name ext]), 'record', at('record.json'));
    now_ = jsondecode(jsonencode(struct('inputs', in, 'code_version', char(opts.code_version))));   % as the record reads back
    if isfile(out.files.record)
        was = jsondecode(fileread(out.files.record));
        if ~isequaln(was.inputs, now_.inputs) || ~strcmp(was.code_version, now_.code_version)
            f = fieldnames(now_.inputs); f = f(~cellfun(@(k) isfield(was.inputs, k) && isequaln(was.inputs.(k), now_.inputs.(k)), f));
            if ~strcmp(was.code_version, now_.code_version), f{end+1} = 'code_version'; end
            error('imtStudy:revInUse', ['%s holds a finished run with another value for: %s. ' ...
                'Use another Rev number, or delete that folder.'], d, strjoin(f, ', '));
        end
        fprintf('Rev%d is finished, so it isn''t run again.\n', opts.rev_number);
        s = load(out.files.result, 'result'); result = s.result; out.reused = true;
    else
        if ~isfolder(d), mkdir(d); end
        % 0.01 and 99.99 are kept to match the study. The warning about them
        % isn't useful here: neither goes in the CSV file or the summary.
        w = warning('off', 'eirp_percentile_maps:tailPercentile'); restore = onCleanup(@() warning(w));
        result = runR23AasEirpCdfGrid(o);
        clear restore
        if ~strcmp(opts.code_version, ''), result.metadata.repoCommitSha = char(opts.code_version); end
        checkRun(result, in);
    end
    [out.summary, maps] = summarize(result, in);
    out.compare = compareWith(expected, out.summary);

    if ~out.reused
        opts_ = o; part = [out.files.result '.part']; saveRun(part, result, opts_); movefile(part, out.files.result, 'f');
        writeCsv(out.files.csv, maps, in.csv_percentiles);
        drawMaps(out.files.heatmaps, maps, result, in);
        writetable(out.summary, out.files.summary);
        copyfile(opts.workbook, out.files.workbook, 'f');
        now_.finished = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')); now_.matlab = version; now_.computer = computer;
        fid = fopen(out.files.record, 'w'); fwrite(fid, jsonencode(now_, 'PrettyPrint', true)); fclose(fid);
    end
    disp(table(string(out.summary.Properties.VariableNames).', string(table2cell(out.summary)).', 'VariableNames', {'result', 'value'}))
    if ~isempty(out.compare)
        disp(out.compare)
        if all(out.compare.ok)
            fprintf('Every result matches the study.\n');
        else
            fprintf('%d result(s) don''t match the study. That''s expected only if you changed an input.\n', nnz(~out.compare.ok));
        end
    end
    fprintf('Results: %s\n', d);
end

function saveRun(file, result, opts)
    save(file, 'result', 'opts', '-v7.3');
end

function checkRun(r, in)
% A run that fails one of these isn't saved.
    n = sum(r.stats.counts, 3);
    ok = [strcmp(r.selfCheck.powerSemantics.status, 'pass'), all(n(:) == in.num_draws), ...
        max(r.stats.max_dBm(:)) <= r.metadata.sectorEirpDbm + 1e-6];
    if ~all(ok)
        error('imtStudy:badRun', 'The run failed a check (power self-check %d, draws in each cell %d, maximum EIRP %d).', ok);
    end
end

function [T, maps] = summarize(r, in)
    off = imtAasPer1MHzDb(r); pm = r.percentileMaps;
    maps = struct('az', pm.azGrid(:), 'el', pm.elGrid(:), 'p', pm.percentiles, 'v', pm.values - off);
    at = @(p) maps.v(:, :, abs(maps.p - p) < 1e-9);
    top = @(p) max(at(p), [], 'all');
    [~, k] = max(at(50), [], 'all', 'linear'); [i, j] = ind2sub([numel(maps.az) numel(maps.el)], k);
    T = table(string(in.band), r.metadata.frequencyMHz, in.num_draws, in.seed, r.metadata.sectorEirpDbm - off, ...
        max(r.stats.max_dBm(:)) - off, top(50), abs(maps.az(i)), maps.el(j), top(95), top(99), ...
        max(r.gainPercentileMaps.values(:, :, abs(r.gainPercentileMaps.percentiles - 50) < 1e-9), [], 'all'), ...
        'VariableNames', {'band', 'frequency_mhz', 'num_draws', 'seed', 'sector_eirp', 'max_eirp', 'p50_max_eirp', ...
        'p50_max_abs_az_deg', 'p50_max_el_deg', 'p95_max_eirp', 'p99_max_eirp', 'p50_max_gain_dbi'});
    if isfield(r, 'subband') && ~isempty(r.subband)
        T.narrowband_peak_eirp = r.subband.perSubbandPeak_dBmPerMHz;
    end
end

function C = compareWith(E, T)
    C = table();
    if isempty(E), return, end
    C = E; C.this_run = NaN(height(E), 1);
    for k = 1:height(E)
        if ismember(E.quantity(k), T.Properties.VariableNames) && isnumeric(T.(E.quantity(k))), C.this_run(k) = T.(E.quantity(k)); end
    end
    C.ok = abs(C.this_run - C.value) <= C.tolerance + 1e-9;
end

function writeCsv(file, m, p)
    [A, L] = ndgrid(m.az, m.el); T = table(A(:), L(:), 'VariableNames', {'az_deg', 'el_deg'});
    for q = p
        T.(replace(sprintf('P%g_dBm_per_MHz', q), '.', 'p')) = reshape(round(m.v(:, :, abs(m.p - q) < 1e-9), 4), [], 1);
    end
    writetable(T, file);
end

function drawMaps(file, m, r, in)
    f = imtAasFigure('Visible', 'off', 'Units', 'inches', 'Position', [0 0 10 4.2]); c = onCleanup(@() close(f));
    tl = tiledlayout(f, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact'); top = r.metadata.sectorEirpDbm - imtAasPer1MHzDb(r);
    title(tl, sprintf('%s GHz %s, %.2f dBm/1 MHz sector EIRP, %d draws. DRAFT//PRE-DECISIONAL', ...
        erase(in.band, 'ghz'), in.environment, top, in.num_draws), 'FontSize', 11);
    zero = extractAfter(imtAasElevationLabel(r), '(');   % too long for the axis, so it goes under the title
    subtitle(tl, ['Elevation ' extractBefore(zero, strlength(zero))], 'FontSize', 10);
    for p = [50 95]
        ax = nexttile(tl); imtAasDrawMap(ax, m.az, m.el, m.v(:, :, m.p == p).'); clim(ax, [top-60 top]); colormap(ax, parula);
        cb = colorbar(ax); cb.Label.String = 'EIRP [dBm / 1 MHz]'; title(ax, sprintf('%dth percentile', p));
        xlabel(ax, 'Azimuth [deg]'); ylabel(ax, 'Elevation [deg]');
    end
    exportgraphics(f, file, 'Resolution', 200);
end
