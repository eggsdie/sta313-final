# mod_scatter.R: panel 1b, achievement vs low income (Q2). Owner: Juncheng.
#
# What it does
#   - one dot per elementary school for state$year/grade/subject
#   - x = z_low_income, y = z_achievement (z-scores within year x grade x subject)
#   - schools in the selected board are orange; others grey
#   - drag a box -> sets state$brushed (the map highlights those schools)
#   - schools with a hidden EQAO result are drawn in a hatched strip below, not at 0
#
# TODO (Juncheng): median line + quantile band (middle 50% / 80%), tooltips, jitter on
# low income (most values are multiples of 5), better brush UX, clear-brush button.

mod_scatter_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    bslib::card_header(shiny::tags$b("1b  Achievement vs. low income"), " Q2: standardized"),
    plotly::plotlyOutput(ns("plot"), height = 430),
    bslib::card_footer(shiny::tags$small(
      "Each dot = one school. Both axes are z-scores within the same year, grade and subject. ",
      "Shows association, not cause. Drag a box to highlight schools on the map."))
  )
}

mod_scatter_server <- function(id, state) {
  shiny::moduleServer(id, function(input, output, session) {

    pts <- shiny::reactive({
      d <- schools_now(state, all_boards = TRUE)
      d <- d[!is.na(d$z_achievement) & !is.na(d$z_low_income), ]
      d$sel <- nzchar(state$board) & d$board_number == state$board
      # low income is mostly multiples of 5: jitter x slightly so dots do not stack
      set.seed(1)
      d$x <- d$z_low_income + stats::rnorm(nrow(d), 0, 0.07)
      d[order(d$sel), ]
    })

    output$plot <- plotly::renderPlotly({
      d <- pts()
      p <- plotly::plot_ly(
        d, x = ~x, y = ~z_achievement, key = ~school_number,
        type = "scatter", mode = "markers", source = "scatter",
        marker = list(size = ifelse(d$sel, 8, 5), color = ifelse(d$sel, col_selected, col_other),
                      opacity = ifelse(d$sel, 1, 0.5),
                      line = list(color = col_outline, width = ifelse(d$sel, 1, 0))),
        text = ~sprintf("%s<br>%s<br>Meeting standard: %s%%<br>Low income: %s%%",
                        school_name, board_name, pct_meeting, low_income),
        hoverinfo = "text") |>
        plotly::layout(
          dragmode = "select",
          xaxis = list(title = "Low-income students (z-score) →", zeroline = TRUE),
          yaxis = list(title = "EQAO % meeting standard (z-score) →", zeroline = TRUE),
          showlegend = FALSE) |>
        plotly::config(displaylogo = FALSE)
      plotly::event_register(p, "plotly_selected")
    })

    shiny::observeEvent(plotly::event_data("plotly_selected", source = "scatter"), {
      e <- plotly::event_data("plotly_selected", source = "scatter")
      state$brushed <- if (is.null(e) || !nrow(e)) character(0) else as.character(e$key)
    }, ignoreNULL = FALSE)
  })
}
