function figs = plotR23AasPointingWeightedMap(out, quantity)
%PLOTR23AASPOINTINGWEIGHTEDMAP Probability-weighted max-EIRP main-beam map.
%
%   FIGS = plotR23AasPointingWeightedMap(OUT)
%   FIGS = plotR23AasPointingWeightedMap(OUT, QUANTITY)
%
%   OUT is the struct returned by runR23AasEirpCdfGrid with
%   opts.pointingWeightedMap = true. QUANTITY is one of:
%       'eirp'   (default) plots OUT.pointingWeightedMap.eirpWeightedDbm
%       'gain'             plots OUT.pointingWeightedMap.gainWeightedDbi
%
%   Each cell shows the max-EIRP main beam (the PEAK sector EIRP / peak
%   antenna gain, which is essentially constant) scaled by the probability
%   the array actually steers there: the "worst-case-but-likely" main-beam
%   map for the FSS-zone (0,0) analysis. Cells the beam never points to are
%   -Inf. This is antenna-face EIRP / gain only - it is NOT path loss.
%
%   The EIRP map is drawn in dBm per 1 MHz.
%
%   See also: runR23AasEirpCdfGrid, plotR23AasPointingHeatmap,
%             plotR23AasPointingHistogram, imtAasHeatmapStyle.

    if nargin < 1 || isempty(out) || ~isstruct(out)
        error('plotR23AasPointingWeightedMap:invalidOut', ...
            'OUT must be the struct returned by runR23AasEirpCdfGrid.');
    end
    if ~isfield(out, 'pointingWeightedMap') || ...
            ~isstruct(out.pointingWeightedMap) || ...
            isempty(out.pointingWeightedMap.eirpWeightedDbm)
        error('plotR23AasPointingWeightedMap:noWeightedMap', ...
            ['OUT.pointingWeightedMap is missing or empty. Re-run with ' ...
             'opts.pointingWeightedMap = true.']);
    end
    if nargin < 2 || isempty(quantity)
        quantity = 'eirp';
    end
    if isstring(quantity) && isscalar(quantity)
        quantity = char(quantity);
    end
    if ~ischar(quantity)
        error('plotR23AasPointingWeightedMap:badQuantity', ...
            'QUANTITY must be ''eirp'' or ''gain''.');
    end

    pw = out.pointingWeightedMap;
    az = double(pw.azGrid(:).');
    el = double(pw.elGrid(:).');

    switch lower(quantity)
        case 'eirp'
            M       = pw.eirpWeightedDbm - imtAasPer1MHzDb(out);
            cbLabel = 'Weighted EIRP [dBm / 1 MHz]';
        case 'gain'
            M       = pw.gainWeightedDbi;
            cbLabel = 'Weighted gain [dBi]';
        otherwise
            error('plotR23AasPointingWeightedMap:badQuantity', ...
                'QUANTITY must be ''eirp'' or ''gain''.');
    end

    envTag = '';
    if isfield(out, 'metadata') && isfield(out.metadata, 'environment')
        envTag = char(out.metadata.environment);
    end
    numMc = 0;
    if isfield(out, 'stats') && isfield(out.stats, 'numMc')
        numMc = double(out.stats.numMc);
    end
    numBeams = 0;
    if isfield(out, 'stats') && isfield(out.stats, 'numBeams')
        numBeams = double(out.stats.numBeams);
    end

    % The map is in the run's output frame, so elevation 0 is the horizon only
    % in the global frame (red team RT-501).
    elLabel = 'Pointing elevation [deg]   (0 = horizon)';
    if isstruct(pw) && isfield(pw, 'frame') && strcmp(pw.frame, 'panel')
        elLabel = 'Pointing elevation [deg]   (0 = panel boresight)';
    end
    figs = renderWeightedMap(az, el, M, ...
        titleFor(imtAasModelLabel(out), lower(quantity), envTag, numMc, numBeams), cbLabel, elLabel);
end

% =====================================================================

function txt = titleFor(modelLabel, quantity, envTag, numMc, numBeams)
    head = [modelLabel ' max-EIRP main beam weighted by pointing probability'];
    body = sprintf( ...
        ['%s, worst-case-but-likely (env=%s, numMc=%d, ' ...
         'numUesPerSector=%d)'], quantity, envTag, numMc, numBeams);
    txt = sprintf('%s\n%s', head, body);
end

function fig = renderWeightedMap(az, el, gridVals, titleText, cbLabel, elLabel)
    fig = imtAasFigure('Name', 'R23 AAS Pointing-Weighted Map');
    ax  = axes(fig);
    imtAasDrawMap(ax, el, az, gridVals);
    xlabel(ax, elLabel);
    ylabel(ax, 'Pointing azimuth [deg]    (relative to sector boresight)');
    title(ax, titleText);
    cb = colorbar(ax);
    ylabel(cb, cbLabel);
    if exist('imtAasHeatmapStyle', 'file') == 2
        imtAasHeatmapStyle(ax);
    end
end
