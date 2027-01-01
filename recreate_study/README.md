# Recreate the study

DRAFT//PRE-DECISIONAL

One MATLAB script and two Excel workbooks that make the base-station EIRP heatmaps again for 2700-2800 MHz and
4400-4940 MHz, with 10,000 Monte Carlo draws for each band.

## Files to send

Send [`recreate_study.zip`](https://github.com/nicklasorte/imt-matlab/raw/main/recreate_study/recreate_study.zip). It holds these files:

| File | Link |
| --- | --- |
| MATLAB script | [`init_recreate_study_rev1.m`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/init_recreate_study_rev1.m) |
| 2.7 GHz inputs | [`study_2p7ghz.xlsx`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/study_2p7ghz.xlsx) |
| 4.4-4.94 GHz inputs | [`study_4p4ghz.xlsx`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/study_4p4ghz.xlsx) |
| Self-check inputs and expected results | [`self_check_2p7ghz.xlsx`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/self_check_2p7ghz.xlsx), [`self_check_4p4ghz.xlsx`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/self_check_4p4ghz.xlsx) |
| Directions | [`README.txt`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/README.txt) |
| Version, code commit, and SHA-256 of each file | [`PACKAGE_VERSION.txt`](https://github.com/nicklasorte/imt-matlab/blob/main/recreate_study/PACKAGE_VERSION.txt) |

It needs MATLAB R2025b, internet access to github.com, about 4 GB of free memory, and 1 GB of free disk space. It needs
no toolbox, no GitHub account, and no Git.

## Run it

1. Unzip `recreate_study.zip` into a new folder with a short path, such as `C:\study`. Don't use a network drive.
1. To check the workbooks first, set `check_only=true` and press **Run**. It takes about a minute after the download.
1. Set `check_only=false` and `self_check=true`, and press **Run**. In about two minutes, it prints `Matches the study` or
   `Doesn't match the study`. If it doesn't match, stop, and send the Command Window text and `PACKAGE_VERSION.txt` to the
   person who gave you the package.
1. Set `self_check=false` and press **Run**. This is the full study.

The script downloads the code, runs its tests (about 15 minutes), and then runs the two workbooks (5 to 15 minutes each
on one core). If a test fails, it stops before the runs. If you stop it, press **Run** again: it keeps the finished parts.

| Order | Workbook | Results folder | What it runs |
| --- | --- | --- | --- |
| 1 | `study_2p7ghz.xlsx` | `runs/Rev34` | 2700-2800 MHz, urban, 65 dBm/MHz |
| 2 | `study_4p4ghz.xlsx` | `runs/Rev56` | 4400-4940 MHz, urban, 65 dBm/MHz |

Each results folder holds these files:

| File | What it is | EIRP unit |
| --- | --- | --- |
| `eirp_heatmaps.png` | 50th and 95th percentile heatmaps | dBm/1 MHz |
| `eirp_percentiles_dBm_per_MHz.csv` | 5th, 50th, 95th, and 99th percentile for each direction | dBm/MHz |
| `summary.csv` | The main results | dBm/MHz |
| `result.mat` | The full result, with the histogram of each direction | dBm in the 100 MHz channel: subtract 20 dB for dBm/MHz |
| `record.json` and the workbook | The inputs, the code version, and the MATLAB version | |

## Check your results

At the end of each run, the script compares your results with the study and prints a table. The `ok` column is `true` for
each result that matches. Two tests in the log say **SKIP**: they need Python, and the study doesn't use them.

For both bands, the highest EIRP in any draw is 64.94 dBm/MHz, and the highest 50th percentile is 53.05 dBm/MHz.

- **The two bands give the same results.** They share the antenna panel, the heights, the cell radius, and the power,
  and the model works in wavelengths. The 4.4-4.94 GHz result isn't a second, independent result.
- **65 dBm/MHz is a study assumption,** not a rule limit for either band and not an ITU value.
- **Elevation is in the panel frame.** Elevation 0° is the panel boresight, which points 6° below the horizon. For
  elevation from the horizon, set `output_frame` to `global`.
- **The heatmap is for one sector.** It has no path loss and no receiver.

## If it stops

- Press **Run** again. It keeps the finished parts.
- If the download fails, check that your network lets MATLAB reach github.com.
- If a test fails, nothing is run. The details are in `test_log.txt`.

## Change an input

1. Change a value in column B of the **Run** sheet. The **README** sheet lists each input and what it accepts.
1. Delete the **Expected** sheet, because your results are then different from the study.
1. In the script, give the run a new number in `rev_numbers`. A finished results folder is never replaced.

`make_recreate_study_files.m` makes the workbooks, the version file, and the zip file. Run it with the next version number
after a change to any file in the package.
