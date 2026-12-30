function label = imtAasModelLabel(s)
%IMTAASMODELLABEL Short model label for titles and notes.
%
%   LABEL = imtAasModelLabel(S) returns '2.7 GHz Extended AAS' when S (a
%   runR23AasEirpCdfGrid result, or its metadata struct) carries
%   metadata.band = '2p7ghz', '4.4-4.94 GHz Extended AAS' for '4p9ghz',
%   and 'R23 Extended AAS' otherwise, so 7 GHz
%   and band-absent titles and notes are unchanged.
%
%   See also: runR23AasEirpCdfGrid, plotR23AasEirpCdfGrid.

    label = 'R23 Extended AAS';
    if ~isstruct(s)
        return;
    end
    md = s;
    if isfield(s, 'metadata') && isstruct(s.metadata)
        md = s.metadata;
    end
    if isfield(md, 'band') && ischar(md.band)
        switch md.band
            case '2p7ghz'
                label = '2.7 GHz Extended AAS';
            case '4p9ghz'
                label = '4.4-4.94 GHz Extended AAS';
        end
    end
end
