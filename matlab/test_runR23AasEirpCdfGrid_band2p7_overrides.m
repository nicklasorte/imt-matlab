function results = test_runR23AasEirpCdfGrid_band2p7_overrides()
%TEST_RUNR23AASEIRPCDFGRID_BAND2P7_OVERRIDES Band option: overrides, mixes,
%   provenance, and optional layers at 2.7 GHz.
%
%   RESULTS = test_runR23AasEirpCdfGrid_band2p7_overrides()
%
%   Regression tests for the red team review of the 2.7 GHz band option
%   (reviews/red-team/2026-11-30-band-2p7ghz.md).
%       O1.  (RT-02) An explicit band that disagrees with supplied nested
%            params raises runR23AasEirpCdfGrid:bandParamsMismatch, in both
%            directions and through opts.params. A matching band runs.
%       O2.  (RT-03) A nested sector-EIRP edit is honored: the 2.7 GHz
%            scenario-preset override (72.28 dBm), an edited
%            imtBandDefaultParams struct, and an edited 7 GHz
%            r23DefaultParams struct (70 dBm). A non-default preset
%            (ctia_7ghz_1x6) still applies its own power (90.8 dBm), and
%            default runs keep 85 / 78.3 dBm.
%       O3.  (RT-05) Power provenance: default runs report powerSource
%            'bandDefault' and powerOverridden false; the ITU-power recipe
%            reports 'geometryOverride', powerOverridden true, and a
%            powerBasis that doesn't claim the 65 dBm/MHz basis; a cross-band
%            preset reports 'preset'.
%       O4.  (RT-07) conducted + calculated gain == EIRP in metadata for the
%            default run, an EIRP-only geometry override, a flat
%            maxEirpPerSector_dBm override, and a nested override.
%       O5.  (RT-01) powerTier 'nonrural' gives 82.15 dBm / 62.15 dBm/MHz
%            through flat opts, name-value, and the scenario preset; error
%            paths for an unknown tier, a 7 GHz run, and a tier mismatch.
%       O6.  A sector EIRP above the band's assumed density limit (scenario
%            channelBandwidth_MHz override) sets eirpDensityExceedsLimit and
%            warns runR23AasEirpCdfGrid:eirpDensityExceedsLimit.
%       O7.  (RT-11) Flat bandwidthMHz / bsHeight_m warn
%            runR23AasEirpCdfGrid:ignoredFlatOption.
%       O8.  (RT-06/RT-09) Optional layers at 2.7 GHz (ssb, epre, subband,
%            layering, prbWeighting, codebook) run; no power-conserving
%            output exceeds 85 dBm; the SSB envelope and per-subband density
%            reach the 2.7 GHz values (not 7 GHz values).
%       O9.  (RT-10) 2.7 GHz notes and model label say 2.7 GHz; band-absent
%            notes keep the R23 wording; assumptions table gains the band
%            rows only for band runs.
%
%       O10. A conductedPowerDbm override alone keeps the sector EIRP of the
%            nested params: 'nonrural' stays 82.1484 dBm (it was replaced by
%            the preset's 85 dBm), and an edited 7 GHz EIRP stays 72.28 dBm.
%
%   Returns struct with .passed (logical) and .summary (cellstr).

    results.summary = {};
    results.passed  = true;
    ws = warning('off', 'runR23AasEirpCdfGrid:powerSelfCheckWarn');
    wc = onCleanup(@() warning(ws)); %#ok<NASGU>

    g   = {'numMc', 3, 'azGridDeg', -60:20:60, 'elGridDeg', -10:5:0, ...
           'percentiles', [50 95], 'seed', 1};
    gs  = struct('numMc', 3, 'azGridDeg', -60:20:60, 'elGridDeg', -10:5:0, ...
                 'percentiles', [50 95], 'seed', 1);
    tol = 1e-9;

    % ---- O1: band / nested params mismatch fails closed -----------------
    p7 = smallNested(r23DefaultParams('urban'));
    p2 = smallNested(imtBandDefaultParams('2p7ghz', 'urban'));
    o1c = gs; o1c.band = '2p7ghz'; o1c.params = p7;
    ok1 = throwsId(@() runR23AasEirpCdfGrid(p7, 'band', '2p7ghz'), ...
                   'runR23AasEirpCdfGrid:bandParamsMismatch') && ...
          throwsId(@() runR23AasEirpCdfGrid(p2, 'band', '7ghz'), ...
                   'runR23AasEirpCdfGrid:bandParamsMismatch') && ...
          throwsId(@() runR23AasEirpCdfGrid(o1c), ...
                   'runR23AasEirpCdfGrid:bandParamsMismatch');
    r1 = runR23AasEirpCdfGrid(p2, 'band', '2p7ghz');
    ok1 = ok1 && r1.metadata.frequencyMHz == 2750 && r1.metadata.bsHeight_m == 20;
    results = check(results, ok1, 'O1: explicit band vs nested params mismatch fails closed (both directions, opts.params)');

    % ---- O2: nested power edits honored --------------------------------
    sp = r23ScenarioPreset('2p7ghz-urban', 'maxEirpPerSector_dBm', 72.28, 'numSnapshots', 3);
    sp = smallNested(sp);
    m2a = runR23AasEirpCdfGrid(sp).metadata;
    pe = p2; pe.bs.maxEirpPerSector_dBm = 72.28;
    m2b = runR23AasEirpCdfGrid(pe).metadata;
    p7e = p7; p7e.bs.maxEirpPerSector_dBm = 70;
    r2c = runR23AasEirpCdfGrid(p7e);
    m2d = runR23AasEirpCdfGrid(p7, 'aasGeometryPreset', 'ctia_7ghz_1x6').metadata;
    m2e = runR23AasEirpCdfGrid(gs).metadata;
    m2f = runR23AasEirpCdfGrid(p2).metadata;
    ok2 = abs(m2a.sectorEirpDbm - 72.28) <= tol && ...
          abs(m2b.sectorEirpDbm - 72.28) <= tol && ...
          abs(r2c.metadata.sectorEirpDbm - 70) <= tol && ...
          max(r2c.stats.max_dBm(:)) <= 70 + 1e-6 && ...
          abs(m2d.sectorEirpDbm - 90.8) <= tol && ...
          abs(m2e.sectorEirpDbm - 78.3) <= tol && ...
          abs(m2f.sectorEirpDbm - 85) <= tol;
    results = check(results, ok2, sprintf( ...
        'O2: nested EIRP edits honored (%.2f / %.2f / %.2f dBm); ctia %.1f; defaults %.1f / %.1f', ...
        m2a.sectorEirpDbm, m2b.sectorEirpDbm, r2c.metadata.sectorEirpDbm, ...
        m2d.sectorEirpDbm, m2e.sectorEirpDbm, m2f.sectorEirpDbm));

    % ---- O3: power provenance ------------------------------------------
    o3 = gs; o3.band = '2p7ghz';
    m3a = runR23AasEirpCdfGrid(o3).metadata;
    o3b = o3; o3b.sectorEirpDbm = 72.28; o3b.conductedPowerDbm = 46.06;
    m3b = runR23AasEirpCdfGrid(o3b).metadata;
    o3c = o3; o3c.aasGeometryPreset = 'r23_1x3_default';
    m3c = runR23AasEirpCdfGrid(o3c).metadata;
    ok3 = strcmp(m3a.powerSource, 'bandDefault') && ~m3a.powerOverridden && ...
          contains(m3a.powerBasis, 'by analogy') && ...
          strcmp(m3b.powerSource, 'geometryOverride') && m3b.powerOverridden && ...
          startsWith(m3b.powerBasis, 'User override') && ...
          contains(m3b.powerBasis, '72.28 dBm') && ~isfield(m3b, 'powerAssumptionNote') && ...
          strcmp(m3c.powerSource, 'preset') && ~m3c.powerOverridden && ...
          startsWith(m3c.powerBasis, 'Geometry preset r23_1x3_default') && ...
          strcmp(m2a.powerSource, 'nestedOverride') && m2a.powerOverridden && ...
          strcmp(m2f.powerSource, 'bandDefault');
    results = check(results, ok3, 'O3: powerSource / powerOverridden / powerBasis report overrides and presets honestly');

    % ---- O4: conducted + gain == EIRP ------------------------------------
    o4 = o3; o4.sectorEirpDbm = 72.28;
    m4a = runR23AasEirpCdfGrid(o4).metadata;
    o4b = o3; o4b.maxEirpPerSector_dBm = 72.28;
    m4b = runR23AasEirpCdfGrid(o4b).metadata;
    res = [m3a.powerIdentityResidual_dB, m4a.powerIdentityResidual_dB, ...
           m4b.powerIdentityResidual_dB, m2a.powerIdentityResidual_dB, ...
           m3b.powerIdentityResidual_dB];
    ok4 = all(abs(res) <= 0.01) && ...
          abs(m4a.txPowerDbmPer100MHz - (72.28 - m4a.peakGainDbi)) <= tol && ...
          abs(m4a.aasGeometry.sectorEirpDbm - 72.28) <= tol && ...
          abs(m3c.peakGainDbi - m3c.aasGeometry.calculatedAntennaGainDbi) <= tol;
    results = check(results, ok4, sprintf( ...
        'O4: conducted + gain - EIRP residuals %s dB (all <= 0.01)', mat2str(res, 3)));

    % ---- O5: power tiers -------------------------------------------------
    o5 = o3; o5.powerTier = 'nonrural'; o5.subband = struct('subbandMHz', 1);
    r5a = runR23AasEirpCdfGrid(o5);
    m5b = runR23AasEirpCdfGrid('band', '2p7ghz', 'powerTier', 'Non-Rural', g{:}).metadata;
    sp5 = smallNested(r23ScenarioPreset('2p7ghz-urban', 'powerTier', 'nonrural'));
    m5c = runR23AasEirpCdfGrid(sp5).metadata;
    expE = 10*log10(1640e3) + 20;
    o5d = gs; o5d.powerTier = 'nonrural';
    o5e = o3; o5e.powerTier = 'bogus';
    ok5 = abs(r5a.metadata.sectorEirpDbm - expE) <= tol && ...
          abs(r5a.subband.perSubbandPeak_dBmPerMHz - 10*log10(1640e3)) <= tol && ...
          strcmp(r5a.metadata.powerTier, 'nonrural') && ...
          strcmp(r5a.metadata.powerSource, 'bandDefault') && ~r5a.metadata.powerOverridden && ...
          ~r5a.metadata.eirpDensityExceedsLimit && ...
          contains(r5a.metadata.powerBasis, '1640 W/MHz') && ...
          abs(r5a.metadata.powerIdentityResidual_dB) <= 0.01 && ...
          abs(m5b.sectorEirpDbm - expE) <= tol && ...
          abs(m5c.sectorEirpDbm - expE) <= tol && strcmp(m5c.powerSource, 'bandDefault') && ...
          throwsId(@() runR23AasEirpCdfGrid(o5d), 'runR23AasEirpCdfGrid:powerTierRequiresBand') && ...
          throwsId(@() runR23AasEirpCdfGrid(o5e), 'imtBandPowerTier:unknownTier') && ...
          throwsId(@() runR23AasEirpCdfGrid(p2, 'powerTier', 'nonrural'), ...
                   'runR23AasEirpCdfGrid:powerTierParamsMismatch');
    results = check(results, ok5, sprintf( ...
        'O5: powerTier nonrural -> %.4f dBm (%.4f dBm/MHz); error paths', ...
        r5a.metadata.sectorEirpDbm, r5a.subband.perSubbandPeak_dBmPerMHz));

    % ---- O6: density above the assumed limit ----------------------------
    % An explicit 85 dBm: without it, the tier's 65 dBm/MHz is kept (RT-303).
    sp6 = smallNested(r23ScenarioPreset('2p7ghz-urban', 'channelBandwidth_MHz', 20, ...
        'maxEirpPerSector_dBm', 85));
    lastwarn('');
    s6 = warning('on', 'runR23AasEirpCdfGrid:eirpDensityExceedsLimit');
    m6 = runR23AasEirpCdfGrid(sp6).metadata;
    warning(s6);
    [~, wid6] = lastwarn();
    ok6 = m6.eirpDensityExceedsLimit && ...
          strcmp(wid6, 'runR23AasEirpCdfGrid:eirpDensityExceedsLimit') && ...
          ~m3a.eirpDensityExceedsLimit;
    results = check(results, ok6, sprintf( ...
        'O6: 85 dBm over 20 MHz = %.2f dBm/MHz flagged above the %.0f dBm/MHz limit', ...
        m6.peakEirpDensity_dBmPerMHz, m6.eirpDensityLimit_dBmPerMHz));

    % ---- O7: ignored flat options warn ------------------------------------
    o7 = o3; o7.bandwidthMHz = 20; o7.bsHeight_m = 30;
    lastwarn('');
    s7 = warning('on', 'runR23AasEirpCdfGrid:ignoredFlatOption');
    m7 = runR23AasEirpCdfGrid(o7).metadata;
    warning(s7);
    [msg7, wid7] = lastwarn();
    ok7 = strcmp(wid7, 'runR23AasEirpCdfGrid:ignoredFlatOption') && ...
          contains(msg7, 'bandwidthMHz') && contains(msg7, 'bsHeight_m') && ...
          m7.bandwidthMHz == 100 && m7.bsHeight_m == 20;
    results = check(results, ok7, 'O7: flat bandwidthMHz / bsHeight_m warn ignoredFlatOption');

    % ---- O8: optional layers at 2.7 GHz ---------------------------------
    o8 = o3;
    o8.azGridDeg = -60:5:60; o8.elGridDeg = -30:2:30; o8.numMc = 10;
    o8.ssb = struct(); o8.epre = struct(); o8.subband = struct('subbandMHz', 1);
    r8 = runR23AasEirpCdfGrid(o8);
    o8b = o8; o8b = rmfield(o8b, {'ssb', 'epre', 'subband'});
    o8b.layering = struct('enable', true); o8b.prbWeighting = struct('enable', true);
    r8b = runR23AasEirpCdfGrid(o8b);
    o8c = rmfield(o8, {'ssb', 'epre', 'subband'}); o8c.beamSelection = 'codebook';
    r8c = runR23AasEirpCdfGrid(o8c);
    ssbMax = max(r8.ssb.envelope_dBm(:));
    sbMax  = max(r8.subband.stats.max_dBm(:));
    ok8 = max(r8.stats.max_dBm(:)) <= 85 + 1e-6 && ...
          ssbMax <= 85 + 1e-6 && ssbMax >= 85 - 0.5 && ...
          max(r8.timeWeighted.peak_dBm(:)) <= 85 + 1e-6 && ...
          sbMax <= 65 + 1e-6 && sbMax >= 65 - 0.5 && ...
          contains(r8.epre.notes, '85 dBm') && ...
          max(r8b.stats.max_dBm(:)) <= 85 + 1e-6 && ...
          ~strcmp(r8b.selfCheck.powerSemantics.status, 'fail') && ...
          max(r8c.stats.max_dBm(:)) <= 85 + 1e-6 && ...
          strcmp(r8c.metadata.aasGeometryPreset, 'itu_2p7ghz_4x8');
    results = check(results, ok8, sprintf( ...
        'O8: optional layers at 2.7 GHz (SSB env %.2f dBm, subband %.2f dBm/MHz, layering+PRB %.2f dBm, codebook %.2f dBm)', ...
        ssbMax, sbMax, max(r8b.stats.max_dBm(:)), max(r8c.stats.max_dBm(:))));

    % ---- O9: labels -------------------------------------------------------
    r9 = runR23AasEirpCdfGrid(gs);
    t2 = imtAasAssumptionsTable(runR23AasEirpCdfGrid(o3), struct('print', false));
    t7 = imtAasAssumptionsTable(r9, struct('print', false));
    grp2 = string(t2{:, 1}); grp7 = string(t7{:, 1});
    ok9 = startsWith(m3a.notes, '2.7 GHz Extended AAS') && ...
          startsWith(r9.metadata.notes, 'R23 Extended AAS') && ...
          strcmp(imtAasModelLabel(m3a), '2.7 GHz Extended AAS') && ...
          strcmp(imtAasModelLabel(r9), 'R23 Extended AAS') && ...
          any(grp2 == "Band & power basis") && ~any(grp7 == "Band & power basis");
    results = check(results, ok9, 'O9: 2.7 GHz notes / label / assumptions table say 2.7 GHz; band-absent unchanged');

    % ---- O10: conducted override alone keeps the sector EIRP -------------
    % By hand: 10*log10(1640e3) + 20 = 82.1484 dBm.
    oA = o3; oA.powerTier = 'nonrural'; oA.conductedPowerDbm = 50;
    mA = runR23AasEirpCdfGrid(oA).metadata;
    pB = p7; pB.bs.maxEirpPerSector_dBm = 72.28;
    mB = runR23AasEirpCdfGrid(pB, 'conductedPowerDbm', 40).metadata;
    oC = gs; oC.conductedPowerDbm = 40;
    mC = runR23AasEirpCdfGrid(oC).metadata;
    ok10 = abs(mA.sectorEirpDbm - 82.1484) <= 1e-4 && mA.txPowerDbmPer100MHz == 50 && ...
           strcmp(mA.powerTier, 'nonrural') && ...
           abs(mB.sectorEirpDbm - 72.28) <= tol && mB.txPowerDbmPer100MHz == 40 && ...
           abs(mC.sectorEirpDbm - 78.3) <= tol && mC.txPowerDbmPer100MHz == 40;
    results = check(results, ok10, sprintf( ...
        'O10: conducted override alone keeps EIRP (%.4f, %.2f, %.2f dBm)', ...
        mA.sectorEirpDbm, mB.sectorEirpDbm, mC.sectorEirpDbm));

    fprintf('\n--- test_runR23AasEirpCdfGrid_band2p7_overrides summary ---\n');
    for k = 1:numel(results.summary)
        fprintf('  %s\n', results.summary{k});
    end
    fprintf('  %s\n', ifElse(results.passed, 'ALL TESTS PASSED', 'TESTS FAILED'));
end

% =====================================================================
function p = smallNested(p)
    p.sim.numSnapshots = 3;
    p.sim.azGrid_deg   = -60:20:60;
    p.sim.elGrid_deg   = -10:5:0;
    p.sim.percentiles  = [50 95];
    p.sim.randomSeed   = 1;
end

function r = check(r, cond, msg)
    if cond
        r.summary{end+1} = ['PASS  ' msg];
    else
        r.summary{end+1} = ['FAIL  ' msg];
        r.passed = false;
    end
end

function s = ifElse(cond, a, b)
    if cond, s = a; else, s = b; end
end

function tf = throwsId(fn, id)
    tf = false;
    try
        fn();
    catch err
        tf = strcmp(err.identifier, id);
    end
end
