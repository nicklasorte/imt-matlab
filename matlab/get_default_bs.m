function bs = get_default_bs(environment)
%GET_DEFAULT_BS R23-aligned default base-station input struct.
%
%   BS = get_default_bs()
%   BS = get_default_bs(ENVIRONMENT)
%
%   ENVIRONMENT is 'urban' (default) or 'suburban'. The suburban station is at
%   20 m, and the urban station is at 18 m (ITU-R WP 5D Doc. 5D/989 Annex 4.4,
%   Table 13). To change the environment, call this function with it: setting
%   only bs.environment keeps the height (red team RT-1004).
%
%   Returns the R23 baseline single-site, single-sector base-station
%   description that drives every function in the single-sector EIRP
%   CDF-grid MVP. Callers MUST treat BS as the input contract: pass it
%   through generate_single_sector_layout, sample_ue_positions_in_sector,
%   compute_eirp_grid, and run_monte_carlo_snapshots. No function in the
%   MVP hardcodes BS values internally; overriding BS fields changes
%   simulator behaviour end to end.
%
%   Default field values (R23 7.125-8.4 GHz urban macro):
%       id                       "BS_001"            tag (string)
%       position_m               [0, 0, 18]          (x, y, z) [m]
%       azimuth_deg              0                   sector boresight [deg]
%       sector_width_deg         120                 horizontal coverage [deg]
%       height_m                 18                  redundant z [m]
%       environment              "urban"             tag (string)
%       eirp_dBm_per_100MHz      78.3                sector peak EIRP
%
%   Override example:
%       bs = get_default_bs();
%       bs.height_m       = 25;
%       bs.position_m(3)  = 25;
%       bs.azimuth_deg    = 30;
%
%   The position_m vector and height_m are kept in sync by
%   generate_single_sector_layout (height_m wins when they disagree, and
%   a warning is issued).

    if nargin < 1 || isempty(environment)
        environment = 'urban';
    end
    switch lower(char(string(environment)))
        case {'urban', 'urban_macro', 'macrourban'},          height_m = 18;
        case {'suburban', 'suburban_macro', 'macrosuburban'}, height_m = 20;
        otherwise
            error('get_default_bs:unknownEnvironment', ...
                'Unsupported environment "%s". Supported: urban, suburban.', char(string(environment)));
    end

    bs = struct();
    bs.id                  = "BS_001";
    bs.position_m          = [0, 0, height_m];
    bs.azimuth_deg         = 0;
    bs.sector_width_deg    = 120;
    bs.height_m            = height_m;
    bs.environment         = string(environment);
    bs.eirp_dBm_per_100MHz = 78.3;
end
