# Plan: combined 2.7 GHz and 4.4-4.94 GHz working paper

**Status:** DRAFT // PRE-DECISIONAL. Plan only. No paper text, figure, or
script in this plan exists yet. Written on 2027-01-01 against commit
`af8833f`. Revised the same day after the red team review
(`reviews/red-team/2027-01-01-plan-combined-working-paper.md`, 16 findings,
all fixed in this revision).

**Goal:** Write one new working paper, from the start, for the 2700-2800 MHz
band and the 4400-4940 MHz band. The paper shows the reader each step that
the code does to make the EIRP heatmap. The paper does not compare the
results with other bands.

**Reader:** An engineer who must use the heatmap in a sharing analysis and
who did not read the code. A second reader is a reviewer who must decide
if the method is correct.

**Deliverables:**

- `docs/IMT_AAS_EIRP_Heatmap_Working_Paper_2p7_4p9.md` (source, built from a
  template) and the `.docx` file built from it.
- Figures and two number files in `docs/figures/combined/`.
- Three scripts: one makes the traced snapshot and the figures, one builds
  the paper from the template, and one checks the style.

## Summary

The model has one set of antenna equations. The two bands use the same
4 x 8 panel, the same heights, the same cell radii, and the same default
power density (65 dBm/MHz). The antenna model uses wavelengths, so the
carrier frequency is metadata only. For the same seed, the two default runs
give the same EIRP in each grid cell. A test in the repo checks this on a
small urban run (`matlab/test_band4p9.m`, B6: 40 snapshots). Pass condition 3
checks it on the runs of the paper.

Thus the paper shows one walkthrough and one result set at 65 dBm/MHz. It
then gives the differences between the bands in one table: frequency,
wavelength, panel size in meters, power options, ITU source tables, and the
difference between the study power and the ITU power density. The paper must
say clearly that the 4.4-4.94 GHz result is not a second, independent result.

The paper follows one real snapshot through the code. Each step shows the
function, the equation, the value for that snapshot, and a figure. A script
writes each value to a file, and the build puts the values into the text.
No number in the paper is typed by hand, unless it is on a short list that
the repo keeps (pass condition 2).

## Out of scope

- All 7 GHz content: no 7 GHz table column, result, or comparison.
- Path loss, receiver models, I/N, and aggregate interference.
- A decision on the power values. The paper states them as study
  assumptions.
- Changes to the antenna math. This plan adds scripts and documents only.
- Runs at the ITU power density (`itu10mhz`, `itu20mhz`). The paper does
  state the difference between the study power and the ITU density.

## Paper outline

Each section lists its type, because the style rules are different for
procedures and descriptions.

| No. | Section | Type | Content |
| --- | --- | --- | --- |
| 0 | Front matter | Descriptive | Marking, title, revision, units note (all EIRP in dBm/MHz) |
| 1 | Summary | Descriptive | What the heatmap is, the two bands, the main numbers, and the main limits. It says that 65 dBm/MHz is a study assumption (the rural-county analogy) that the paper applies to urban and suburban cells |
| 2 | Purpose and scope | Descriptive | What the model gives, what it does not give, who uses the output |
| 3 | Inputs for the two bands | Descriptive | One side-by-side table: band, center frequency, wavelength, panel size, antenna rows, deployment rows, power options. Each row names its source. One row gives the study power minus the ITU density: 2.7 to 5.7 dB at 2.7 GHz, and 8.7 to 12.7 dB at 4.4-4.94 GHz (11.7 to 15.7 dB for the 68 dBm/MHz option). One note says which ITU table covers 4 800-4 940 MHz |
| 4 | Run the model | Procedural | Numbered steps to run each band, and a table of the output fields with the unit of each field. The code stores EIRP for the 100 MHz channel. The paper subtracts 20 dB |
| 5 | Follow one snapshot through the code | Mixed | 12 steps (see "Walkthrough") |
| 6 | Results at 65 dBm/MHz | Descriptive | Percentile heatmaps, CDF at reference cells, results above the horizon, sampling error |
| 7 | Effect of the options | Descriptive | Power options (an exact dB offset), suburban case, narrowband view, gain heatmap |
| 8 | Use the heatmap in a sharing analysis | Procedural | See "Section 8 content" |
| 9 | Assumptions and limits | Descriptive | One table: assumption, direction of the effect, size of the effect, source. A size comes from a paired run, or the table says "not measured" |
| 10 | Checks | Descriptive | Tests, identities, what no independent check covers, how to reproduce |
| A | Parameter tables | Reference | Each parameter with its ITU table and row |
| B | Code map | Reference | Function for each step, with file and line, and the call graph |
| C | Number ledger | Reference | Each number in the paper, its exact value, its source file and key |
| D | Terms | Reference | The controlled list of technical names |
| E | Reproduce the results | Procedural | Commit, seed, commands, file checksums |

### Walkthrough (section 5)

Each step has the same five parts in the same order:

1. **What the code does:** two to four sentences.
2. **Where:** the function, with a link to the file and line at a fixed commit.
3. **Equation:** with each symbol defined.
4. **Traced values:** the values for the traced snapshot, from `trace_numbers.json`.
5. **Figure:** one figure whose title is the point of the step.

| Step | What the code does | Function (line at `af8833f`) |
| --- | --- | --- |
| 1 | Load the parameters for the band | `imtBandDefaultParams`, `aasGeometryPreset` |
| 2 | Calculate, one time for each run, the parts of the pattern that do not change with the beam | `imtAasBeamGridPrep` (`runR23AasEirpCdfGrid.m:1276`), `imtAasGainPrep` |
| 3 | Put three UEs in the sector, uniform in area | `imtAasSampleUePositions.m:110, 127-128` |
| 4 | Calculate the azimuth and elevation to each UE | `imtAasUeToBeamAngles.m:60-62` |
| 5 | Apply the steering limits | `imtAasApplyBeamLimits.m:94-95` |
| 6 | Turn each grid direction from the global frame into the panel frame | `imtAasGainPrep.m:75-77`, `imt_aas_mechanical_tilt_transform` |
| 7 | Calculate the gain pattern of each beam | `imtAasGainFromPrep` (`imtAasEirpGrid.m:77`) |
| 8 | Find the peak of each beam and set that peak to the per-beam EIRP | `imtAasEirpGrid.m:91-93, 100`, `imtAasSectorEirpGridFromBeams.m:262` |
| 9 | Add the three beams in linear power | `imtAasSectorEirpGridFromBeams.m:300` |
| 10 | Add the snapshot to the histogram of each cell | `update_eirp_histograms.m:52, 61` |
| 11 | Read the percentiles from the histograms | `eirp_percentile_maps.m:52, 64-70` |
| 12 | Change dBm for the 100 MHz channel to dBm/MHz | `imtAasPer1MHzDb` |

The runner calls these steps at `runR23AasEirpCdfGrid.m:1276`, `1441`,
`1556`, `1559`, and `1798`. The paper must use line numbers from the commit
of the final runs, not the line numbers in this table.

Step 7 must say which code runs. The runner uses the fast path
(`imtAasGainPrep` and `imtAasGainFromPrep`). `imtAasArrayFactor.m:180, 196`
is the direct sum. It is an independent reference, and `test_gain_prep`
compares the two. The paper gives the equation from the reference and the
link to the code that runs.

Step 8 must state the assumption: each beam has the full per-beam EIRP at
its peak for all steering angles. This ignores scan loss.

**Traced snapshot.** The trace uses snapshot 1 of seed 34. The runner sets
the generator with `rng(34, 'twister')` and then draws the azimuths before
the ranges, with no draw before them. The trace script must do the same.
It must not use the `seed` option of `imtAasGenerateBeamSet`, because that
option does not name the generator. In MATLAB, snapshot 1 gives these UEs
(checked 2027-01-01):

| UE | Azimuth | Ground range | Elevation to the UE | Steering elevation |
| --- | --- | --- | --- | --- |
| 1 | −55.4° | 318.9 m | −3.3° | −3.3° |
| 2 | 33.6° | 58.6 m | −17.5° | −10.0° (at the limit) |
| 3 | −48.9° | 387.1 m | −2.7° | −2.7° |

The snapshot is a good example for step 5, because one beam is at the
limit. It has no beam near azimuth 0°.

**Reference cells.** The trace and the results use four cells in the global
frame:

- The horizon at boresight: azimuth 0°, elevation 0°.
- Below the horizon at boresight: azimuth 0°, elevation −6°.
- Above the horizon at boresight: azimuth 0°, elevation +10°.
- Near the peak of the beam to UE 2: azimuth 34°, elevation −10°.

In snapshot 1, the first three cells see only sidelobes (30.5, 44.9, and
23.0 dBm/MHz in a one-snapshot run). The fourth cell sees a main beam
(60.1 dBm/MHz). The paper must say this.

### Section 8 content

Section 8 tells the reader how to use the heatmap. It must cover:

- **Unit.** The result files, CSV exports, and number files hold EIRP for
  the 100 MHz channel. The paper holds dBm/MHz. The difference is 20 dB.
- **Receiver bandwidth.** The main map is an average across the channel.
  Each UE has one third of the channel. For a receiver bandwidth of 33 MHz
  or less, use the sub-band map. Its peak is 65 dBm/MHz. The peak of one
  beam in the main map is 60.23 dBm/MHz, which is 4.77 dB lower.
- **Frame.** The result maps use the global frame (elevation from the horizon).
- **Percentiles.** A percentile is a fraction of snapshots, not a percent
  of time. Each snapshot has no duration.
- **Cells are not independent.** Each percentile is for one cell alone. All
  cells do not reach their 95th percentile in the same snapshot. An
  aggregate analysis must sample full snapshots.
- **One sector, not one site.** The map is for one sector. The ITU tables
  give three sectors for each site. The section shows how to turn and add
  the map, and gives the effect near ±60°.
- **Time and load.** The two options for the TDD factor and the load factor.
- **Not in the model.** Polarization, emissions outside the channel, and
  UE floors above the ground.

### Figures

Each figure title is a sentence that states the point. The final titles use
numbers from the number files. The repo has examples for most figures in
`docs/2p7GHz_Working_Paper_Graphics_Ideas.md` (idea numbers in the table).

| Figure | Point of the figure | Section | Idea |
| --- | --- | --- | --- |
| 1 | The 12 steps of one snapshot, and the loop | 5 | 1 |
| 2 | Three UEs in the sector, seen from above and from the side | 5, steps 3-5 | 2, 3 |
| 3 | The horizontal and vertical cuts of one beam | 5, step 7 | 5 |
| 4 | One beam as gain and as EIRP | 5, steps 7-8 | 7 |
| 5 | Three beams added in one snapshot | 5, step 9 | 17 |
| 6 | One cell collects one value for each snapshot, and the values make a CDF | 5, steps 10-11 | 9 |
| 7 | The 50th, 95th, and 99th percentile heatmaps | 6 | 11 |
| 8 | EIRP against elevation at azimuth 0°, with a percentile band | 6 | 12, 19 |
| 9 | Two runs with different seeds give almost the same map | 6 | 8 |
| 10 | Urban and suburban results, with the steering angles of each | 7 | 16 |
| 11 | The sub-band map and the main map | 7, 8 | 10 |

All figures use the NTIA palette and fonts of the current paper figures. All
EIRP axes are in dBm per 1 MHz. Each image has alt text.

## Runs

All main runs use seed 34 (run R5 uses seed 35), 0.1 dB bins, a 2° by 1°
grid on the full sphere, and the global frame. A 10,000-snapshot run takes 6
to 11 minutes on one core of the Mac (measured 2027-01-01, panel frame, no
sub-band output). The sub-band output adds time.

| Run | Band | Case | Snapshots | Options | Supplies |
| --- | --- | --- | --- | --- | --- |
| R1 | 2.7 GHz | Urban, 65 dBm/MHz | 10,000 | EIRP and gain, 1 MHz sub-band, steering histogram | Sections 5 to 8, Figures 6 to 9 and 11 |
| R2 | 4.4-4.94 GHz | Urban, 65 dBm/MHz | 10,000 | Same as R1 | Band identity for the main case |
| R3 | 2.7 GHz | Suburban, 65 dBm/MHz | 10,000 | Steering histogram | Section 7, Figure 10 |
| R4 | 4.4-4.94 GHz | Suburban, 65 dBm/MHz | 200 | None | Band identity for the suburban case, with a 200-snapshot run of R3 |
| R5 | 2.7 GHz | Urban, 65 dBm/MHz, seed 35 | 10,000 | None | Sampling error, Figure 9 |
| R6 | 2.7 GHz | Urban, 62.15 dBm/MHz | 200 | None | Power offset, with a 200-snapshot run of R1 |
| R7 | 4.4-4.94 GHz | Urban, 68 dBm/MHz | 200 | None | Power offset, with a 200-snapshot run of R2 |
| S1-S4 | 2.7 GHz | Urban pairs | 1,000 each | See below | Sizes for section 9 |

The sub-band output does not change the main statistics, so R1 supplies the
main map and the sub-band map.

The pairs for section 9 use the same seed, so each pair has the same UEs:

- **S1:** One, three, and six UEs in each sector.
- **S2:** Scan loss. The runner has no option for it
  (`normalizeEachBeamToPeak` must be true). The figure script calculates the
  scan loss of each beam in R1 from the pattern, and the table gives the
  mean and the maximum.
- **S3:** One sector against three sectors. The script turns the R1
  snapshots by ±120° and adds them. No new run.
- **S4:** The correlation setting `rho`, only if the runner can set it with
  no code change. If not, the table says "not measured".

The table in section 9 says "not measured" for an assumption with no code
path, for example UE floors above the ground.

The two panel-frame runs of 2027-01-01 (urban, each band) stay as a record.
The paper does not use them.

The four long runs and the short runs take about one hour. Do not start
them before the owner approves them.

The result files are about 56 MB each, so they do not go in the repo. The
repo keeps the run settings, the number files, and the figures. It also
keeps a SHA-256 value of the content of each run: the counts, the bin
edges, the grids, and the settings, written as bytes in a fixed order. A
checksum of the `.mat` file is of no use, because two saves of the same
data give different files (checked 2027-01-01). Appendix E states the
MATLAB release and the computer type for which equal counts are expected.

## Existing material that the plan uses

- The current paper, `docs/2p7GHz_IMT_AAS_Heatmap_Working_Paper_Rev1.md`:
  the parameter tables (Tables 3 and 6 to 9), the equations, the ITU source
  checks for 2.7 GHz, the "Considerations" section, and Appendix A.
- `examples/makeBand2p7WorkingPaperFigures.m`: the figure style, the beam
  cuts, the assertions on the run, and the method that writes a number file.
- `docs/2p7GHz_Working_Paper_Graphics_Ideas.md` and
  `docs/figures/2p7ghz_graphics/`: examples for most of the figures.
- `imtAasAssumptionsTable`: the list of run settings for Appendix A.
- `reviews/red-team/2026-12-31-part-13.md`: the findings on the current
  paper. The new paper must not repeat them.

## New files

| File | Job |
| --- | --- |
| `examples/makeCombinedPaperFigures.m` | Loads the saved runs, asserts their settings, makes Figures 1 to 11, and writes `paper_numbers.json` |
| `examples/traceOneSnapshot.m` | Builds the traced snapshot with the reference gain path (`imtAasCompositeGain`), and writes `trace_numbers.json` with the values of all 12 steps |
| `docs/paper_src/combined_paper.template.md` | The paper text, with a `{{key}}` token for each result number |
| `docs/paper_src/allowed_numbers.txt` | The short list of numbers that the template can hold as text (for example section numbers and ITU document numbers) |
| `docs/paper_src/reference.docx` | The Word styles, and the DRAFT//PRE-DECISIONAL header and footer |
| `docs/paper_src/style_review.md` | The checklist that a person signs for the style rules that no script can check |
| `tools/build_paper.py` | Fills the tokens from the two number files, fails on a missing key, lists each unused key, and builds the `.docx` file with `pandoc --reference-doc` |
| `tools/check_docx.py` | Checks the Word file: it opens as a valid package, each image has alt text, and the header and footer hold the marking |
| `tools/check_paper_style.py` | Runs the style checks in "Style" |
| `matlab/test_combined_paper.m` | Runs the trace on a small grid and checks the step identities in "Pass conditions". Registered in `run_all_tests.m` |

## Style

The paper uses ASD-STE100 for sentences and words, and the Google developer
documentation style guide for format. Where the two disagree, STE100 wins
for the text (for example, no contractions).

- Procedures (sections 4, 8, and E): one instruction in each sentence, the
  verb first, 20 words or fewer.
- Descriptions: one fact in each sentence, 25 words or fewer, six sentences
  or fewer in each paragraph.
- Active voice. Simple present, past, or future tense. No perfect tenses. No
  word that ends in -ing, unless it is part of a technical name.
- No semicolons. No contractions. No more than three nouns in a row.
- One term for one thing. Appendix D is the controlled list of technical
  names (for example: snapshot, sector, beam, sub-array, grid cell, panel
  frame, global frame, sector peak EIRP).
- Google format rules: sentence-case headings, numbered lists for steps,
  code font for code, a space between a number and its unit, descriptive
  link text, and straight quotation marks.
- Conventions of the field stay as they are: dBm/MHz, EIRP, ITU document
  numbers, band names, and quoted rule text.

Rulings where the rules disagree or do not fit the subject:

| Subject | Ruling |
| --- | --- |
| Contractions | None (STE100) |
| Passive voice | Not permitted in procedures. In descriptions, use it only when the agent is not known (STE100) |
| Words that end in -ing | Permitted in two lists only: technical names in Appendix D (for example steering, loading, sampling, spacing, beamforming, sharing analysis), and general words in `tools/style_allow.txt` (for example during, warning, marking) |
| Numbers | Numerals with a unit or in a table. Words for zero through nine in other text ("three UEs") |
| Space before a unit | A space before a unit symbol (65 dBm/MHz, 400 m). No space before ° or % |
| Equations, code, and quoted ITU text | Not changed, and not counted by the style check |
| Claim | The paper says that it follows the STE100 rules. It does not say that it conforms to STE100 |

`tools/check_paper_style.py` reads the template. It checks body paragraphs
and list items. It does not check tables, code, equations, quoted text, or
image alt text. It counts a number with its unit, a code name, and an
equation as one word each. It checks: sentence length by section type (20
or 25 words, and 30 words for a figure caption), semicolons, contractions,
"has", "have", or "had" before a past participle, "-ing" words that are in
neither list, and each term that Appendix D forbids. It prints each
sentence that it flags, and a person can mark a false flag in
`tools/style_allow.txt` with a reason.

A person checks the rest with `docs/paper_src/style_review.md`: active
voice in procedures, verb tense, noun clusters, one topic in each sentence,
one instruction in each step, and words that are possibly not approved. No
tool can certify STE100.

## Pass conditions

A script or a yes-or-no test can check each condition.

1. **Build:** `tools/build_paper.py` exits with 0. Each token has a value.
   The script prints each key that the paper does not use.
2. **No typed numbers:** In the template, before the build fills the tokens,
   each numeral in the body text is in `allowed_numbers.txt`. The rule is
   for the full paper, and it includes inputs. Each other number comes from
   a number file.
3. **Band identity:** R1 and R2 are equal in `stats.counts`, `min_dBm`,
   `max_dBm`, and `sum_lin_mW` (`isequal`). The 200-snapshot runs of R3 and
   R4 are equal in the same way. If not, stop, because the paper structure
   depends on this.
4. **Offsets:** For the 200-snapshot pairs, the minimum, maximum, and mean
   of each cell move by the offset within 1e-6 dB. The offset for R6 is
   `10*log10(1640e3) − 65` = −2.8516 dB, from the run metadata. The paper
   prints "−2.85 dB (rounded)". The offset for R7 is +3 dB.
5. **Trace agrees with the run:** In `test_combined_paper`, for snapshot 1 of
   seed 34 and the four reference cells:
   - The trace UEs equal the table in "Walkthrough" within 0.05° and 0.05 m.
   - The trace builds the gain with the reference path. Its snapshot EIRP
     equals `stats.max_dBm` of a one-snapshot run, which uses the fast path,
     within 1e-6 dB in each reference cell.
   - In the cell at azimuth 34°, elevation −10°, the EIRP of the beam to UE 2
     is between 59.2 and 60.23 dBm/MHz (the peak value, and not more than
     1 dB below it because the grid can miss the peak).
6. **Power limit:** No cell in any run is above the sector peak EIRP by more
   than 1e-6 dB, and the power self-check of each run is "pass".
7. **Counts:** Each cell of each run holds one count for each snapshot, with
   none below or above the bin range.
8. **Sampling error stated:** The paper gives two measures from the number
   file, for the 50th and 95th percentiles, in the steering region (azimuth
   ±60°, elevation −10° to 0°) and for the cells above the horizon to +30°:
   the largest difference between mirror cells in R1, and the largest
   difference between R1 and R5. The paper does not quote a percentile above
   99.9 or below 0.1.
9. **No 7 GHz:** These patterns have no match in the built paper:
   `(?<![\d.])7(\.\d+)?\s?GHz`, `7ghz`, `7[ .]?125`, `8[ .]?400`, `78\.3`,
   `32\.2`, `8 [x×] 16`, `r23_1x3`, and `CTIA`. "R23" is only in code names
   and in ITU document numbers, and one note explains the code names.
10. **Sources:** Each row in sections 3 and A names an ITU table and row, a
    rule, or "study assumption". A person checks each ITU value against the
    document for each band, and Appendix A gives the date. Appendix A lists
    only the fields that the EIRP calculation uses.
11. **Power difference stated:** Section 3 gives the study power minus the
    ITU density for each band and each option, from the number file.
12. **Style:** `tools/check_paper_style.py` exits with 0, and
    `style_review.md` has a name and a date for the built text.
13. **Word file:** `tools/check_docx.py` exits with 0. The pandoc plain text
    of the `.docx` file equals the pandoc plain text of the `.md` file after
    the script removes figure captions from the two texts and compares the
    captions separately.
14. **Tests:** `run_all_tests` has no failure. The count is one more than
    before this work (94 at `af8833f`, thus 95). The two pycraf tests skip on
    the Mac, and section 10 says so.
15. **Earlier findings:** Each row of "Earlier findings" names a section or
    a condition, and a person confirms each row in the built paper.
16. **Privacy scan:** The scan of `public-repo-release` (the outgoing
    commits, with `grep -a`) has no hit.

## Earlier findings

The review of the current paper (`reviews/red-team/2026-12-31-part-13.md`)
had seven findings on the paper. The new paper handles each one here:

| Finding | Subject | Where the new paper handles it |
| --- | --- | --- |
| RT-1301 | Study power against the ITU density | Section 3 row, condition 11 |
| RT-1302 | Same seed for paired cases | "Runs" (one seed for all pairs), condition 4 |
| RT-1303 | Sampling error | Condition 8, Figure 9, run R5 |
| RT-1304 | Size and direction of each assumption | Section 9, runs S1 to S4 |
| RT-1305 | The stronger grating lobe | Figure 3 shows the two lobes |
| RT-1306 | Rev-number collision in the entry script | Not applicable. The scripts of the paper set all options and do not use rev numbers |
| RT-1307 | Conducted power and total radiated power | Section 9 row |

## Risks

1. **The reader thinks that two bands mean two results.** The 4.4-4.94 GHz
   numbers are the 2.7 GHz numbers. The summary, section 3, and section 6
   must each say so.
2. **Some default fields do not agree with the ITU table of the band.** The
   fields that the EIRP calculation uses agree (for example the 35 m minimum
   distance, the TDD factor, and the load factor). Two fields that it does
   not use do not agree: the UE antenna gain (the code has −4 dBi, and Table
   5-2 gives −3 dBi for 1-3 GHz) and the fraction of base stations below the
   rooftop. Appendix A must not print these two fields from the run settings.
3. **The power values look like limits.** They are study assumptions. The
   two bands also name their options differently: "rural" and "nonrural" at
   2.7 GHz, "baseline" and "plus3db" at 4.4-4.94 GHz. Section 3 must define
   the four options once and use the dBm/MHz value as the name in the text.
   The summary must say that the main case applies a rural-county value to
   urban and suburban cells, and section 3 must give the difference from
   the ITU density.
4. **The traced snapshot is not typical.** One snapshot can have an unusual
   layout. The paper must show it as an example and must take all results
   from the 10,000 snapshots.
5. **The panel frame causes a wrong reading near the horizon.** The current
   paper uses the panel frame, where 0° is 6° below the horizon. The plan
   moves the results to the global frame (decision 3).
6. **The style rules hide meaning.** A short sentence can lose a condition.
   The draft must keep each condition of the current paper, and a person
   must compare the two.

## Decisions for the owner

| No. | Decision | Recommendation | What it changes |
| --- | --- | --- | --- |
| 1 | Name of the second band in the text | "4.4-4.94 GHz (4400-4940 MHz)", and `'4p9ghz'` only as the code name | Titles, tables, file name |
| 2 | One result set with offsets, or a full figure set for each band | One result set. The figures would be the same, and two sets hide that fact | Length, and how clear the identity is |
| 3 | Frame of the result figures | Global frame (elevation from the horizon). Step 6 of the walkthrough explains the panel frame | All runs, all result figures |
| 4 | STE100 mode | All sentence and grammar rules. Flag words that are possibly not approved, but do not block the build on them | How strict the style check is |
| 5 | Run the runs in "Runs" | Yes, on one core, about one hour | Sections 6, 7, and 9 |
| 6 | The current 2.7 GHz paper | Keep the file, and add one line at the top that points to the new paper | Repo docs |
| 7 | Where the result files stay | A folder on the Mac that the owner names, with checksums in the repo | Appendix E |
| 8 | Reference cells | The four cells in "Walkthrough" | Figures 6 and 8, the trace |
| 9 | When the paper text goes to the public repo | The repo is public, so a push is a release. Keep the draft on a local branch until the owner reads it. Push the plan, the scripts, and the tests as usual | Order of work, step 7 |

## Order of work

1. The owner answers the decisions.
2. Write `test_combined_paper.m` and then `traceOneSnapshot.m`. Run the test
   before the script exists, to show that it fails.
3. Run R1 to R7 and S1 to S4. Save the content checksums.
4. Write `makeCombinedPaperFigures.m`. Make the figures and the number file.
5. Write the template, one section at a time, with the style check on each section.
6. Build the paper. Run all pass conditions.
7. Red team the paper on the local branch. Fix the findings.
8. The owner reads the paper and approves the push.
