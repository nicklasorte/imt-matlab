function results = test_entry_script_setup()
%TEST_ENTRY_SCRIPT_SETUP imt_setup_paths, imt_fix_entry_scripts, entry scripts.
%
%   Checks that an entry script written on Windows (CRLF line endings, a
%   hardcoded C:\Users\...\OneDrive path) can be fixed without loosening
%   the RT-11 / RT-45 checks:
%     E1  imt_setup_paths returns the repo root and puts matlab/ on the path
%     E2  IMT_BASIC_FUNCTIONS is honored; a missing folder errors
%     E3  the gitignored imt_local_paths.m hook runs and can set the path
%     E4  imt_fix_entry_scripts converts CRLF -> LF, lists absolute paths
%         with line numbers, leaves the rest of the file and other files
%         untouched, and is idempotent
%     E5  every tracked init_run_*.m uses imt_setup_paths, and the repo
%         marks .m files eol=lf and ignores imt_local_paths.m

    results = struct('passed', true, 'summary', {{}});
    here = fileparts(mfilename('fullpath'));
    root = fileparts(here);
    oldPath = path;
    oldEnv  = getenv('IMT_BASIC_FUNCTIONS');
    restore = onCleanup(@() restoreState(oldPath, oldEnv)); %#ok<NASGU>

    % ---- E1 ------------------------------------------------------------
    setenv('IMT_BASIC_FUNCTIONS', '');
    [f1, ~] = quietSetup();
    p = strsplit(path, pathsep);
    ok = strcmp(f1, root) && any(strcmp(p, fullfile(root, 'matlab')));
    results = check(results, ok, sprintf( ...
        'E1: repo root %s (expected %s), matlab/ on path %d', f1, root, ...
        any(strcmp(p, fullfile(root, 'matlab')))));

    % ---- E2 ------------------------------------------------------------
    tmp = tempname; mkdir(tmp);
    cleanTmp = onCleanup(@() rmdir(tmp, 's')); %#ok<NASGU>
    bf = fullfile(tmp, 'Basic_Functions_custom'); mkdir(bf);
    writeText(fullfile(bf, 'persistent_var_exist_with_corruption.m'), ...
        sprintf('function persistent_var_exist_with_corruption()\nend\n'));
    setenv('IMT_BASIC_FUNCTIONS', bf);
    [~, bfOut] = quietSetup();
    onPath = any(strcmp(strsplit(path, pathsep), bf));
    setenv('IMT_BASIC_FUNCTIONS', fullfile(tmp, 'does_not_exist'));
    missingErrors = false;
    try
        quietSetup();
    catch err
        missingErrors = strcmp(err.identifier, 'imt_setup_paths:basicFunctionsNotFound');
    end
    setenv('IMT_BASIC_FUNCTIONS', '');
    rmpath(bf);
    results = check(results, strcmp(bfOut, bf) && onPath && missingErrors, sprintf( ...
        'E2: env folder returned %d, on path %d, missing folder errors %d', ...
        strcmp(bfOut, bf), onPath, missingErrors));

    % ---- E3 ------------------------------------------------------------
    hook = fullfile(root, 'imt_local_paths.m');
    hadHook = exist(hook, 'file') == 2;
    if hadHook
        % A skipped check isn't a pass (RT-1103).
        results.skippedChecks = {'E3: a real imt_local_paths.m exists'};
        results.summary{end+1} = ['SKIP  ' results.skippedChecks{1}];
    else
        writeText(hook, sprintf('setenv(''IMT_BASIC_FUNCTIONS'', ''%s'');\n', ...
            strrep(bf, '''', '''''')));
        cleanHook = onCleanup(@() delete(hook)); %#ok<NASGU>
        [~, bfHook] = quietSetup();
        clear cleanHook
        setenv('IMT_BASIC_FUNCTIONS', '');
        rmpath(bf);
        results = check(results, strcmp(bfHook, bf) && exist(hook, 'file') ~= 2, ...
            sprintf('E3: local hook set Basic_Functions %d, hook removed after test %d', ...
            strcmp(bfHook, bf), exist(hook, 'file') ~= 2));
    end

    % ---- E4 ------------------------------------------------------------
    sd = fullfile(tmp, 'scripts'); mkdir(sd);
    % Windows-style entry script: CRLF, a C:\Users OneDrive path on line 2.
    lf = sprintf(['%% header\nfolder1 = ''C:\\Users\\someone\\OneDrive\\imt-matlab'';\n' ...
        'cd(folder1)\nx = 1;\n']);
    writeText(fullfile(sd, 'init_run_test_rev9.m'), strrep(lf, newline, char([13 10])));
    other = strrep(sprintf('a = 1;\nb = 2;\n'), newline, char([13 10]));
    writeText(fullfile(sd, 'helper_not_entry.m'), other);
    r1 = evalc_report(sd);
    after = readText(fullfile(sd, 'init_run_test_rev9.m'));
    r2 = evalc_report(sd);
    % Expected by hand: file becomes exactly lf (CRLF -> LF, nothing else),
    % one hit on line 2, the non-entry file keeps its CRLF, and the second
    % run converts nothing and reports the same line.
    ok4 = numel(r1) == 1 && r1.convertedCrlf && isequal(after, lf) && ...
        numel(r1.absolutePathLines) == 1 && r1.absolutePathLines(1).line == 2 && ...
        isequal(readText(fullfile(sd, 'helper_not_entry.m')), other) && ...
        ~r2.convertedCrlf && numel(r2.absolutePathLines) == 1;
    results = check(results, ok4, sprintf( ...
        'E4: CRLF converted %d, content == LF version %d, path hit lines [%s] (expected 2), other file untouched %d, rerun converts %d', ...
        r1.convertedCrlf, isequal(after, lf), ...
        num2str([r1.absolutePathLines.line]), ...
        isequal(readText(fullfile(sd, 'helper_not_entry.m')), other), r2.convertedCrlf));

    % ---- E5 ------------------------------------------------------------
    scripts = dir(fullfile(root, 'init_run_*.m'));
    tracked = {'init_run_imt_matlab_rev4.m', 'init_run_itm_matlab_rev1.m', ...
        'init_run_itm_matlab_rev3.m'};
    noHelper = {};
    for i = 1:numel(tracked)
        if ~any(strcmp({scripts.name}, tracked{i})), continue; end
        t = readText(fullfile(root, tracked{i}));
        if ~contains(t, 'folder1 = imt_setup_paths();')
            noHelper{end + 1} = tracked{i}; %#ok<AGROW>
        end
    end
    ga = ''; gi = '';
    if exist(fullfile(root, '.gitattributes'), 'file') == 2
        ga = readText(fullfile(root, '.gitattributes'));
    end
    if exist(fullfile(root, '.gitignore'), 'file') == 2
        gi = readText(fullfile(root, '.gitignore'));
    end
    okA = ~isempty(regexp(ga, '(?m)^\*\.m\s+text\s+eol=lf', 'once'));
    okI = ~isempty(regexp(gi, '(?m)^imt_local_paths\.m\s*$', 'once'));
    results = check(results, isempty(noHelper) && okA && okI, sprintf( ...
        'E5: scripts without imt_setup_paths: %s; .gitattributes *.m eol=lf %d; imt_local_paths.m ignored %d', ...
        strjoin(noHelper, ', '), okA, okI));

    fprintf('\n--- test_entry_script_setup summary ---\n');
    fprintf('  %s\n', results.summary{:});
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end

function [f, b] = quietSetup()
    w = warning('off', 'imt_setup_paths:missingBasicFunctions');
    cw = onCleanup(@() warning(w)); %#ok<NASGU>
    [f, b] = imt_setup_paths();
end

function r = evalc_report(folder)
    r = []; %#ok<NASGU>
    evalc('r = imt_fix_entry_scripts(folder);');
end

function writeText(f, t)
    fid = fopen(f, 'w'); fwrite(fid, uint8(t)); fclose(fid);
end

function t = readText(f)
    fid = fopen(f, 'r'); t = char(fread(fid, Inf, '*uint8')'); fclose(fid);
end

function restoreState(p, e)
    path(p);
    setenv('IMT_BASIC_FUNCTIONS', e);
end

function results = check(results, ok, msg)
    if ok
        results.summary{end + 1} = ['PASS  ' msg];
    else
        results.summary{end + 1} = ['FAIL  ' msg];
        results.passed = false;
    end
end
