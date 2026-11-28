# 99% Confidence: Ontario school board dashboard (STA313 final project)

## Quick start (everyone)
1. Clone the repo and open the folder in RStudio (File > Open Project, or set the working directory to the repo folder).
2. Install packages once: `install.packages(c("shiny", "bslib", "plotly", "leaflet", "dplyr", "tidyverse"))`.
   The map also needs `sf`, which needs system libraries (see "Map shapes" at the bottom).
3. Open `app.R` and click **Run App**. The cleaned data is already in `data/clean/`, so you do **not** need the raw files or to run the cleaning scripts.

## How the app is organised (read this before editing)
| File | What it is | Owner |
|---|---|---|
| `app.R` | page layout, selectors, wires the four views together | Eddie |
| `R/state.R` | the shared selections (`year`, `grade`, `subject`, `board`, `brushed`) | Eddie |
| `R/data.R` | loads the clean data once into `DATA` | Eddie |
| `R/theme.R` | colours and look. **Use these constants, don't invent colours** | Zhiyu |
| `R/mod_map.R` | 1a board map (Q1). **Start here: it's the pattern to copy** | Yuwei |
| `R/mod_scatter.R` | 1b standardized scatter (Q2) | Juncheng |
| `R/mod_enrolment.R` | 1c enrolment heatmap (Q3) | Baichuan |
| `R/mod_profile.R` | 1d board vs Ontario (Q4) | Ye |
| `scripts/` | cleaning + deploy scripts (not part of the app) | Eddie |

**Rules**
- Edit only your own file. Each file already runs; each has a `TODO` list at the top.
- Read the shared selections with `state$board`, `state$year`, ... and change them with `state$board <- "B66010"` inside `observeEvent`. Do not add new global variables.
- Every view must react to the selectors, use the colours in `R/theme.R`, and draw hidden values as hatched/grey, never as zero.
- Commit small and often. Pull before you push. If you hit a conflict in a file that isn't yours, stop and ask.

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
