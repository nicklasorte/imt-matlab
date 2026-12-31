# Part 14: outside check by hand

- **Reviewer:** Nick
- **Time:** about 60 to 90 minutes
- **You need:** the ITU document, a calculator, and MATLAB for steps 3 and 4

You check the model against its sources and against physics, not against its own code. Work out each value before you look at the answers at the end. A blank or a mismatch is a finding: write it down, and don't fix it yet.

This list covers inputs, hand calculations, and judgment. It doesn't replace the cell-by-cell comparison in the plan, which needs a separate model and a saved 2,000-draw run for each band.

## Step 1: Check the inputs against the source

Open Annex 4.4 to ITU-R WP 5D Document 5D/716, and find each value yourself.

| # | Item | Where to look | Your value |
|---|---|---|---|
| 1 | Rows and columns of sub-arrays, 1 710-4 990 MHz macro | Table 9 | |
| 2 | Elements in a sub-array, and its downtilt | Table 9 | |
| 3 | Element gain, and horizontal and vertical 3 dB beamwidth | Table 9 | |
| 4 | Horizontal and vertical sub-array spacing | Table 9 | |
| 5 | Mechanical downtilt | Table 9 | |
| 6 | Base-station power, and the channel width that it covers | Table 9, row 1.13 and its note; Table 5-1 | |
| 7 | Antenna height and cell radius, urban and suburban | Table 5-1, 2-3 GHz rows | |
| 8 | UE height, UEs per sector, and indoor share | Table 5-2 | |

## Step 2: Work out these values

| # | Question | Your value |
|---|---|---|
| 9 | Peak gain: element gain + 10·log10(elements in a sub-array) + 10·log10(rows × columns) | |
| 10 | Conducted power per MHz for a 65 dBm/MHz sector | |
| 11 | Peak EIRP per MHz of one beam when three beams share 65 dBm/MHz | |
| 12 | Beam elevation to a UE 150 m away, for a 20 m antenna and a 1.5 m UE | |
| 13 | Distance inside which the −10° steering limit applies | |
| 14 | Share of UEs inside that distance, for UEs spread evenly by area from 35 m to 400 m | |
| 15 | First null in azimuth: arcsin(1 / (columns × horizontal spacing)) | |
| 16 | Beamwidth in azimuth and elevation: about 0.886 / (count × spacing), in radians | |
| 17 | ITU power in dBm/MHz for a 10 MHz and a 20 MHz channel | |
| 18 | 7 GHz: 78.3 dBm over 100 MHz, in dBm/MHz | |

## Step 3: Compare with MATLAB

Run this from the repo root. It takes less than a minute.

```matlab
addpath('matlab')
r = runR23AasEirpCdfGrid('band','2p7ghz','numMc',200,'seed',1, ...
    'azGridDeg',-90:2:90,'elGridDeg',-30:1:30,'percentiles',[50 95], ...
    'outputDomain','both');
[r.metadata.peakGainDbi, r.stats.sectorEirpDbm - 20]     % items 9 and 11 (sector)
max(r.stats.max_dBm(:)) - 20                             % never above 65
plotR23AasEirpCdfGrid(r, [50 95]);
```

- [ ] The peak gain matches your item 9.
- [ ] The maximum EIRP is 65 dBm/MHz or less.
- [ ] The strongest cells are below the horizon (elevation 0) and inside ±60° of azimuth.
- [ ] The map looks about the same on the left and the right.
- [ ] Every EIRP label says dBm / 1 MHz.
- [ ] The EIRP falls quickly above the horizon, with a weaker band near +28°.

## Step 4: Try to break it

Change one thing at a time in the run from step 3. Write down what you expect before you run it.

| # | Change | What you expect | What happened |
|---|---|---|---|
| 19 | `'powerTier','nonrural'` | | |
| 20 | `'numUesPerSector',1` | | |
| 21 | `'environment','suburban'` | | |
| 22 | `'outputFrame','panel'` | | |

## Step 5: Judgment calls

The code can't answer these. They need your yes or no.

- [ ] Is 65 dBm/MHz the right power basis for each use of the result, and does the text say why?
- [ ] Is one sector at full power the right case, or does the study need three sectors or a loading factor?
- [ ] Is it acceptable that no UE is above 1.5 m?
- [ ] Is it acceptable that a beam keeps its full EIRP when it steers off center (1.9 dB high on average, 5.1 dB at most)?
- [ ] Could a reader repeat the 2.7 GHz result from the paper alone? List what's missing.
- [ ] Would you defend each number in the paper's Results section in a meeting?

## Sign-off

| Item | Answer |
|---|---|
| Date and commit | |
| Mismatches found | |
| Decision: accept, accept with changes, or don't accept | |

## Answers

Look here only after steps 1 and 2.

| # | Value in the model |
|---|---|
| 1 | 4 rows × 8 columns |
| 2 | 3 elements, 3° |
| 3 | 6.4 dBi, 90°, 65° |
| 4 | 0.5 and 2.1 wavelengths |
| 5 | 6° |
| 6 | 72.28 dBm over a 10 or 20 MHz channel. The model doesn't use it as the default. |
| 7 | Urban 20 m and 400 m. Suburban 25 m and 800 m. |
| 8 | 1.5 m, 3 UEs, 70% indoors. The model keeps every UE at 1.5 m. |
| 9 | 6.4 + 4.77 + 15.05 = 26.22 dBi |
| 10 | 65 − 26.22 = 38.78 dBm/MHz |
| 11 | 65 − 4.77 = 60.23 dBm/MHz |
| 12 | −arctan(18.5 / 150) = −7.0° |
| 13 | 18.5 / tan(10°) = 104.9 m |
| 14 | (104.9² − 35²) / (400² − 35²) = 6.2% |
| 15 | arcsin(1 / 4) = 14.5° |
| 16 | 12.7° and 6.0° |
| 17 | 62.28 and 59.27 dBm/MHz |
| 18 | 58.3 dBm/MHz |
| 19 | Every value drops by 2.85 dB. |
| 20 | One beam carries all the power, so its peak reaches about 65 dBm/MHz. Most directions fall at the 50th percentile, because fewer beams cover them. |
| 21 | Beams point closer to the horizon, and fewer reach the −10° limit. |
| 22 | The pattern moves up by about 6° at azimuth 0, and the horizon is at +6°. |
