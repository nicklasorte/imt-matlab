function results = test_r23_mvp_antenna_primitives()
%TEST_R23_MVP_ANTENNA_PRIMITIVES Element, sub-array, and array factors by hand.
%
%   RESULTS = test_r23_mvp_antenna_primitives()
%
%   Checks imtAasElementPattern and imtAasArrayFactor against values worked
%   out from Rec. ITU-R M.2101, in the panel frame, with the R23 defaults:
%
%     P1  Element gain at boresight is params.elementGainDbi.
%     P2  Element gain at asymmetric points, so swapped azimuth and elevation
%         can't pass.
%     P4  The sub-array factor peaks at the sub-array downtilt with
%         10*log10(L) (L = 3: 4.7712 dB).
%     P5  It's lower off that peak, and it doesn't depend on azimuth.
%     P6  With L = 1, there's no sub-array gain.
%     P7  The array factor peak is 10*log10(1 + rho*(N_H*N_V - 1)) +
%         10*log10(L) (25.84 dB).
%
%   P3, P8, and P9 checked wrappers that were removed (red team RT-1012).

    results = runCheckBlocks(mfilename, {@element, @subArray, @arrayPeak});
end

function r = element(r)
    p = get_r23_aas_params();
    r = recordCheck(r, abs(imtAasElementPattern(0, 0, p) - p.elementGainDbi) < 1e-12, ...
        'P1: element gain at boresight');
    % At the 3 dB beamwidth in one plane the loss is k = 12 dB. phi_3db = 90
    % and theta_3db = 65: at az 65 the loss is 12*(65/90)^2 = 6.2593 dB, and at
    % el 90 it's 12*(90/65)^2 = 23.0059 dB, under the 30 dB limits.
    got  = [imtAasElementPattern(90, 0, p), imtAasElementPattern(0, 65, p), ...
            imtAasElementPattern(65, 0, p), imtAasElementPattern(0, 90, p)];
    want = p.elementGainDbi - [12, 12, 6.2593, 23.0059];
    r = recordCheck(r, max(abs(got - want)) < 1e-4, 'P2: element loss in azimuth and in elevation');
end

function g = subFactor(az, el, p)
% The sub-array factor is the array factor with L elements less the array
% factor with one, for the same beam.
    one = p; one.numElementsPerSubarray = 1;
    g = imtAasArrayFactor(az, el, 0, -3, p) - imtAasArrayFactor(az, el, 0, -3, one);
end

function r = subArray(r)
    p = get_r23_aas_params();                    % L = 3, downtilt 3 deg
    r = recordCheck(r, abs(subFactor(0, -3, p) - 4.7712) < 1e-4, 'P4: sub-array peak at the downtilt');
    v = [subFactor(0, -10, p), subFactor(0, 0, p), subFactor(0, 5, p), subFactor(0, 10, p)];
    r = recordCheck(r, all(v < 4.7712 - 1e-6) && abs(subFactor(17, -3, p) - subFactor(0, -3, p)) < 1e-9, ...
        'P5: lower off the peak, and the same at any azimuth');
    one = p; one.numElementsPerSubarray = 1;
    % One row and one column leave only the sub-array factor.
    one.numRows = 1; one.numColumns = 1;
    g = imtAasArrayFactor(zeros(1, 4), [-15 -3 0 15], 0, 0, one);
    r = recordCheck(r, max(abs(g(:))) < 1e-12, ...
        'P6: no sub-array gain with one element');
end

function r = arrayPeak(r)
    p = get_r23_aas_params();
    % 10*log10(16*8) + 10*log10(3) = 21.0721 + 4.7712 = 25.8433 dB at rho = 1.
    r = recordCheck(r, p.rho == 1 && abs(imtAasArrayFactor(0, -3, 0, -3, p) - 25.8433) < 1e-4, ...
        'P7: array factor peak');
end
