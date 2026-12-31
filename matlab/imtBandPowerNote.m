function note = imtBandPowerNote(band, sectorEirp_dBm, bandwidth_MHz, conducted_dBm)
%IMTBANDPOWERNOTE Text that compares a 2.7 or 4.9 GHz run's power with the ITU panel.
%
%   NOTE = imtBandPowerNote(BAND, SECTOREIRP_DBM, BANDWIDTH_MHZ, CONDUCTED_DBM)
%
%   Built from the power of the run, so it can't disagree with an override
%   (red team RT-306).
%
%   See also imtBandDefaultParams, imtBandSetChannelBandwidth.

    arguments (Input)
        band                                                                  % checked by imtBandName
        sectorEirp_dBm (1,1) {mustBeNumeric, mustBeReal, mustBeFinite}   % dBm over the channel
        bandwidth_MHz (1,1) {mustBeNumeric, mustBeReal, mustBeFinite, mustBePositive}   % MHz
        conducted_dBm (1,1) {mustBeNumeric, mustBeReal, mustBeFinite}   % dBm over the channel
    end

    watts   = 10^((conducted_dBm - 30) / 10);
    density = sectorEirp_dBm - 10 * log10(bandwidth_MHz);
    switch imtBandName(band)
        case '2p7ghz'
            note = sprintf(['Mixed assumption: ' ...
                'ITU 1 710-4 990 MHz 4x8 panel (sized for 72.28 dBm over 10 or 20 MHz) ' ...
                'driven to %.4g dBm / %g MHz. Conducted power %.4g dBm (%.0f W) ' ...
                'at boresight; holding the sector EIRP at wide steering angles ' ...
                'implies more. ITU table density is 59.27-62.28 dBm/MHz.'], ...
                sectorEirp_dBm, bandwidth_MHz, conducted_dBm, watts);
        case '4p9ghz'
            % ITU density: 72.28 dBm over 100 or 40 MHz = 52.28 or 56.26 dBm/MHz.
            itu = 72.28 - 10 * log10([100 40]);
            note = sprintf(['Mixed assumption: ITU 4x8 panel ' ...
                '(72.28 dBm over a 40 to 100 MHz channel, %.2f-%.2f dBm/MHz) ' ...
                'driven to %.4g dBm / %g MHz, %.1f to %.1f dB above the ITU ' ...
                'density. Conducted power %.4g dBm (%.0f W) at boresight; holding ' ...
                'the sector EIRP at wide steering angles implies more.'], ...
                itu(1), itu(2), sectorEirp_dBm, bandwidth_MHz, ...
                density - itu(2), density - itu(1), conducted_dBm, watts);
        otherwise
            note = '';
    end
end
