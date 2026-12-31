function results = test_redteam_w2_part08()
%TEST_REDTEAM_W2_PART08 Checks for red team wave 2, part 8 (RT-801 to RT-813).
%   Findings: reviews/red-team/2026-12-30-part-08.md. The hand counts use the
%   default frame: 30 kHz, DDDSU, 20 ms = 40 slots = 560 symbols, 416 of them
%   downlink.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@rt801, @rt802, @rt803, @rt803b, @rt804, @rt805, @rt805b, ...
        @rt806, @rt807, @rt808, @rt809, @rt810, @rt811, @rt812, @rt813});
end

function o = run(varargin)
    o = runR23AasEirpCdfGrid('numMc', 40, 'seed', 7, 'azGridDeg', -60:20:60, ...
        'elGridDeg', -12:6:6, 'percentiles', [25 50 90 95 99], varargin{:});
end

function v = bruteQuantile(stats, i, j, pct, pOn, levels, weights)
% Nearest-rank quantile of traffic draws plus point masses, by sorting.
    m = 0.5 * (stats.binEdges(1:end-1) + stats.binEdges(2:end));
    c = double(squeeze(stats.counts(i, j, :))).';
    x = [m, levels(:).']; w = [pOn * c / sum(c), weights(:).'];
    [x, k] = sort(x); F = cumsum(w(k));
    v = zeros(1, numel(pct));
    for n = 1:numel(pct)
        v(n) = x(find(F >= pct(n) / 100 - 1e-9, 1));
    end
end

function d = worstBrute(o, A, pOn, levelFcn, weights)
    d = 0;
    for i = 1:size(A.values, 1)
        for j = 1:size(A.values, 2)
            b = bruteQuantile(o.stats, i, j, A.percentiles, pOn, levelFcn(i, j), weights);
            a = reshape(A.values(i, j, :), 1, []);
            e = abs(a - b); e(a == b) = 0;            % -Inf equals -Inf
            d = max([d, e]);
        end
    end
end

function r = rt801(r)
    % One UE's beam at full density on each resource element, plus 3 dB DM-RS.
    o = run('epre', struct(), 'subband', struct());
    want = o.subband.stats.max_dBm + 20 + 3;
    r = recordCheck(r, max(abs(o.epre.perRePeakEnvelope_dBm(:) - want(:))) <= 1e-9, ...
        'RT-801: the per-RE worst case is the full-density envelope plus the boost');
    P = o.epre.perRePeakPercentileMaps.values; S = o.subband.percentileMaps.values + 23;
    r = recordCheck(r, max(abs(P(:) - S(:))) <= 1e-9, ...
        'RT-801: so are the per-RE percentile maps');
    q = run('epre', struct()); b = run();
    r = recordCheck(r, isequal(q.epre.perRePeakEnvelope_dBm, o.epre.perRePeakEnvelope_dBm) && ...
        isempty(q.subband) && isequal(q.stats.counts, b.stats.counts) && ...
        isequal(q.percentileMaps.values, b.percentileMaps.values), ...
        'RT-801: the sub-band option isn''t needed, and the traffic result doesn''t change');
end

function r = rt802(r)
    % 240 subcarriers x 30 kHz = 7.2 MHz; 48 blocks = 17.28 MHz; 52 blocks = 18.72 MHz.
    o = run('ssb', struct('timeBudget', struct('frame', struct())));
    aP = (32 * 0.072 + (96 + 6.4) * 0.1728 + 4 * 0.1872) / 560;        % 0.037049
    aU = 62.016 / 560;
    S = mean(10.^(o.ssb.perBeamEirpDbm / 10), 3); T = o.stats.mean_lin_mW;
    d = o.timeWeighted.avg_dBm - 10*log10(aP * S + aU * T);
    r = recordCheck(r, max(abs(d(:))) <= 1e-9, ...
        'RT-802: each sweep signal has the power of its own bandwidth');
    want = max(o.stats.max_dBm, o.ssb.envelope_dBm + 10*log10(0.1872));
    r = recordCheck(r, max(abs(o.timeWeighted.peak_dBm(:) - want(:))) <= 1e-9, ...
        'RT-802: the sweep peak is 7.28 dB below the sector EIRP');
    share = aP * S ./ (aP * S + aU * T);
    r = recordCheck(r, max(abs(o.timeWeighted.sweepShareOfAvg(:) - share(:))) <= 1e-12 && ...
        abs(o.timeWeighted.alphaSweep - 138.4 / 560) <= 1e-12, ...
        'RT-802: the time share is unchanged by the bandwidth');
    o = run('ssb', struct());                                 % simple budget: SSB only
    d = o.timeWeighted.avg_dBm - 10*log10(32 / 560 * 0.072 * mean(10.^(o.ssb.perBeamEirpDbm / 10), 3) + ...
        o.timeWeighted.alphaUe * o.stats.mean_lin_mW);
    want = max(o.stats.max_dBm, o.ssb.envelope_dBm + 10*log10(0.072));
    r = recordCheck(r, max(abs(d(:))) <= 1e-9 && ...
        max(abs(o.timeWeighted.peak_dBm(:) - want(:))) <= 1e-9, 'RT-802: same for the simple budget');
    p = r23DefaultParams(); p.bs.channelBandwidth_MHz = 20;
    o = run('params', p, 'ssb', struct());
    r = recordCheck(r, abs(o.timeWeighted.alphaSweepPower - 32 / 560 * 0.36) <= 1e-12, ...
        'RT-802: in a 20 MHz channel, the SSB fills 7.2/20 of the power');
    o = run('ssb', struct('timeBudget', struct('frame', struct( ...
        'ssb', struct('bandwidth_MHz', 100), 'sib', struct('bandwidth_MHz', 100), ...
        'pdcch', struct('cssBandwidth_MHz', 100), 'trs', struct('bandwidth_MHz', 100)))));
    r = recordCheck(r, abs(o.timeWeighted.alphaSweepPower - o.timeWeighted.alphaSweep) <= 1e-12, ...
        'RT-802: the bandwidths can be set');
end

function r = rt803(r)
    o = run('ssb', struct('timeBudget', struct('frame', struct())), ...
        'activityWeightedCdf', true, 'activityModel', 'frame');
    A = o.activityWeightedPercentileMaps;
    t = [32, 102.4, 4] / 560; w = [0.072 0.1728 0.1872];
    lev = @(i, j) [reshape(squeeze(o.ssb.perBeamEirpDbm(i, j, :)) + 10*log10(w), 1, []), -Inf];
    wt = [reshape(repmat(t / 8, 8, 1), 1, []), 1 - 138.4/560 - 62.016/560];
    d = worstBrute(o, A, 62.016 / 560, lev, wt);
    r = recordCheck(r, d <= 1e-9, sprintf( ...
        'RT-803: frame percentiles match one point mass per beam (worst %.2g dB)', d));
    r = recordCheck(r, strcmpi(A.offFloorUses, 'perBeam'), 'RT-803: perBeam is the default');
    for u = {'timeAvg', 'envelope'}
        q = run('ssb', struct('timeBudget', struct('frame', struct())), 'activityWeightedCdf', true, ...
            'activityModel', 'frame', 'activityOffFloorUses', u{1});
        if strcmp(u{1}, 'timeAvg')
            aP = (32 * 0.072 + 102.4 * 0.1728 + 4 * 0.1872) / 138.4;
            L = q.ssb.timeAvg_dBm + 10*log10(aP);
        else
            L = q.ssb.envelope_dBm + 10*log10(0.1872);
        end
        d = worstBrute(q, q.activityWeightedPercentileMaps, 62.016 / 560, ...
            @(i, j) [L(i, j) -Inf], [138.4/560, 1 - 138.4/560 - 62.016/560]);
        r = recordCheck(r, d <= 1e-9, ['RT-803: the single-level choice ' u{1} ' still works']);
    end
end

function r = rt804(r)
    f = @(n) imtAasEpreOffsets(struct('includePtrs', true, 'pdschLayers', n, ...
        'dmrsCdmGroupsNoData', 1));
    ok = f(4).ptrsBoostDb == 6 && abs(f(4).ptrsBoostOverTotalDb - (6 - 10*log10(4))) <= 1e-12 && ...
        f(4).hottestBoostDb <= 0.01 && f(1).hottestBoostDb == 0;
    r = recordCheck(r, ok, 'RT-804: +6 dB on one of four layers is 0 dB over the total');
    id = 'runR23AasEirpCdfGrid:epreLayersMismatch';
    r = recordCheck(r, warns(@() run('epre', struct('includePtrs', true, 'pdschLayers', 4)), id), 'RT-804: more PT-RS layers than the run has warns');
    r = recordCheck(r, ~warns(@() run('layering', struct('rank', 4, 'maxTotalLayers', 12), ...
        'epre', struct('includePtrs', true, 'pdschLayers', 4)), id), 'RT-804: rank 4 with four PT-RS layers doesn''t');
end

function tf = warns(f, id)
% True when F raises the warning ID. It becomes an error, so a later warning
% can't hide it.
    state = warning;
    warning('error', id); %#ok<CTPCT>
    tf = strcmp(thrownId(f), id);
    warning('on', id);
    warning(state);
end

function r = rt805(r)
    b = imtAasDlFrameTimeBudget();
    % Sweep 32 + 8*12 + 6.4 + 4 = 138.4. UE 5.12 + 3 + 0.2*(416 - 141.4 - 5.12).
    r = recordCheck(r, abs(b.alphaSweep - 138.4/560) <= 1e-12 && ...
        abs(b.alphaUe - 62.016/560) <= 1e-12 && abs(b.breakdown.sib.alpha - 96/560) <= 1e-12, ...
        'RT-805: the default counts one SIB1 message per SSB beam');
    b = imtAasDlFrameTimeBudget(struct('ssb', struct('L', 4)));
    r = recordCheck(r, abs(b.breakdown.sib.alpha - 48/560) <= 1e-12, 'RT-805: 4 beams, 4 messages');
    b = imtAasDlFrameTimeBudget(struct('sib', struct('symbolsPerSsbPeriod', 12)));
    r = recordCheck(r, abs(b.breakdown.sib.alpha - 12/560) <= 1e-12, 'RT-805: a given total still wins');
end

function r = rt805b(r)
    % TS 38.331: SIB1 repeats every 20 ms for multiplexing pattern 1, whatever
    % the SSB period is. 96 symbols of the 560 in 20 ms.
    ok = true;
    for T = [5 10 20 40 80 160]
        b = imtAasDlFrameTimeBudget(struct('ssb', struct('period_ms', T)));
        ok = ok && abs(b.breakdown.sib.alpha - 96/560) <= 1e-12;
    end
    r = recordCheck(r, ok, 'RT-805: the default SIB1 share doesn''t depend on the SSB period');
    msg = '';
    try
        imtAasDlFrameTimeBudget(struct('tdd', struct('dlSlots', 1, 'specialDlSymbols', 0)));
    catch e
        msg = e.message;
    end
    r = recordCheck(r, contains(msg, 'sib.symbolsPerSsbPeriod'), ...
        'RT-805: when the signals don''t fit, the error names the SIB1 setting');
end

function r = rt803b(r)
    % 20 MHz: SSB and the other signals fill 7.2, 17.28, and 18.72 of 20 MHz.
    p = r23DefaultParams(); p.bs.channelBandwidth_MHz = 20;
    o = run('params', p, 'ssb', struct(), 'activityWeightedCdf', true, 'activityModel', 'frame');
    A = o.activityWeightedPercentileMaps; t = [32 102.4 4] / 560; w = [0.36 0.864 0.936];
    lev = @(i, j) [reshape(squeeze(o.ssb.perBeamEirpDbm(i, j, :)) + 10*log10(w), 1, []), -Inf];
    d = worstBrute(o, A, 62.016/560, lev, [reshape(repmat(t / 8, 8, 1), 1, []), 1 - 200.416/560]);
    r = recordCheck(r, d <= 1e-9, sprintf('RT-803: same in a 20 MHz channel (worst %.2g dB)', d));
end

function r = rt806(r)
    % Simple budget: alphaUe = (0.75 - 32/560) * 0.2 = 0.138571.
    id = 'runR23AasEirpCdfGrid:activityModelMismatch';
    f = @(p) run('ssb', struct(), 'activityWeightedCdf', true, ...
        'tddActivityFactor', 1, 'networkLoadingFactor', p);
    a = warns(@() f((0.75 - 32/560) * 0.2), id);
    b = warns(@() f((0.75 - 32/560) * 0.2 + 0.0022), id);
    r = recordCheck(r, ~a && b, ...
        'RT-806: the check compares with the budget that the grid uses');
end

function r = rt807(r)
    g = @(tb) thrownId(@() run('ssb', struct('timeBudget', tb)));
    tb = struct('loadFactor', 0.5); tb.frame = [];
    r = recordCheck(r, strcmp(g(tb), 'imtAasCheckTimeBudget:badFrame'), 'RT-807: an empty frame errors');
    r = recordCheck(r, strcmp(g(struct('frame', struct(), 'loadFactor', 0.9)), ...
        'imtAasCheckTimeBudget:mixedBudgets'), 'RT-807: a frame with simple-budget fields errors');
end

function r = rt808(r)
    f = @(varargin) thrownId(@() imtAasDlFrameTimeBudget(struct(varargin{:})));
    n = 'imtAasDlFrameTimeBudget:';
    ok = true;
    for v = {-20, NaN, 0, 4, 1.5}
        ok = ok && strcmp(f('pdcch', struct('coresetSymbols', v{1})), [n 'invalidCoresetSymbols']);
    end
    r = recordCheck(r, ok, 'RT-808: control symbols outside 1, 2, 3 error');
    r = recordCheck(r, strcmp(f('tdd', struct('ulSlots', 5)), [n 'invalidTdd']), ...
        'RT-808: more slots than the TDD period errors');
    r = recordCheck(r, strcmp(f('ssb', struct('L', 7.5)), [n 'invalidSsbCount']) && ...
        strcmp(f('ssb', struct('L', 65)), [n 'invalidSsbCount']), 'RT-808: a bad SSB count errors');
    r = recordCheck(r, strcmp(f('ssb', struct('period_ms', 7)), [n 'invalidSsbPeriod']), ...
        'RT-808: an SSB period that isn''t in TS 38.331 errors');
    r = recordCheck(r, warns(@() imtAasDlFrameTimeBudget(struct('ssb', ...
        struct('L', 12), 'sib', struct('symbolsPerSsbPeriod', 12))), [n 'ssbCountAboveCandidates']), ...
        'RT-808: more than 8 SSBs at 30 kHz warns');
end

function r = rt809(r)
    % Every tie: 40 draws, p = 0.375, floor inside the traffic range.
    pct = 100 * 0.375 * (1:40) / 40;
    for fl = [45 -Inf]
        o = run('activityWeightedCdf', true, 'tddActivityFactor', 0.75, ...
            'networkLoadingFactor', 0.5, 'activityOffFloorDbm', fl, 'percentiles', [pct 70 95 99]);
        d = worstBrute(o, o.activityWeightedPercentileMaps, 0.375, @(i, j) fl, 0.625);
        r = recordCheck(r, d <= 1e-9, sprintf( ...
            'RT-809: legacy percentiles with a %g dBm floor match by sorting (worst %.2g dB)', fl, d));
    end
    % The case in the report: 60 draws, 40 of them below the floor, and
    % 0.375 * 40/60 = 0.25 exactly.
    o = runR23AasEirpCdfGrid('numMc', 60, 'seed', 7, 'azGridDeg', -50:25:50, 'elGridDeg', -12:6:6, ...
        'activityWeightedCdf', true, 'tddActivityFactor', 0.75, 'networkLoadingFactor', 0.5, ...
        'activityOffFloorDbm', 45, 'percentiles', [25 50 90]);
    d = worstBrute(o, o.activityWeightedPercentileMaps, 0.375, @(i, j) 45, 0.625);
    r = recordCheck(r, d <= 1e-9, sprintf('RT-809: the tie in the report (worst %.2g dB)', d));
end

function r = rt810(r)
    a = run('subband', struct()); b = run('subband', struct(), ...
        'layering', struct('rank', 2, 'layerSpreadDeg', 0));
    r = recordCheck(r, abs(a.subband.deltaVsBandIntegrated_dB - b.subband.deltaVsBandIntegrated_dB) <= 1e-9 && ...
        abs(b.subband.validity.singleBeamPerSubbandBoundMHz - 100/3) <= 1e-9 && ...
        b.subband.realizedNumBeams.max == 6 && b.subband.realizedNumUes.max == 3, ...
        'RT-810: layers of one UE don''t change the delta or the limit');
    c = run('subband', struct('subbandMHz', 20), 'prbWeighting', struct('weights', [.98 .01 .01]));
    r = recordCheck(r, abs(c.subband.validity.singleBeamPerSubbandBoundMHz - 1) <= 1e-9 && ...
        c.subband.validity.spansMultipleUeAllocations, ...
        'RT-810: the limit is the smallest allocation (1 MHz)');
    r = recordCheck(r, contains(c.subband.validity.note, 'overstates') && ...
        ~contains(c.subband.validity.note, 'optimistic'), 'RT-810: the note says that the result is too high');
end

function r = rt811(r)
    p = r23DefaultParams(); p.bs.channelBandwidth_MHz = 20;
    o = run('params', p, 'activityWeightedCdf', true);
    r = recordCheck(r, strcmp(o.activityWeightedPercentileMaps.units, 'dBm/20MHz'), ...
        'RT-811: activity maps state the channel width');
    o = run('maxEirpPerSector_dBm', 70, 'epre', struct());
    r = recordCheck(r, contains(o.epre.notes, '70 dBm') && ~contains(o.epre.notes, '78.3'), ...
        'RT-811: the EPRE note states the EIRP of the run');
end

function r = rt812(r)
    t = fileread(which('imtAasDlFrameTimeBudget'));
    r = recordCheck(r, contains(t, 'beam management (TS 38.214 5.1.6.1.2)') && ...
        contains(t, 'per-UE periodic CSI-RS (TS 38.214 5.1.6.1)'), 'RT-812: clause numbers');
end

function r = rt813(r)
    % TS 38.214 Table 4.1-2A, one to eight layers.
    v = arrayfun(@(n) imtAasEpreOffsets(struct('includePtrs', true, 'dmrsTypeEnh', true, ...
        'pdschLayers', n)).ptrsBoostDb, 1:8);
    r = recordCheck(r, isequal(v, [0 3 4.77 6 7 7.78 8.45 9]), 'RT-813: Table 4.1-2A');
    b = imtAasDlFrameTimeBudget(struct('csirsBeamMgmt', struct('enable', true), ...
        'prs', struct('enable', true, 'symbolsPerPeriod', 12)));
    % 8 symbols in 560, and 12 symbols in 320 slots of 14.
    r = recordCheck(r, abs(b.alphaSweep - (138.4/560 + 8/560 + 12/4480)) <= 1e-12, ...
        'RT-813: beam-management CSI-RS and PRS count in the sweep');
    o = run('ssb', struct(), 'epre', struct('csirsPowerOffsetSsDb', 6));
    d = o.epre.csirsClassEnvelope_dBm - o.ssb.envelope_dBm;
    r = recordCheck(r, max(abs(d(:) - 6)) <= 1e-12, 'RT-813: the CSI-RS offset is added');
    s = imtAasSubbandEnvelope(-10:10:10, -10:5:0, struct('steerAzDeg', 0, 'steerElDeg', -5), ...
        imtAasDefaultParams(), struct('subbandMHz', 10));
    d = s.perSubband_dBm - s.perSubbandDensityEnvelope_dBmPerMHz;
    r = recordCheck(r, max(abs(d(:) - 10)) <= 1e-12 && ...
        abs(s.perSubbandPeakInBand_dBm - 68.3) <= 1e-12, 'RT-813: 10 MHz holds 10 dB more than 1 MHz');
end
