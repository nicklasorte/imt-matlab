function imtAasCheckTimeBudget(tb)
%IMTAASCHECKTIMEBUDGET Error on an opts.ssb.timeBudget that can't be used.
%
%   imtAasCheckTimeBudget(TB)
%
%   TB is either the frame budget, struct('frame', FRAMECFG), or the simple
%   budget (numSSB, symbolsPerSSB, ssbScs_kHz, ssbPeriod_ms, dlFraction,
%   loadFactor). Three mistakes used to fall back to the simple budget, or
%   drop fields, with no message (red team RT-807):
%     - a field name that neither budget has
%     - a FRAME field that isn't a struct, [] included
%     - FRAME together with simple-budget fields
%   Unknown fields inside FRAME error too.
%
%   channelBandwidth_MHz belongs to the simple budget. The frame budget has
%   its own field with the same name.
%
%   See also: imtAasTimeWeightedGrid, imtAasDlFrameTimeBudget.

    if ~isstruct(tb) || ~isscalar(tb)
        error('imtAasTimeWeightedGrid:badTimeBudget', 'timeBudget must be a scalar struct.');
    end
    simple = {'numSSB', 'symbolsPerSSB', 'ssbScs_kHz', 'ssbPeriod_ms', ...
        'dlFraction', 'loadFactor', 'channelBandwidth_MHz'};
    names = fieldnames(tb).';
    bad = setdiff(names, [{'frame'}, simple]);
    if ~isempty(bad)
        error('imtAasTimeWeightedGrid:unknownTimeBudgetField', ...
            'Unknown timeBudget field(s): %s.', strjoin(bad, ', '));
    end
    if ~isfield(tb, 'frame')
        return;
    end
    if ~isstruct(tb.frame) || ~isscalar(tb.frame)
        error('imtAasCheckTimeBudget:badFrame', ...
            ['timeBudget.frame must be a struct. Use struct() for the default ' ...
             'frame, or leave the field out for the simple budget.']);
    end
    imtAasCheckFrameNames(tb.frame);
    mixed = intersect(names, simple);
    if ~isempty(mixed)
        error('imtAasCheckTimeBudget:mixedBudgets', ...
            ['timeBudget has both .frame and simple-budget field(s) %s. The frame ' ...
             'budget doesn''t use them; set them in .frame instead.'], strjoin(mixed, ', '));
    end
end
