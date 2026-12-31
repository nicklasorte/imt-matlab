function results = test_redteam_w3_part11()
%TEST_REDTEAM_W3_PART11 Checks for red team wave 3, part 11 (RT-1101 to RT-1108).
%   Findings: reviews/red-team/2026-12-31-part-11.md. RT-1102 is checked in
%   test_redteam_w3_part10.
    addpath(fileparts(mfilename('fullpath')));
    addpath(fileparts(fileparts(mfilename('fullpath'))));
    results = runCheckBlocks(mfilename, {@goldenCells, @verifierFails, @skips, @tempFolders, @commit, @readiness});
end

function c = goldens()
    c = {'r23-urban-baseline-small-grid-v1', 'r23-urban-panelframe-small-grid-v1', ...
         'r23-ctia-1x6-small-grid-v1', 'band2p7-urban-small-grid-v1'};
end

function d = copyGolden(name)
    root = fileparts(fileparts(mfilename('fullpath')));
    d = tempname; copyfile(fullfile(root, 'artifacts', 'golden', strrep(name, '-', '_')), d);
end

function r = goldenCells(r)
    % Swap two cells, mirror a map, or shift a map by half a bin. The minimum,
    % median, and maximum don't show the first two.
    g = goldens();
    for k = 1:numel(g)
        d = copyGolden(g{k}); c = onCleanup(@() rmdir(d, 's'));
        f = fullfile(d, 'percentile_cells.csv');
        T = readmatrix(f, 'NumHeaderLines', 1);
        ok = verifyR23GoldenReference(g{k}, 'GoldenDir', d).passed && any(T(:, 3) > 0) && any(abs(T(:, 2)) > 90);
        for grid = 1:2
            row = find(T(:, 1) == grid); val = 4:size(T, 2);
            for e = 1:5
                U = T;
                switch e
                    case 1, [~, i] = min(U(row, 8)); [~, j] = max(U(row, 8)); U(row([i j]), val) = U(row([j i]), val);
                    case 2, az = unique(U(row, 2)); [~, p] = ismember([flip_(U(row, 2), az) U(row, 3)], U(row, 2:3), 'rows'); U(row, val) = U(row(p), val);
                    case 3, el = unique(U(row, 3)); [~, p] = ismember([U(row, 2) flip_(U(row, 3), el)], U(row, 2:3), 'rows'); U(row, val) = U(row(p), val);
                    case 4, U(row, 6:end) = U(row, 6:end) - 0.5;
                    case 5, U(row(3), 8) = NaN;             % one lost cell
                end
                writeCells(f, U);
                ok = ok && ~verifyR23GoldenReference(g{k}, 'GoldenDir', d).passed;
            end
        end
        delete(f);
        ok = ok && ~verifyR23GoldenReference(g{k}, 'GoldenDir', d).passed;
        r = recordCheck(r, ok, ['RT-1101: the golden sees each cell, ' g{k}]);
        clear c
    end
end

function v = flip_(v, u)
    [~, i] = ismember(v, u); v = u(numel(u) + 1 - i);
end

function writeCells(f, U)
    L = readlines(f); writelines(L(1), f);
    writematrix(U, f, 'WriteMode', 'append');
end

function r = verifierFails(r)
    n = goldens(); n = n{1};
    d = copyGolden(n); c = onCleanup(@() rmdir(d, 's')); %#ok<NASGU>
    f = fullfile(d, 'percentile_summary.csv'); old = fileread(f);
    L = readlines(f); p = split(L(2), ','); v = str2double(p); k = find(isfinite(v), 1, 'last');
    p(k) = string(v(k) + 1); L(2) = join(p, ','); writelines(L, f);
    a = verifyR23GoldenReference(n, 'GoldenDir', d);
    fid = fopen(f, 'w'); fwrite(fid, old); fclose(fid);
    m = fullfile(d, 'golden_manifest.json'); J = jsondecode(fileread(m));
    J.expectedObservedMaxGridEirp_dBm = J.expectedObservedMaxGridEirp_dBm + 2e-4;
    fid = fopen(m, 'w'); fwrite(fid, jsonencode(J)); fclose(fid);
    b = verifyR23GoldenReference(n, 'GoldenDir', d);
    r = recordCheck(r, ~a.passed && ~b.passed, 'RT-1105: the verifier fails on 1 dB in a percentile and 2e-4 dB in the maximum');
end

function r = skips(r)
    d = tempname; mkdir(d); addpath(d);
    c = onCleanup(@() cleanup_(d)); %#ok<NASGU>
    w = @(n, body) writelines(["function r = " + n + "()", body, "end"], fullfile(d, n + ".m"));
    w("tmp_rt_bad", "r = struct('passed', false, 'skipped', true, 'reason', 'x');");
    w("tmp_rt_none", "r = struct('summary', 1);");
    w("tmp_rt_skip", "r = struct('passed', true, 'skipped', true, 'reason', 'x');");
    w("tmp_rt_empty", "r = struct('passed', []);");
    w("tmp_rt_vec", "r = struct('passed', [true false]);");
    w("tmp_rt_part", "r = struct('passed', true, 'skippedChecks', {{'E3'}});");
    w("tmp_rt_ok", "r = struct('passed', true);"); rehash
    [~, a] = evalc('run_all_tests({''tmp_rt_bad''})');
    [~, b] = evalc('run_all_tests({''tmp_rt_none''})');
    [t, s] = evalc('run_all_tests({''tmp_rt_skip'', ''tmp_rt_ok''})');
    [~, x] = evalc('run_all_tests({''tmp_rt_empty''})'); [~, y] = evalc('run_all_tests({''tmp_rt_vec''})');
    [u, z] = evalc('run_all_tests({''tmp_rt_part''})');
    r = recordCheck(r, ~x.allPassed && ~y.allPassed && z.allPassed && ~contains(u, 'ALL TESTS PASSED'), ...
        'RT-1103: a result that isn''t one true or false fails, and a skipped check is reported');
    r = recordCheck(r, ~a.allPassed && ~b.allPassed && s.allPassed && ...
        contains(t, 'NO FAILURES, 1 SKIPPED') && ~contains(t, 'ALL TESTS PASSED'), ...
        'RT-1103: a skip can''t hide a failure or a missing result');
    root = fileparts(fileparts(mfilename('fullpath')));
    e = fileread(fullfile(root, 'matlab', 'test_entry_script_setup.m'));
    h = fileread(fullfile(root, 'matlab', 'test_imtAasHeatmapStyle.m'));
    r = recordCheck(r, contains(e, 'skippedChecks') && contains(h, 'InvalidProperty'), ...
        'RT-1103: a skipped check isn''t a pass, and a plotter error isn''t a skip');
end

function cleanup_(d)
    rmpath(d); rmdir(d, 's');
end

function r = tempFolders(r)
    root = fileparts(mfilename('fullpath'));
    ok = true;
    for n = {'test_freezeR23GoldenReference.m', 'test_r23_validation_artifacts.m'}
        t = fileread(fullfile(root, n{1}));
        ok = ok && contains(t, 'tempname') && ~contains(t, '26 * rand');
    end
    r = recordCheck(r, ok, 'RT-1104: temporary folders have unique names');
end

function r = commit(r)
    here = pwd; c = onCleanup(@() cd(here)); %#ok<NASGU>
    a = imtRepoCommit(); cd(tempdir); [b, m] = imtRepoCommit();
    r = recordCheck(r, isequal(a, b) && (isempty(a) || ~isempty(regexp(a, '^[0-9a-f]{40}$', 'once'))) && islogical(m), ...
        'RT-1106: the recorded commit is the commit of this repo');
end

function r = readiness(r)
    root = fileparts(fileparts(mfilename('fullpath'))); d = tempname; mkdir(fullfile(d, 'matlab'));
    here = pwd; c = onCleanup(@() back(here, d)); %#ok<NASGU>
    copyfile(fullfile(root, 'matlab', 'generate_r23_mvp_readiness_report.m'), fullfile(d, 'matlab'));
    writelines(["function r = run_all_tests()", "r = struct('allPassed', true, 'perTest', struct('name', 'a', " + ...
        "'passed', true, 'skipped', false, 'errored', false, 'message', ''));", "end"], fullfile(d, 'matlab', 'run_all_tests.m'));
    cd(fullfile(d, 'matlab')); clear generate_r23_mvp_readiness_report run_all_tests
    evalc('generate_r23_mvp_readiness_report();');
    t = fileread(fullfile(d, 'reports', 'r23_mvp_readiness_report.md'));
    r = recordCheck(r, contains(t, 'NOT READY') && contains(t, 'Commit'), ...
        'RT-1108, RT-1107: missing core files mean NOT READY, and the report names the commit');
end

function back(here, d)
    cd(here); clear generate_r23_mvp_readiness_report run_all_tests; rmdir(d, 's');
end
