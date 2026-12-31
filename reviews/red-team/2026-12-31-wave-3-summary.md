# Red team wave 3: summary

- **Date:** 2026-12-31
- **Target:** imt-matlab@`879d946`
- **Parts:** 10 (older runner and single-sector model), 11 (tests, goldens, reports), 12 (figures, examples, entry scripts), 13 (2.7 GHz paper, docs, modeling choices)
- **Reviewers:** one independent agent for each part, from the same model family as the author
- **Verdict:** ship with fixes. No critical findings.

## Summary

The EIRP calculation holds: all three code families agree on the same beams, and the test suite caught 14 of 15 planted errors. The problems are around it. Figure labels can name the wrong horizon or channel width, the 20 idea graphics use data from before a fix, and the goldens can't see an EIRP map that points the wrong way. The 2.7 GHz paper has two wrong statements, and doesn't say how far its assumptions move the result. There are 15 major and 28 minor findings.

## Major findings

The coordinator reproduced 14 of the 15 in MATLAB R2025b or in the source files. RT-1205 was confirmed by reading the code.

| ID | Finding | Check |
|---|---|---|
| RT-1001 | Older runner: a sector at 120° steers a panel that still faces 0° | Peak 64.08 dBm at 63°, instead of about 78.3 dBm at 120° |
| RT-1002 | Older runner: beam azimuths past ±180° are clamped, not wrapped | A sector at 240° puts all 2,000 beams at 180° |
| RT-1003 | Single-sector model ignores `bs.sector_width_deg` | A 60° sector has UEs from -60° to 60° |
| RT-1004 | Single-sector model: `suburban` keeps the 18 m urban height, not 20 m | Mean map differs from the main runner by up to 1.96 dB |
| RT-1101 | The goldens store three numbers for each map, so a mirrored map passes | With every map flipped in elevation, all four goldens pass |
| RT-1201 | Panel-frame maps say "0 = horizon", but the horizon is at +6° | EIRP, gain, and pointing maps all say it |
| RT-1202 | Plots always say "dBm/100MHz" | A 200 MHz run shows 81.31 dBm/100MHz; the correct value is 78.30 |
| RT-1203 | The 20 idea graphics use data from before the RT-13 fix | 885 of 1,891 fixed-beam cells differ from current code, by up to 0.56 dB |
| RT-1204 | `plot_eirp_heatmap_steps` stops on its default call | "beam 1 grid peak 73.5127 != perBeamPeakEirpDbm 73.5288" |
| RT-1205 | Entry scripts reuse a saved result by `rev_num` without checking the settings | Read in the code; the reviewer ran it in Octave |
| RT-1206 | Heatmaps draw cells in the wrong place on an uneven grid | A cell at azimuth 10°, elevation -5° is drawn at 20°, -10°, in all 11 heatmaps |
| RT-1301 | Paper: the ITU power is said to be below both tiers; per MHz, it isn't | 62.28 dBm/MHz (ITU, 10 MHz) against 62.15 (non-rural tier) |
| RT-1302 | Paper: run 39 is said to use the seed of run 34 | The script uses 39. At 300 draws, the seed alone moves the 95th percentile by -3.9 to +2.6 dB |
| RT-1303 | Paper: percentiles are given to 0.01 dB with no sampling uncertainty | The saved data differ by 1.7 dB between -45° and +45°, which should be equal |
| RT-1304 | Paper: the size and direction of several assumptions aren't given | The scan loss that the model leaves out averages 1.94 dB per beam, up to 5.10 dB |

## Minor findings

RT-1005 to RT-1012, RT-1102 to RT-1109, RT-1207 to RT-1213, and RT-1305 to RT-1309. The part reports give the details.

MATLAB confirmed RT-1005, RT-1102, RT-1210 (half a cell), RT-1211, and RT-1212. RT-1207 and RT-1011 say that the parts' own tests miss most planted errors in figures and in the older code. RT-1208 and RT-1308 are the same headline.

**RT-1104 affected this wave.** `test_freezeR23GoldenReference` failed for two planted errors that it isn't built to detect. Three suites ran at the same time, and they use the same temporary folder name. Both errors were caught by other tests too, so the score doesn't change.

**RT-1103:** Confirmed in MATLAB, including the part marked plausible. A misspelled plot property raises `MATLAB:hg:InvalidProperty`, which the figure test counts as "graphics unavailable", so a plotting bug is reported as a skip.

## What held up

- The single-sector model and the main runner differ by 0 dB on the same beams. The older runner matches within 1.3e-5 dB, and a separate NumPy model within about 1e-5 dB at five directions (Octave).
- On an even grid, all 11 heatmaps put a hot cell in the right place (MATLAB).
- All examples finish in MATLAB. The figure script ran with 20 draws, and the graphics exporter wasn't run.
- The part 13 reviewer found that every number in the paper matches its source to the stated rounding.
- The same reviewer found that each Word file matches its Markdown file, and that the images are identical.
- The saved steering histograms match an independent Python rebuild of the MATLAB random draws.
- All goldens regenerate from the current code.
- Earlier findings RT-09, RT-10, RT-11, RT-15, RT-20, RT-22, RT-29, RT-31, RT-44, and RT-45 are fixed.

## Effect on published results

- **7 GHz and 2.7 GHz EIRP results:** none. No finding changes the main runner's results.
- **2.7 GHz paper:** RT-1301 to RT-1306 need text changes. RT-1303 and RT-1304 also need runs: a sampling interval and a sensitivity table.
- **Idea graphics:** regenerate them before use. In 400 Octave draws, idea 18's 36% and 15% become about 48% and 9%.
- **Figures in the panel frame:** check the elevation axis of any figure already in use. The horizon is at +6°, not 0°.

## Baseline and coverage

- `run_all_tests` in MATLAB on a fresh copy of this commit: 90 tests, 88 pass, 0 fail, 2 skip (pycraf).
- Planted errors across parts 1 to 10, full suite in MATLAB: 14 of 15 caught. The miss averages dBm in `compute_cdf_per_grid_point` (RT-1102).

## Not checked

- The full 2,000-draw 2.7 GHz runs and `exportBand2p7GraphicsData`.
- The entry scripts from start to finish. They need helper files that aren't in this repo.
- The sensitivity values in RT-1304 other than scan loss and the power tier. They come from 300 draws in Octave.
