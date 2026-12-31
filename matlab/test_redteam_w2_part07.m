function results = test_redteam_w2_part07()
%TEST_REDTEAM_W2_PART07 Checks for red team wave 2, part 7 (RT-701 to RT-709).
%   Findings: reviews/red-team/2026-12-30-part-07.md.
    addpath(fileparts(mfilename('fullpath')));
    results = runCheckBlocks(mfilename, {@rt701, @rt702, @rt704, @rt705, ...
        @rt706, @rt707, @rt708, @rt709, @rt703});
end

function o = run(varargin)
    o = runR23AasEirpCdfGrid('numMc', 4, 'seed', 11, 'azGridDeg', -30:15:30, ...
        'elGridDeg', -15:5:0, 'percentiles', [5 50 95], varargin{:});
end

function r = rt701(r)
    % Rank 2 for all, shares 1/4, 0, 3/4: layers carry 1/8 1/8 3/8 3/8.
    lo = 78.3 + 10*log10(1/8); hi = 78.3 + 10*log10(3/8);      % 69.269, 74.040
    o = run('layering', struct('rank', 2), 'prbWeighting', struct('weights', [1 0 3]));
    p = o.layering.perLayerPeakEirpDbm; q = o.prbWeighting.perBeamPeakEirpDbm;
    r = recordCheck(r, abs(p.min - lo) <= 1e-9 && abs(p.max - hi) <= 1e-9, ...
        sprintf('RT-701: per-layer EIRP is 69.27 to 74.04 dBm (got %.2f to %.2f)', p.min, p.max));
    r = recordCheck(r, abs(p.min - q.min) <= 1e-9 && abs(p.max - q.max) <= 1e-9 && ...
        abs(p.mean - q.mean) <= 1e-9, 'RT-701: the layering and PRB blocks agree');
    r = recordCheck(r, o.layering.realizedTotalLayers.max == 6 && ...
        isequal([o.layering.radiatingLayers.min o.layering.radiatingLayers.max], [4 4]), ...
        'RT-701: 6 layers are scheduled and 4 radiate');
end

function r = rt702(r)
    r = recordCheck(r, strcmp(thrownId(@() run('splitSectorPower', false, ...
        'layering', struct('rank', 1, 'layerSpreadDeg', 0))), ...
        'runR23AasEirpCdfGrid:layeringRequiresSplit'), ...
        'RT-702: layering without the power split errors before the loop');
end

function [b, s] = beamsAt(N)
    s = struct('azLimitsDeg', [-180 180], 'elLimitsDeg', [-90 90]);
    b = struct('steerAzDeg', zeros(N, 1), 'steerElDeg', -5 * ones(N, 1), ...
        'azLimitsDeg', [-180 180], 'elLimitsDeg', [-90 90]);
end

function r = rt704(r)
    [b, s] = beamsAt(3);
    f = @(k) imtAasExpandUeLayers(b, s, struct('rank', k, 'maxTotalLayers', 64));
    r = recordCheck(r, strcmp(thrownId(@() f(9)), 'imtAasExpandUeLayers:invalidRank') && ...
        strcmp(thrownId(@() f(ones(1, 9) / 9)), 'imtAasExpandUeLayers:invalidRankPmf'), ...
        'RT-704: more than 8 layers for one UE errors');
    r = recordCheck(r, f(8).totalLayers == 24, 'RT-704: rank 8 for 3 UEs gives 24 layers with a cap of 64');
end

function r = rt705(r)
    o = run('numMc', 200, 'layering', struct('rank', 2, 'layerSpreadDeg', 10));
    e = o.layering.spreadLayersClampedElevationFraction;
    a = o.layering.spreadLayersClampedAzimuthFraction;
    r = recordCheck(r, e > 0.5 && e < 0.75 && a > 0.01 && a < 0.2, sprintf( ...
        'RT-705: a 10 deg spread reports its clamped layers (el %.2f, az %.2f)', e, a));
    o = run('layering', struct('rank', 1));
    r = recordCheck(r, o.layering.spreadLayersClampedElevationFraction == 0, ...
        'RT-705: no spread layers, no clamped fraction');
end

function r = rt706(r)
    id = 'runR23AasEirpCdfGrid:prbWeightsNeedFixedUeCount';
    w = struct('weights', [1 2 3]);
    r = recordCheck(r, strcmp(thrownId(@() run('ueCountModel', 'uniform', ...
        'minUesPerSector', 3, 'maxUesPerSector', 3, 'prbWeighting', w)), id), ...
        'RT-706: fixed weights with a variable UE count error before the loop');
    r = recordCheck(r, isempty(thrownId(@() run('ueCountModel', 'uniform', ...
        'prbWeighting', struct('spread', 0.5)))), ...
        'RT-706: random shares still work with a variable UE count');
end

function r = rt707(r)
    % Shares 1/6, 2/6, 3/6 of the power: the mean beam is 1/3 of it.
    o = run('prbWeighting', struct('weights', [1 2 3]));
    r = recordCheck(r, abs(o.prbWeighting.perBeamPeakEirpDbm.mean - (78.3 - 10*log10(3))) <= 1e-9, ...
        'RT-707: mean beam EIRP is averaged in mW (73.529 dBm)');
    o = run('layering', struct('rank', 2, 'layerSpreadDeg', 0));
    r = recordCheck(r, abs(o.layering.perLayerPeakEirpDbm.mean - (78.3 - 10*log10(6))) <= 1e-9, ...
        'RT-707: mean layer EIRP is averaged in mW (70.519 dBm)');
end

function r = rt708(r)
    r = recordCheck(r, strcmp(thrownId(@() run('ueCountModel', 'poisson', ...
        'meanUesPerSector', 1000, 'maxUesPerSector', 2000)), ...
        'runR23AasEirpCdfGrid:badMeanUesPerSector'), ...
        'RT-708: a Poisson mean above the sampler''s limit errors');
    p = imtAasPrbWeights(1:2, struct('weights', [1e308 1e308]));
    r = recordCheck(r, isequal(p.ueShares, [.5 .5]) && p.participationRatio == 2, ...
        'RT-708: very large fixed weights keep their shares');
end

function r = rt709(r)
    % The physical model doesn't change in these runs, so with their own
    % random streams the maps equal the baseline for the same seed.
    a = {'numMc', 60};
    b = run(a{:});
    d = @(o) max(max(max(abs(o.percentileMaps.values - b.percentileMaps.values))));
    r = recordCheck(r, isequal(run(a{:}, 'layering', struct('rank', [1 0], ...
        'layerSpreadDeg', 0)).stats.max_dBm, b.stats.max_dBm), ...
        'RT-709: a rank PMF that always gives rank 1 equals the baseline');
    o = run(a{:}, 'layering', struct('rank', 2, 'layerSpreadDeg', 1e-9));
    r = recordCheck(r, max(abs(o.stats.max_dBm(:) - b.stats.max_dBm(:))) <= 1e-5, ...
        'RT-709: rank 2 with almost no spread equals the baseline');
    o = run(a{:}, 'prbWeighting', struct('spread', 1e-9));
    r = recordCheck(r, max(abs(o.stats.max_dBm(:) - b.stats.max_dBm(:))) <= 1e-5 && ...
        d(o) <= 1, 'RT-709: almost equal PRB shares equal the baseline');
    x = {'layering', struct('rank', [.5 .5]), 'prbWeighting', struct('spread', 1)};
    p = run(a{:}, x{:}); q = run(a{:}, x{:}, 'mcChunkSize', 7);
    c = run(a{:}, x{:}, 'seed', 12);
    r = recordCheck(r, isequal(p.stats.counts, q.stats.counts) && ...
        isequal(p.stats.sum_lin_mW, q.stats.sum_lin_mW) && ...
        ~isequal(p.stats.max_dBm, c.stats.max_dBm), ...
        'RT-709: runs repeat for any chunk size, and change with the seed');
    s = regexp(fileread(which('runR23AasEirpCdfGrid')), ...
        'Rng\s*= seededRngState\(double\(optSeed\) \+ (\d+)\)', 'tokens');
    r = recordCheck(r, numel(s) == 2 && ~strcmp(s{1}{1}, s{2}{1}), ...
        'RT-709: layering and PRB weighting have different streams');
end

function r = rt703(r)
    rng(5, 'twister');
    [b, s] = beamsAt(3000);
    big = @(x) imtAasExpandUeLayers(b, s, setfield(x, 'maxTotalLayers', 1e6)); %#ok<SFLD>
    e = big(struct('rank', [.1 .2 .7]));
    f = [mean(e.realizedRankPerUe == 1) mean(e.realizedRankPerUe == 2) mean(e.realizedRankPerUe == 3)];
    r = recordCheck(r, max(abs(f - [.1 .2 .7])) <= 0.03, ...
        'RT-703: an asymmetric rank PMF gives its own shares');
    e = big(struct('rank', 2, 'layerSpreadDeg', [3 1]));
    k = [false; diff(e.layerUeIndex) == 0];                % second layers
    r = recordCheck(r, abs(std(e.steerAzDeg(k)) - 3) <= 0.15 && ...
        abs(std(e.steerElDeg(k)) - 1) <= 0.05, 'RT-703: azimuth and elevation spread are 3 and 1 deg');
    [b, s] = beamsAt(3);
    e = imtAasExpandUeLayers(b, s, struct('rank', 4));
    r = recordCheck(r, isequal(sort(e.realizedRankPerUe), [2 3 3]), ...
        'RT-703: 12 layers trimmed to 8 give ranks 2, 3, 3');
    o = run('layering', struct('rank', 4));
    r = recordCheck(r, o.layering.clipCount == 16, 'RT-703: 4 layers trimmed in each of 4 draws');
    p = imtAasPrbWeights(1:4000, struct('spread', 0.8));
    r = recordCheck(r, abs(std(log(p.ueShares)) - 0.8) <= 0.04, 'RT-703: log share spread is 0.8');

    % Weights 0, 1, 3: only UEs 2 and 3 radiate, with 1/4 and 3/4.
    a = {'numMc', 1, 'seed', 4};
    o = run(a{:}, 'prbWeighting', struct('weights', [0 1 3]));
    rng(4, 'twister');
    t = imtAasGenerateBeamSet(3, o.sector, struct('clampElevation', true));
    P = 0;
    for u = 2:3
        E = imtAasEirpGrid(o.stats.azGrid, o.stats.elGrid, t.steerAzDeg(u), ...
            t.steerElDeg(u), 78.3 + 10*log10((2*u - 3) / 4), o.params);
        P = P + 10.^(E / 10);
    end
    r = recordCheck(r, max(abs(10*log10(P(:)) - o.stats.max_dBm(:))) <= 1e-9, ...
        'RT-703: a zero share drops that UE, not another');

    g = {'azGridDeg', 0, 'elGridDeg', -9};
    o = run(g{:}, 'numMc', 600, 'ueCountModel', 'uniform', 'minUesPerSector', 1, 'maxUesPerSector', 3);
    r = recordCheck(r, all(abs(o.ueCount.countTally(1:3) - 200) <= 50), ...
        'RT-703: uniform counts reach the maximum');
    % Poisson(3) clipped to 1..6 has mean 2.9991 and P(6) = 0.0839.
    o = run(g{:}, 'numMc', 1500, 'ueCountModel', 'poisson', 'meanUesPerSector', 3, 'maxUesPerSector', 6);
    r = recordCheck(r, abs(o.metadata.ueCountRealizedMean - 2.9991) <= 0.16 && ...
        abs(o.ueCount.countTally(6) / 1500 - 0.0839) <= 0.03, ...
        'RT-703: Poisson counts match the exact mean and top share');
end
