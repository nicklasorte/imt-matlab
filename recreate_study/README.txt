RECREATE THE STUDY
DRAFT//PRE-DECISIONAL

This package makes the base-station EIRP heatmaps again for 2700-2800 MHz and
4400-4940 MHz, with 10,000 Monte Carlo draws for each band.

WHAT YOU NEED
- MATLAB R2025b. No toolbox, no Git, and no GitHub account.
- Internet access to github.com, to download the code.
- About 4 GB of free memory and 1 GB of free disk space.
- About 15 minutes for the tests, and 5 to 15 minutes for each run. A busy
  computer takes longer.

STEPS
1. Unzip this file into a new folder with a short path, such as C:\study. Don't
   use a network drive.
2. Open init_recreate_study_rev1.m in MATLAB.
3. To check the workbooks first, set check_only=true and press Run. The script
   downloads the code and prints one table for each workbook. Each table shows
   sector_eirp_dbm_mhz 65, num_draws 10000, and seed 34. The last line is Done.
4. Set check_only=false and self_check=true, and press Run. It takes a few
   minutes. It prints "Matches the study" or "Doesn't match the study". If it
   doesn't match, stop. Send the text in the Command Window and the file
   PACKAGE_VERSION.txt to the person who gave you the package.
5. Set self_check=false and press Run. This is the full study.

RESULTS
  runs\Rev34   2700-2800 MHz
  runs\Rev56   4400-4940 MHz
Each folder holds eirp_heatmaps.png, summary.csv, a CSV file of percentiles for
each direction, and the full result in result.mat.

CHECK YOUR RESULTS
The script compares your results with the study and prints a table. The ok
column is true for each result that matches. For both bands:
  Highest EIRP in any draw            64.94 dBm/MHz
  Highest 50th percentile EIRP        53.05 dBm/MHz
  Highest 95th percentile EIRP        61.55 dBm/MHz
The two bands give the same results because they use the same antenna panel,
heights, cell radius, and power. Two tests in the log say SKIP. They need
Python, and the study doesn't use them.

IF IT STOPS
- Press Run again. It keeps the finished parts.
- Close the workbooks in Excel before you press Run.
- If the download fails, check that your network lets MATLAB reach github.com.
- If a test fails, nothing is run. The details are in test_log.txt.
- If a message says that a Rev number is in use, a workbook changed after that
  run. Give the run a new number in rev_numbers.

More detail: https://github.com/nicklasorte/imt-matlab/tree/main/recreate_study
