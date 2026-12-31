function params = imtBandSetChannelBandwidth(params, bandwidth_MHz)
%IMTBANDSETCHANNELBANDWIDTH Change the channel width at constant dBm/MHz.
%
%   PARAMS = imtBandSetChannelBandwidth(PARAMS, BANDWIDTH_MHZ)
%
%   PARAMS is a nested params struct from imtBandDefaultParams or
%   r23DefaultParams. Params without metadata.band are 7 GHz. The power is an
%   EIRP density, so the sector EIRP follows the channel width (red team
%   RT-303; 7 GHz by owner decision, 2026-12-31):
%
%       2.7 and 4.9 GHz: sector EIRP = tier density + 10*log10(BANDWIDTH_MHZ)
%                        conducted power = sector EIRP - antenna gain
%       7 GHz:           sector EIRP and conducted power both change by
%                        10*log10(BANDWIDTH_MHZ / width they were set for)
%
%   The antenna gain doesn't change. For example, 65 dBm/MHz is 85 dBm over
%   100 MHz and 88.01 dBm over 200 MHz, and the 7 GHz default of 78.3 dBm over
%   100 MHz is 81.31 dBm over 200 MHz. ITU source for 7 GHz: WP 5D
%   Annex 4.15 to Doc. 5D/1191, Tables 4A-2 and 4A-48, Note 3.
%   To hold the total EIRP instead, set maxEirpPerSector_dBm yourself.
%
%   See also imtBandDefaultParams, r23ScenarioPreset, runR23AasEirpCdfGrid.

    if ~isstruct(params) || ~isfield(params, 'metadata') || ...
            ~isfield(params, 'bs') || ~isfield(params, 'aas')
        error('imtBandSetChannelBandwidth:badParams', ...
            'PARAMS must come from imtBandDefaultParams or r23DefaultParams.');
    end
    if ~(isnumeric(bandwidth_MHz) && isreal(bandwidth_MHz) && ...
            isscalar(bandwidth_MHz) && isfinite(bandwidth_MHz) && bandwidth_MHz > 0)
        error('imtBandSetChannelBandwidth:badBandwidth', ...
            'BANDWIDTH_MHZ must be a finite positive scalar.');
    end

    band = '7ghz';
    if isfield(params.metadata, 'band') && ~isempty(params.metadata.band)
        band = imtBandName(params.metadata.band);
    end
    if strcmp(band, '7ghz')
        builtFor = 100;
        if isfield(params.metadata, 'tierEirpBandwidth_MHz')
            builtFor = double(params.metadata.tierEirpBandwidth_MHz);
        end
        shift_dB = 10 * log10(double(bandwidth_MHz) / builtFor);
        params.bs.channelBandwidth_MHz = double(bandwidth_MHz);
        params.bs.maxEirpPerSector_dBm = params.bs.maxEirpPerSector_dBm + shift_dB;
        params.bs.conductedPower_dBm   = params.bs.conductedPower_dBm + shift_dB;
        params.aas.conductedPowerPerSubarrayBeforeOhmic_dBm = ...
            params.aas.conductedPowerPerSubarrayBeforeOhmic_dBm + shift_dB;
        params.metadata.tierEirpBandwidth_MHz = double(bandwidth_MHz);
        return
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
