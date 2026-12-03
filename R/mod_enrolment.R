# mod_enrolment.R: panel 1c, enrolment over time (Q3).
#
# What it does
#   - heatmap: rows = grades (JK..Gr 12), columns = school years 2011-12..2024-25
#   - colour = % change in enrolment vs 2011-12 for state$board (all of Ontario if none)
#
# TODO: diverging scale centred on 0 with a legend, tooltip with real counts,
# elementary / secondary divider, click a column to set state$year, board-total sparkline.
# NOTE 2020-21 is a copy of 2019-20 for 99% of boards (column repeated_from_prev): label it.

mod_enrolment_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    bslib::card_header(shiny::tags$b("1c  Enrolment over time"), " Q3: change by grade"),
    plotly::plotlyOutput(ns("plot"), height = 430),
    bslib::card_footer(shiny::tags$small(
      "Rows = grades, columns = years. ",
      "Purple = decrease; green = increase. ",
      "Dashed line separates elementary and secondary grades.",
      shiny::tags$br(),
      "* 2020-21 enrolment data repeats 2019-20 for 99% of school boards."
    ))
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
        x,
        x = ~year,
        y = ~grade,
        z = ~pct_change_vs_2011,
        type = "heatmap",
        source = session$ns("enrolment"),
        colorscale = lapply(seq_along(div_purple_green), \(i) list((i - 1) / (length(div_purple_green) - 1), div_purple_green[i])),
        zmin = -40, zmax = 40, zauto = FALSE,
        
        colorbar = list(
          title = list(
            text = "Enrolment change<br>since 2011-12 (%)"
          ),
          tickvals = c(-40, -20, 0, 20, 40),
          ticktext = c("-40%", "-20%", "0%", "+20%", "+40%"),
          len = 0.85,
          thickness = 15
        ),
        text = ~sprintf(
          paste0(
            "<b>%s</b><br>",
            "School year: %s<br>",
            "Grade: %s<br>",
            "Enrolment: %s students<br>",
            "Change vs 2011-12: %s"
          ),
          board_name,
          year,
          grade,
          ifelse(
            is.na(enrolment),
            "Not available",
            format(enrolment, big.mark = ",",
                   scientific = FALSE, trim = TRUE)
          ),
          ifelse(
            is.na(pct_change_vs_2011),
            "Not available",
            sprintf("%+.1f%%", pct_change_vs_2011)
          )
        ),
        hoverinfo = "text") |>
        plotly::layout(
          xaxis = list(
            title = "",
            type = "category",
            tickmode = "array",
            tickvals = sort(unique(as.character(x$year))),
            ticktext = sub(
              "^2020-21$",
              "2020-21*",
              sub(
                "^([0-9]{4})-[0-9]{2}([0-9]{2})$",
                "\\1-\\2",
                sort(unique(as.character(x$year)))
              )
            ),
            tickangle = -45,
            tickfont = list(size = 10)
          ),
          yaxis = list(
            title = "",
            type = "category",
            categoryorder = "array",
            categoryarray = levels(x$grade),
            tickmode = "array",
            tickvals = levels(x$grade),
            tickfont = list(size = 11)
          ),
          shapes = list(
            list(
              type = "line",
              xref = "paper",
              yref = "y",
              x0 = 0,
              x1 = 1,
              y0 = 3.5,
              y1 = 3.5,
              line = list(
                width = 2,
                dash = "dash"
              )
            )
          ),
          margin = list(
            l = 65,
            r = 30,
            t = 25,
            b = 65
          )
        ) |>
        plotly::config(displaylogo = FALSE) |>
        plotly::event_register("plotly_click")
    })
    
    click_data <- shiny::reactive({
      plotly::event_data(
        "plotly_click",
        source = session$ns("enrolment"),
        priority = "event"
      )
    })
    
    shiny::observeEvent(click_data(), {
      clicked <- click_data()
      
      shiny::req(clicked$x)
      
      selected_year <- as.character(clicked$x[1])
      
      message("Clicked year: ", selected_year)
      
      if (selected_year %in% as.character(DATA$enrolment$year)) {
        state$year <- selected_year
        
        message("Updated state year: ", state$year)
      }
    }, ignoreNULL = TRUE)
    
  })
}
