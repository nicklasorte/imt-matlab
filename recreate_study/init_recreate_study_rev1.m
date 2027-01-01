%INIT_RECREATE_STUDY_REV1 Recreate the EIRP heatmaps for 2.7 GHz and 4.4-4.94 GHz: 10,000 draws for each band.
%   1. Unzip recreate_study.zip into a new folder with a short path, such as C:\study.
%   2. Set check_only to true below and press Run. It checks the workbooks.
%   3. Set check_only to false and self_check to true, and press Run. In about
%      two minutes, it prints "Matches the study" or "Doesn't match the study".
%   4. Set self_check to false, and press Run.
%
%   It downloads the code, runs its tests, and then runs the two workbooks:
%      Rev34   study_2p7ghz.xlsx   2700-2800 MHz, urban, 65 dBm/MHz
%      Rev56   study_4p4ghz.xlsx   4400-4940 MHz, urban, 65 dBm/MHz
%   The results are in runs\Rev34 and runs\Rev56. At the end, it compares
%   your results with the results of the study.
%
%   Expect about 15 minutes for the tests, and 5 to 15 minutes for each run.
%   If it stops, press Run again: it keeps the finished parts.
%
%   Needs MATLAB R2025b and about 4 GB of free memory. No toolbox, no GitHub
%   account, and no Git are needed. The script checks the computer first.
%
%   DRAFT//PRE-DECISIONAL.

clear;
clc;
close all force;
format shortG
top_start_clock=datetime('now');
disp(strcat('Start Time:',string(top_start_clock)))
folder1=fileparts(mfilename('fullpath'));   %%%%%%%%The folder that holds this file
cd(folder1)
addpath(folder1)
if isfile(fullfile(folder1,'PACKAGE_VERSION.txt'))
    package_lines=readlines(fullfile(folder1,'PACKAGE_VERSION.txt'));
    disp(package_lines(1))
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Inputs
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
excel_files={'study_2p7ghz.xlsx','study_4p4ghz.xlsx'};
rev_numbers=[34,56];         %%%%%%%%The results go in runs\Rev<number>. Use new numbers if you change a workbook
runs_to_do=1:2;              %%%%%%%%1 for 2.7 GHz only, 2 for 4.4-4.94 GHz only
check_only=false;            %%%%%%%%true: check the workbooks, print the jobs, and stop. No tests and no runs
self_check=false;            %%%%%%%%true: a short run of each band (500 draws), and compare it with the study's code. No tests and no full runs
run_tests=true;              %%%%%%%%true: run the tests of the code first, and stop if one fails. They run one time for each code version
compute_threads=1;           %%%%%%%%Processor cores for the calculation. The study used 1
code_version='35813993c1e857ba5cd47c7f8e732a2733e8d255';   %%%%%%%%The imt-matlab commit that this was tested with. 'main' is the newest code

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Check the computer, and list everything that is missing
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
missing_list=strings(0,1);
code_folder=fullfile(folder1,'code',code_version(1:min(8,end)));   %%%%%%%%A short name, because Windows limits the length of a path
need_download=~isfolder(code_folder) || strcmp(code_version,'main');
if isMATLABReleaseOlderThan('R2025b')
    missing_list(end+1)="MATLAB R2025b or later. This is R"+version('-release')+".";
end
[file_id,file_message]=fopen(fullfile(folder1,'write_test.tmp'),'w');
if file_id<0
    missing_list(end+1)="Permission to write in "+folder1+" ("+file_message+").";
else
    fclose(file_id);
    delete(fullfile(folder1,'write_test.tmp'))
end
if usejava('jvm')
    free_gb=java.io.File(folder1).getUsableSpace/1e9;
    if free_gb<1
        missing_list(end+1)="1 GB of free disk space. This drive has "+compose("%.1f",free_gb)+" GB. A finished study uses about 0.15 GB.";
    end
end
if ispc && strlength(folder1)+150>260   %%%%%%%%The longest path that the script makes below this folder is less than 150 characters
    missing_list(end+1)="A shorter folder path, such as C:\study. Windows limits a path to 260 characters.";
end
if need_download
    try
        web_reply=matlab.net.http.RequestMessage('HEAD').send(['https://github.com/nicklasorte/imt-matlab/archive/' code_version '.zip']);
        if double(web_reply.StatusCode)~=200
            missing_list(end+1)="The code on github.com. The reply was "+double(web_reply.StatusCode)+".";
        end
    catch web_error
        missing_list(end+1)="Internet access to github.com and codeload.github.com ("+web_error.message+").";
    end
end
if ~isempty(missing_list)
    error('imtStudy:Computer','This computer needs the following before the study can run:\n%s',join("  - "+missing_list,newline))
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Download the code
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if strcmp(code_version,'main') && isfolder(code_folder)
    rmdir(code_folder,'s')   %%%%%%%%'main' moves, so get it again
end
if ~isfolder(code_folder)
    disp('Downloading the code . . .')
    zip_file=fullfile(folder1,'imt_matlab_code.zip');
    part_folder=fullfile(folder1,'code','part');
    if isfolder(part_folder)
        rmdir(part_folder,'s')
    end
    websave(zip_file,['https://github.com/nicklasorte/imt-matlab/archive/' code_version '.zip'],weboptions('Timeout',300));
    unzip(zip_file,part_folder);
    top_folder=dir(fullfile(part_folder,'imt-matlab-*'));
    movefile(fullfile(part_folder,top_folder(1).name),code_folder);   %%%%%%%%Last, so that a stopped download isn't used
    rmdir(part_folder,'s')
    delete(zip_file)
end
addpath(code_folder,fullfile(code_folder,'matlab'))
clear functions %#ok<CLFUNC> a copy from another folder can still be in memory
rehash

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Check every workbook before anything long
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
study_result=cell(1,numel(excel_files));
for run_idx=runs_to_do
    study_result{run_idx}=imtStudyRun('workbook',fullfile(folder1,excel_files{run_idx}),'rev_number',rev_numbers(run_idx), ...
        'folder',folder1,'code_version',code_version,'check_only',true);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%The self-check: a short run of each band against the study's code
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if self_check && ~check_only
    self_folder=fullfile(folder1,'self_check');   %%%%%%%%Its own folder, so that it can't mix with the full runs
    if ~isfolder(self_folder)
        mkdir(self_folder)
    end
    self_ok=true;
    old_threads=maxNumCompThreads(compute_threads);
    for run_idx=runs_to_do
        self_result=imtStudyRun('workbook',fullfile(folder1,strrep(excel_files{run_idx},'study_','self_check_')), ...
            'rev_number',rev_numbers(run_idx),'folder',self_folder,'code_version',code_version);
        self_ok=self_ok && ~isempty(self_result.compare) && all(self_result.compare.ok);
    end
    maxNumCompThreads(old_threads);
    disp(strcat('Total Minutes:',num2str(minutes(datetime('now')-top_start_clock))))
    if self_ok
        disp('Matches the study')
    else
        disp('Doesn''t match the study. The rows with ok = false above are different. Stop, and send this text to the person who gave you the package.')
    end
    disp('Done')
    return
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Run the tests
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
tests_file=fullfile(code_folder,'tests_passed.txt');
if run_tests && ~check_only && ~isfile(tests_file)
    disp('Running the tests. This takes about 15 minutes . . .')
    test_log=fullfile(folder1,'test_log.txt');
    if isfile(test_log)
        delete(test_log)
    end
    diary(test_log)
    cd(code_folder)
    test_result=run_all_tests();
    cd(folder1)
    diary off
    close all force;
    if ~test_result.allPassed
        error('imtStudy:Tests','A test failed, so nothing was run. See %s. To run anyway, set run_tests to false.',test_log)
    end
    writelines(string(datetime('now')),tests_file);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Now running the simulation
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if ~check_only
    old_threads=maxNumCompThreads(compute_threads);
    for run_idx=runs_to_do
        run_clock=datetime('now');
        disp(strcat('Run:',excel_files{run_idx},', Rev',num2str(rev_numbers(run_idx))))
        study_result{run_idx}=imtStudyRun('workbook',fullfile(folder1,excel_files{run_idx}),'rev_number',rev_numbers(run_idx), ...
            'folder',folder1,'code_version',code_version);
        disp(strcat('Run Minutes:',num2str(minutes(datetime('now')-run_clock))))
    end
    maxNumCompThreads(old_threads);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%The total time
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
end_clock=datetime('now');
total_seconds=seconds(end_clock-top_start_clock);
disp(strcat('Stop Time:',string(end_clock)))
if total_seconds>3600
    disp(strcat('Total Hours:',num2str(total_seconds/3600)))
elseif total_seconds>60
    disp(strcat('Total Minutes:',num2str(total_seconds/60)))
else
    disp(strcat('Total Seconds:',num2str(total_seconds)))
end
disp('Done')
