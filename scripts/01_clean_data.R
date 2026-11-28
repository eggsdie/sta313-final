# 01_clean_data.R
# Cleans the raw Ontario school files into the small files the app reads.
#
# Run from the project root (the folder that contains data/ and R/):
#   Rscript scripts/01_clean_data.R  # or open in RStudio and click Source
#
# Inputs  (data/raw/)
#   ont-school-demo-info.csv            school-level EQAO + demographics, 2017-18 to 2024-25
#   ont-school-enrlmnt-elementary.csv   board-level enrolment by grade, 2011-12 to 2024-25
#   ont-school-enrlmnt-secondary.csv    same, grades 9-12
#   boundaries/SCHOOL_BOARD_*.dbf       Ontario GeoHub board boundaries (only the board
#                                       numbers are read here; shapes come from 02_build_shapes.R)
#
# Outputs (data/clean/)
#   schools_long.rds     one row per school x year x grade x subject  (Q1, Q2)
#   schools_wide.rds     one row per school x year, demographics       (Q4, school dots)
#   boards_summary.rds   one row per board x year x grade x subject    (Q1 map colours)
#   boards_profile.rds   one row per board x year, Q4 shares + Ontario (Q4)
#   enrolment_long.rds   one row per board x year x grade              (Q3)
#   board_lookup.rds     board_number -> display name, type, has_shape
#   (board_shapes.rds is made by scripts/02_build_shapes.R, which needs the sf package)
#   qa_report.txt        counts and checks, read this after running

suppressPackageStartupMessages(library(tidyverse))

raw   <- "data/raw"
clean <- "data/clean"
dir.create(clean, showWarnings = FALSE, recursive = TRUE)

# ---- helpers ---------------------------------------------------------------

# "2023-2024" -> 2023 (start year, used for sorting) and keep the label for display
year_start <- function(x) as.integer(substr(x, 1, 4))

# 2023-24 stores percentages as fractions (0.15 = 15%). Every other year uses 0-100.
# Detect per column per year: if the max in a year is <= 1, multiply that year by 100.
fix_scale <- function(df, cols) {
  df |>
    group_by(year) |>
    mutate(across(all_of(cols), \(x) {
      mx <- suppressWarnings(max(x, na.rm = TRUE))
      if (is.finite(mx) && mx <= 1) x * 100 else x
    })) |>
    ungroup()
}

z <- function(x) {
  s <- sd(x, na.rm = TRUE)
  if (is.na(s) || s == 0) rep(NA_real_, length(x)) else (x - mean(x, na.rm = TRUE)) / s
}

qa <- character()
log_qa <- function(...) { msg <- paste0(...); qa <<- c(qa, msg); message(msg) }

# ---- 1. school-level file --------------------------------------------------

demo_raw <- read_csv(file.path(raw, "ont-school-demo-info.csv"),
                     na = c("NA", ""), show_col_types = FALSE)

pct_cols <- names(demo_raw)[startsWith(names(demo_raw), "percentage_")]

demo <- demo_raw |>
  # 'SP' in enrolment means suppressed; read as text first, then convert
  mutate(enrolment = suppressWarnings(as.numeric(enrolment)),
         year_start = year_start(year)) |>
  fix_scale(pct_cols) |>
  transmute(
    year, year_start,
    board_number, board_name, board_type,
    school_number, school_name, school_type, school_level, school_language,
    grade_range, city, enrolment, latitude, longitude,
    # context variables (percent, 0-100)
    low_income          = percentage_of_school_aged_children_who_live_in_low_income_households,
    parents_no_degree   = percentage_of_students_whose_parents_have_no_degree_diploma_or_certificate,
    first_lang_not_eng  = percentage_of_students_whose_first_language_is_not_english,
    first_lang_not_fr   = percentage_of_students_whose_first_language_is_not_french,
    newcomer_non_eng    = percentage_of_students_who_are_new_to_canada_from_a_non_english_speaking_country,
    newcomer_non_fr     = percentage_of_students_who_are_new_to_canada_from_a_non_french_speaking_country,
    special_ed          = percentage_of_students_receiving_special_education_services,
    gifted              = percentage_of_students_identified_as_gifted,
    # EQAO results (percent meeting the provincial standard)
    g3_reading = percentage_of_grade_3_students_achieving_the_provincial_standard_in_reading,
    g3_writing = percentage_of_grade_3_students_achieving_the_provincial_standard_in_writing,
    g3_math    = percentage_of_grade_3_students_achieving_the_provincial_standard_in_mathematics,
    g6_reading = percentage_of_grade_6_students_achieving_the_provincial_standard_in_reading,
    g6_writing = percentage_of_grade_6_students_achieving_the_provincial_standard_in_writing,
    g6_math    = percentage_of_grade_6_students_achieving_the_provincial_standard_in_mathematics,
    g9_math    = percentage_of_grade_9_students_achieving_the_provincial_standard_in_mathematics,
    osslt      = percentage_of_students_that_passed_the_grade_10_osslt_on_their_first_attempt
  )

log_qa("demo rows: ", nrow(demo), " | schools: ", n_distinct(demo$school_number),
       " | years: ", paste(range(demo$year_start), collapse = "-"))
log_qa("low_income max per year (should all be <= ~75): ",
       paste(demo |> group_by(year_start) |> summarise(m = max(low_income, na.rm = TRUE)) |>
               mutate(s = paste0(year_start, "=", round(m))) |> pull(s), collapse = ", "))

# board numbers that are real school boards (drop treatment-centre / provincial entries
# from the board-level views; they stay in the school file with a flag)
non_board_types <- c("Provincial/Hospital", "Consortium", "College (Misc Board)")
demo <- demo |> mutate(is_regular_board = !board_type %in% non_board_types)

schools_wide <- demo

# ---- 2. long format: school x year x grade x subject -----------------------

subjects <- tribble(
  ~col,         ~grade,    ~subject,
  "g3_reading", "Grade 3", "Reading",
  "g3_writing", "Grade 3", "Writing",
  "g3_math",    "Grade 3", "Math",
  "g6_reading", "Grade 6", "Reading",
  "g6_writing", "Grade 6", "Writing",
  "g6_math",    "Grade 6", "Math"
)

schools_long <- demo |>
  pivot_longer(all_of(subjects$col), names_to = "col", values_to = "pct_meeting") |>
  left_join(subjects, by = "col") |>
  select(-col) |>
  mutate(
    # NA in the source = result suppressed OR not tested OR not applicable (the file
    # does not distinguish). Keep an explicit flag so the app can draw hatched marks.
    has_context = !is.na(low_income),
    # 2019-20 and 2020-21 EQAO values are copies of 2018-19 (96-100% of schools are
    # identical; EQAO testing was not held). Flag them so the app can label or grey them.
    eqao_repeated = year %in% c("2019-2020", "2020-2021"),
    eqao_suppressed = is.na(pct_meeting) & school_level == "Elementary"
  ) |>
  filter(school_level == "Elementary") |>        # Grade 3 / Grade 6 are elementary only
  # Q2 standardisation: z-scores within EQAO year x grade x subject (the revised Q2)
  group_by(year, grade, subject) |>
  mutate(
    z_achievement = z(pct_meeting),
    z_low_income  = z(low_income)
  ) |>
  ungroup()

log_qa("NOTE low_income drops from ~19 to ~9 mean in 2022-23, even for the same schools (cause not documented in the file). ",
       "Compare it within a year (z-scores do), not across the 2021-22 / 2022-23 boundary.")
log_qa("NOTE EQAO 2019-20 and 2020-21 repeat 2018-19; enrolment 2020-21 repeats 2019-20 (flags: eqao_repeated, repeated_from_prev).")
log_qa("schools_long rows: ", nrow(schools_long),
       " | with a plottable point (achievement and low-income present): ",
       sum(!is.na(schools_long$pct_meeting) & !is.na(schools_long$low_income)))

# ---- 3. board lookup + shapes ----------------------------------------------

# Which boards have a boundary polygon? Read just the board numbers from the .dbf files
# (the 'foreign' package ships with R, so this step does not need sf).
dbf_files <- list.files(file.path(raw, "boundaries"), pattern = "\\.dbf$", full.names = TRUE)
shape_board_numbers <- map(dbf_files, \(f) foreign::read.dbf(f, as.is = TRUE)$BOARD_NUM) |>
  unlist() |> str_trim() |> unique()

board_lookup <- demo |>
  distinct(board_number, board_name, board_type, is_regular_board) |>
  group_by(board_number) |>
  slice_tail(n = 1) |>                            # latest display name
  ungroup() |>
  mutate(has_shape = board_number %in% shape_board_numbers)

log_qa("boards in school file: ", nrow(board_lookup),
       " | with a boundary polygon: ", sum(board_lookup$has_shape),
       " | regular boards missing a polygon: ",
       paste(board_lookup$board_name[!board_lookup$has_shape & board_lookup$is_regular_board],
             collapse = "; "))

# ---- 4. board-level summaries ----------------------------------------------

boards_summary <- schools_long |>
  filter(is_regular_board) |>
  group_by(board_number, board_name, year, year_start, grade, subject) |>
  summarise(
    n_schools_total   = n(),
    n_schools_results = sum(!is.na(pct_meeting)),
    n_suppressed      = sum(is.na(pct_meeting)),
    # unweighted mean of school rates. Tested-student counts are not in the data,
    # so this is NOT a student-weighted board rate. State this in the app.
    mean_pct_meeting  = if (any(!is.na(pct_meeting))) mean(pct_meeting, na.rm = TRUE) else NA_real_,
    median_pct_meeting = if (any(!is.na(pct_meeting))) median(pct_meeting, na.rm = TRUE) else NA_real_,
    mean_low_income   = if (any(!is.na(low_income))) mean(low_income, na.rm = TRUE) else NA_real_,
    .groups = "drop"
  ) |>
  # hide board averages built from very few schools
  mutate(low_n = n_schools_results < 3,
         mean_pct_meeting = if_else(low_n, NA_real_, mean_pct_meeting))

# Q4: board share of newcomers / first language / special ed vs the Ontario figure
# Ontario = enrolment-weighted mean across regular boards' schools, same year.
profile_vars <- c("newcomer_non_eng", "first_lang_not_eng", "first_lang_not_fr",
                  "special_ed", "gifted", "low_income", "parents_no_degree")

wmean <- function(x, w) {
  ok <- !is.na(x) & !is.na(w) & w > 0
  if (!any(ok)) NA_real_ else weighted.mean(x[ok], w[ok])
}

boards_profile <- demo |>
  filter(is_regular_board) |>
  group_by(board_number, board_name, year, year_start) |>
  summarise(n_schools = n(), students = sum(enrolment, na.rm = TRUE),
            across(all_of(profile_vars), \(x) wmean(x, enrolment)),
            .groups = "drop")

ontario_profile <- demo |>
  filter(is_regular_board) |>
  group_by(year, year_start) |>
  summarise(across(all_of(profile_vars), \(x) wmean(x, enrolment)), .groups = "drop") |>
  rename_with(\(n) paste0("ont_", n), all_of(profile_vars))

boards_profile <- boards_profile |>
  left_join(ontario_profile, by = c("year", "year_start")) |>
  mutate(across(all_of(profile_vars),
                list(diff = \(x) x - get(paste0("ont_", cur_column()))),
                .names = "{.col}_diff"))

# ---- 5. enrolment (Q3) ------------------------------------------------------

read_enrol <- function(file, level) {
  read_csv(file.path(raw, file), na = c("NA", "SP", ""), show_col_types = FALSE) |>
    mutate(board_number = str_trim(board_number)) |>
    pivot_longer(ends_with("_enrolment") & !starts_with("total"),
                 names_to = "grade_raw", values_to = "enrolment") |>
    mutate(level = level)
}

grade_label <- function(x) {
  x <- str_remove(x, "_enrolment")
  case_when(
    x == "junior_kindergarten" ~ "JK",
    x == "kindergarten"        ~ "SK",
    TRUE ~ paste("Gr", str_extract(x, "\\d+"))
  )
}

enrol <- bind_rows(read_enrol("ont-school-enrlmnt-elementary.csv", "Elementary"),
                   read_enrol("ont-school-enrlmnt-secondary.csv",  "Secondary")) |>
  mutate(grade = grade_label(grade_raw),
         year_start = year_start(year),
         grade = factor(grade, levels = c("JK", "SK", paste("Gr", 1:12)))) |>
  select(board_number, board_name_enrol = board_name, board_type, year, year_start, level, grade, enrolment)

# The source "Provincial Total" rows only exist for some years (no 2011 baseline), so build
# the Ontario series ourselves by summing the boards. Used when no board is selected.
enrol_boards <- enrol |>
  filter(board_name_enrol != "Provincial Total") |>
  left_join(select(board_lookup, board_number, board_name), by = "board_number") |>
  mutate(board_name = coalesce(board_name, board_name_enrol))

enrol_prov <- enrol_boards |>
  group_by(year, year_start, level, grade) |>
  summarise(enrolment = sum(enrolment, na.rm = TRUE), .groups = "drop") |>
  mutate(board_number = "ONTARIO", board_name = "Ontario (all boards)", board_type = NA_character_)

enrolment_long <- bind_rows(enrol_boards, enrol_prov) |>
  select(-any_of("board_name_enrol")) |>
  group_by(board_number, grade) |>
  arrange(year_start, .by_group = TRUE) |>
  mutate(# 2020-21 board rows are identical to 2019-20 (99% of boards): treat as carried forward
         repeated_from_prev = year == "2020-2021" & board_number != "ONTARIO",
         enrolment_2011 = first(enrolment[year_start == 2011]),
         pct_change_vs_2011 = (enrolment / enrolment_2011 - 1) * 100,
         pct_change_vs_prev = (enrolment / lag(enrolment) - 1) * 100) |>
  ungroup()

log_qa("enrolment rows: ", nrow(enrolment_long), " | boards: ", n_distinct(enrolment_long$board_number),
       " | years: ", paste(range(enrolment_long$year_start), collapse = "-"))

unmatched <- setdiff(unique(enrol_boards$board_number), board_lookup$board_number)
log_qa("enrolment board numbers not found in school file: ",
       if (length(unmatched)) paste(unmatched, collapse = ", ") else "none")

# ---- 6. save ---------------------------------------------------------------

saveRDS(schools_long,    file.path(clean, "schools_long.rds"))
saveRDS(schools_wide,    file.path(clean, "schools_wide.rds"))
saveRDS(boards_summary,  file.path(clean, "boards_summary.rds"))
saveRDS(boards_profile,  file.path(clean, "boards_profile.rds"))
saveRDS(enrolment_long,  file.path(clean, "enrolment_long.rds"))
saveRDS(board_lookup,    file.path(clean, "board_lookup.rds"))

writeLines(qa, file.path(clean, "qa_report.txt"))
message("Done. Files written to ", clean)
