# state.R: the shared selections. THE contract between the four views.
#
# Every module receives `state` and reads/writes ONLY these reactive values:
#   state$year       e.g. "2024-2025"
#   state$grade      "Grade 3" | "Grade 6"
#   state$subject    "Math" | "Reading" | "Writing"
#   state$board      a board_number like "B66010", or "" for all boards
#   state$brushed    character vector of school_number brushed on the scatter (or character(0))
#
# Read:   state$board
# Write:  state$board <- "B66010"     (inside observeEvent / observe, not at top level)
# Hover tooltips stay inside each view and are not shared.

new_state <- function() {
  shiny::reactiveValues(
    year    = YEARS[1],
    grade   = "Grade 3",
    subject = "Math",
    board   = "",
    brushed = character(0)
  )
}

# Rows of schools_long for the current year/grade/subject (and board, if one is selected).
# Use this in any view that draws schools so everyone filters the same way.
schools_now <- function(state, all_boards = FALSE) {
  d <- DATA$schools_long
  d <- d[d$year == state$year & d$grade == state$grade & d$subject == state$subject &
           d$is_regular_board, ]
  if (!all_boards && nzchar(state$board)) d <- d[d$board_number == state$board, ]
  d
}
