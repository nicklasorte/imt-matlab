function out = imtAasCreateDefaultSectorEirpGrid(Nues, deployment, opts)
%IMTAASCREATEDEFAULTSECTOREIRPGRID End-to-end helper for a UE-driven sector EIRP grid.
%
%   OUT = imtAasCreateDefaultSectorEirpGrid()
%   OUT = imtAasCreateDefaultSectorEirpGrid(NUES)
%   OUT = imtAasCreateDefaultSectorEirpGrid(NUES, DEPLOYMENT)
%   OUT = imtAasCreateDefaultSectorEirpGrid(NUES, DEPLOYMENT, OPTS)
%
%   Convenience wrapper around the UE-driven sector EIRP pipeline:
%
%       params = imtAasDefaultParams();
%       sector = imtAasSingleSectorParams(deployment, params);
%       beams  = imtAasGenerateBeamSet(Nues, sector, opts);
%       out    = imtAasSectorEirpGridFromBeams(azGridDeg, elGridDeg, ...
%                                              beams, params, opts);
%
%   Defaults:
%       NUES        params.numUesPerSector  (3)
%       DEPLOYMENT  'macroUrban'
%       azGridDeg   -180:1:180
%       elGridDeg    -90:1:90
%       seed         1
%
%   OPTS may override:
%       .azGridDeg
%       .elGridDeg
%       .seed
%       .splitSectorPower
%   plus any field accepted by imtAasGenerateBeamSet or
%   imtAasSectorEirpGridFromBeams. Any other field is an error (unknownOption).
%
%   Output: same fields as imtAasSectorEirpGridFromBeams, plus:
%       out.sector  the imtAasSingleSectorParams sector struct
%       out.ue      ue struct (passthrough from imtAasGenerateBeamSet)
%
%   Antenna-face EIRP only - no path loss, receiver gain, or I/N.
%
%   See also: imtAasSectorEirpGridFromBeams, imtAasGenerateBeamSet,
%             imtAasSingleSectorParams, imtAasDefaultParams.

    params = imtAasDefaultParams();

    if nargin < 1 || isempty(Nues)
        Nues = params.numUesPerSector;
    end
    if nargin < 2 || isempty(deployment)
        deployment = 'macroUrban';
    end
    if nargin < 3 || isempty(opts)
        opts = struct();
    end
    if ~isstruct(opts)
        error('imtAasCreateDefaultSectorEirpGrid:invalidOpts', ...
            'OPTS must be a struct (or [] for defaults).');
    end
    beamNames = {'seed', 'azRelDeg', 'r_m', 'ueHeight_m', 'applyLimits', ...
        'clampElevation'};                                      % imtAasGenerateBeamSet
    eirpNames = {'sectorEirpDbm', 'splitSectorPower', 'aggregationMode', 'returnPerBeam', ...
        'normalizeEachBeamToPeak', 'computeGain', 'beamPrep'};  % imtAasSectorEirpGridFromBeams
    imtAasCheckOptionNames(opts, [{'azGridDeg', 'elGridDeg'}, beamNames, eirpNames], ...
        'imtAasCreateDefaultSectorEirpGrid');

    sector = imtAasSingleSectorParams(deployment, params);
    if strncmp(sector.deployment, 'micro', 5)
        % This wrapper always uses the macro 8 x 16 panel at 78.3 dBm, which
        % is 16.8 dB above the ITU small cell (red team RT-406).
        error('imtAasCreateDefaultSectorEirpGrid:macroOnly', ...
            ['Deployment "%s" needs the 8 x 8 small-cell panel. Use ' ...
             'runR23AasEirpCdfGrid with aasGeometryPreset = ''r23_micro_8x8'' ' ...
             'and environment = ''micro'' or ''microSuburban''.'], sector.deployment);
    end

    beamOpts = keepFields(opts, beamNames);
    if ~(isfield(beamOpts, 'seed') && ~isempty(beamOpts.seed))
        beamOpts.seed = 1;
    end
    beams = imtAasGenerateBeamSet(Nues, sector, beamOpts);
    if ~isfield(beams, 'steerAzDeg')
        % applyLimits = false: steer at the raw UE angles.
        beams.steerAzDeg = beams.rawSteerAzDeg;
        beams.steerElDeg = beams.rawSteerElDeg;
    end

    if isfield(opts, 'azGridDeg') && ~isempty(opts.azGridDeg)
        azGridDeg = opts.azGridDeg;
    else
        azGridDeg = -180:1:180;
    end
    if isfield(opts, 'elGridDeg') && ~isempty(opts.elGridDeg)
        elGridDeg = opts.elGridDeg;
    else
        elGridDeg = -90:1:90;
    end

    out = imtAasSectorEirpGridFromBeams(azGridDeg, elGridDeg, ...
        beams, params, keepFields(opts, eirpNames));

    out.sector = sector;
    out.ue     = beams.ue;
end

function s = keepFields(s, names)
% Only the fields of S that are in NAMES.
    s = rmfield(s, setdiff(fieldnames(s), names));
end
