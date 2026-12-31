function offsetDb = imtAasPer1MHzDb(source)
%IMTAASPER1MHZDB Decibels to subtract from a channel EIRP to get dBm per 1 MHz.
%
%   OFFSETDB = imtAasPer1MHzDb(SOURCE) returns 10*log10 of the channel width
%   in MHz: 20 dB for 100 MHz. SOURCE is the width in MHz, or a struct that
%   has it: a runR23AasEirpCdfGrid result (.metadata.bandwidthMHz), an
%   imtAasSectorEirpGridFromBeams result (.params.bandwidthMHz), or any
%   struct with .bandwidthMHz. Without a width, it's 100 MHz.
%
%   Every EIRP plot in this repo is in dBm per 1 MHz (owner decision,
%   2026-12-31), so a plot doesn't depend on the channel width. The data in
%   the results stay in dBm per channel.
%
%   See also: plotR23AasEirpCdfGrid, plotImtAasEirpGrid.

    if ~isnumeric(source) && ~isstruct(source)
        error('imtAasPer1MHzDb:invalidSource', ...
            'SOURCE must be a width in MHz or a struct, not a %s.', class(source));
    end
    W = 100;
    if isnumeric(source) && ~isempty(source)
        W = source;
    elseif isstruct(source)
        if isfield(source, 'bandwidthMHz') && ~isempty(source.bandwidthMHz)
            W = source.bandwidthMHz;
        elseif hasWidth(source, 'metadata')
            W = source.metadata.bandwidthMHz;
        elseif hasWidth(source, 'params')
            W = source.params.bandwidthMHz;
        end
    end
    if ~(isnumeric(W) && isreal(W) && isscalar(W) && isfinite(W) && W > 0)
        error('imtAasPer1MHzDb:invalidBandwidth', ...
            'The channel width must be a finite positive scalar [MHz].');
    end
    offsetDb = 10 * log10(double(W));
end

function tf = hasWidth(s, part)
    tf = isfield(s, part) && isstruct(s.(part)) && ...
        isfield(s.(part), 'bandwidthMHz') && ~isempty(s.(part).bandwidthMHz);
end
