function p = imtStudyPercentiles()
%IMTSTUDYPERCENTILES The percentiles that a study run keeps.
%
%   These are the percentiles of the 2.7 GHz working paper: 1 to 99, and
%   0.1 to 0.9 and 99.1 to 99.9 in steps of 0.1, with 0.01 and 99.99. The last
%   two are the smallest and largest draw when there are 10,000 draws or fewer.
%
%   See also: imtStudyRun, imtStudyReadWorkbook.

    p = unique([1:99, 0.1:0.1:1, 99:0.1:99.9, 0.01, 99.99]);
end
