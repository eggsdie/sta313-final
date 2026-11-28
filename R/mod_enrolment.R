# mod_enrolment.R: panel 1c, enrolment over time (Q3). Owner: Baichuan.
#
# What it does
#   - heatmap: rows = grades (JK..Gr 12), columns = school years 2011-12..2024-25
#   - colour = % change in enrolment vs 2011-12 for state$board (all of Ontario if none)
#
# TODO (Baichuan): diverging scale centred on 0 with a legend, tooltip with real counts,
# elementary / secondary divider, click a column to set state$year, board-total sparkline.
# NOTE 2020-21 is a copy of 2019-20 for 99% of boards (column repeated_from_prev): label it.

mod_enrolment_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    bslib::card_header(shiny::tags$b("1c  Enrolment over time"), " Q3: change by grade"),
    plotly::plotlyOutput(ns("plot"), height = 430),
    bslib::card_footer(shiny::tags$small(
      "Rows = grades, columns = years. Colour = % change vs. 2011–12 (purple fewer, green more). ",
      "2020–21 repeats 2019–20 in the source data."))
  )
}

mod_enrolment_server <- function(id, state) {
  shiny::moduleServer(id, function(input, output, session) {

    d <- shiny::reactive({
      bn <- if (nzchar(state$board)) state$board else "ONTARIO"
      x <- DATA$enrolment[DATA$enrolment$board_number == bn, ]
      x$grade <- factor(as.character(x$grade), levels = rev(levels(DATA$enrolment$grade)))
      x
    })

    output$plot <- plotly::renderPlotly({
      x <- d()
      plotly::plot_ly(
        x, x = ~year, y = ~grade, z = ~pct_change_vs_2011, type = "heatmap",
        colorscale = lapply(seq_along(div_purple_green), \(i) list((i - 1) / (length(div_purple_green) - 1), div_purple_green[i])),
        zmin = -40, zmax = 40, zauto = FALSE,
        text = ~sprintf("%s %s<br>Enrolment: %s<br>Change vs 2011-12: %.1f%%", board_name, grade, enrolment, pct_change_vs_2011),
        hoverinfo = "text") |>
        plotly::layout(xaxis = list(title = ""), yaxis = list(title = "")) |>
        plotly::config(displaylogo = FALSE)
    })
  })
}
