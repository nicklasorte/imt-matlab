function imtAasCheckFrameNames(cfg)
%IMTAASCHECKFRAMENAMES Error on an unknown field of a frame time budget.
%
%   imtAasCheckFrameNames(CFG)
%
%   CFG is the input of imtAasDlFrameTimeBudget. The names are checked here
%   so that runR23AasEirpCdfGrid can also check a budget that it doesn't use
%   because the SSB sweep is off (red team RT-608).
%
%   See also: imtAasDlFrameTimeBudget, imtAasCheckTimeBudget.

    % Unknown top-level fields fail closed (RT-16 / RT-27).
    known = {'scs_kHz', 'channelBandwidth_MHz', 'tdd', 'ssb', 'sib', 'pdcch', 'loadFactor', 'trs', ...
        'csirsBeamMgmt', 'prs', 'csirsUe', 'pdsch'};
    badNames = setdiff(fieldnames(cfg), known);
    if ~isempty(badNames)
        error('imtAasDlFrameTimeBudget:unknownField', ...
            'Unknown frame cfg field(s): %s.', strjoin(badNames.', ', '));
    end

    % Unknown fields inside the sub-structs fail closed too (RT-33).
    subFields = struct( ...
        'tdd',           {{'dlSlots', 'periodSlots', 'specialDlSymbols', 'ulSlots'}}, ...
        'ssb',           {{'L', 'bandwidth_MHz', 'period_ms', 'symbolsPerBlock'}}, ...
        'sib',           {{'bandwidth_MHz', 'enable', 'symbolsPerSsbPeriod'}}, ...
        'pdcch',         {{'broadcastShare', 'coresetSymbols', 'cssBandwidth_MHz'}}, ...
        'trs',           {{'bandwidth_MHz', 'enable', 'mapClass', 'numSets', 'period_ms', 'symbolsPerSet'}}, ...
        'csirsUe',       {{'enable', 'numUes', 'period_slots', 'symbolsPerUe'}}, ...
        'csirsBeamMgmt', {{'bandwidth_MHz', 'enable', 'period_ms', 'symbolsPerPeriod'}}, ...
        'prs',           {{'bandwidth_MHz', 'enable', 'period_slots', 'symbolsPerPeriod'}}, ...
        'pdsch',         {{'L', 'mappingType'}});
    subNames = fieldnames(subFields);
    for iSub = 1:numel(subNames)
        nm = subNames{iSub};
        if isfield(cfg, nm)
            if ~isstruct(cfg.(nm))
                error('imtAasDlFrameTimeBudget:badSubStruct', ...
                    'Frame cfg field %s must be a struct.', nm);
            end
            bad = setdiff(fieldnames(cfg.(nm)), subFields.(nm));
            if ~isempty(bad)
                error('imtAasDlFrameTimeBudget:unknownField', ...
                    'Unknown frame cfg field(s) %s.%s.', nm, strjoin(bad.', [', ' nm '.']));
            end
        end
    end
end
