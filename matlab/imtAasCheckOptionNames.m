function imtAasCheckOptionNames(s, allowed, ctx)
%IMTAASCHECKOPTIONNAMES Error on a settings field that isn't in a list of names.
%
%   imtAasCheckOptionNames(S, ALLOWED, CTX)
%
%   A misspelled setting would otherwise be ignored, and the caller would get
%   the default result with no warning.
%
%   Inputs:
%       S        settings struct. Anything else passes, because the caller
%                checks the type with its own error.
%       ALLOWED  cell array of the accepted field names (case-sensitive).
%       CTX      start of the error identifier, usually the function name.
%
%   Raises CTX:unknownOption. The message suggests the right spelling when only
%   the letter case is wrong.
%
%   See also: mustBeStructOrEmpty, runR23AasEirpCdfGrid.

    if ~isstruct(s)
        return;
    end
    f = fieldnames(s);
    bad = f(~ismember(f, allowed));
    if isempty(bad)
        return;
    end
    for i = 1:numel(bad)
        m = allowed(strcmpi(allowed, bad{i}));
        if ~isempty(m)
            bad{i} = sprintf('%s (did you mean ''%s''?)', bad{i}, m{1});
        end
    end
    error([ctx ':unknownOption'], ...
        'Unknown option name(s): %s.', strjoin(bad, ', '));
end
