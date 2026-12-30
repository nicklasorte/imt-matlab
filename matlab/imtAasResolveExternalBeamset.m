function ext = imtAasResolveExternalBeamset(params, funcName)
%IMTAASRESOLVEEXTERNALBEAMSET Read + validate the optional params.externalBeamset.
%   Returns [] (the historical analytic path) when the field is absent,
%   empty, or has enable = false. Otherwise returns a struct with
%   .beamset (the imtAasLoadExternalBeamset output) and .mode (the
%   imtAasExternalBeamGain selection mode).
%
%   params.beamCodebook.enable and params.externalBeamset.enable are
%   mutually exclusive: the codebook hook snaps the analytic steering to a
%   DFT grid, which is meaningless when the analytic array factor is not
%   evaluated at all.
    ext = [];
    if ~isstruct(params) || ~isfield(params, 'externalBeamset') || ...
            isempty(params.externalBeamset)
        return;
    end
    raw = params.externalBeamset;
    if ~isstruct(raw) || ~isscalar(raw)
        error([funcName ':invalidExternalBeamset'], ...
            'params.externalBeamset must be a scalar struct (or [] / absent).');
    end
    if ~isfield(raw, 'enable') || isempty(raw.enable)
        return;
    end
    if ~((islogical(raw.enable) || isnumeric(raw.enable)) && isscalar(raw.enable))
        error([funcName ':invalidExternalBeamset'], ...
            'params.externalBeamset.enable must be a logical scalar.');
    end
    if ~logical(raw.enable)
        return;
    end

    codebookOn = isstruct(params) && isfield(params, 'beamCodebook') && ...
        ~isempty(params.beamCodebook) && isstruct(params.beamCodebook) && ...
        isfield(params.beamCodebook, 'enable') && ...
        ~isempty(params.beamCodebook.enable) && logical(params.beamCodebook.enable);
    if codebookOn
        error([funcName ':conflictingBeamSelection'], ...
            ['params.beamCodebook.enable and params.externalBeamset.enable ', ...
             'are mutually exclusive: the Type I DFT codebook snaps the ', ...
             'analytic steering, but the external beam set replaces the ', ...
             'analytic array factor entirely. Choose beamSelection ', ...
             '''codebook'' OR ''external'', not both.']);
    end

    if ~isfield(raw, 'beamset') || isempty(raw.beamset)
        error([funcName ':invalidExternalBeamset'], ...
            ['params.externalBeamset.enable is true but ', ...
             'params.externalBeamset.beamset is missing or empty.']);
    end

    mode = 'exhaustive';
    if isfield(raw, 'mode') && ~isempty(raw.mode)
        mode = char(string(raw.mode));
    end

    ext = struct('beamset', raw.beamset, 'mode', mode);
end
