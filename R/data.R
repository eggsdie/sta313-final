# data.R: loads the cleaned tables once. All views read from these objects.
# Built by scripts/01_clean_data.R and scripts/02_build_shapes.R (see README.md).

# sf must be loaded BEFORE the shapes are subset, or the geometry column is lost
library(sf)
library(dplyr)

DATA <- list(
  schools_long = readRDS("data/clean/schools_long.rds"),  # school x year x grade x subject
  schools_wide = readRDS("data/clean/schools_wide.rds"),  # school x year (lat/lon, demographics)
  boards       = readRDS("data/clean/boards_summary.rds"),
  profile      = readRDS("data/clean/boards_profile.rds"),
  enrolment    = readRDS("data/clean/enrolment_long.rds"),
  lookup       = readRDS("data/clean/board_lookup.rds"),
  shapes       = readRDS("data/clean/board_shapes.rds")
)

YEARS    <- sort(unique(DATA$schools_long$year), decreasing = TRUE)
GRADES   <- c("Grade 3", "Grade 6")
SUBJECTS <- c("Math", "Reading", "Writing")

# Board choices for the dropdown: named vector  label = board_number
BOARD_CHOICES <- local({
  b <- DATA$lookup[DATA$lookup$is_regular_board, ]
  b <- b[order(b$board_name), ]
  c("All boards" = "", stats::setNames(b$board_number, b$board_name))
})

board_name_of <- function(board_number) {
  if (is.null(board_number) || !nzchar(board_number)) return("All boards")
  m <- DATA$lookup$board_name[DATA$lookup$board_number == board_number]
  if (length(m)) m[1] else board_number
}
