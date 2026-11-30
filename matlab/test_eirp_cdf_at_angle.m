function results = test_eirp_cdf_at_angle()
%TEST_EIRP_CDF_AT_ANGLE Unit tests for eirp_cdf_at_angle.
%
%   RESULTS = test_eirp_cdf_at_angle()
%
%       C1.  uint32 counts (the streaming aggregator's class) give a
%            fractional CDF, not one rounded to 0 / 1 by integer division.
%       C2.  double counts give the same CDF.
%       C3.  The nearest grid cell is used, and edges are returned as-is.
%       C4.  An empty cell returns an all-zero CDF.
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;

    % 2 az x 1 el grid, 3 bins. Cell (az=10, el=0) holds counts [1 2 1].
    s.azGrid   = [0 10];
    s.elGrid   = 0;
    s.binEdges = [0 1 2 3];
    s.counts   = zeros(2, 1, 3, 'uint32');
    s.counts(2, 1, :) = uint32([1 2 1]);

    % Expected by hand: cumsum([1 2 1]) / 4 = [0.25 0.75 1.00].
    expCdf = [0.25; 0.75; 1.00];

    [c1, e1] = eirp_cdf_at_angle(s, 10, 0);
    results = check(results, isa(c1, 'double') && max(abs(c1(:) - expCdf)) < 1e-12, ...
        sprintf('C1: uint32 counts -> CDF %s (expected [0.25 0.75 1])', mat2str(c1(:).', 4)));

    sd = s; sd.counts = double(s.counts);
    c2 = eirp_cdf_at_angle(sd, 10, 0);
    results = check(results, max(abs(c2(:) - expCdf)) < 1e-12, ...
        'C2: double counts give the same CDF');

    % 8.9 deg is nearest to the az = 10 cell; edges come back unchanged.
    c3 = eirp_cdf_at_angle(s, 8.9, 0.4);
    results = check(results, max(abs(c3(:) - expCdf)) < 1e-12 && isequal(e1, s.binEdges), ...
        'C3: nearest cell used and edges returned unchanged');

    % Cell (az=0) has no counts: expected all zeros.
    c4 = eirp_cdf_at_angle(s, 0, 0);
    results = check(results, all(c4(:) == 0), 'C4: empty cell -> all-zero CDF');

    fprintf('\n--- test_eirp_cdf_at_angle summary ---\n');
    for k = 1:numel(results.summary)
        fprintf('  %s\n', results.summary{k});
    end
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end

function r = check(r, cond, msg)
    if cond
        r.summary{end+1} = ['PASS  ' msg];
    else
        r.summary{end+1} = ['FAIL  ' msg];
        r.passed = false;
    end
end
