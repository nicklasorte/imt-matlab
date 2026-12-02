function [folder1, basicFunctions] = imt_setup_paths()
%IMT_SETUP_PATHS Add the repo, matlab/ and Basic_Functions to the path.
%
%   [FOLDER1, BASICFUNCTIONS] = imt_setup_paths()
%
%   Shared path setup for the init_run_*.m entry scripts, so no entry
%   script needs a machine-specific path (red team RT-11). Call it at the
%   top of an entry script:
%
%       addpath(fileparts(mfilename('fullpath')));
%       folder1 = imt_setup_paths();
%       cd(folder1)
%
%   FOLDER1 is the repo root (the folder that holds this file).
%   BASICFUNCTIONS is the Basic_Functions folder that was added, or ''.
%
%   Basic_Functions (persistent_var_exist_with_corruption, plasma, ...) is
%   not part of this repo. It is found in this order:
%     1. imt_local_paths.m in the repo root, if it exists. This file is
%        gitignored: put machine-specific paths there, for example
%            setenv('IMT_BASIC_FUNCTIONS', 'D:\work\Basic_Functions');
%        or any addpath calls your own scripts need.
%     2. The IMT_BASIC_FUNCTIONS environment variable.
%     3. A folder named Basic_Functions up to three levels above the repo.
%
%   See also imt_fix_entry_scripts.

    folder1 = fileparts(mfilename('fullpath'));
    addpath(folder1);
    addpath(fullfile(folder1, 'matlab'));

    % Machine-specific setup lives in a gitignored file, never in a
    % tracked entry script.
    if exist(fullfile(folder1, 'imt_local_paths.m'), 'file') == 2
        run(fullfile(folder1, 'imt_local_paths.m'));
    end

    basicFunctions = getenv('IMT_BASIC_FUNCTIONS');
    if isempty(basicFunctions)
        up = folder1;
        for kUp = 1:3
            up = fileparts(up);
            if exist(fullfile(up, 'Basic_Functions'), 'dir') == 7
                basicFunctions = fullfile(up, 'Basic_Functions');
                break
            end
        end
    end
    if ~isempty(basicFunctions)
        if exist(basicFunctions, 'dir') ~= 7
            error('imt_setup_paths:basicFunctionsNotFound', ...
                'IMT_BASIC_FUNCTIONS points to a folder that does not exist: %s', ...
                basicFunctions);
        end
        addpath(basicFunctions);
    end
    if exist('persistent_var_exist_with_corruption', 'file') ~= 2
        warning('imt_setup_paths:missingBasicFunctions', ...
            ['Basic_Functions not found: set IMT_BASIC_FUNCTIONS (or add ' ...
             'it in imt_local_paths.m) to the folder that holds ' ...
             'persistent_var_exist_with_corruption and plasma.']);
    end
end
