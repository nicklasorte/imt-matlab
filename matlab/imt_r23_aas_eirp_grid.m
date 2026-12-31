function out = imt_r23_aas_eirp_grid(azGrid, elGrid, cfg, azim_i, elev_i)
%IMT_R23_AAS_EIRP_GRID Deterministic per-direction EIRP for the R23 AAS.
%
%   OUT = imt_r23_aas_eirp_grid(AZGRID, ELGRID, CFG, AZIM_I, ELEV_I)
%
%   Evaluates the R23 7.125-8.4 GHz extended-AAS antenna pattern on a
%   regular azimuth x elevation grid and returns per-cell composite gain,
%   EIRP per 100 MHz, and EIRP spectral density in dBW/Hz, plus the grid
%   metadata. No path loss / clutter / FDR / victim antenna is applied.
%
%   Inputs (all optional):
%       AZGRID   1xNaz vector of observation azimuths [deg].
%                Default: -180:1:180.
%       ELGRID   1xNel vector of observation elevations [deg].
%                Default: -90:1:90.
%       CFG      AAS configuration struct (see imt_r23_aas_defaults).
%                Default: imt_r23_aas_defaults('macroUrban').
%       AZIM_I   beam pointing azimuth [deg]. Default: 0.
%       ELEV_I   beam pointing elevation [deg]. Default places the beam
%                at the combined sub-array + mechanical downtilt:
%                    elev_i = -(cfg.subarray.downtiltDeg
%                              + cfg.mechanicalDowntiltDeg)
%                For R23 defaults this is -9 deg.
%
%   Output struct OUT:
%       .azGrid              1xNaz observation azimuths
%       .elGrid              1xNel observation elevations
%       .AZ                  Naz x Nel ndgrid azimuth array
%       .EL                  Naz x Nel ndgrid elevation array
%       .gain_dBi            Naz x Nel composite gain [dBi]
%       .eirp_dBm            Naz x Nel EIRP over the channel [dBm]
%       .eirp_dBm_per100MHz  Naz x Nel EIRP density [dBm/100 MHz]. It equals
%                            .eirp_dBm when cfg.bandwidthMHz is 100.
%       .eirp_dBW_perHz      Naz x Nel EIRP spectral density [dBW/Hz]
%       .cfg                 echoed configuration struct
%       .beamAzimDeg         scalar beam pointing azimuth used
%       .beamElevDeg         scalar beam pointing elevation used
%
%   Spectral-density conversion:
%       eirp_dBm_per100MHz = eirp_dBm + 10*log10(100 / cfg.bandwidthMHz)
%       eirp_dBW_perHz     = eirp_dBm - 30 - 10*log10(BW_Hz)
%   with BW_Hz = cfg.bandwidthMHz * 1e6. cfg.txPower_dBm is the conducted
%   power over the whole channel.

    arguments (Input)
        azGrid {mustBeNumeric, mustBeReal, mustBeFinite, mustBeVectorOrEmpty} = []   % deg
        elGrid {mustBeNumeric, mustBeReal, mustBeFinite, mustBeVectorOrEmpty} = []   % deg
        cfg {mustBeStructOrEmpty} = []
        azim_i {mustBeNumeric, mustBeReal} = []   % deg
        elev_i {mustBeNumeric, mustBeReal} = []   % deg
    end

    if nargin < 1 || isempty(azGrid); azGrid = -180:1:180; end
    if nargin < 2 || isempty(elGrid); elGrid =  -90:1:90;  end
    if nargin < 3 || isempty(cfg);    cfg    = imt_r23_aas_defaults('macroUrban'); end

    % default beam pointing: combined sub-array + mechanical downtilt
    if nargin < 4 || isempty(azim_i); azim_i = 0; end
    if nargin < 5 || isempty(elev_i)
        subDown  = 0;
        mechDown = 0;
        if isfield(cfg, 'subarray') && isstruct(cfg.subarray) && ...
                isfield(cfg.subarray, 'downtiltDeg')
            subDown = cfg.subarray.downtiltDeg;
        end
        if isfield(cfg, 'mechanicalDowntiltDeg')
            mechDown = cfg.mechanicalDowntiltDeg;
        end
        elev_i = -(subDown + mechDown);
    end

    azGrid = azGrid(:).';
    elGrid = elGrid(:).';

    [AZ, EL] = ndgrid(azGrid, elGrid);

    bw_MHz = 100;
    if isfield(cfg, 'bandwidthMHz') && ~isempty(cfg.bandwidthMHz)
        bw_MHz = cfg.bandwidthMHz;
    end
    if ~(isnumeric(bw_MHz) && isreal(bw_MHz) && isscalar(bw_MHz) && ...
            isfinite(bw_MHz) && bw_MHz > 0)
        error('imt_r23_aas_eirp_grid:badBandwidth', ...
            'cfg.bandwidthMHz must be a finite positive scalar.');
    end
    bw_Hz = double(bw_MHz) * 1e6;

    [eirp_dBm, gain_dBi] = imt_aas_bs_eirp(AZ, EL, azim_i, elev_i, cfg);

    eirp_dBW_perHz = eirp_dBm - 30 - 10 .* log10(bw_Hz);
    % Density over 100 MHz, not the channel total (red team RT-206).
    eirp_dBm_per100MHz = eirp_dBm;
    if bw_MHz ~= 100
        eirp_dBm_per100MHz = eirp_dBm + 10 .* log10(100 / double(bw_MHz));
    end

    out = struct();
    out.azGrid             = azGrid;
    out.elGrid             = elGrid;
    out.AZ                 = AZ;
    out.EL                 = EL;
    out.gain_dBi           = gain_dBi;
    out.eirp_dBm           = eirp_dBm;
    out.eirp_dBm_per100MHz = eirp_dBm_per100MHz;
    out.eirp_dBW_perHz     = eirp_dBW_perHz;
    out.cfg                = cfg;
    out.beamAzimDeg        = azim_i;
    out.beamElevDeg        = elev_i;
end

function mustBeVectorOrEmpty(v)
% [] means the default grid. A matrix used to be read as one long vector.
    if ~isempty(v) && ~isvector(v)
        error('mustBeVectorOrEmpty:size', 'Value must be a vector, or [] for the default grid.');
    end
end
