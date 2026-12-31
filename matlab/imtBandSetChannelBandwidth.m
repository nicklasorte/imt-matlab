function params = imtBandSetChannelBandwidth(params, bandwidth_MHz)
%IMTBANDSETCHANNELBANDWIDTH Change the channel width at constant dBm/MHz.
%
%   PARAMS = imtBandSetChannelBandwidth(PARAMS, BANDWIDTH_MHZ)
%
%   PARAMS is a nested params struct from imtBandDefaultParams for band
%   '2p7ghz' or '4p9ghz'. A power tier is an EIRP density, so the sector EIRP
%   follows the channel width (red team RT-303):
%
%       sector EIRP     = tier density + 10*log10(BANDWIDTH_MHZ)
%       conducted power = sector EIRP - antenna gain (the gain is unchanged)
%
%   For example, 65 dBm/MHz is 85 dBm over 100 MHz and 88.01 dBm over 200 MHz.
%   To hold the total EIRP instead, set maxEirpPerSector_dBm yourself.
%
%   See also imtBandDefaultParams, r23ScenarioPreset, runR23AasEirpCdfGrid.

    if ~isstruct(params) || ~isfield(params, 'metadata') || ...
            ~isfield(params.metadata, 'band') || ...
            ~any(strcmp(imtBandName(params.metadata.band), {'2p7ghz', '4p9ghz'}))
        error('imtBandSetChannelBandwidth:noTier', ...
            'PARAMS must come from imtBandDefaultParams for ''2p7ghz'' or ''4p9ghz''.');
    end
    if ~(isnumeric(bandwidth_MHz) && isreal(bandwidth_MHz) && ...
            isscalar(bandwidth_MHz) && isfinite(bandwidth_MHz) && bandwidth_MHz > 0)
        error('imtBandSetChannelBandwidth:badBandwidth', ...
            'BANDWIDTH_MHZ must be a finite positive scalar.');
    end

    numPolarizations = 2;
    eirp_dBm = double(params.bs.eirpDensityLimit_dBmPerMHz) + ...
        10 * log10(double(bandwidth_MHz));
    conducted_dBm = eirp_dBm - params.bs.peakGain_dBi;

    params.bs.channelBandwidth_MHz = double(bandwidth_MHz);
    params.bs.maxEirpPerSector_dBm = eirp_dBm;
    params.bs.conductedPower_dBm   = conducted_dBm;
    params.aas.conductedPowerPerSubarrayBeforeOhmic_dBm = conducted_dBm - ...
        10 * log10(params.aas.numRows * params.aas.numColumns * numPolarizations);
    params.metadata.tierEirpBandwidth_MHz = double(bandwidth_MHz);
    params.metadata.powerAssumptionNote = imtBandPowerNote( ...
        params.metadata.band, eirp_dBm, bandwidth_MHz, conducted_dBm);
end
