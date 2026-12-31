function mustBeStructOrEmpty(value)
%MUSTBESTRUCTOREMPTY Validator: a scalar struct, or [] for the default.
%   For arguments blocks. Text, numbers, and cells used to be read as "no
%   settings" by some functions.

    if ~(isstruct(value) && isscalar(value)) && ~(isnumeric(value) && isempty(value))
        error('mustBeStructOrEmpty:type', ...
            'Value must be a scalar struct, or [] for the default. It''s a %s of size %s.', ...
            class(value), mat2str(size(value)));
    end
end
