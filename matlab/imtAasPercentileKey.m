function key = imtAasPercentileKey(p)
%IMTAASPERCENTILEKEY Field name for a percentile: p095, p099_5, p000_01.
%
%   Whole percentiles keep three digits. A fraction follows an underscore,
%   so that 99.5, 99.9, and 99.99 have different names (red team RT-1212).

    arguments (Input)
        p (1,1) {mustBeNumeric, mustBeReal, mustBeFinite, mustBeInRange(p, 0, 100)}   % percent
    end

    whole = floor(p + 1e-9);
    key = sprintf('p%03d', whole);
    frac = regexprep(sprintf('%.9f', max(p - whole, 0)), '^0\.|0+$', '');
    if ~isempty(frac)
        key = [key '_' frac];
    end
end
