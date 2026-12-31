function results = recordCheck(results, ok, label)
%RECORDCHECK Add one PASS or FAIL line to a test result struct.
%   See also runCheckBlocks.
    if ok
        results.summary{end+1} = ['PASS  ' label];
    else
        results.summary{end+1} = ['FAIL  ' label];
        results.passed = false;
    end
end
