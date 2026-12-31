function budget = imtAasDlFrameTimeBudget(cfg)
%IMTAASDLFRAMETIMEBUDGET DL OFDM-symbol time budget per 3GPP TS 38.214.
%
%   BUDGET = imtAasDlFrameTimeBudget(CFG)
%
%   Counts OFDM symbols/second for every downlink (DL) emission described
%   by TS 38.214 and collapses them onto the TWO spatial map classes used
%   by the time-weighted EIRP heatmap:
%
%       * "sweep" class -- cell-wide broadcast emitted over the always-on
%         SSB beam sweep (SSB + SIB1 + CSS-PDCCH + TRS + beam-management
%         CSI-RS + PRS). Spatially this rides the SSB sweep tiers.
%       * "ue" class    -- UE-directed unicast (PDSCH + USS-PDCCH +
%         per-UE periodic CSI-RS). Spatially this rides the served-beam
%         traffic grid.
%
%   The duty-cycle fractions ALPHASWEEP / ALPHAUE / ALPHAIDLE are the
%   fraction of OFDM symbols (over ALL symbols, DL + UL + idle) spent in
%   each class, so they sum to <= 1 with the remainder being idle/UL time.
%
%   This is a *time-accounting* helper only: it does NOT evaluate the
%   antenna pattern, path loss, receiver gain or I / N. It is consumed by
%   imtAasTimeWeightedGrid to weight the (already antenna-face) sweep and
%   traffic EIRP grids.
%
%   CFG fields (all optional; defaults match the R23 macro reference and
%   the headline 30 kHz DDDSU example). Every rate term cites the TS
%   38.214 V19.2.0 clause / table it is derived from:
%
%     .scs_kHz          sub-carrier spacing [kHz], default 30 (= 15*2^mu)
%     .loadFactor       network load in [0,1], default 0.20. Gates the
%                       USS-PDCCH and PDSCH (unicast) terms only.
%     .channelBandwidth_MHz  channel bandwidth [MHz], default 100. Used
%                       only for the power of the narrower sweep signals.
%     .tdd              TDD slot split (TS 38.213 clause 11.1):
%                         .dlSlots          full DL slots / period (3)
%                         .specialDlSymbols DL symbols in the special slot (10)
%                         .ulSlots          full UL slots / period (1, or 0
%                                           when no slot is left for it)
%                         .periodSlots      slots per TDD period (5; DDDSU)
%     .ssb              SS/PBCH burst set (TS 38.213 clause 4.1):
%                         .L                # SS/PBCH blocks (= sweep beams), 8.
%                                           An integer up to 64. More than 8
%                                           at 15 or 30 kHz warns: TS 38.213
%                                           4.1 has at most 8 candidates in a
%                                           half frame (cases A to C, licensed
%                                           spectrum).
%                         .symbolsPerBlock  OFDM symbols per SSB (4)
%                         .period_ms        SSB burst period [ms] (20): 5, 10,
%                                           20, 40, 80, or 160 (TS 38.331,
%                                           ssb-periodicityServingCell)
%                         .bandwidth_MHz    occupied bandwidth (240
%                                           subcarriers, TS 38.211 7.4.3.1:
%                                           7.2 MHz at 30 kHz)
%     .sib              SIB1 / Msg2 broadcast (TS 38.214 Table 5.1.2.1.1-2
%                       row 1):
%                         .enable           default true
%                         .symbolsPerSsbPeriod  PDSCH symbols / SSB period
%                                           (12 * ssb.L: one 12-symbol message
%                                           in each SSB beam, because every
%                                           beam has to carry SIB1)
%                         .bandwidth_MHz    occupied bandwidth (48 resource
%                                           blocks, a study assumption for
%                                           CORESET#0: 17.28 MHz at 30 kHz)
%     .pdcch            CORESET (TS 38.211 7.3.2.2; TS 38.213 clauses 10/13):
%                         .coresetSymbols   CORESET duration: 1, 2, or 3 (1)
%                         .broadcastShare   CSS share of CORESET load (0.2)
%                         .cssBandwidth_MHz occupied bandwidth of the common
%                                           search space (48 resource blocks,
%                                           as for SIB1)
%     .trs              tracking reference signal (TS 38.214 5.1.6.1.1):
%                         .enable           default true
%                         .numSets          NZP-CSI-RS resource sets (1)
%                         .symbolsPerSet    OFDM symbols per set (4)
%                         .period_ms        TRS period [ms] (20)
%                         .mapClass         'sweep' (QCL'd to ssb-Index) or
%                                           'ue'. Default 'sweep'. In the
%                                           'ue' class, it's counted at the
%                                           full channel power.
%                         .bandwidth_MHz    occupied bandwidth (52 resource
%                                           blocks, the smallest that TS 38.214
%                                           5.1.6.1.1 allows in a wide
%                                           channel: 18.72 MHz at 30 kHz)
%     .csirsUe          per-UE periodic CSI-RS (TS 38.214 5.1.6.1):
%                         .enable           default true
%                         .numUes           served UEs (= numUesPerSector)
%                         .symbolsPerUe     OFDM symbols per UE (1)
%                         .period_slots     CSI-RS period [slots] (40)
%     .csirsBeamMgmt    CSI-RS for beam management (TS 38.214 5.1.6.1.2):
%                         .enable           default false
%                         .symbolsPerPeriod OFDM symbols / period (8)
%                         .period_ms        period [ms] (20)
%                         .bandwidth_MHz    occupied bandwidth (whole channel)
%     .prs              positioning reference signal (TS 38.214 5.1.6.5):
%                         .enable           default false
%                         .symbolsPerPeriod OFDM symbols / period (0)
%                         .period_slots     PRS period [slots] (320)
%                         .bandwidth_MHz    occupied bandwidth (whole channel)
%     .pdsch            unicast PDSCH (TS 38.214 Table 5.1.2.1-1):
%                         .mappingType      'A' or 'B' (default 'A')
%                         .L                allocation length [symbols] (12).
%                                           Validated vs Table 5.1.2.1-1
%                                           normal CP (Type A: 3..14,
%                                           Type B: 2..13) -> warning if
%                                           outside.
%
%   Power of the sweep signals (red team RT-802). Every resource element is
%   taken at the same power, so a signal B MHz wide in a W MHz channel has
%   min(B, W)/W of the full channel power. The time shares (ALPHA*) don't
%   depend on the bandwidths.
%
%   Output BUDGET struct:
%     .alphaSweep   sweep-class duty-cycle fraction (load-independent)
%     .alphaSweepPower  time share x power fraction, summed over the sweep
%                   signals: the weight of the sweep in an average power
%     .sweepPeakPowerFraction  largest power fraction of a sweep signal that
%                   is on
%     .sweepClasses struct array (name, alpha, powerFraction), one entry per
%                   sweep signal that is on
%     .alphaUe      UE-class duty-cycle fraction (scales with loadFactor)
%     .alphaIdle    max(1 - alphaSweep - alphaUe, 0)
%     .breakdown    per-term struct, each with .symbolsPerSec and .alpha,
%                   for: ssb, sib, pdcchCss, trs, csirsBeamMgmt, prs,
%                   pdsch, pdcchUss, csirsUe.
%     .dwell        .ssbBeam_us    = symbolsPerBlock * Tsym * 1e6
%                   .pdschAlloc_us = pdsch.L        * Tsym * 1e6
%     .frame        resolved cfg + .Tsym_us + .dlSymbolFraction
%                   + .symRate + .slotsPerSec + .mu + .specReference.
%
%   See also: imtAasTimeWeightedGrid, imtAasSsbOption, runR23AasEirpCdfGrid.

    if nargin < 1 || isempty(cfg)
        cfg = struct();
    end
    if ~isstruct(cfg)
        error('imtAasDlFrameTimeBudget:badCfg', ...
            'CFG must be a struct (or [] for defaults).');
    end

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

    % ---- numerology (TS 38.211 clause 4.2; mu = log2(scs/15)) --------
    scs_kHz     = getf(cfg, 'scs_kHz', 30);
    if ~(isnumeric(scs_kHz) && isscalar(scs_kHz) && ismember(scs_kHz, [15 30 60 120 240]))
        error('imtAasDlFrameTimeBudget:invalidScs', ...
            'scs_kHz must be one of 15, 30, 60, 120, 240 (TS 38.211 4.2).');
    end
    mu          = log2(scs_kHz / 15);
    slotsPerSec = 2^mu * 1000;          % slots / s  (1 ms / 2^mu per slot)
    symRate     = slotsPerSec * 14;     % OFDM symbols / s (14 sym/slot, normal CP)
    Tsym        = 1 / symRate;          % OFDM symbol duration [s]
    channelMHz  = getf(cfg, 'channelBandwidth_MHz', 100);
    requireBandwidth(channelMHz, 'channelBandwidth_MHz');
    rbMHz       = 12 * scs_kHz / 1000;  % one resource block [MHz]

    % ---- TDD slot split (TS 38.213 clause 11.1, e.g. DDDSU) ----------
    tdd              = getf(cfg, 'tdd', struct());
    dlSlots          = getf(tdd, 'dlSlots',          3);
    specialDlSymbols = getf(tdd, 'specialDlSymbols', 10);
    periodSlots      = getf(tdd, 'periodSlots',      5);
    % RT-27: an impossible TDD pattern used to give a DL fraction > 1.
    isNonNegInt = @(v) isnumeric(v) && isscalar(v) && isfinite(v) && v >= 0 && v == floor(v);
    if ~(isNonNegInt(dlSlots) && isNonNegInt(specialDlSymbols) && ...
            isNonNegInt(periodSlots) && periodSlots >= 1 && specialDlSymbols <= 14 && ...
            dlSlots + double(specialDlSymbols > 0) <= periodSlots)
        error('imtAasDlFrameTimeBudget:invalidTdd', ...
            ['tdd must have integer dlSlots >= 0, specialDlSymbols in 0..14, ' ...
             'periodSlots >= 1, and dlSlots (+1 special slot when it carries ' ...
             'DL symbols) <= periodSlots.']);
    end
    % The uplink slots don't enter the downlink count, but they have to fit
    % in the period (RT-808).
    freeSlots = periodSlots - dlSlots - double(specialDlSymbols > 0);
    ulSlots   = getf(tdd, 'ulSlots', min(1, freeSlots));
    if ~(isNonNegInt(ulSlots) && ulSlots <= freeSlots)
        error('imtAasDlFrameTimeBudget:invalidTdd', ...
            ['tdd.ulSlots must be an integer from 0 to %d: dlSlots, the special ' ...
             'slot, and ulSlots have to fit in periodSlots.'], freeSlots);
    end

    % DL OFDM-symbol fraction: full DL slots (14 sym each) + the DL symbols
    % carried in the special slot, over the whole TDD period.
    dlSymbolFraction = (dlSlots * 14 + specialDlSymbols) / (periodSlots * 14);
    dlSymRate        = symRate * dlSymbolFraction;
    % DL slot opportunities / s: a slot that can host a CORESET = full DL
    % slots + the special slot when it carries any DL symbols.
    dlSlotRate       = slotsPerSec * (dlSlots + double(specialDlSymbols > 0)) / periodSlots;

    % ---- SSB burst set (TS 38.213 clause 4.1) ------------------------
    ssb             = getf(cfg, 'ssb', struct());
    ssbL            = getf(ssb, 'L',               8);   % SS/PBCH blocks = sweep beams
    ssbSymbolsBlock = getf(ssb, 'symbolsPerBlock', 4);   % 4 OFDM symbols / SS/PBCH block
    ssbPeriod_ms    = getf(ssb, 'period_ms',       20);  % 20 ms default SSB period
    requireCount(ssbL, 'ssb.L'); requireCount(ssbSymbolsBlock, 'ssb.symbolsPerBlock');
    requirePeriod(ssbPeriod_ms, 'ssb.period_ms');                       % RT-35
    if ssbL ~= floor(ssbL) || ssbL > 64                                 % RT-808
        error('imtAasDlFrameTimeBudget:invalidSsbCount', ...
            'ssb.L must be an integer from 0 to 64 (TS 38.213 4.1).');
    end
    if ~ismember(ssbPeriod_ms, [5 10 20 40 80 160])
        error('imtAasDlFrameTimeBudget:invalidSsbPeriod', ...
            'ssb.period_ms must be 5, 10, 20, 40, 80, or 160 (TS 38.331).');
    end
    if ssbL > 8 && scs_kHz <= 30
        warning('imtAasDlFrameTimeBudget:ssbCountAboveCandidates', ...
            ['ssb.L = %d, but a half frame at %g kHz has at most 8 SSB ' ...
             'candidates in licensed spectrum (TS 38.213 4.1).'], ssbL, scs_kHz);
    end
    r_ssb = ssbL * ssbSymbolsBlock / (ssbPeriod_ms * 1e-3);

    % ---- SIB1 broadcast PDSCH (TS 38.214 Table 5.1.2.1.1-2 row 1) ----
    sib                = getf(cfg, 'sib', struct());
    sibEnable          = logical(getf(sib, 'enable', true));
    sibSymPerSsbPeriod = getf(sib, 'symbolsPerSsbPeriod', 12 * ssbL);   % RT-805
    requireCount(sibSymPerSsbPeriod, 'sib.symbolsPerSsbPeriod');        % RT-35
    if sibEnable
        r_sib = sibSymPerSsbPeriod / (ssbPeriod_ms * 1e-3);
    else
        r_sib = 0;
    end

    % ---- PDCCH CORESET (TS 38.211 7.3.2.2; TS 38.213 clauses 10/13) --
    pdcch          = getf(cfg, 'pdcch', struct());
    coresetSymbols = getf(pdcch, 'coresetSymbols', 1);   % CORESET duration, 1..3
    broadcastShare = getf(pdcch, 'broadcastShare', 0.2); % CSS fraction of CORESET load
    if ~(isnumeric(coresetSymbols) && isscalar(coresetSymbols) && ...
            ismember(coresetSymbols, [1 2 3]))                          % RT-808
        error('imtAasDlFrameTimeBudget:invalidCoresetSymbols', ...
            'pdcch.coresetSymbols must be 1, 2, or 3 (TS 38.211 7.3.2.2).');
    end
    loadFactor = getf(cfg, 'loadFactor', 0.20);
    if ~(isnumeric(loadFactor) && isscalar(loadFactor) && isfinite(loadFactor) && ...
            loadFactor >= 0 && loadFactor <= 1)
        error('imtAasDlFrameTimeBudget:invalidLoadFactor', ...
            'loadFactor must be a finite scalar in [0, 1] (RT-27).');
    end
    if ~(isnumeric(broadcastShare) && isscalar(broadcastShare) && isfinite(broadcastShare) && ...
            broadcastShare >= 0 && broadcastShare <= 1)
        error('imtAasDlFrameTimeBudget:invalidBroadcastShare', ...
            'pdcch.broadcastShare must be a finite scalar in [0, 1].');
    end
    r_pdcchAll = coresetSymbols * dlSlotRate;            % all PDCCH CORESET symbols
    r_pdcchCss = broadcastShare * r_pdcchAll;            % common search space (always on)
    r_pdcchUss = (1 - broadcastShare) * r_pdcchAll * loadFactor;  % UE search space (load gated)

    % ---- TRS / tracking NZP-CSI-RS (TS 38.214 clause 5.1.6.1.1) ------
    trs          = getf(cfg, 'trs', struct());
    trsEnable    = logical(getf(trs, 'enable', true));
    trsNumSets   = getf(trs, 'numSets',      1);
    trsSymPerSet = getf(trs, 'symbolsPerSet', 4);        % 2 slots x 2 symbols
    trsPeriod_ms = getf(trs, 'period_ms',    20);
    trsMapClass  = lower(char(getf(trs, 'mapClass', 'sweep')));  % 'sweep' (QCL=ssb-Index) | 'ue'
    if ~ismember(trsMapClass, {'sweep', 'ue'})                        % RT-35
        error('imtAasDlFrameTimeBudget:invalidMapClass', ...
            'trs.mapClass must be ''sweep'' or ''ue'' (got ''%s'').', trsMapClass);
    end
    requireCount(trsNumSets, 'trs.numSets'); requireCount(trsSymPerSet, 'trs.symbolsPerSet');
    requirePeriod(trsPeriod_ms, 'trs.period_ms');
    if trsEnable
        r_trs = trsNumSets * trsSymPerSet / (trsPeriod_ms * 1e-3);
    else
        r_trs = 0;
    end

    % ---- per-UE periodic CSI-RS (TS 38.214 clause 5.1.6.1) -----------
    csirsUe            = getf(cfg, 'csirsUe', struct());
    csirsUeEnable      = logical(getf(csirsUe, 'enable', true));
    csirsUeNumUes      = getf(csirsUe, 'numUes',       3);
    csirsUeSymPerUe    = getf(csirsUe, 'symbolsPerUe', 1);
    csirsUePeriodSlots = getf(csirsUe, 'period_slots', 40);
    requireCount(csirsUeNumUes, 'csirsUe.numUes'); requireCount(csirsUeSymPerUe, 'csirsUe.symbolsPerUe');
    requirePeriod(csirsUePeriodSlots, 'csirsUe.period_slots');          % RT-35
    if csirsUeEnable
        r_csirsUe = csirsUeNumUes * csirsUeSymPerUe / (csirsUePeriodSlots / slotsPerSec);
    else
        r_csirsUe = 0;
    end

    % ---- CSI-RS for beam management (TS 38.214 clause 5.1.6.1.2) -----
    csirsBm        = getf(cfg, 'csirsBeamMgmt', struct());
    bmEnable       = logical(getf(csirsBm, 'enable', false));
    bmSymPerPeriod = getf(csirsBm, 'symbolsPerPeriod', 8);
    bmPeriod_ms    = getf(csirsBm, 'period_ms',        20);
    requireCount(bmSymPerPeriod, 'csirsBeamMgmt.symbolsPerPeriod');
    requirePeriod(bmPeriod_ms, 'csirsBeamMgmt.period_ms');              % RT-35
    if bmEnable
        r_bm = bmSymPerPeriod / (bmPeriod_ms * 1e-3);
    else
        r_bm = 0;
    end

    % ---- PRS positioning reference signal (TS 38.214 clause 5.1.6.5) -
    prs            = getf(cfg, 'prs', struct());
    prsEnable      = logical(getf(prs, 'enable', false));
    prsSymPerPeriod = getf(prs, 'symbolsPerPeriod', 0);
    prsPeriodSlots = getf(prs, 'period_slots', 320);
    requireCount(prsSymPerPeriod, 'prs.symbolsPerPeriod');
    requirePeriod(prsPeriodSlots, 'prs.period_slots');                  % RT-35
    if prsEnable
        r_prs = prsSymPerPeriod / (prsPeriodSlots / slotsPerSec);
    else
        r_prs = 0;
    end

    % ---- PDSCH unicast (TS 38.214 Table 5.1.2.1-1 time-domain alloc) -
    pdsch        = getf(cfg, 'pdsch', struct());
    pdschMapping = upper(char(getf(pdsch, 'mappingType', 'A')));
    pdschL       = getf(pdsch, 'L', 12);
    validatePdschLength(pdschMapping, pdschL);

    % ---- always-on vs traffic accounting ----------------------------
    % Always-on terms are emitted regardless of load. r_csirsUe is periodic
    % (load-independent) so it counts as always-on for the PDSCH headroom,
    % yet it is spatially UE-directed so it maps to the UE class below.
    r_alwaysOn = r_ssb + r_sib + r_pdcchCss + r_trs + r_bm + r_prs + r_csirsUe;
    % RT-27: always-on signals plus the UE search space cannot need more
    % DL symbols than the TDD pattern has; otherwise alphaSweep + alphaUe
    % exceeds the DL fraction (and can exceed 1).
    if r_alwaysOn + r_pdcchUss > dlSymRate * (1 + 1e-12)
        error('imtAasDlFrameTimeBudget:alwaysOnExceedsDl', ...
            ['Always-on signals (SSB, SIB1, CSS PDCCH, TRS, CSI-RS, PRS) plus ' ...
             'the UE search space need %.4g symbols/s, more than the %.4g DL ' ...
             'symbols/s the TDD pattern provides. Check ssb.L / ssb.period_ms ' ...
             'and the other periodic signals.'], r_alwaysOn + r_pdcchUss, dlSymRate);
    end
    % PDSCH fills the remaining DL symbols, gated by load.
    r_pdsch = max(dlSymRate - r_alwaysOn - r_pdcchUss, 0) * loadFactor;

    % ---- collapse onto the two heatmap spatial map classes ----------
    r_sweep = r_ssb + r_sib + r_pdcchCss + r_bm + r_prs;
    if strcmp(trsMapClass, 'sweep')
        r_sweep = r_sweep + r_trs;     % TRS QCL'd to ssb-Index -> rides the sweep
    end
    r_ue = r_pdsch + r_pdcchUss + r_csirsUe;
    if strcmp(trsMapClass, 'ue')
        r_ue = r_ue + r_trs;           % TRS QCL'd to a UE TCI -> rides the traffic grid
    end

    alphaSweep = r_sweep / symRate;
    alphaUe    = r_ue / symRate;
    alphaIdle  = max(1 - alphaSweep - alphaUe, 0);

    % ---- power of each sweep signal at equal power per resource element
    bw = struct();
    bw.ssb           = getf(ssb,     'bandwidth_MHz',    240 * scs_kHz / 1000);
    bw.sib           = getf(sib,     'bandwidth_MHz',    48 * rbMHz);
    bw.pdcchCss      = getf(pdcch,   'cssBandwidth_MHz', 48 * rbMHz);
    bw.trs           = getf(trs,     'bandwidth_MHz',    52 * rbMHz);
    bw.csirsBeamMgmt = getf(csirsBm, 'bandwidth_MHz',    channelMHz);
    bw.prs           = getf(prs,     'bandwidth_MHz',    channelMHz);
    rate = struct('ssb', r_ssb, 'sib', r_sib, 'pdcchCss', r_pdcchCss, ...
        'trs', r_trs * strcmp(trsMapClass, 'sweep'), 'csirsBeamMgmt', r_bm, 'prs', r_prs);
    names = fieldnames(bw).';
    sweepClasses = struct('name', {}, 'alpha', {}, 'powerFraction', {});
    for iName = 1:numel(names)
        nm = names{iName};
        requireBandwidth(bw.(nm), [nm ' bandwidth']);
        if rate.(nm) > 0
            sweepClasses(end+1) = struct('name', nm, 'alpha', rate.(nm) / symRate, ...
                'powerFraction', min(bw.(nm), channelMHz) / channelMHz); %#ok<AGROW>
        end
    end

    % ---- per-term breakdown -----------------------------------------
    breakdown = struct();
    breakdown.ssb           = termStruct(r_ssb,      symRate);
    breakdown.sib           = termStruct(r_sib,      symRate);
    breakdown.pdcchCss      = termStruct(r_pdcchCss, symRate);
    breakdown.trs           = termStruct(r_trs,      symRate);
    breakdown.csirsBeamMgmt = termStruct(r_bm,       symRate);
    breakdown.prs           = termStruct(r_prs,      symRate);
    breakdown.pdsch         = termStruct(r_pdsch,    symRate);
    breakdown.pdcchUss      = termStruct(r_pdcchUss, symRate);
    breakdown.csirsUe       = termStruct(r_csirsUe,  symRate);

    % ---- dwell times ------------------------------------------------
    dwell = struct();
    dwell.ssbBeam_us    = ssbSymbolsBlock * Tsym * 1e6;  % per-SSB-beam dwell
    dwell.pdschAlloc_us = pdschL          * Tsym * 1e6;  % per-PDSCH-allocation dwell

    % ---- resolved frame (auditable) ---------------------------------
    frame = struct();
    frame.scs_kHz          = scs_kHz;
    frame.mu               = mu;
    frame.slotsPerSec      = slotsPerSec;
    frame.symRate          = symRate;
    frame.channelBandwidth_MHz = channelMHz;
    frame.sweepBandwidth_MHz   = bw;
    frame.Tsym_us          = Tsym * 1e6;
    frame.loadFactor       = loadFactor;
    frame.tdd              = struct('dlSlots', dlSlots, ...
                                    'specialDlSymbols', specialDlSymbols, ...
                                    'ulSlots', ulSlots, ...
                                    'periodSlots', periodSlots);
    frame.dlSymbolFraction = dlSymbolFraction;
    frame.dlSymRate        = dlSymRate;
    frame.dlSlotRate       = dlSlotRate;
    frame.ssb              = struct('L', ssbL, 'symbolsPerBlock', ssbSymbolsBlock, ...
                                    'period_ms', ssbPeriod_ms);
    frame.sib              = struct('enable', sibEnable, ...
                                    'symbolsPerSsbPeriod', sibSymPerSsbPeriod);
    frame.pdcch            = struct('coresetSymbols', coresetSymbols, ...
                                    'broadcastShare', broadcastShare);
    frame.trs              = struct('enable', trsEnable, 'numSets', trsNumSets, ...
                                    'symbolsPerSet', trsSymPerSet, ...
                                    'period_ms', trsPeriod_ms, 'mapClass', trsMapClass);
    frame.csirsUe          = struct('enable', csirsUeEnable, 'numUes', csirsUeNumUes, ...
                                    'symbolsPerUe', csirsUeSymPerUe, ...
                                    'period_slots', csirsUePeriodSlots);
    frame.csirsBeamMgmt    = struct('enable', bmEnable, ...
                                    'symbolsPerPeriod', bmSymPerPeriod, ...
                                    'period_ms', bmPeriod_ms);
    frame.prs              = struct('enable', prsEnable, ...
                                    'symbolsPerPeriod', prsSymPerPeriod, ...
                                    'period_slots', prsPeriodSlots);
    frame.pdsch            = struct('mappingType', pdschMapping, 'L', pdschL);
    frame.specReference    = ['3GPP TS 38.214 V19.2.0: Tables 5.1.2.1-1, ', ...
                              '5.1.2.1.1-2; clauses 5.1.6.1, 5.1.6.1.1, ', ...
                              '5.1.6.1.2, 5.1.6.5. ', ...
                              'Numerology TS 38.211 4.2; TDD TS 38.213 11.1; ', ...
                              'SSB TS 38.213 4.1; CORESET TS 38.211 7.3.2.2.'];

    % ---- assemble ---------------------------------------------------
    budget = struct();
    budget.alphaSweep = alphaSweep;
    budget.alphaUe    = alphaUe;
    budget.alphaIdle  = alphaIdle;
    budget.alphaSweepPower        = sum([sweepClasses.alpha] .* [sweepClasses.powerFraction]);
    budget.sweepPeakPowerFraction = max([0, sweepClasses.powerFraction]);
    budget.sweepClasses           = sweepClasses;
    budget.breakdown  = breakdown;
    budget.dwell      = dwell;
    budget.frame      = frame;
end

% =====================================================================

function t = termStruct(symbolsPerSec, symRate)
%TERMSTRUCT One breakdown entry: rate [sym/s] and duty-cycle fraction.
    t = struct('symbolsPerSec', symbolsPerSec, 'alpha', symbolsPerSec / symRate);
end

function validatePdschLength(mappingType, L)
%VALIDATEPDSCHLENGTH Warn if pdsch.L violates TS 38.214 Table 5.1.2.1-1.
%   Normal cyclic prefix: PDSCH mapping Type A allocation length L is
%   3..14 OFDM symbols; Type B is 2..13.
    switch mappingType
        case 'A'
            lo = 3; hi = 14;
        case 'B'
            lo = 2; hi = 13;
        otherwise
            warning('imtAasDlFrameTimeBudget:pdschMappingType', ...
                ['pdsch.mappingType ''%s'' is not recognised ', ...
                 '(expected ''A'' or ''B'').'], mappingType);
            return;
    end
    if ~(isscalar(L) && isfinite(L) && L >= lo && L <= hi)
        warning('imtAasDlFrameTimeBudget:pdschLengthOutOfRange', ...
            ['pdsch.L = %g is outside the valid range %d..%d for PDSCH ', ...
             'mapping type %s (TS 38.214 Table 5.1.2.1-1, normal CP).'], ...
            L, lo, hi, mappingType);
    end
end

function v = getf(s, name, default)
%GETF Struct field read with default for missing / empty fields.
    if isstruct(s) && isfield(s, name) && ~isempty(s.(name))
        v = s.(name);
    else
        v = default;
    end
end

function requireCount(v, name)
% Finite, real, nonnegative scalar (RT-35).
    if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v) && v >= 0)
        error('imtAasDlFrameTimeBudget:invalidCount', ...
            '%s must be a finite nonnegative scalar.', name);
    end
end

function requireBandwidth(v, name)
% Finite, real, positive scalar in MHz.
    if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v) && v > 0)
        error('imtAasDlFrameTimeBudget:invalidBandwidth', ...
            '%s must be a finite positive scalar [MHz].', name);
    end
end

function requirePeriod(v, name)
% Finite, real, positive scalar (RT-35).
    if ~(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v) && v > 0)
        error('imtAasDlFrameTimeBudget:invalidPeriod', ...
            '%s must be a finite positive scalar.', name);
    end
end
