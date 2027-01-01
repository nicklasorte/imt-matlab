function results = test_imt_study()
%TEST_IMT_STUDY The workbook study: read, check, run, reuse, and the files in recreate_study.
%
%   RESULTS = test_imt_study()
%
%   See also: imtStudyInputs, imtStudyReadWorkbook, imtStudyMakeWorkbook, imtStudyRun.

    results = runCheckBlocks(mfilename, {@roundTrip, @badCells, @smallRun, @sendFolder});
end

function v = values()
    v = struct('band', '2.7ghz', 'power_tier', 'rural', 'environment', 'urban', 'num_draws', 4, 'seed', 34, ...
        'ues_per_sector', 3, 'output_frame', 'panel', 'az_step_deg', 10, 'el_step_deg', 5, 'bin_width_db', 0.5, ...
        'narrowband_mhz', 1, 'csv_percentiles', [50 95]);
end

function [d, c] = scratch()
    d = tempname; mkdir(d); c = onCleanup(@() rmdir(d, 's'));
end

function r = roundTrip(r)
    [d, c] = scratch(); %#ok<ASGLU>
    f = fullfile(d, 'a.xlsx'); v = values();
    imtStudyMakeWorkbook(f, v, table("max_eirp", 64.94, 0.1, 'VariableNames', {'quantity', 'value', 'tolerance'}));
    [in, want] = imtStudyReadWorkbook(f);
    n = fieldnames(v);
    ok = all(cellfun(@(k) isequal(in.(k), v.(k)), n)) && isequal(sort(n), sort(cellstr(imtStudyInputs().name)));
    r = recordCheck(r, ok, 'A filled workbook reads back with the same values, and has every input');
    r = recordCheck(r, height(want) == 1 && want.value == 64.94 && want.tolerance == 0.1, '  and the expected results');
    v = rmfield(v, {'az_step_deg', 'el_step_deg', 'bin_width_db', 'narrowband_mhz', 'csv_percentiles'});
    f = fullfile(d, 'b.xlsx'); imtStudyMakeWorkbook(f, v); in = imtStudyReadWorkbook(f);
    r = recordCheck(r, in.az_step_deg == 2 && in.el_step_deg == 1 && in.bin_width_db == 0.1 && isempty(in.narrowband_mhz), ...
        'A blank optional input uses its default');
    r = recordCheck(r, strcmp(thrownId(@() imtStudyMakeWorkbook(f, v)), 'imtStudy:fileExists'), 'The maker never replaces a workbook');
end

function r = badCells(r)
% One bad cell at a time; the message names the cell.
    [d, c] = scratch(); %#ok<ASGLU>
    base = fullfile(d, 'base.xlsx'); imtStudyMakeWorkbook(base, values());
    names = string(readcell(base, 'Sheet', 'Run', 'Range', 'A:A'));
    bad = {'num_draws', 'ten', 'isn''t a number'; 'num_draws', 2.5, 'whole number'; 'num_draws', '', 'blank'; ...
        'seed', -1, 'outside'; 'band', '7ghz', 'isn''t one of'; 'power_tier', 'plus3db', 'band'; ...
        'az_step_deg', 7, 'divide'; 'environment', 'rural', 'isn''t one of'; 'csv_percentiles', '50 101', 'outside'; ...
        'csv_percentiles', '50.55', 'percentile'};
    for k = 1:size(bad, 1)
        f = fullfile(d, sprintf('bad%d.xlsx', k)); copyfile(base, f);
        cell_ = sprintf('B%d', find(names == bad{k, 1}));
        writecell(bad(k, 2), f, 'Sheet', 'Run', 'Range', cell_);
        [id, msg] = thrown(@() imtStudyReadWorkbook(f));
        r = recordCheck(r, strcmp(id, 'imtStudy:workbook') && contains(msg, ['Run!' cell_]) && contains(msg, bad{k, 3}), ...
            sprintf('%s = "%s" is an error that names %s', bad{k, 1}, string(bad{k, 2}), cell_));
    end
    f = fullfile(d, 'two.xlsx'); copyfile(base, f);
    writecell({'num_draw'}, f, 'Sheet', 'Run', 'Range', sprintf('A%d', find(names == "num_draws")));
    writecell({'seed', 5}, f, 'Sheet', 'Run', 'Range', sprintf('A%d', numel(names) + 1));
    [~, msg] = thrown(@() imtStudyReadWorkbook(f));
    r = recordCheck(r, contains(msg, '"num_draw" isn''t an input') && contains(msg, 'num_draws') && contains(msg, 'more than once'), ...
        'A misspelled input, the input it leaves out, and a repeated input are in one message');
    f = fullfile(d, 'err.xlsx'); copyfile(base, f);
    row = find(names == "az_step_deg");                            % an optional input, so a blank would be the default
    writecell({'x'}, f, 'Sheet', 'Run', 'Range', sprintf('B%d', row));
    makeErrorCell(f, sprintf('B%d', row));
    [~, msg] = thrown(@() imtStudyReadWorkbook(f));
    r = recordCheck(r, contains(msg, sprintf('Run!B%d', row)) && contains(msg, 'Excel error'), 'An Excel error isn''t read as a blank');
end

function makeErrorCell(f, ref)
% Turn a text cell into an Excel #N/A cell, which writecell can't write.
    t = tempname; unzip(f, t); c = onCleanup(@() rmdir(t, 's'));
    p = fullfile(t, 'xl', 'worksheets', 'sheet1.xml'); x = fileread(p);
    x1 = regexprep(x, ['<c r="' ref '"[^>]*>.*?</c>'], ['<c r="' ref '" t="e"><v>#N/A</v></c>'], 'once');
    assert(~strcmp(x, x1)); fid = fopen(p, 'w'); fwrite(fid, unicode2native(x1, 'UTF-8')); fclose(fid);
    k = dir(t); k = {k(~ismember({k.name}, {'.', '..'})).name};
    zip([f '.zip'], k, t); movefile([f '.zip'], f);
end

function r = smallRun(r)
    [d, c] = scratch(); %#ok<ASGLU>
    f = fullfile(d, 'a.xlsx'); v = values();
    imtStudyMakeWorkbook(f, v, table(["sector_eirp"; "max_eirp"], [65; 10], [1e-6; 0.1], 'VariableNames', {'quantity', 'value', 'tolerance'}));
    go = @(varargin) imtStudyRun('workbook', f, 'rev_number', 7, 'folder', d, 'code_version', 'abc', varargin{:});
    o = quiet(@() go('check_only', true));
    r = recordCheck(r, ~isfolder(fullfile(d, 'runs')) && abs(o.job.value(o.job.item == "sector_eirp_dbm_mhz") - 65) < 1e-9, ...
        'check_only prints the job and writes nothing');
    o = quiet(@() go());
    s = load(o.files.result);
    want = runR23AasEirpCdfGrid('band', '2p7ghz', 'powerTier', 'rural', 'environment', 'urban', 'numMc', 4, 'seed', 34, ...
        'azGridDeg', -180:10:180, 'elGridDeg', -90:5:90, 'binEdgesDbm', -100:0.5:120, 'outputFrame', 'panel', 'percentiles', 50);
    r = recordCheck(r, isequal(s.result.stats.counts, want.stats.counts) && isequal(s.result.stats.max_dBm, want.stats.max_dBm), ...
        'A run gives the same counts as a direct call');
    r = recordCheck(r, strcmp(s.result.metadata.repoCommitSha, 'abc'), '  and records the downloaded code version');
    T = readtable(o.files.csv);
    r = recordCheck(r, height(T) == 37*37 && isequal(T.Properties.VariableNames, {'az_deg', 'el_deg', 'P50_dBm_per_MHz', 'P95_dBm_per_MHz'}) && ...
        max(T.P50_dBm_per_MHz) <= 65, '  and writes the percentiles in dBm/MHz');     % 37 x 37 directions
    r = recordCheck(r, isequal(o.compare.ok, [true; false]), '  and compares each expected result');
    r = recordCheck(r, all(cellfun(@isfile, struct2cell(o.files))), '  and every file that it lists is there');
    was = dir(o.files.result); o2 = quiet(@() go()); now_ = dir(o.files.result);
    r = recordCheck(r, o2.reused && was.datenum == now_.datenum && isequal(o2.summary, o.summary), 'A second start keeps the finished run');
    delete(f); v.num_draws = 5; imtStudyMakeWorkbook(f, v);
    r = recordCheck(r, strcmp(thrownId(@() quiet(@() go())), 'imtStudy:revInUse'), 'Other inputs in the same Rev folder are an error');
    delete(fullfile(d, 'runs', 'Rev7', 'record.json')); o = quiet(@() go());
    r = recordCheck(r, ~o.reused && o.summary.num_draws == 5, 'A Rev folder with no record is run again');
end

function r = sendFolder(r)
% The files that people get.
    root = fileparts(fileparts(mfilename('fullpath'))); s = fullfile(root, 'recreate_study');
    if ~isfolder(s)
        r = recordCheck(r, false, 'recreate_study is in the repo'); return
    end
    [a, wa] = imtStudyReadWorkbook(fullfile(s, 'study_2p7ghz.xlsx')); [b, wb] = imtStudyReadWorkbook(fullfile(s, 'study_4p4ghz.xlsx'));
    r = recordCheck(r, a.num_draws == 10000 && b.num_draws == 10000 && strcmp(a.band, '2.7ghz') && strcmp(b.band, '4.4-4.94ghz') && ...
        a.seed == 34 && b.seed == 34 && height(wa) > 3 && height(wb) > 3, 'The two study workbooks are valid, with 10,000 draws');
    t = tempname; n = unzip(fullfile(s, 'recreate_study.zip'), t); c = onCleanup(@() rmdir(t, 's'));
    same = cellfun(@(f) isequal(bytes(f), bytes(fullfile(s, erase(f, [t filesep])))), n);
    r = recordCheck(r, numel(n) == 7 && all(same), 'The zip file holds the seven current files');
    u = tempname; mkdir(u); c2 = onCleanup(@() rmdir(u, 's')); old = path; c3 = onCleanup(@() path(old)); addpath(s);
    copyfile(fullfile(s, 'README.txt'), u); copyfile(fullfile(s, 'init_recreate_study_rev1.m'), u);
    make_recreate_study_files(1, u);
    w = {'study_2p7ghz.xlsx', 'study_4p4ghz.xlsx', 'self_check_2p7ghz.xlsx', 'self_check_4p4ghz.xlsx'}; same = false(1, 4);
    for k = 1:4
        x = @(d, sheet) string(readcell(fullfile(d, w{k}), 'Sheet', sheet));
        same(k) = all(cellfun(@(q) isequaln(x(s, q), x(u, q)), {'Run', 'Expected', 'README'}));
    end
    r = recordCheck(r, all(same), 'The workbooks are what the maker writes');
    h = @(d) extract(string(fileread(fullfile(d, 'PACKAGE_VERSION.txt'))), regexpPattern('[0-9a-f]{64}  (README|init)\S*'));
    r = recordCheck(r, numel(h(s)) == 2 && isequal(h(s), h(u)), 'The version file has the hashes of the current script and directions');
    a = imtStudyReadWorkbook(fullfile(s, w{3})); b = imtStudyReadWorkbook(fullfile(s, w{4}));
    r = recordCheck(r, a.num_draws == 500 && b.num_draws == 500 && a.seed == 34 && b.seed == 34, 'The self-check workbooks use 500 draws and the same seed');
    code = fileread(fullfile(s, 'init_recreate_study_rev1.m'));
    v = regexp(code, 'code_version=''([0-9a-f]{40})''', 'tokens', 'once');
    r = recordCheck(r, ~isempty(v), 'The script names one full commit');
end

function b = bytes(f)
    fid = fopen(f); b = fread(fid); fclose(fid);
end

function varargout = quiet(f)
    [~, varargout{1:max(nargout, 1)}] = evalc('f()');
end

function [id, msg] = thrown(f)
    id = ''; msg = '';
    try f(); catch err, id = err.identifier; msg = err.message; end
end
