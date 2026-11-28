# mod_profile.R: panel 1d, student profile vs Ontario (Q4). Owner: Ye.
#
# What it does
#   - one row per measure; x = board share minus the Ontario share (percentage points)
#   - grey dots = every other board, orange dot = state$board; vertical line = Ontario
#
# TODO (Ye): middle-50% band, value labels, tooltips with the raw shares, choose the
# measures with the team (newcomer_non_eng, first_lang_not_eng, special_ed are the English-pair defaults).

PROFILE_MEASURES <- c("Newcomers" = "newcomer_non_eng_diff",
                      "First language not English" = "first_lang_not_eng_diff",
                      "Special education" = "special_ed_diff")

mod_profile_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    bslib::card_header(shiny::tags$b("1d  Student profile"), " Q4: board vs. Ontario"),
    plotly::plotlyOutput(ns("plot"), height = 430),
    bslib::card_footer(shiny::tags$small(
      "Dot = a board's share minus the Ontario share, in percentage points. ",
      "These describe student mix, not school performance."))
  )
}

mod_profile_server <- function(id, state) {
  shiny::moduleServer(id, function(input, output, session) {

    long <- shiny::reactive({
      p <- DATA$profile[DATA$profile$year == state$year, ]
      do.call(rbind, lapply(names(PROFILE_MEASURES), function(m) {
        data.frame(measure = m, board_number = p$board_number, board_name = p$board_name,
                   diff = p[[PROFILE_MEASURES[[m]]]], stringsAsFactors = FALSE)
      }))
    })

    output$plot <- plotly::renderPlotly({
      x <- long(); x <- x[!is.na(x$diff), ]
      x$sel <- nzchar(state$board) & x$board_number == state$board
      x$measure <- factor(x$measure, levels = rev(names(PROFILE_MEASURES)))
      x <- x[order(x$sel), ]
      plotly::plot_ly(
        x, x = ~diff, y = ~measure, type = "scatter", mode = "markers",
        marker = list(size = ifelse(x$sel, 12, 6), color = ifelse(x$sel, col_selected, col_other),
                      opacity = ifelse(x$sel, 1, 0.5),
                      line = list(color = col_outline, width = ifelse(x$sel, 1.5, 0))),
        text = ~sprintf("%s<br>%s: %+.1f points vs Ontario", board_name, measure, diff),
        hoverinfo = "text") |>
        plotly::layout(
          xaxis = list(title = "Difference from Ontario share (percentage points)", zeroline = TRUE,
                       zerolinewidth = 2),
          yaxis = list(title = ""), showlegend = FALSE) |>
        plotly::config(displaylogo = FALSE)
    })
  })
}
