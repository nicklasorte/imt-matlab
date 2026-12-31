function tf = imt_has_machine_path(text)
%IMT_HAS_MACHINE_PATH True when TEXT holds a path that only one computer has.
%
%   Finds a Windows drive (C:\...), a network share (\\server\share),
%   OneDrive, /Users/..., /home/..., and /Volumes/... . TEXT is char, a
%   string array, or a cell array, and TF has one value for each element.
%   The entry-script test and imt_fix_entry_scripts share this rule (red team
%   RT-1213).
%
%   See also: imt_fix_entry_scripts, imt_setup_paths.

    pattern = ['([A-Za-z]:\\\w|\\\\[\w.-]+\\\w|OneDrive|' ...
        '(?<![\w.])/(Users|home|Volumes)/)'];
    tf = ~cellfun(@isempty, regexp(cellstr(text), pattern, 'once'));
end
