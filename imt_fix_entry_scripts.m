function report = imt_fix_entry_scripts(folder)
%IMT_FIX_ENTRY_SCRIPTS Fix line endings and list absolute paths in entry scripts.
%
%   REPORT = imt_fix_entry_scripts()        checks the repo root
%   REPORT = imt_fix_entry_scripts(FOLDER)  checks FOLDER
%
%   For every init_run_*.m in the folder:
%     - converts Windows CRLF line endings to LF in place (red team RT-45).
%       Nothing else in the file changes.
%     - lists each line that holds an absolute user path (C:\Users\...,
%       OneDrive, /Users/..., /home/...) with its line number (RT-11).
%       These lines are NOT edited: replace them with imt_setup_paths and
%       move the machine-specific path into the gitignored
%       imt_local_paths.m.
%
%   REPORT is a struct array with fields file, convertedCrlf (logical) and
%   absolutePathLines (struct array with line and text). A summary is
%   printed. Running it twice is harmless.
%
%   See also imt_setup_paths.

    if nargin < 1 || isempty(folder)
        folder = fileparts(mfilename('fullpath'));
    end
    if exist(folder, 'dir') ~= 7
        error('imt_fix_entry_scripts:noFolder', 'Folder not found: %s', folder);
    end

    files = dir(fullfile(folder, 'init_run_*.m'));
    report = struct('file', {}, 'convertedCrlf', {}, 'absolutePathLines', {});
    pathPattern = '([A-Za-z]:\\Users\\|OneDrive|(?<![\w.])/Users/|(?<![\w.])/home/)';

    for i = 1:numel(files)
        f = fullfile(files(i).folder, files(i).name);
        fid = fopen(f, 'r');
        if fid < 0
            error('imt_fix_entry_scripts:readFailed', 'Cannot read %s', f);
        end
        bytes = fread(fid, Inf, '*uint8')';
        fclose(fid);
        txt = char(bytes);

        converted = contains(txt, char([13 10]));
        if converted
            txt = strrep(txt, char([13 10]), char(10));
            fid = fopen(f, 'w');
            if fid < 0
                error('imt_fix_entry_scripts:writeFailed', 'Cannot write %s', f);
            end
            fwrite(fid, uint8(txt));
            fclose(fid);
        end

        lines = splitlines(string(txt));
        hit = find(~cellfun(@isempty, regexp(cellstr(lines), pathPattern, 'once')));
        hits = struct('line', {}, 'text', {});
        for k = 1:numel(hit)
            hits(k).line = hit(k);
            hits(k).text = char(strtrim(lines(hit(k))));
        end

        report(end + 1) = struct('file', files(i).name, ... %#ok<AGROW>
            'convertedCrlf', converted, 'absolutePathLines', hits);

        fprintf('%s: line endings %s', files(i).name, ...
            ternary(converted, 'converted CRLF -> LF', 'already LF'));
        if isempty(hits)
            fprintf(', no absolute paths\n');
        else
            fprintf(', %d absolute path line(s):\n', numel(hits));
            for k = 1:numel(hits)
                fprintf('    line %d: %s\n', hits(k).line, hits(k).text);
            end
        end
    end
    if any(arrayfun(@(r) ~isempty(r.absolutePathLines), report))
        fprintf(['Replace those lines with imt_setup_paths and put the ' ...
            'machine-specific path in imt_local_paths.m (gitignored).\n']);
    end
end

function s = ternary(c, a, b)
    if c, s = a; else, s = b; end
end
