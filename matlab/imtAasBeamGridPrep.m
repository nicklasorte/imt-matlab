function beamPrep = imtAasBeamGridPrep(azGridDeg, elGridDeg, params)
%IMTAASBEAMGRIDPREP Precompute what every beam on one observation grid shares.
%
%   BEAMPREP = imtAasBeamGridPrep(AZGRIDDEG, ELGRIDDEG, PARAMS)
%
%   Returns a struct for imtAasEirpGrid and imtAasSectorEirpGridFromBeams
%   (opts.beamPrep):
%       .grid     imtAasGainPrep on the observation grid
%       .coarse   imtAasGainPrep on the coarse grid of the peak search
%       .azGridDeg, .elGridDeg   the grid it was built for
%   or [] when an external beam set is enabled, which replaces the analytic
%   pattern. Memory is about 16 * (numRows + numColumns) bytes per grid cell
%   (25 MB for 65,341 cells and the 8 x 16 array).
%
%   See also imtAasGainPrep, imtAasGainFromPrep.

    arguments (Input)
        azGridDeg {mustBeNumeric, mustBeReal, mustBeFinite, mustBeVector}   % deg
        elGridDeg {mustBeNumeric, mustBeReal, mustBeFinite, mustBeVector}   % deg
        params {mustBeStructOrEmpty}
    end

    beamPrep = [];
    if ~isempty(imtAasResolveExternalBeamset(params, 'imtAasCompositeGain'))
        return
    end
    azVec = double(azGridDeg(:).');
    elVec = double(elGridDeg(:).');
    [AZ, EL]   = ndgrid(azVec, elVec);
    [AZc, ELc] = imtAasPeakCoarseGrid(params);

    beamPrep = struct();
    beamPrep.azGridDeg = azVec;
    beamPrep.elGridDeg = elVec;
    beamPrep.grid      = pairedPrep(AZ, EL, params, true);
    beamPrep.coarse    = pairedPrep(AZc, ELc, params, false);
end

function prep = pairedPrep(AZ, EL, params, checkParams)
% Pass the points as columns, which imtAasNormalizeGrid always pairs, and
% keep the grid shape for the output.
    prep = imtAasGainPrep(AZ(:), EL(:), params, checkParams);
    prep.outShape = size(AZ);
end
