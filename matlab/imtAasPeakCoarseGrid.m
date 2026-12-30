function [AZ, EL] = imtAasPeakCoarseGrid()
%IMTAASPEAKCOARSEGRID Coarse whole-sphere grid of imtAasPatternPeakSearch.
%
%   [AZ, EL] = imtAasPeakCoarseGrid() returns the paired 91 x 61 grid,
%   azimuth -180:4:180 and elevation -90:3:90 [deg]. Shared by the peak
%   search and imtAasBeamGridPrep so the two can't drift apart.

    [AZ, EL] = ndgrid(-180:4:180, -90:3:90);
end
