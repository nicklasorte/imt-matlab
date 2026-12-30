function [tier, density_dBmPerMHz, basis] = imtBandPowerTier(tier, band)
%IMTBANDPOWERTIER Canonical power tier for the 2.7 and 4.9 GHz band options.
%
%   [TIER, DENSITY, BASIS] = imtBandPowerTier(TIER) returns the canonical
%   tier key, the base-station EIRP density in dBm/MHz, and a provenance
%   string for the 2.7 GHz band.
%   [...] = imtBandPowerTier(TIER, BAND) does the same for BAND, '2p7ghz'
%   (default) or '4p9ghz'. Tiers belong to one band and don't cross over.
%   TIER is a char or scalar string, matched case-insensitively.
%
%   Band '4p9ghz' (4400-4940 MHz):
%       'baseline' (default when empty) -> 65 dBm/MHz
%       'plus3db'                       -> 68 dBm/MHz
%           Both are study assumptions, not a rule limit or an ITU value.
%
%   Band '2p7ghz':
%
%       'rural' (default when empty)  -> 65 dBm/MHz
%           By analogy to the 47 CFR 27.50 base-station limit of 3280 W/MHz
%           EIRP for counties with 100 or fewer persons per square mile
%           (paragraphs (d)(1), (j)(1), (k)(1)). 3280 W/MHz is 65.16 dBm/MHz;
%           the band option uses the rounded 65 dBm/MHz.
%       'nonrural' | 'non-rural'      -> 10*log10(1640e3) = 62.15 dBm/MHz
%           By analogy to the 1640 W/MHz limit that applies everywhere else
%           (paragraphs (d)(2), (j)(2), (k)(2)).
%       'itu10mhz'                    -> 72.28 - 10*log10(10) = 62.28 dBm/MHz
%       'itu20mhz'                    -> 72.28 - 10*log10(20) = 59.27 dBm/MHz
%           ITU-R WP 5D, Annex 4.4 to Doc. 5D/716, Table 9 row 1.13
%           (72.28 dBm sector e.i.r.p., macro) applied to the typical
%           channel bandwidth of Table 5-1 for 1-3 GHz, "10 or 20 MHz"
%           (Table 9 Note 6).
%
%   Part 27 doesn't cover 2700-2800 MHz. The two Part 27 tiers are study
%   assumptions by analogy to the Part 27 mid-band rules, not a limit that
%   applies to this band. The two ITU tiers are the ITU sharing-study
%   density.
%
%   Errors with imtBandPowerTier:unknownTier for anything else, and with
%   imtBandPowerTier:noTiersForBand for a band without tiers ('7ghz').
%
%   See also: imtBandDefaultParams, imtBandName.

    if nargin < 2 || isempty(band)
        band = '2p7ghz';
    end
    band = imtBandName(band);
    switch band
        case '2p7ghz'
            defaultTier = 'rural';
        case '4p9ghz'
            defaultTier = 'baseline';
        otherwise
            error('imtBandPowerTier:noTiersForBand', ...
                'Band "%s" has no power tiers.', band);
    end
    if nargin < 1 || isempty(tier)
        tier = defaultTier;
    end
    if isstring(tier) && isscalar(tier)
        tier = char(tier);
    end
    if ~ischar(tier)
        error('imtBandPowerTier:badTier', ...
            'POWERTIER must be a char or scalar string.');
    end

    if strcmp(band, '4p9ghz')
        switch lower(strrep(strtrim(tier), ' ', ''))
            case 'baseline'
                tier = 'baseline';
                density_dBmPerMHz = 65;
                basis = ['Study assumption: 65 dBm/MHz base-station EIRP ' ...
                    'for 4400-4940 MHz; not a rule limit or an ITU value'];
            case 'plus3db'
                tier = 'plus3db';
                density_dBmPerMHz = 68;
                basis = ['Study assumption: 65 dBm/MHz baseline +3 dB = ' ...
                    '68 dBm/MHz base-station EIRP for 4400-4940 MHz; ' ...
                    'not a rule limit or an ITU value'];
            otherwise
                error('imtBandPowerTier:unknownTier', ...
                    ['Unknown power tier "%s" for band ''4p9ghz''. ' ...
                     'Supported: ''baseline'' (default, 65 dBm/MHz), ' ...
                     '''plus3db'' (68 dBm/MHz).'], tier);
        end
        return
    end

    switch lower(strrep(strtrim(tier), ' ', ''))
        case 'rural'
            tier = 'rural';
            density_dBmPerMHz = 65;
            basis = ['Assumed by analogy to 47 CFR 27.50 rural-county tier ' ...
                '(3280 W/MHz EIRP, counties with <= 100 persons per sq mi), ' ...
                'rounded to 65 dBm/MHz; Part 27 does not cover 2700-2800 MHz'];
        case {'nonrural', 'non-rural', 'non_rural'}
            tier = 'nonrural';
            density_dBmPerMHz = 10 * log10(1640e3);
            basis = ['Assumed by analogy to 47 CFR 27.50 non-rural tier ' ...
                '(1640 W/MHz EIRP = 62.15 dBm/MHz); Part 27 does not ' ...
                'cover 2700-2800 MHz'];
        case {'itu10mhz', 'itu10', 'itu_10mhz'}
            tier = 'itu10mhz';
            density_dBmPerMHz = 72.28 - 10 * log10(10);
            basis = ['ITU-R 5D/716 Annex 4.4 Table 9 row 1.13 (72.28 dBm, ' ...
                'macro) over the 10 MHz typical channel of Table 5-1 ' ...
                '(Note 6) = 62.28 dBm/MHz'];
        case {'itu20mhz', 'itu20', 'itu_20mhz'}
            tier = 'itu20mhz';
            density_dBmPerMHz = 72.28 - 10 * log10(20);
            basis = ['ITU-R 5D/716 Annex 4.4 Table 9 row 1.13 (72.28 dBm, ' ...
                'macro) over the 20 MHz typical channel of Table 5-1 ' ...
                '(Note 6) = 59.27 dBm/MHz'];
        otherwise
            error('imtBandPowerTier:unknownTier', ...
                ['Unknown power tier "%s". Supported: ''rural'' ' ...
                 '(default, 65 dBm/MHz), ''nonrural'' (62.15 dBm/MHz), ' ...
                 '''itu10mhz'' (62.28 dBm/MHz), ''itu20mhz'' (59.27 dBm/MHz).'], tier);
    end
end
