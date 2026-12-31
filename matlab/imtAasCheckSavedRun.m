function [same, why] = imtAasCheckSavedRun(file, opts)
%IMTAASCHECKSAVEDRUN Does a saved run have the settings that you want now?
%
%   [SAME, WHY] = imtAasCheckSavedRun(FILE, OPTS)
%
%   FILE is a .mat file with RESULT, the output of runR23AasEirpCdfGrid, and
%   preferably OPTS, the options of that run. The entry scripts reuse such a
%   file by its number only, so an edited power, preset, or draw count used to
%   bring back the earlier result under the new name (red team RT-1205).
%
%   With saved options, every option has to match. Without them (a file from
%   before this check), the options are compared with what the result records,
%   and an option that it doesn't record is listed in WHY as not checked.
%
%   WHY lists the differences, or is empty.
%
%   See also: runR23AasEirpCdfGrid.

    arguments (Input)
        file {mustBeTextScalar, mustBeFile}
        opts (1,1) struct
    end

    names = who('-file', file);
    why = '';
    if ismember('opts', names)
        s = load(file, 'opts');
        all_ = union(fieldnames(s.opts), fieldnames(opts));
        differ = all_(~cellfun(@(f) isfield(s.opts, f) && isfield(opts, f) && ...
            isequaln(s.opts.(f), opts.(f)), all_));
        same = isempty(differ);
        if ~same
            why = ['Different settings: ' strjoin(differ(:).', ', ')];
        end
        return
    end

    % Resolve the wanted options with a one-draw run, so that defaults and
    % aliases compare equal.
    s = load(file, 'result');
    o = opts;
    o.numMc = 1; o.azGridDeg = 0; o.elGridDeg = 0; o.percentiles = 50;
    o.outputCsvPath = ''; o.outputMetadataPath = '';
    w = warning('off', 'all'); c = onCleanup(@() warning(w));
    now_ = runR23AasEirpCdfGrid(o);
    clear c
    given = {'numMc', 'azGridDeg', 'elGridDeg', 'percentiles'};
    ran  = recorded(s.result, {});
    want = recorded(now_, given);
    for k = 1:numel(given)
        if isfield(opts, given{k})
            want.(given{k}) = opts.(given{k});
        end
    end
    differ = {}; unknown = given(~isfield(opts, given));
    f = fieldnames(want);
    for k = 1:numel(f)
        if ~isfield(ran, f{k})
            unknown{end+1} = f{k}; %#ok<AGROW>
        elseif ~sameValue(ran.(f{k}), want.(f{k}))
            differ{end+1} = f{k}; %#ok<AGROW>
        end
    end
    same = isempty(differ);
    parts = {};
    if ~same
        parts{end+1} = ['Different settings: ' strjoin(differ(:).', ', ')];
    end
    if ~isempty(unknown)
        parts{end+1} = ['Not checked, because OPTS or the saved result doesn''t give them: ' ...
            strjoin(unknown(:).', ', ')];
    end
    why = strjoin(parts, '. ');
end

function r = recorded(result, leaveOut)
% The settings that a result records. Paths and progress don't change it.
    r = result.opts;
    drop = [leaveOut, {'outputCsvPath', 'outputMetadataPath', 'progressEvery', 'mcChunkSize'}];
    r = rmfield(r, drop(isfield(r, drop)));
    if isfield(r, 'params')
        r = rmfield(r, 'params');                % nestedParams holds the values used
    end
    if isfield(result, 'nestedParams') && isstruct(result.nestedParams)
        n = result.nestedParams;
        part = {'sim', 'metadata'};              % compared as options, or only labels
        r.params = rmfield(n, part(isfield(n, part)));
    end
    r.sectorEirpDbm = result.stats.sectorEirpDbm;
    if isfield(result.metadata, 'aasGeometryPreset')
        r.aasGeometryPreset = result.metadata.aasGeometryPreset;
    end
    if isfield(result.metadata, 'mechanicalDowntiltDeg')
        r.mechanicalDowntiltDeg = result.metadata.mechanicalDowntiltDeg;
    end
end

function tf = sameValue(a, b)
    if (ischar(a) || isstring(a)) && (ischar(b) || isstring(b))
        tf = strcmpi(char(a), char(b));
    elseif isnumeric(a) && isnumeric(b)
        tf = isequal(size(a), size(b)) && ...
            all(a(:) == b(:) | abs(double(a(:)) - double(b(:))) <= 1e-9);
    else
        tf = isequaln(a, b);
    end
end
