function files = make_recreate_study_files(package_version, folder)
%MAKE_RECREATE_STUDY_FILES Make the two study workbooks and the zip file again.
%
%   FILES = make_recreate_study_files(PACKAGE_VERSION)
%   FILES = make_recreate_study_files(PACKAGE_VERSION, FOLDER)
%
%   Run this after a change to README.txt, init_recreate_study_rev1.m,
%   imtStudyInputs, or a study value. Raise PACKAGE_VERSION each time.
%   It replaces the workbooks, PACKAGE_VERSION.txt, and recreate_study.zip in
%   FOLDER (default: this folder).
%
%   The expected results of the self-check are from the same code version,
%   af8833f, with 500 draws. They aren't from this package's own run.
%
%   The expected results are from the 10,000-draw runs of 2027-01-01 (code at
%   af8833f, seed 34, MATLAB R2025b on a Mac). The two bands have the same
%   results: they share the panel, the heights, the cell radius, and the
%   power, and the model works in wavelengths.
%
%   See also: imtStudyMakeWorkbook, imtStudyInputs.

    arguments
        package_version (1,1) {mustBeInteger, mustBePositive}
        folder {mustBeTextScalar, mustBeFolder} = fileparts(mfilename('fullpath'))
    end
    here = char(folder); addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'matlab'));
    v = struct('band', '2.7ghz', 'power_tier', 'rural', 'environment', 'urban', 'num_draws', 10000, 'seed', 34, ...
        'ues_per_sector', 3, 'output_frame', 'panel');
    e = {'num_draws', 10000, 0; 'sector_eirp', 65, 1e-6; 'max_eirp', 64.9371, 0.01; 'p50_max_eirp', 53.05, 0.1; ...
        'p50_max_abs_az_deg', 42, 2; 'p50_max_el_deg', -1, 1; 'p95_max_eirp', 61.55, 0.1; 'p99_max_eirp', 62.85, 0.1; ...
        'p50_max_gain_dbi', 15.55, 0.1};
    e = table(string(e(:, 1)), cell2mat(e(:, 2)), cell2mat(e(:, 3)), 'VariableNames', {'quantity', 'value', 'tolerance'});
    short = e; short.value = [500; 65; 64.608135; 54.55; 44; -1; 62.05; 63.05; 16.35];
    names = {'study_2p7ghz.xlsx', 'study_4p4ghz.xlsx', 'self_check_2p7ghz.xlsx', 'self_check_4p4ghz.xlsx'};
    for k = 1:4
        v.band = '2.7ghz'; v.power_tier = 'rural'; v.num_draws = 10000; x = e;
        if mod(k, 2) == 0, v.band = '4.4-4.94ghz'; v.power_tier = 'baseline'; end
        if k > 2, v.num_draws = 500; x = short; end
        f = fullfile(here, names{k});
        if isfile(f), delete(f); end
        imtStudyMakeWorkbook(f, v, x);
    end

    names = [{'README.txt', 'init_recreate_study_rev1.m'}, names];
    code = regexp(fileread(fullfile(here, names{2})), 'code_version=''([0-9a-f]{40})''', 'tokens', 'once');
    lines = ["Package version " + package_version + ", " + string(datetime('today', 'Format', 'yyyy-MM-dd')); "DRAFT//PRE-DECISIONAL"; ""; ...
        "Code: github.com/nicklasorte/imt-matlab at commit " + code{1}; ...
        "Study results: commit af8833f, 10,000 draws, seed 34"; ...
        "Self-check: both bands, 500 draws, seed 34, expected values from commit af8833f"; ""; "SHA-256 of each file:"];
    for n = names, lines(end+1) = sha256(fullfile(here, n{1})) + "  " + n{1}; end %#ok<AGROW> six files
    writelines(lines, fullfile(here, 'PACKAGE_VERSION.txt'));
    names{end+1} = 'PACKAGE_VERSION.txt';
    zip(fullfile(here, 'recreate_study.zip'), names, here);
    files = fullfile(here, [names, {'recreate_study.zip'}]);
end

function h = sha256(file)
% Base MATLAB has no file hash function, so this uses Java.
    fid = fopen(file); b = fread(fid, Inf, '*uint8'); fclose(fid);
    d = java.security.MessageDigest.getInstance('SHA-256'); d.update(b);
    h = string(lower(reshape(dec2hex(typecast(d.digest(), 'uint8'), 2).', 1, [])));
end
