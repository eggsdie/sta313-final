# 99% Confidence: Ontario school board dashboard (STA313 final project)

## Quick start (everyone)
1. Clone the repo and open the folder in RStudio (File > Open Project, or set the working directory to the repo folder).
2. Install packages once: `install.packages(c("shiny", "bslib", "plotly", "leaflet", "dplyr", "tidyverse"))`.
   The map also needs `sf`, which needs system libraries (see "Map shapes" at the bottom).
3. Open `app.R` and click **Run App**. The cleaned data is already in `data/clean/`, so you do **not** need the raw files or to run the cleaning scripts.

## How the app is organised (read this before editing)
| File | What it is | Who |
|---|---|---|
| `app.R` | page layout, selectors, wires the four views together | Eddie |
| `R/state.R` | the shared selections (`year`, `grade`, `subject`, `board`, `brushed`) | Eddie |
| `R/data.R` | loads the clean data once into `DATA` | Eddie |
| `R/theme.R` | colours and look. **Use these constants, don't invent colours** | |
| `R/mod_map.R` | 1a board map (Q1). **Start here: it's the pattern to copy** | Yuwei Liu|
| `R/mod_scatter.R` | 1b standardized scatter (Q2) |Juncheng Zhan |
| `R/mod_enrolment.R` | 1c enrolment heatmap (Q3) | Baichuan She|
| `R/mod_profile.R` | 1d board vs Ontario (Q4) | Ye Lu |
| `scripts/` | cleaning + deploy scripts (not part of the app) | Eddie |

**Rules**
- Put your name in the "Who" column above when you take a task (see TODO below), and edit only that file. Each file already runs; each has a `TODO` list at the top.
- Read the shared selections with `state$board`, `state$year`, ... and change them with `state$board <- "B66010"` inside `observeEvent`. Do not add new global variables.
- Every view must react to the selectors, use the colours in `R/theme.R`, and draw hidden values as hatched/grey, never as zero.
- Commit small and often. Pull before you push. If you hit a conflict in a file that isn't yours, stop and ask.

## TODO (pick one, put your name in the Who column, due Thu Dec 3)
The app already runs. These six tasks make it match the mock design (Figure 1). Each one is mostly in one file, so we won't overwrite each other. Mark a task done by changing `[ ]` to `[x]`.

| # | Task | File | Who | Done |
|---|---|---|---|---|
| 1 | **Board map polish.** Hatched/grey style and a "no data" legend entry for boards with no result. Tooltip with board, % meeting standard and number of schools. Show the 4 boards that have no polygon as dots only. Zoom button for the Greater Toronto Area. | `R/mod_map.R` |Yuwei Liu | [x] |
| 2 | **Scatter.** Add the median line and the middle-50% / middle-80% bands. Add a hatched strip below the plot for schools whose result is hidden. Add a "Clear selection" button. Keep the note that this shows association, not cause. | `R/mod_scatter.R` | Juncheng Zhan| [x] |
| 3 | **Enrolment heatmap.** Rename the legend (it shows `pct_change_vs_2011`) and keep the purple-to-green scale centred on 0. Add an elementary / secondary divider and a tooltip with the real enrolment counts. Click a column to set the year. Label 2020-21 as a copy of 2019-20. | `R/mod_enrolment.R` |baichuan she | [x] |
| 4 | **Student profile.** Add value labels (e.g. "+6.1 pts") and a shaded middle-50% band for other boards. Make the selected board stand out, with a short "pick a board" message when none is selected. Label the Ontario line. | `R/mod_profile.R` | Ye Lu | [x] |
| 5 | **Look and guidance.** Fix the clipped "Reset all" button. Add a "Start here" hint on first load. Make the four panel titles consistent and add an "About the data" note (hidden values, low-income change in 2022-23, repeated years). Keep all colours in `R/theme.R`. | `R/theme.R`, `app.R` |Zhiyu | [x] |
| 6 | **Check and demo.** Compare 10 cleaned numbers against the raw CSVs (`scripts/01_clean_data.R` explains the cleaning). Test every click and selector on the deployed link in a private window, on a second device. Draft the demo video script and record it. | none (testing) | Zhongyu Zhang | [ ] |

**Everyone:** keep a short list of what you did and how many hours, for the contribution report. Pull before you push. If you hit a merge conflict in a file that isn't yours, stop and ask.

## Rebuilding the data (only if you have the raw files)
```r
source("scripts/01_clean_data.R")    # writes data/clean/*.rds + qa_report.txt
source("scripts/02_build_shapes.R")  # needs sf; writes data/clean/board_shapes.rds
```

## Files in `data/clean/`
| File | One row per | Use for |
|---|---|---|
| `schools_long.rds` | elementary school x year x grade (Grade 3/6) x subject | Q1 school dots, Q2 scatter |
| `schools_wide.rds` | school x year (all schools) | tooltips, Q4 school-level, lat/lon |
| `boards_summary.rds` | board x year x grade x subject | Q1 map colour |
| `boards_profile.rds` | board x year | Q4 dot-strip (board vs Ontario) |
| `enrolment_long.rds` | board x year x grade (JK..Gr 12) | Q3 heatmap |
| `board_lookup.rds` | board | names, types, `has_shape` |
| `board_shapes.rds` | board polygon (sf) | map (made by `02_build_shapes.R`) |

Join boards on **`board_number`** (e.g. `B28010`), never on name: names differ between files.

### Key columns
- `pct_meeting`: % of students meeting the provincial standard (0-100). `NA` = hidden/not tested (the source does not say which). Draw `NA` as hatched, never as 0.
- `eqao_suppressed`: TRUE when `pct_meeting` is `NA` for an elementary school.
- `low_income`: % of school-aged children in low-income households (0-100).
- `z_achievement`, `z_low_income`: z-scores **within year x grade x subject** (the revised Q2).
- `mean_pct_meeting` (boards_summary): unweighted mean of school rates, `NA` when fewer than 3 schools have results (`low_n`). It is a mean of schools, not students (no tested counts in the data). Say so in the app.
- `newcomer_non_eng`, `first_lang_not_eng`, `special_ed`, ...: board shares (enrolment-weighted). `ont_*` = Ontario value, `*_diff` = board minus Ontario in percentage points (Q4).
- `pct_change_vs_2011` (enrolment_long): % change vs 2011-12 for that board and grade (Q3 heatmap colour). `board_number == "ONTARIO"` is the provincial total.
## Working together without breaking things (Git, 7 people)

**The one rule: nobody pushes straight to `main`.** `main` is the version that gets deployed and demoed, so it must always run. You work on your own branch, check that the app runs, then open a pull request (PR). Eddie merges it.

### Every time you work on your task

1. **Get the latest `main`.** Do this before you start, every time:
   ```
   git checkout main
   git pull
   ```
2. **Make your own branch**, named after your task (only the first time):
   ```
   git checkout -b task1-map-yourname
   ```
   Later sessions: `git checkout task1-map-yourname`, then `git merge main` to pick up other people's finished work.
3. **Edit only your file** (see the TODO table). Click **Run App** often. If it stops running, fix it before going on.
4. **Commit small and often** (every time something works, not once at the end):
   ```
   git add R/mod_map.R
   git commit -m "map: hatched style for boards with no data"
   ```
   Add your file by name. Avoid `git add .`, which also sweeps in junk like `.Rhistory`.
5. **Push your branch** (not `main`):
   ```
   git push -u origin task1-map-yourname
   ```
   (The first push needs `-u`. After that, plain `git push` works.)
6. **Before opening a PR, run the app one last time** from a clean start (Session > Restart R, then Run App). Click every selector and every view, not just yours. If anything errors, don't open the PR.
7. **Open a Pull Request** on GitHub: base `main`, compare your branch. Write one line on what changed and tick your task in the TODO table. Eddie merges it once the app runs.
8. **After your PR is merged**, go back to step 1 for the next piece of work.

In RStudio you can do all of this from the **Git** tab: the branch dropdown (top right of the pane), Pull (blue arrow), Commit (tick the files, write a message), Push (green arrow).

### Things that break the team (don't do these)

- **Don't edit someone else's file**, or the shared ones (`app.R`, `R/state.R`, `R/data.R`, `R/theme.R`) without asking Eddie first. If you need a change there, message Eddie and say what you need.
- **Don't commit the data files.** `data/clean/*.rds` are binary, so Git can't merge them and a conflict there is unfixable. Never re-run the cleaning scripts and commit the output.
- **Don't force-push** (`git push --force`) or rewrite history. If Git refuses a push, `git pull` first and try again.
- **Don't commit** `.Rhistory`, `.RData`, `.Rproj.user/` or `rsconnect/`. These should be in `.gitignore`. If one shows up in your Git tab, leave it unticked.
- **Don't leave work uncommitted overnight**, and don't sit on a branch for days. Short branches (a few hours to a day) rarely conflict.

### If something goes wrong

- **Merge conflict** (Git says `CONFLICT`, or the file has `<<<<<<<` markers): if it's in your own file, keep both sides' good parts, delete the markers, run the app, then commit. **If it's in a file that isn't yours, stop and ask Eddie.** Don't guess.
- **You broke your file and want to start over:** `git restore R/mod_map.R` throws away your uncommitted changes to that file. (This can't be undone, so be sure.)
- **You committed on `main` by accident (not pushed yet):** don't push. Ask Eddie, or run `git branch task1-map-yourname` then `git reset --hard origin/main`. The first command saves your work on a new branch and the second resets `main`.
- **Not sure?** Don't push. Ask in the group chat. A 2-minute question is cheaper than a broken demo.

### Before the deadline

Two days before the due date, **feature freeze**: only bug fixes get merged. Eddie does the final check of the deployed app, in a private window, on a second device.
## Things in the data to handle
1. **2023-24 stored percentages as fractions** (0.15 = 15%). The script fixes this; do not re-read the raw file yourself.
2. **`low_income` drops from a mean of ~19 to ~9 in 2022-23**, even for the same schools. Cause is not documented. Compare within a year (z-scores do); do not draw a trend across 2021-22 / 2022-23 without a caveat.
3. **EQAO 2019-20 and 2020-21 are copies of 2018-19** (96-100% identical). Flagged by `eqao_repeated`; consider greying them out or labelling them.
4. **Enrolment 2020-21 is a copy of 2019-20** for 99% of boards (`repeated_from_prev`).
5. **Low-income is coarse**: most values are multiples of 5, so scatter points stack. Jitter slightly.
6. **13 boards have no boundary** (4 regular: James Bay Lowlands, Moose Factory Island, Moosonee, Penetanguishene; the rest are hospital / treatment-centre / provincial). Their schools still have lat/lon; show them as dots only.
7. Grade 9 EQAO is very sparse, so the app offers Grade 3 and Grade 6 only.
8. Two newcomer and two first-language columns exist (non-English / non-French). The profile view uses the **English** pair (`newcomer_non_eng`, `first_lang_not_eng`).

## Board polygons overlap (important for the map)
`board_shapes.rds` holds four board systems on top of each other: English public (31), English Catholic (29), French public (4), French Catholic (8). A typical school sits inside 4 polygons, one per system, so **one choropleth cannot show all 72 boards at once**. Filter the layer first, e.g. `filter(shapes, board_number == the_selected_board)` or by `board_type` / `language` (columns: `language`, `board_type`, `source_file`), and let the user switch between systems.
98.5% of 2024-25 schools fall inside their own board's polygon (checked); the misses are mostly Algoma, Huron-Superior and northern French boards.

## Map shapes (needs `sf`)
`sf` needs system libraries. On a Mac: `brew install gdal udunits cmake pkg-config`, then `install.packages(c("sf", "rmapshaper"))` in R. On Windows `install.packages("sf")` normally works as is. If `brew install gdal` stops on a conflict (e.g. with `fbthrift`), run `brew unlink <that package>` first and `brew link` it afterwards. If it still fails, ask Eddie for the prebuilt `data/clean/board_shapes.rds` (72 boards, ~1 MB).
