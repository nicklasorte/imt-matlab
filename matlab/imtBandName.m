function key = imtBandName(band)
%IMTBANDNAME Canonical band key for the band option.
%
%   KEY = imtBandName(BAND) returns '7ghz', '2p7ghz', or '4p9ghz'. BAND is a char or
%   scalar string and is matched case-insensitively against these aliases:
%       '7ghz', '7 ghz', 'r23', '8ghz', '7.125-8.4ghz'        -> '7ghz'
%       '2p7ghz', '2.7ghz', '2.7 ghz', '2700-2800mhz', '2750' -> '2p7ghz'
%       '4p9ghz', '4.9ghz', '4.4-4.94ghz', '4400-4940mhz', '4670' -> '4p9ghz'
%
%   Errors with imtBandName:unknownBand for anything else.
%
%   See also: imtBandDefaultParams, aasGeometryPreset.

    if isstring(band) && isscalar(band)
        band = char(band);
    end
    if isnumeric(band) && isscalar(band)
        band = num2str(band);
    end
    if ~ischar(band)
        error('imtBandName:badBand', 'BAND must be a char or scalar string.');
    end

    k = lower(strrep(strtrim(band), ' ', ''));
    switch k
        case {'7ghz', 'r23', '8ghz', '7.125-8.4ghz', '7125-8400mhz'}
            key = '7ghz';
        case {'2p7ghz', '2.7ghz', '2700-2800mhz', '2750', '2750mhz'}
            key = '2p7ghz';
        case {'4p9ghz', '4.9ghz', '4.4-4.94ghz', '4400-4940mhz', '4670', '4670mhz'}
            key = '4p9ghz';
        otherwise
            error('imtBandName:unknownBand', ...
                ['Unknown band "%s". Supported: ''7ghz'' (default), ' ...
                 '''2p7ghz'', ''4p9ghz''.'], band);
    end
end
