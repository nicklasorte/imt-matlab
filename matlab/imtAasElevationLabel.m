function label = imtAasElevationLabel(source, name)
%IMTAASELEVATIONLABEL Elevation axis label that says where 0 degrees is.
%
%   LABEL = imtAasElevationLabel(SOURCE)
%   LABEL = imtAasElevationLabel(SOURCE, NAME)
%
%   In the global (sector) frame, 0 is the horizon. In the panel frame, 0 is
%   the panel boresight, and the horizon at azimuth 0 is above it by the
%   mechanical downtilt (red team RT-1201). SOURCE is a runR23AasEirpCdfGrid
%   result, or its metadata struct. Without a frame, it's the global frame.
%   NAME (default 'Elevation') starts the label.
%
%   See also: runR23AasEirpCdfGrid (opts.outputFrame).

    arguments (Input)
        source {mustBeStructOrEmpty}
        name {mustBeTextOrEmpty} = ''
    end

    if nargin < 2 || isempty(name)
        name = 'Elevation';
    end
    md = struct();
    if isstruct(source)
        md = source;
        if isfield(source, 'metadata') && isstruct(source.metadata)
            md = source.metadata;
        end
    end
    zero = '0 = horizon';
    if isfield(md, 'outputFrame') && strcmpi(char(md.outputFrame), 'panel')
        zero = '0 = panel boresight';
        if isfield(md, 'mechanicalDowntiltDeg') && ~isempty(md.mechanicalDowntiltDeg)
            zero = sprintf('%s; horizon at %+g at azimuth 0', zero, double(md.mechanicalDowntiltDeg));
        end
    end
    label = sprintf('%s [deg]   (%s)', name, zero);
end

function mustBeTextOrEmpty(name)
% [] means the default name.
    if ~(isnumeric(name) && isempty(name))
        mustBeTextScalar(name)
    end
end
