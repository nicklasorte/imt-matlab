function [AZ, EL, numCandidates] = imtAasPeakCoarseGrid(params)
%IMTAASPEAKCOARSEGRID Coarse whole-sphere grid of imtAasPatternPeakSearch.
%
%   [AZ, EL, NUMCANDIDATES] = imtAasPeakCoarseGrid() returns the paired
%   91 x 61 grid, azimuth -180:4:180 and elevation -90:3:90 [deg], and the
%   number of local maxima that the search refines (6). Shared by the peak
%   search and imtAasBeamGridPrep so the two can't drift apart.
%
%   [...] = imtAasPeakCoarseGrid(PARAMS) refines the grid for a large array
%   (red team RT-101): when rows x vertical spacing exceeds 33 wavelengths,
%   or columns x horizontal spacing exceeds 16, the step shrinks so that it
%   is as fine, relative to the beamwidth, as the default grid is for the
%   R23 8 x 16 array (16.8 x 8 wavelengths), and 40 maxima are refined.
%   Every preset in aasGeometryPreset uses the default grid. Checked on 98
%   random large arrays up to 32 x 32 (Octave, 2026-12-30): worst miss
%   2.4e-4 dB.

    dAz = 4;
    dEl = 3;
    numCandidates = 6;
    if nargin >= 1 && ~isempty(params)
        height = double(params.numRows)    * double(params.vSubarraySpacingWavelengths);
        width  = double(params.numColumns) * double(params.hSpacingWavelengths);
        if height > 33
            dEl = 3 * 16.8 / height;
            numCandidates = 40;
        end
        if width > 16
            dAz = 4 * 8 / width;
            numCandidates = 40;
        end
    end
    if numCandidates == 6
        [AZ, EL] = ndgrid(-180:4:180, -90:3:90);
    else
        [AZ, EL] = ndgrid(linspace(-180, 180, ceil(360 / dAz) + 1), ...
                          linspace( -90,  90, ceil(180 / dEl) + 1));
    end
end
