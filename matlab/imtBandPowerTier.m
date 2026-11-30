function [tier, density_dBmPerMHz, basis] = imtBandPowerTier(tier)
%IMTBANDPOWERTIER Canonical power tier for the 2.7 GHz band option.
%
%   [TIER, DENSITY, BASIS] = imtBandPowerTier(TIER) returns the canonical
%   tier key, the base-station EIRP density in dBm/MHz, and a provenance
%   string. TIER is a char or scalar string, matched case-insensitively:
%
%       'rural' (default when empty)  -> 65 dBm/MHz
%           By analogy to the 47 CFR 27.50 base-station limit of 3280 W/MHz
%           EIRP for counties with 100 or fewer persons per square mile
%           (paragraphs (d)(1), (j)(1), (k)(1)). 3280 W/MHz is 65.16 dBm/MHz;
%           the band option uses the rounded 65 dBm/MHz.
%       'nonrural' | 'non-rural'      -> 10*log10(1640e3) = 62.15 dBm/MHz
%           By analogy to the 1640 W/MHz limit that applies everywhere else
%           (paragraphs (d)(2), (j)(2), (k)(2)).
%
%   Part 27 doesn't cover 2700-2800 MHz. Both tiers are study assumptions
%   by analogy to the Part 27 mid-band rules, not a limit that applies to
%   this band.
%
%   Errors with imtBandPowerTier:unknownTier for anything else.
%
%   See also: imtBandDefaultParams, imtBandName.

    if nargin < 1 || isempty(tier)
        tier = 'rural';
    end
    if isstring(tier) && isscalar(tier)
        tier = char(tier);
    end
    if ~ischar(tier)
        error('imtBandPowerTier:badTier', ...
            'POWERTIER must be a char or scalar string.');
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
        otherwise
            error('imtBandPowerTier:unknownTier', ...
                ['Unknown power tier "%s". Supported: ''rural'' ' ...
                 '(default, 65 dBm/MHz), ''nonrural'' (62.15 dBm/MHz).'], tier);
    end
end
