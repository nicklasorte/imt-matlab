function files = make_recreate_study_files()
%MAKE_RECREATE_STUDY_FILES Make the two study workbooks and the zip file again.
%
%   FILES = make_recreate_study_files()
%
%   Run this after a change to README.txt, init_recreate_study_rev1.m,
%   imtStudyInputs, or a study value. It replaces study_2p7ghz.xlsx, study_4p4ghz.xlsx, and
%   recreate_study.zip in this folder.
%
%   The expected results are from the 10,000-draw runs of 2027-01-01 (code at
%   af8833f, seed 34, MATLAB R2025b on a Mac). The two bands have the same
%   results: they share the panel, the heights, the cell radius, and the
%   power, and the model works in wavelengths.
%
%   See also: imtStudyMakeWorkbook, imtStudyInputs.

    here = fileparts(mfilename('fullpath')); addpath(fullfile(fileparts(here), 'matlab'));
    v = struct('band', '2.7ghz', 'power_tier', 'rural', 'environment', 'urban', 'num_draws', 10000, 'seed', 34, ...
        'ues_per_sector', 3, 'output_frame', 'panel');
    e = {'num_draws', 10000, 0; 'sector_eirp', 65, 1e-6; 'max_eirp', 64.9371, 0.01; 'p50_max_eirp', 53.05, 0.1; ...
        'p50_max_abs_az_deg', 42, 2; 'p50_max_el_deg', -1, 1; 'p95_max_eirp', 61.55, 0.1; 'p99_max_eirp', 62.85, 0.1; ...
        'p50_max_gain_dbi', 15.55, 0.1};
    e = table(string(e(:, 1)), cell2mat(e(:, 2)), cell2mat(e(:, 3)), 'VariableNames', {'quantity', 'value', 'tolerance'});
    files = fullfile(here, {'study_2p7ghz.xlsx', 'study_4p4ghz.xlsx'});
    for k = 1:2
        if k == 2, v.band = '4.4-4.94ghz'; v.power_tier = 'baseline'; end
        if isfile(files{k}), delete(files{k}); end
        imtStudyMakeWorkbook(files{k}, v, e);
    end
    zip(fullfile(here, 'recreate_study.zip'), ...
        {'README.txt', 'init_recreate_study_rev1.m', 'study_2p7ghz.xlsx', 'study_4p4ghz.xlsx'}, here);
    files{end+1} = fullfile(here, 'recreate_study.zip');
end
