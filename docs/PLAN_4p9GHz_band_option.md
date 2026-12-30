# Plan: add a 4.9 GHz band option

**Status:** DRAFT // PRE-DECISIONAL. **Built and merged to `main`** on
2026-12-30: band option in `b88bd92`, conducted-power fix in `40c4305`,
speedup in `d8d3f78`. Written against commit `0a9372e`. Reviews:
`reviews/red-team/2026-12-30-plan-band-4p9ghz.md`,
`reviews/red-team/2026-12-30-code-band-4p9ghz.md`, and
`reviews/red-team/2026-12-30-vectorize.md`.

**Goal:** `runR23AasEirpCdfGrid` accepts `opts.band = '4p9ghz'` and returns
the base-station EIRP distribution for one 100 MHz channel in
4400-4940 MHz, at 65 dBm/MHz by default and 68 dBm/MHz (+3 dB) as an option. No 7 GHz or
2.7 GHz result changes.

## Summary

- **This is a parameter set, not new math.** Antenna spacing is in
  wavelengths, and carrier frequency is metadata only. No pattern code is
  edited.
- **At 65 dBm/MHz, the 4.9 GHz heatmap equals the 2.7 GHz rural-tier
  heatmap, cell for cell.** The ITU antenna, base station height, cell
  radius, and power are all the same. Only the frequency label differs.
  This is expected, and it's the reference case for the build.
- **The +3 dB option raises the minimum, maximum, and mean EIRP by 3 dB in
  every cell.** Percentile maps shift by 3 dB to within one histogram bin. It
  adds no new spatial information.
- The bands differ in the path loss and receiver steps, which this repo
  doesn't model.

## Out of scope

Path loss, clutter, receivers, aggregation, out-of-band emissions, micro and
rural deployments, the snake_case Monte Carlo family, the single-sector MVP,
and a 4.9 GHz working paper.

## Inputs and outputs

```matlab
opts = struct('band', '4p9ghz', 'environment', 'urban', 'numMc', 1000);
result = runR23AasEirpCdfGrid(opts);          % 65 dBm/MHz
opts.powerTier = 'plus3db';
result = runR23AasEirpCdfGrid(opts);          % 68 dBm/MHz
```

Outputs are the same fields and units as the 2.7 GHz band: EIRP in
dBm per 100 MHz, and `metadata.peakEirpDensity_dBmPerMHz` and `out.subband`
in dBm/MHz.

## Parameters

| Item | Value | Source |
| --- | --- | --- |
| Band | 4400-4940 MHz, center 4670 MHz, TDD | Study choice; center derived |
| Channel | 100 MHz. Totals are per channel, not for the whole band | Study choice; "40 or 80 or 100 MHz" in S1 Table 11 |
| Default power (`'baseline'`) | 65 dBm/MHz = 85 dBm / 100 MHz | Study assumption |
| Optional power (`'plus3db'`) | 68 dBm/MHz = 88 dBm / 100 MHz | Study assumption |
| Antenna | 4 x 8 sub-arrays, 3 elements each, 0.5 / 2.1 / 0.7 lambda, 3 deg sub-array tilt, 6 deg mechanical tilt, 6.4 dBi element | S1 Table 18; the same values in S2 Table 9 |
| Peak gain | 26.2227 dBi | 6.4 + 10 log10(3) + 10 log10(32) |
| Conducted power | 58.7773 dBm (755 W); 61.7773 dBm (1506 W) at +3 dB | EIRP minus gain |
| Urban deployment | 20 m, 400 m | S1 Table 11; S2 Table 6-1 (AAS row) |
| Suburban deployment | 25 m, 800 m | S1 Table 11; S2 Table 6-1 (AAS row) |
| Everything else | Inherited from `r23DefaultParams` | TDD 75% and loading 20% match S1 Table 11 |

Sources:

- **S1:** ITU-R WP 5D, Annex 4.4 to Doc. 5D/989 (October 24, 2025), IMT
  characteristics for WRC-27. Tables 11 and 18 cover 4 400-4 800 MHz, not
  the top 140 MHz of this band.
- **S2:** ITU-R WP 5D, Annex 4.4 to Doc. 5D/716. Table 9 covers
  1 710-4 990 MHz and Table 6-1 covers 3-6 GHz, so S2 covers the whole band.

**Power compared with ITU.** S2 Table 9 gives 72.28 dBm per sector, and its
Note 6 applies that power to the typical channel in Table 6-1 (40, 80, or
100 MHz). That's 56.26 to 52.28 dBm/MHz. The 65 dBm/MHz default is therefore
8.7 to 12.7 dB above the ITU density, and the option is 3 dB more. S1
Table 18 gives 72.2 dBm but no reference bandwidth. `powerAssumptionNote`
states the gap and cites S2.

## Existing code the plan relies on

| Fact | Where |
| --- | --- |
| Unknown bands error; only two bands exist | `matlab/imtBandName.m:23-32` |
| Band parameters are written after a copy of `r23DefaultParams` | `matlab/imtBandDefaultParams.m:97-188` |
| Tier lookup has no band argument | `matlab/imtBandPowerTier.m:1` |
| Runner canonicalizes the tier before it knows a nested-params band | `matlab/runR23AasEirpCdfGrid.m:2514-2524` |
| Runner allows `powerTier` only for `'2p7ghz'` | `matlab/runR23AasEirpCdfGrid.m:2606-2624` |
| Band picks the default geometry preset | `matlab/runR23AasEirpCdfGrid.m:2634-2636` |
| Band default rebuilt to detect power overrides | `matlab/runR23AasEirpCdfGrid.m:2869-2890` |
| Preset-to-band map and model string | `matlab/runR23AasEirpCdfGrid.m:1787-1805` |
| Titles fall back to "R23" for an unlisted band | `matlab/imtAasModelLabel.m:19-21` |
| Snapshot header says "2.7 GHz" for any non-7 GHz band | `matlab/exportR23ValidationSnapshot.m:211-218` |

## Changes

| File | Change |
| --- | --- |
| `matlab/imtBandName.m` | Add `'4p9ghz'` and aliases `4.9ghz`, `4400-4940mhz`, `4.4-4.94ghz`, `4670`, `4670mhz`. |
| `matlab/imtBandPowerTier.m` | Add an optional second argument, `band` (default `'2p7ghz'`, so existing calls are unchanged). Add tiers `'baseline'` and `'plus3db'` for 4.9 GHz only. Error `noTiersForBand` for 7 GHz, reached only by a direct call: callers check the band first, so the existing `powerTierRequiresBand` errors don't change. |
| `matlab/imtBandDefaultParams.m` | Move the band-specific values into one `switch` on the band. Shared code writes the fields. 2.7 GHz output stays `isequal`. |
| `matlab/aasGeometryPreset.m` | Add `itu_4p9ghz_4x8` (alias `4p9ghz`), and extend the 192-element check to it. |
| `matlab/runR23AasEirpCdfGrid.m` | Resolve the tier for the right band; extend the band checks, default preset, preset-to-band map, model string, override detection (`nestedBandDefault` must forward the 4.9 GHz tier), and help text. Error `tierPresetConflict` when a 4.9 GHz `powerTier`, given by name or carried by nested params, meets another geometry preset; otherwise the +3 dB is dropped silently. 2.7 GHz behavior stays as it is. |
| `matlab/r23ScenarioPreset.m` | Add `4p9ghz-urban` and `4p9ghz-suburban` with their own seeds. Validate `powerTier` against the preset's band. |
| `matlab/imtAasModelLabel.m`, `matlab/exportR23ValidationSnapshot.m`, `matlab/imtAasAssumptionsTable.m` | Label 4.9 GHz runs as 4.4-4.94 GHz. |
| `init_run_imt_matlab_rev4.m` | Add commented run blocks with unused `rev_num` values. |
| `examples/runBand4p9EirpCdfGridExample.m` | Short example at both powers. |
| `matlab/test_band4p9.m`, `run_all_tests.m` | New test file, registered by hand. |
| `README.md`, `CLAUDE.md` | Band section, power basis, and the invariants. |

The repo edits files in place instead of using `_revN` names, and its core is
base MATLAB only. Those repo rules win over the general conventions.

**Built-ins:** the change is lookups and dB arithmetic, so `switch`,
`strcmp`, `contains`, `log10`, and `sprintf` cover it. `pow2db` would need a
toolbox. No custom algorithm is added, and there's nothing to vectorize.

## Pass conditions

1. **Off is unchanged.** Before any edit, save the outputs of
   `imtBandDefaultParams`, `aasGeometryPreset`, `imtBandPowerTier`, and
   `r23ScenarioPreset` from commit `0a9372e` for every 7 GHz and 2.7 GHz
   environment, tier, and preset. After the edits, each is `isequal`. Every
   golden reference verifies.
2. **Parameters.** Every row of the parameter table is asserted for urban and
   suburban. Conducted power plus gain equals EIRP within 1e-9 dB.
3. **Reference case.** With the same seed, the 4.9 GHz baseline `counts`,
   `sum_lin_mW`, `min_dBm`, and `max_dBm` are `isequal` to the 2.7 GHz
   rural-tier run.
4. **Option.** `'plus3db'` minus `'baseline'` is 3 dB in every cell, within
   1e-6 dB, for the minimum, maximum, and linear mean. Percentile maps shift
   by 3 dB within one bin, leaving out cells at the lowest bin.
5. **Narrowband peak.** 65 and 68 dBm/MHz within 1e-9.
6. **Power bound.** No cell exceeds 85 or 88 dBm, and the self-check passes.
7. **Power metadata.** At both powers, and for flat, name-value,
   nested-params, and scenario-preset calls: `powerSource` is
   `'bandDefault'`, `powerOverridden` and `eirpDensityExceedsLimit` are false,
   `eirpDensityLimit_dBmPerMHz` is 65 or 68, `powerTier` is right, and
   `powerAssumptionNote` is present.
8. **Labels.** The result metadata, assumptions table, snapshot summary, and
   one plot title for a 4.9 GHz run say 4.4-4.94 GHz. None contains "2.7 GHz",
   "Part 27", "rural", or "R23 Extended AAS", except the note that explains
   why the heatmap matches the 2.7 GHz one.
9. **Fail closed.** These error, and the identifiers existing tests check
   don't change:
   - A tier from the other band, `imtBandPowerTier:unknownTier`
   - A tier with 7 GHz or no band, `powerTierRequiresBand` in
     `imtBandDefaultParams`, `r23ScenarioPreset`, and the runner
   - A tier that disagrees with nested params,
     `runR23AasEirpCdfGrid:powerTierParamsMismatch`
   - A band that disagrees with nested params,
     `runR23AasEirpCdfGrid:bandParamsMismatch`
   - A 4.9 GHz tier with another preset,
     `runR23AasEirpCdfGrid:tierPresetConflict`
   - A micro environment, `imtBandDefaultParams:unsupportedEnvironment`
10. **Optional layers.** SSB, EPRE, layering, PRB weighting, subband, and
    codebook runs complete at 4.9 GHz and match the 2.7 GHz results for the
    same seed.
11. **Mutations.** Tests catch each of these: a wrong center frequency, a
    dropped +3 dB, a swapped preset, a swapped tier, a tier not forwarded in
    `nestedBandDefault`, a density limit left at 65, and an old label left in
    the table or the snapshot.
12. **Full suite.** 82 tests: 80 pass, 0 fail, 2 skip (live pycraf).

## Risks

| Risk | Mitigation |
| --- | --- |
| A 4.9 GHz run silently uses another band's values. | Pass conditions 3, 7, 8, and 9. |
| Readers take 65 or 68 dBm/MHz for a rule or an ITU value. | `powerBasis` says "study assumption" and `powerAssumptionNote` gives the gap to ITU. |
| Readers take the identical 2.7 and 4.9 GHz heatmaps for a copy error. | State it in the README and the metadata notes. |

## Decisions (settled 2026-12-30)

| ID | Decision | Setting |
| --- | --- | --- |
| D1 | Name and range | `'4p9ghz'`, labeled 4.4-4.94 GHz |
| D2 | Channel bandwidth | 100 MHz |
| D3 | Power | 65 dBm/MHz default, +3 dB option |
| D4 | Tier names | `'baseline'` and `'plus3db'` |
