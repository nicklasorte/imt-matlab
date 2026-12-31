function [eirpGridDbm, compositeGainDbi] = imtAasEirpGrid(azGridDeg, elGridDeg, ...
        steerAzDeg, steerElDeg, sectorEirpDbm, params, beamPrep)
%IMTAASEIRPGRID Peak-normalized AAS sector EIRP distribution over az/el.
%
%   EIRPGRIDDBM = imtAasEirpGrid(AZGRIDDEG, ELGRIDDEG, ...
%                                STEERAZDEG, STEERELDEG, ...
%                                SECTOREIRPDBM, PARAMS)
%   [EIRPGRIDDBM, COMPOSITEGAINDBI] = imtAasEirpGrid(...)
%
%   Returns the EIRP radiated from the face of one IMT AAS sector antenna
%   in each direction of the (azGridDeg, elGridDeg) observation grid for an
%   electronic beam steered at (steerAzDeg, steerElDeg).
%
%   MVP normalization (peak-normalized form):
%       eirpGridDbm = sectorEirpDbm
%                     + compositeGainDbi
%                     - Gpeak
%
%   where Gpeak is the maximum of the steered pattern over the WHOLE
%   SPHERE, found by imtAasPatternPeakSearch (coarse global pass plus
%   local refinement around the steering direction and the strongest
%   lobes), capped below by max(compositeGainDbi(:)). The EIRP in a
%   direction therefore does not depend on which other directions the
%   caller evaluates, and never exceeds sectorEirpDbm. The pattern peak
%   radiates exactly sectorEirpDbm; a grid that misses the peak reads
%   slightly below it. (Before 2026-12-01 Gpeak was max(compositeGainDbi(:))
%   over the supplied grid, which made off-peak EIRP grid-dependent and
%   up to tens of dB too high on coarse or partial grids; red team RT-13.)
%   For the R23 default sectorEirpDbm = 78.3 dBm / 100 MHz, the beam peak
%   is 78.3 dBm / 100 MHz. (See imt_aas_bs_eirp.m for the alternative
%   conducted-power-plus-gain path used elsewhere in the repo.)
%
%   Inputs:
%       azGridDeg, elGridDeg   observation grid (see imtAasArrayFactor)
%       steerAzDeg, steerElDeg scalar electronic steering, sector frame
%       sectorEirpDbm          reference peak sector EIRP, dBm / 100 MHz.
%                              [] or omitted -> params.sectorEirpDbm.
%       params                 imtAasDefaultParams() struct (or override).
%       beamPrep               optional imtAasBeamGridPrep output for the
%                              same grid and params, to skip repeated work.
%
%   Output:
%       eirpGridDbm            EIRP per direction [dBm / 100 MHz], shape
%                              determined by imtAasNormalizeGrid.
%       compositeGainDbi       (optional 2nd output) the ABSOLUTE composite
%                              gain in dBi from imtAasCompositeGain, BEFORE
%                              the peak subtraction. Same shape as
%                              eirpGridDbm. Requesting it does not change
%                              eirpGridDbm or any internal computation.
%
%   Angle conventions (sector frame):
%       azimuth   in [-180, 180] deg, 0 = sector boresight
%       elevation in [ -90,  90] deg, 0 = horizon, negative = below
%   Mechanical downtilt is applied internally inside imtAasCompositeGain.

    if nargin < 6 || isempty(params)
        params = imtAasDefaultParams();
    end
    if nargin < 5 || isempty(sectorEirpDbm)
        sectorEirpDbm = params.sectorEirpDbm;
    end
    if ~(isnumeric(sectorEirpDbm) && isreal(sectorEirpDbm) && ...
            isscalar(sectorEirpDbm) && isfinite(sectorEirpDbm))
        error('imtAasEirpGrid:invalidSectorEirp', ...
            'sectorEirpDbm must be a real finite scalar [dBm].');
    end

    if nargin >= 7 && ~isempty(beamPrep)
        % Precomputed beam-independent parts (imtAasBeamGridPrep). It must
        % belong to this grid and array (red team RT-104).
        if ~isequal(beamPrep.azGridDeg, double(azGridDeg(:).')) || ...
                ~isequal(beamPrep.elGridDeg, double(elGridDeg(:).')) || ...
                ~isequaln(beamPrep.grid.params, params)
            error('imtAasEirpGrid:beamPrepMismatch', ...
                'beamPrep was built for a different grid or params.');
        end
        compositeDbi = imtAasGainFromPrep(beamPrep.grid, steerAzDeg, steerElDeg);
        coarseDbi    = imtAasGainFromPrep(beamPrep.coarse, steerAzDeg, steerElDeg);
        gainFcn = @(a, e) imtAasGainFromPrep( ...
            imtAasGainPrep(a, e, params, false), steerAzDeg, steerElDeg);
    else
        compositeDbi = imtAasCompositeGain(azGridDeg, elGridDeg, ...
            steerAzDeg, steerElDeg, params);
        coarseDbi = [];
        gainFcn = @(a, e) imtAasCompositeGain(a, e, steerAzDeg, steerElDeg, params);
    end

    % Grid-independent pattern peak (RT-13). The supplied-grid maximum is a
    % floor so a grid point above the searched peak can never exceed the
    % sector EIRP.
    searchPeakDbi = imtAasPatternPeakSearch(gainFcn, ...
        steerAzDeg, steerElDeg, coarseDbi, params);
    peakDbi = max(searchPeakDbi, max(compositeDbi(:)));
    if ~isfinite(peakDbi)
        error('imtAasEirpGrid:nonFinitePeak', ...
            ['Composite gain peak is not finite. This usually means the ' ...
             'AAS parameters are inconsistent (check params).']);
    end

    eirpGridDbm = sectorEirpDbm + compositeDbi - peakDbi;

    % Optional 2nd output: the ABSOLUTE composite gain in dBi (the value
    % already computed above, before the peak subtraction). Assigning it
    % unconditionally is a no-op for single-output callers.
    compositeGainDbi = compositeDbi;
end
