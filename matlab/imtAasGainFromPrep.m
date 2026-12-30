function gainDbi = imtAasGainFromPrep(prep, steerAzDeg, steerElDeg)
%IMTAASGAINFROMPREP Composite gain of one steered beam from imtAasGainPrep.
%
%   GAINDBI = imtAasGainFromPrep(PREP, STEERAZDEG, STEERELDEG)
%
%   GAINDBI has the shape of the points given to imtAasGainPrep. The result
%   is imtAasElementPattern + imtAasArrayFactor to rounding error: two
%   matrix-vector products replace the N_H x N_V sum at every point.
%
%   See also imtAasGainPrep, imtAasCompositeGain.

    validateSteerAngle(steerAzDeg, -180, 180, 'steerAzDeg');
    validateSteerAngle(steerElDeg,  -90,  90, 'steerElDeg');

    params = prep.params;
    N_H = double(params.numColumns);
    N_V = double(params.numRows);

    [azS, elS] = imt_aas_mechanical_tilt_transform( ...
        steerAzDeg, steerElDeg, prep.tiltDeg);
    thi_r = deg2rad(-elS);
    a_i = params.vSubarraySpacingWavelengths .* sin(thi_r);
    b_i = params.hSpacingWavelengths .* cos(thi_r) .* sin(deg2rad(azS));

    % Optional DFT codebook: snap the steering to the nearest bin.
    cbk = imtAasResolveBeamCodebook(params, 'imtAasArrayFactor');
    if cbk.enable
        MV  = cbk.oversampleV .* N_V;
        MH  = cbk.oversampleH .* N_H;
        a_i = round(a_i .* MV) ./ MV;
        b_i = round(b_i .* MH) ./ MH;
    end

    S  = (prep.EV * exp( 1j .* 2*pi .* a_i .* (0:N_V - 1).')) .* ...
         (prep.EH * exp(-1j .* 2*pi .* b_i .* (0:N_H - 1).'));
    AF = (real(S).^2 + imag(S).^2) ./ (N_H .* N_V);

    gainDbi = prep.staticDb + ...
        10 .* log10(max(1 + double(params.rho) .* (AF - 1), eps));
    gainDbi = reshape(gainDbi, prep.outShape);
end

function validateSteerAngle(value, lo, hi, name)
    if ~(isnumeric(value) && isreal(value) && isscalar(value) && isfinite(value))
        error('imtAasCompositeGain:invalidSteer', ...
            '%s must be a real finite scalar.', name);
    end
    if value < lo || value > hi
        error('imtAasCompositeGain:invalidSteer', ...
            '%s = %g is outside the supported range [%g, %g] deg.', ...
            name, value, lo, hi);
    end
end
