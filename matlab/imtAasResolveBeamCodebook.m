function cb = imtAasResolveBeamCodebook(params, funcName)
%IMTAASRESOLVEBEAMCODEBOOK Resolve the optional params.beamCodebook field.
%   Returns struct('enable', false, ...) when PARAMS has no non-empty
%   beamCodebook field, or when beamCodebook.enable is absent / empty /
%   false -- the byte-identical no-op default. Otherwise validates and
%   returns enable / oversampleH / oversampleV (oversample default 4,
%   the TS 38.214 Table 5.2.2.2.1-2 default).
    cb = struct('enable', false, 'oversampleH', [], 'oversampleV', []);
    if ~isstruct(params) || ~isfield(params, 'beamCodebook') || ...
            isempty(params.beamCodebook)
        return;
    end
    raw = params.beamCodebook;
    if ~(isstruct(raw) && isscalar(raw))
        error([funcName ':invalidBeamCodebook'], ...
            'params.beamCodebook must be a scalar struct (or [] / absent).');
    end
    if ~isfield(raw, 'enable') || isempty(raw.enable)
        return;
    end
    en = raw.enable;
    if ~((islogical(en) || isnumeric(en)) && isscalar(en))
        error([funcName ':invalidBeamCodebook'], ...
            'params.beamCodebook.enable must be a logical scalar.');
    end
    if ~logical(en)
        return;
    end
    cb.enable      = true;
    cb.oversampleH = readCodebookOversample(raw, 'oversampleH', funcName);
    cb.oversampleV = readCodebookOversample(raw, 'oversampleV', funcName);
end

function o = readCodebookOversample(raw, name, funcName)
%READCODEBOOKOVERSAMPLE Positive-integer oversampling factor, default 4.
    o = 4;
    if isfield(raw, name) && ~isempty(raw.(name))
        o = raw.(name);
    end
    if ~(isnumeric(o) && isreal(o) && isscalar(o) && isfinite(o) && ...
            o >= 1 && o == floor(o))
        error([funcName ':invalidBeamCodebook'], ...
            'params.beamCodebook.%s must be a positive integer scalar.', name);
    end
    o = double(o);
end
