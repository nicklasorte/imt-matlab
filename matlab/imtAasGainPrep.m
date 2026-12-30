function prep = imtAasGainPrep(azGridDeg, elGridDeg, params, checkParams)
%IMTAASGAINPREP Beam-independent part of the composite gain on a set of points.
%
%   PREP = imtAasGainPrep(AZGRIDDEG, ELGRIDDEG, PARAMS)
%   PREP = imtAasGainPrep(AZGRIDDEG, ELGRIDDEG, PARAMS, CHECKPARAMS)
%
%   Everything in imtAasCompositeGain that doesn't depend on the steering
%   direction: the mechanical-tilt transform of the points, the element
%   pattern, the sub-array factor, and the per-column / per-row phase
%   vectors of the array factor. imtAasGainFromPrep then forms the gain of
%   one beam. Compute PREP once and reuse it for every beam on the same
%   points; the Monte Carlo runner does this for the whole run.
%
%   The array factor in imtAasArrayFactor is a double sum over columns m and
%   rows n of exp(1j*2*pi*(n*a + m*b + n*a_i - m*b_i)). The phase separates,
%   so the double sum is the product of a row sum and a column sum:
%       S = [sum_n exp(1j*2*pi*n*(a + a_i))] * [sum_m exp(1j*2*pi*m*(b - b_i))]
%   With EV(p, n) = exp(1j*2*pi*n*a_p) and EH(p, m) = exp(1j*2*pi*m*b_p)
%   held in PREP, each sum is one matrix-vector product per beam.
%
%   AZGRIDDEG / ELGRIDDEG follow imtAasNormalizeGrid (vectors make a grid,
%   equal-size 2-D arrays are paired). CHECKPARAMS false skips the parameter
%   validation, for repeated calls with parameters already checked.
%   Analytic patterns only: params.externalBeamset isn't supported here.
%
%   See also imtAasGainFromPrep, imtAasCompositeGain, imtAasArrayFactor.

    if nargin < 3 || isempty(params)
        params = imtAasDefaultParams();
    end
    if nargin < 4 || isempty(checkParams)
        checkParams = true;
    end

    N_H        = params.numColumns;
    N_V        = params.numRows;
    d_H        = params.hSpacingWavelengths;
    d_V        = params.vSubarraySpacingWavelengths;
    rho        = params.rho;
    L          = params.numElementsPerSubarray;
    d_sub      = params.elementSpacingWavelengths;
    subTiltDeg = params.subarrayDowntiltDeg;
    if checkParams
        % Same limits as imtAasArrayFactor.
        validateattributes(N_H, {'numeric'}, {'integer','positive','scalar'}, ...
            mfilename, 'params.numColumns');
        validateattributes(N_V, {'numeric'}, {'integer','positive','scalar'}, ...
            mfilename, 'params.numRows');
        validateattributes(L, {'numeric'}, {'integer','positive','scalar'}, ...
            mfilename, 'params.numElementsPerSubarray');
        validateattributes(rho, {'numeric'}, ...
            {'real','scalar','finite','>=',0,'<=',1}, mfilename, 'params.rho');
        validateattributes(d_H, {'numeric'}, {'real','scalar','finite','positive'}, ...
            mfilename, 'params.hSpacingWavelengths');
        validateattributes(d_V, {'numeric'}, {'real','scalar','finite','positive'}, ...
            mfilename, 'params.vSubarraySpacingWavelengths');
        validateattributes(d_sub, {'numeric'}, {'real','scalar','finite','nonnegative'}, ...
            mfilename, 'params.elementSpacingWavelengths');
        validateattributes(subTiltDeg, {'numeric'}, ...
            {'real','scalar','finite','>=',-90,'<=',90}, ...
            mfilename, 'params.subarrayDowntiltDeg');
    end

    [AZ, EL] = imtAasNormalizeGrid(azGridDeg, elGridDeg);
    if any(abs(EL(:)) > 90 + 1e-9)
        error('imtAasCompositeGain:invalidElevation', ...
            'elGrid values must be within [-90, 90] deg (elevation, not polar angle).');
    end

    tiltDeg = 0;
    if isfield(params, 'mechanicalDowntiltDeg') && ...
            ~isempty(params.mechanicalDowntiltDeg)
        tiltDeg = params.mechanicalDowntiltDeg;
    end
    switch observationFrame(params)
        case {'global', 'sector'}
            [azP, elP] = imt_aas_mechanical_tilt_transform(AZ(:), EL(:), tiltDeg);
        case 'panel'
            azP = AZ(:);
            elP = EL(:);
    end

    th_r = deg2rad(90 - elP);
    ph_r = deg2rad(azP);
    a = d_V .* cos(th_r);
    b = d_H .* sin(th_r) .* sin(ph_r);

    staticDb = imtAasElementPattern(azP, elP, params);
    if L > 1
        subPhase = d_sub .* (cos(th_r) + sin(deg2rad(subTiltDeg)));
        Ssub     = sum(exp(1j .* 2*pi .* subPhase .* (0:double(L) - 1)), 2);
        AFsub    = (real(Ssub).^2 + imag(Ssub).^2) ./ double(L);
        staticDb = staticDb + 10 .* log10(max(AFsub, eps));
    end

    prep = struct();
    prep.outShape = size(AZ);
    prep.staticDb = staticDb;                                      % [dB], P x 1
    prep.EV       = exp(1j .* 2*pi .* a .* (0:double(N_V) - 1));   % P x N_V
    prep.EH       = exp(1j .* 2*pi .* b .* (0:double(N_H) - 1));   % P x N_H
    prep.tiltDeg  = tiltDeg;
    prep.params   = params;
end

function frame = observationFrame(params)
% Same rule as imtAasCompositeGain, which reports a bad value.
    frame = 'global';
    if isfield(params, 'observationFrame') && ~isempty(params.observationFrame)
        frame = params.observationFrame;
    end
    if ~(ischar(frame) || (isstring(frame) && isscalar(frame))) || ...
            ~any(strcmpi(char(frame), {'global', 'sector', 'panel'}))
        error('imtAasCompositeGain:invalidObservationFrame', ...
            'observationFrame must be one of ''global'', ''sector'', ''panel''.');
    end
    frame = lower(char(frame));
end
