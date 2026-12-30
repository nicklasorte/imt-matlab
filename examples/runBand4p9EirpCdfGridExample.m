%RUNBAND4P9EIRPCDFGRIDEXAMPLE 4.4-4.94 GHz band option at both power tiers.
%
%   Runs the urban macro case on a small grid at 65 dBm/MHz (default) and
%   68 dBm/MHz (powerTier 'plus3db') and prints the key numbers. Both
%   powers are study assumptions, not a rule limit or an ITU value.
%
%   Run from the repo root:
%       addpath('matlab'); run(fullfile('examples', 'runBand4p9EirpCdfGridExample.m'))

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'matlab'));

opts = struct();
opts.band        = '4p9ghz';
opts.environment = 'urban';
opts.numMc       = 200;
opts.seed        = 1;
opts.azGridDeg   = -60:2:60;
opts.elGridDeg   = -20:1:10;
opts.percentiles = [5 50 95 99];

tiers = {'baseline', 'plus3db'};
for k = 1:numel(tiers)
    opts.powerTier = tiers{k};
    result = runR23AasEirpCdfGrid(opts);
    md = result.metadata;
    fprintf('%s, tier %s: sector %.2f dBm / %g MHz (%.2f dBm/MHz), observed max %.2f dBm, self-check %s\n', ...
        md.bandLabel, md.powerTier, md.sectorEirpDbm, md.bandwidthMHz, ...
        md.peakEirpDensity_dBmPerMHz, max(result.stats.max_dBm(:)), ...
        result.selfCheck.powerSemantics.status);
end
