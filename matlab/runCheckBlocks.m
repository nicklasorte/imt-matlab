function results = runCheckBlocks(name, blocks)
%RUNCHECKBLOCKS Run the check blocks of a red team test file.
%
%   RESULTS = runCheckBlocks(NAME, BLOCKS)
%
%   BLOCKS is a cell array of handles RESULTS = f(RESULTS). An error in a
%   block, or a block that records nothing, is a failure. The caller's random
%   state and warnings are restored.
%
%   Returns struct with .passed (logical) and .summary (cellstr).
%
%   See also recordCheck.

    results.summary = {};
    results.passed  = true;
    callerRng = rng;
    cleanupRng = onCleanup(@() rng(callerRng));
    wState = warning('off', 'all');
    cleanupWarn = onCleanup(@() warning(wState));
    for b = 1:numel(blocks)
        nBefore = numel(results.summary);
        try
            results = blocks{b}(results);
        catch err
            results = recordCheck(results, false, sprintf('%s stopped: %s (%s) at %s, line %d', ...
                func2str(blocks{b}), err.message, err.identifier, err.stack(1).name, err.stack(1).line));
        end
        if numel(results.summary) == nBefore
            results = recordCheck(results, false, [func2str(blocks{b}) ' recorded no check']);
        end
    end
    fprintf('\n--- %s summary ---\n', name);
    for k = 1:numel(results.summary)
        fprintf('  %s\n', results.summary{k});
    end
    if results.passed
        fprintf('  ALL TESTS PASSED\n');
    else
        fprintf('  TESTS FAILED\n');
    end
end
