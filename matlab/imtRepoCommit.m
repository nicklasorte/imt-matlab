function [sha, modified] = imtRepoCommit()
%IMTREPOCOMMIT Commit of the repo that holds this file, for output records.
%
%   [SHA, MODIFIED] = imtRepoCommit() doesn't depend on the current folder.
%   SHA is '' without git or without a repo (for example, a downloaded ZIP).
%   MODIFIED is true if a tracked file differs from that commit.

    root = fileparts(fileparts(mfilename('fullpath')));
    sha = ''; modified = false;
    if ~isfolder(fullfile(root, '.git')) && ~isfile(fullfile(root, '.git'))
        return                                % don't report a parent folder's repo
    end
    git = sprintf('git --no-pager -C "%s" ', root);
    [st, txt] = system([git 'rev-parse HEAD']);
    if st == 0
        sha = strtrim(txt);
        [st, txt] = system([git 'status --porcelain --untracked-files=no']);
        modified = st ~= 0 || ~isempty(strtrim(txt));
    end
end
