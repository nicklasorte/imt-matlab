function [maxAbsErr, meanAbsErr, masksMatch] = patternError(A, B)
%PATTERNERROR Largest and mean difference of two patterns, with their masks.
%
%   [MAXABSERR, MEANABSERR, MASKSMATCH] = patternError(A, B)
%
%   The errors cover the points where both are finite (NaN when there are
%   none). MASKSMATCH is false when NaN, Inf, or -Inf appears at a point in
%   only one of them, so a partly NaN pattern can't pass (red team RT-204).
    masksMatch = isequal(size(A), size(B)) && isequal(isnan(A), isnan(B)) && ...
        isequal(A == Inf, B == Inf) && isequal(A == -Inf, B == -Inf);
    maxAbsErr = NaN;
    meanAbsErr = NaN;
    if ~isequal(size(A), size(B)), return, end
    f = isfinite(A) & isfinite(B);
    if any(f(:))
        d = abs(A(f) - B(f));
        maxAbsErr  = max(d);
        meanAbsErr = mean(d);
    end
end
