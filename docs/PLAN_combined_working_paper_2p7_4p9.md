# Plan: combined 2.7 GHz and 4.4-4.94 GHz working paper

**Status:** DRAFT // PRE-DECISIONAL. Plan only. No paper text, figure, or
script in this plan exists yet. Written on 2027-01-01 against commit
`af8833f`. Review: `reviews/red-team/2027-01-01-plan-combined-working-paper.md`.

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
give the same EIRP in each grid cell. A test in the repo proves this
(`matlab/test_band4p9.m`, B6), and the two saved 10,000-snapshot runs of
2027-01-01 agree in each cell.

Thus the paper shows one walkthrough and one result set at 65 dBm/MHz. It
then gives the differences between the bands in one table: frequency,
wavelength, panel size in meters, power options, and ITU source tables. The
paper must say clearly that the 4.4-4.94 GHz result is not a second,
independent result.

The paper follows one real snapshot through the code. Each step shows the
function, the equation, the value for that snapshot, and a figure. A script
writes each value to a file, and the build puts the values into the text.
No result number is typed by hand.

## Out of scope

- All 7 GHz content: no 7 GHz table column, result, or comparison.
- Path loss, receiver models, I/N, and aggregate interference.
- A decision on the power values. The paper states them as study
  assumptions.
- Changes to the antenna math. This plan adds scripts and documents only.
- The ITU-density power options (`itu10mhz`, `itu20mhz`).

## Paper outline

Each section lists its type, because the style rules are different for
procedures and descriptions.

| No. | Section | Type | Content |
| --- | --- | --- | --- |
| 0 | Front matter | Descriptive | Marking, title, revision, units note (all EIRP in dBm/MHz) |
| 1 | Summary | Descriptive | Six sentences or fewer: what the heatmap is, the two bands, the main numbers, the main limits |
| 2 | Purpose and scope | Descriptive | What the model gives, what it does not give, who uses the output |
| 3 | Inputs for the two bands | Descriptive | One side-by-side table: band, center frequency, wavelength, panel size, antenna rows, deployment rows, power options. Each row names its source |
| 4 | Run the model | Procedural | Numbered steps to run each band, and a table of the output fields |
| 5 | Follow one snapshot through the code | Mixed | Nine steps (see "Walkthrough") |
| 6 | Results at 65 dBm/MHz | Descriptive | Percentile heatmaps, CDF at reference cells, results above the horizon, sampling error |
| 7 | Effect of the options | Descriptive | Power options (an exact dB offset), suburban case, narrowband view, gain heatmap |
| 8 | Use the heatmap in a sharing analysis | Procedural | Frame, time and loading options, narrowband option, export format |
| 9 | Assumptions and limits | Descriptive | One table: assumption, direction of the effect, size of the effect, source |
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
| 2 | Put three UEs in the sector, uniform in area | `imtAasSampleUePositions.m:110, 127-128` |
| 3 | Calculate the azimuth and elevation to each UE | `imtAasUeToBeamAngles.m:60-62` |
| 4 | Apply the steering limits | `imtAasApplyBeamLimits.m:94-95` |
| 5 | Calculate the gain pattern of each beam | `imtAasCompositeGain.m`, `imtAasArrayFactor.m:180, 196` |
| 6 | Change each gain pattern to EIRP | `imtAasEirpGrid.m:91`, `imtAasSectorEirpGridFromBeams.m:262` |
| 7 | Add the three beams in linear power | `imtAasSectorEirpGridFromBeams.m` |
| 8 | Add the snapshot to the histogram of each cell | `update_eirp_histograms.m:52, 61` |
| 9 | Read the percentiles from the histograms | `eirp_percentile_maps.m:52, 88` |

The runner calls these steps at `runR23AasEirpCdfGrid.m:1441`, `1556`,
`1559`, and `1798`. The paper must use line numbers from the commit of the
final runs, not the line numbers in this table.

**Traced snapshot.** The trace uses snapshot 1 of seed 34, with the same
random draws as the saved run. The trace script must prove this: the
snapshot that it builds must fall in the same histogram bin as the run, in
each reference cell, when the run has one draw (`numMc = 1`).

**Reference cells.** The trace and the results use three cells in the global
frame: the horizon at boresight (azimuth 0°, elevation 0°), a cell below the
horizon in the main coverage (azimuth 0°, elevation −6°), and a cell above
the horizon (azimuth 0°, elevation +10°).

### Figures

Each figure title is a sentence that states the point. The final titles use
numbers from the number files. The repo has examples for most figures in
`docs/2p7GHz_Working_Paper_Graphics_Ideas.md` (idea numbers in the table).

| Figure | Point of the figure | Section | Idea |
| --- | --- | --- | --- |
| 1 | The nine steps of one snapshot, and the loop | 5 | 1 |
| 2 | Three UEs in the sector, seen from above and from the side | 5, steps 2-4 | 2, 3 |
| 3 | The horizontal and vertical cuts of one beam | 5, step 5 | 5 |
| 4 | One beam as gain and as EIRP | 5, steps 5-6 | 7 |
| 5 | Three beams added in one snapshot | 5, step 7 | 17 |
| 6 | One cell collects one value for each snapshot, and the values make a CDF | 5, steps 8-9 | 9 |
| 7 | The 50th, 95th, and 99th percentile heatmaps | 6 | 11 |
| 8 | EIRP against elevation at azimuth 0°, with a percentile band | 6 | 12, 19 |
| 9 | The map is stable at 10,000 snapshots | 6 | 8 |
| 10 | Urban and suburban results | 7 | 16 |

All figures use the NTIA palette and fonts of the current paper figures. All
EIRP axes are in dBm per 1 MHz. Each image has alt text.

## Runs

All runs use 10,000 snapshots, seed 34, 0.1 dB bins, and a 2° by 1° grid on
the full sphere. One run takes 6 to 11 minutes on one core of the Mac
(measured 2027-01-01).

| Run | Band | Case | Frame | Status | Why |
| --- | --- | --- | --- | --- | --- |
| A | 2.7 GHz | Urban, 65 dBm/MHz | Panel | Saved 2027-01-01 | Main result |
| B | 4.4-4.94 GHz | Urban, 65 dBm/MHz | Panel | Saved 2027-01-01 | Proves the identity with run A |
| C | 2.7 GHz | Urban, 65 dBm/MHz | Global | Not run | Main result in the frame that a sharing analysis uses |
| D | 2.7 GHz | Suburban, 65 dBm/MHz | Global | Not run | Deployment effect |
| E | 2.7 GHz | Urban, 62.15 dBm/MHz | Global | Not run | Confirms the −2.85 dB offset |
| F | 4.4-4.94 GHz | Urban, 68 dBm/MHz | Global | Not run | Confirms the +3 dB offset |
| G | 2.7 GHz | Urban, 1 MHz sub-band output | Global | Not run | Narrowband view |
| H | 4.4-4.94 GHz | Suburban, 65 dBm/MHz | Global | Not run | Proves the identity with run D |

The six new runs take about one hour. Do not start them before the owner
approves them.

The result files are about 56 MB each, so they do not go in the repo. The
repo keeps the run settings, the number files, the figures, and a SHA-256
checksum of each result file.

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
| `examples/makeCombinedPaperFigures.m` | Loads the saved runs, asserts their settings, makes Figures 1 to 10, and writes `paper_numbers.json` |
| `examples/traceOneSnapshot.m` | Builds the traced snapshot and writes `trace_numbers.json` with the values of all nine steps |
| `docs/paper_src/combined_paper.template.md` | The paper text, with a `{{key}}` token for each result number |
| `tools/build_paper.py` | Fills the tokens from the two number files, fails on a missing or unused key, and builds the `.docx` file with pandoc |
| `tools/check_paper_style.py` | Runs the style checks in "Style" |
| `matlab/test_combined_paper.m` | Runs the trace on a small grid and checks the step identities in "Pass conditions" |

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

`tools/check_paper_style.py` checks what a script can check: sentence
length by section type, semicolons, contractions, "has/have/had" before a
past participle, "-ing" words that are not in Appendix D, and each
term that Appendix D forbids. A person must check the rest: noun clusters,
one topic in each sentence, and approved words. No tool can certify STE100.

## Pass conditions

A script or a yes-or-no test can check each condition.

1. **Build:** `tools/build_paper.py` exits with 0. Each token has a value,
   and each key in the number files appears in the paper or in a list of
   unused keys that the script accepts.
2. **No typed results:** In sections 5 to 7, each number with a dB, dBi,
   dBm, degree, or percent unit comes from a token. The build reports each
   number that does not.
3. **Band identity:** Runs A and B have equal `stats.counts`, and runs D and
   H have equal `stats.counts`. If not, stop, because the paper structure
   depends on this.
4. **Offsets:** Run E equals run C minus 2.85 dB, and run F equals run C
   plus 3 dB, in the minimum, maximum, and mean of each cell within 1e-9 dB,
   and in each percentile within one 0.1 dB bin.
5. **Trace closes:** In `test_combined_paper`, for the traced snapshot:
   - The three per-beam peak values equal 65 − 10·log10(3) dBm/MHz (60.23, derived) within 1e-9 dB.
   - The sum of the three beams in each reference cell equals the value that the runner puts in the histogram, within 1e-9 dB.
   - A run with `numMc = 1` and seed 34 puts its one count in the same bin as the trace, in each reference cell.
6. **Power limit:** No cell in any run is above the sector peak EIRP, and
   the power self-check of each run is "pass".
7. **Counts:** Each cell of each run holds 10,000 counts, with none below or
   above the bin range.
8. **Sampling error stated:** The paper gives the largest difference between
   mirror cells (azimuth +a and −a) for the 50th and 95th percentiles, from
   the number file. The paper does not quote a percentile above 99.9 or
   below 0.1.
9. **No 7 GHz:** The built paper does not contain "7 GHz", "7125", "8400", or
   "CTIA". The only "R23" strings are code names, and one note explains them.
10. **Sources:** Each row in sections 3 and A names an ITU table and row, a
    rule, or "study assumption". A person checked each ITU value against the
    document, and Appendix A gives the date of the check.
11. **Style:** `tools/check_paper_style.py` exits with 0.
12. **Word file:** The `.docx` file passes the validator, has the same text
    as the `.md` file (pandoc plain-text comparison), has alt text on each
    image, and has the DRAFT//PRE-DECISIONAL marking in the header and footer.
13. **Tests:** `run_all_tests` has no failure, and the test count is 95.
14. **Privacy scan:** The scan of the commits has no hit.

## Risks

1. **The reader thinks that two bands mean two results.** The 4.4-4.94 GHz
   numbers are the 2.7 GHz numbers. The summary, section 3, and section 6
   must each say so.
2. **The deployment inputs are not from the same place for each band.** Some
   fields come from the defaults of the code and not from the ITU table of
   the band (for example the 35 m minimum distance, the TDD factor, and the
   load factor). Condition 10 makes a person check each one for each band.
3. **The power values look like limits.** They are study assumptions. The
   two bands also name their options differently: "rural" and "nonrural" at
   2.7 GHz, "baseline" and "plus3db" at 4.4-4.94 GHz. Section 3 must define
   the four options once and use the dBm/MHz value as the name in the text.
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
| 3 | Frame of the result figures | Global frame (elevation from the horizon). Keep the panel frame for the gain pattern steps only | Runs C to H, all result figures |
| 4 | STE100 mode | All sentence and grammar rules. Flag words that are possibly not approved, but do not block the build on them | How strict the style check is |
| 5 | Run the six new 10,000-snapshot runs | Yes, on one core, about one hour | Sections 6 and 7 |
| 6 | The current 2.7 GHz paper | Keep the file, and add one line at the top that points to the new paper | Repo docs |
| 7 | Where the result files stay | A folder on the Mac that the owner names, with checksums in the repo | Appendix E |
| 8 | Reference cells | The three cells in "Walkthrough" | Figures 6 and 8, the trace |

## Order of work

1. The owner answers the decisions.
2. Run C to H, and save the checksums.
3. Write `traceOneSnapshot.m` and `test_combined_paper.m`. Write the test first.
4. Write `makeCombinedPaperFigures.m`. Make the figures and the number file.
5. Write the template, one section at a time, with the style check on each section.
6. Build the paper. Run all pass conditions.
7. Red team the paper. Fix the findings.
8. The owner reviews the paper before it leaves the repo owner's hands.
