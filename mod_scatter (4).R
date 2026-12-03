# Panel 1b: standardized school achievement and low-income share.
mod_scatter_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    fill = FALSE, full_screen = TRUE,
    bslib::card_header(
      shiny::tags$div(
        class = "d-flex justify-content-between align-items-center gap-2",
        shiny::tags$b("1b  Achievement vs. low income"),
        shiny::actionButton(ns("clear"), "Clear selection",
                            class = "btn-sm", style = "flex: 0 0 auto;")
      )
    ),
    bslib::card_body(
      fill = FALSE,
      shiny::tags$p(
        class = "small text-muted mb-2",
        "Each dot is a school. Drag a box to highlight schools on the map."
      ),
      shiny::tags$div(
        style = "height: 390px; min-height: 390px; flex-shrink: 0;",
        plotly::plotlyOutput(ns("plot"), height = "390px", width = "100%")
      ),
      shiny::tags$div(class = "small text-muted mt-2",
                      shiny::textOutput(ns("status")))
    ),
    bslib::card_footer(
      style = "flex-shrink: 0; white-space: normal; overflow: visible;",
      shiny::tags$small(
        "Each dot = one school. Orange = selected board; grey = other schools. ",
        "Both axes are z-scores within the selected year, grade and subject; 0 is the school average. ",
        "The blue line shows group medians; bands show the middle 50% and 80% of school results ",
        "instead of confidence intervals. The hatched strip shows unavailable EQAO results. ",
        "Selected points turn orange and appear on the map. Clear selection restores the view. Shows association instead of causation."
      )
    )
  )
}

mod_scatter_server <- function(id, state) {
  shiny::moduleServer(id, function(input, output, session) {
    source_id <- session$ns("scatter")

    schools <- shiny::reactive({
      d <- schools_now(state, all_boards = TRUE)
      d$sel <- nzchar(state$board) & d$board_number == state$board
      # Stable offsets avoid changing the random seed or moving dots on selection.
      ids <- as.character(d$school_number)
      offsets <- vapply(ids, function(id) sum(utf8ToInt(id) * seq_along(utf8ToInt(id))),
                        numeric(1))
      d$x <- d$z_low_income + ((offsets %% 101) / 100 - 0.5) * 0.14
      d[order(d$sel), ]
    })

    observed <- shiny::reactive({
      d <- schools()
      d[is.finite(d$z_achievement) & is.finite(d$z_low_income), ]
    })

    summaries <- shiny::reactive({
      d <- observed()
      if (!nrow(d)) return(data.frame())
      # At most eight similar-size groups; keep equal income scores together.
      breaks <- unique(stats::quantile(d$z_low_income, seq(0, 1, length.out = 9)))
      group <- if (length(breaks) > 1) {
        cut(d$z_low_income, breaks, include.lowest = TRUE)
      } else {
        rep(1, nrow(d))
      }
      rows <- lapply(split(d, group, drop = TRUE), function(g) {
        # Avoid displaying an interval supported by only a few schools.
        if (nrow(g) < 5) return(NULL)
        q <- stats::quantile(g$z_achievement, c(0.1, 0.25, 0.5, 0.75, 0.9))
        data.frame(x = stats::median(g$z_low_income),
                   lower80 = q[1], lower50 = q[2], median = q[3],
                   upper50 = q[4], upper80 = q[5], n = nrow(g))
      })
      do.call(rbind, rows)
    })

    output$status <- shiny::renderText({
      d <- schools()
      unavailable <- sum(!is.finite(d$z_achievement))
      missing_income <- sum(!is.finite(d$z_low_income))
      paste(nrow(observed()), "schools plotted;", unavailable,
            "with unavailable EQAO results;", missing_income,
            "without a usable low-income score.",
            length(state$brushed), "schools selected.")
    })

    output$plot <- plotly::renderPlotly({
      d <- observed()
      s <- summaries()
      all <- schools()
      hidden <- all[!is.finite(all$z_achievement) &
                      is.finite(all$z_low_income), ]
      p <- plotly::plot_ly(source = source_id, type = "scatter", mode = "markers", height = 390)
      if (!is.null(s) && nrow(s)) {
        p <- p |>
          plotly::add_ribbons(data = s, x = ~x, ymin = ~lower80, ymax = ~upper80,
                              name = "Middle 80%", fillcolor = seq_blues[1],
                              line = list(color = seq_blues[1]),
                              hoverinfo = "skip", inherit = FALSE) |>
          plotly::add_ribbons(data = s, x = ~x, ymin = ~lower50, ymax = ~upper50,
                              name = "Middle 50%", fillcolor = seq_blues[2],
                              line = list(color = seq_blues[2]),
                              hoverinfo = "skip", inherit = FALSE) |>
          plotly::add_lines(data = s, x = ~x, y = ~median, name = "Median",
                            line = list(color = seq_blues[5], width = 2),
                            text = ~sprintf("Income group centre: %.2f SD<br>Median achievement: %.2f SD<br>%s schools",
                                            x, median, n),
                            hoverinfo = "text", inherit = FALSE)
      }
      if (nrow(d)) {
        p <- p |> plotly::add_trace(
          data = d, x = ~x, y = ~z_achievement, key = ~school_number,
          type = "scatter", mode = "markers", name = "Schools", showlegend = FALSE,
          marker = list(size = ifelse(d$sel, 8, 5),
                        color = ifelse(d$sel, col_selected, col_other),
                        opacity = ifelse(d$sel, 1, 0.72),
                        line = list(color = col_outline, width = ifelse(d$sel, 1, 0))),
          selected = list(marker = list(color = col_selected, opacity = 1, size = 7)),
          unselected = list(marker = list(opacity = 0.65)),
          text = ~sprintf("%s<br>%s<br>Meeting standard: %s%%<br>Low-income share: %s%%",
                          htmltools::htmlEscape(school_name),
                          htmltools::htmlEscape(board_name), pct_meeting, low_income),
          hoverinfo = "text", inherit = FALSE)
      }
      shapes <- list()
      annotations <- list()
      if (nrow(hidden)) {
        xr <- range(c(d$x, hidden$x))
        padding <- max(diff(xr) * 0.03, 0.1)
        xr <- xr + c(-padding, padding)
        # A second y axis keeps hidden results separate from the numerical axis.
        shapes <- list(list(type = "rect", xref = "x", yref = "y2",
                            x0 = xr[1], x1 = xr[2], y0 = 0, y1 = 1,
                            fillcolor = col_hidden, line = list(width = 0),
                            layer = "below"))
        for (x in seq(xr[1], xr[2], length.out = 45)) {
          shapes[[length(shapes) + 1]] <- list(
            type = "line", xref = "x", yref = "y2",
            x0 = x, x1 = min(x + diff(xr) / 90, xr[2]), y0 = 0, y1 = 1,
            line = list(color = col_other, width = 0.5), layer = "below")
        }
        annotations <- list(list(
          text = paste("EQAO unavailable:", nrow(hidden), "schools"),
          xref = "paper", yref = "paper", x = 0, y = 0.17,
          xanchor = "left", showarrow = FALSE,
          font = list(color = col_other, size = 11)))
        p <- p |> plotly::add_trace(
          data = hidden, x = ~x, y = rep(0.5, nrow(hidden)), yaxis = "y2",
          key = ~school_number, type = "scatter", mode = "markers",
          name = "EQAO unavailable",
          selected = list(marker = list(color = col_selected, opacity = 1, size = 7)),
          unselected = list(marker = list(opacity = 0.65)),
          marker = list(size = ifelse(hidden$sel, 8, 5),
                        color = ifelse(hidden$sel, col_selected, col_other)),
          text = ~sprintf("%s<br>%s<br>EQAO result unavailable (hidden or not tested)<br>Low-income share: %s%%",
                          htmltools::htmlEscape(school_name),
                          htmltools::htmlEscape(board_name), low_income),
          hoverinfo = "text", inherit = FALSE)
      }
      if (!nrow(d)) {
        annotations <- c(annotations, list(list(
          text = "No schools have both scores for these filters.",
          xref = "paper", yref = "paper", x = 0.5, y = 0.6, showarrow = FALSE)))
      }
      # Explicit limits retain the full data range when other panels redraw.
      x_values <- c(d$x, hidden$x)
      x_range <- if (length(x_values)) range(x_values) else c(-1, 1)
      x_padding <- max(diff(x_range) * 0.04, 0.15)
      x_range <- x_range + c(-x_padding, x_padding)
      y_range <- if (nrow(d)) range(d$z_achievement) else c(-1, 1)
      y_padding <- max(diff(y_range) * 0.08, 0.2)
      y_range <- y_range + c(-y_padding, y_padding)
      p <- p |> plotly::layout(
        dragmode = "select",
        xaxis = list(title = "Low-income share (z-score)", zeroline = TRUE,
                     range = x_range, autorange = FALSE,
                     anchor = "free", position = 0, automargin = TRUE),
        yaxis = list(title = "EQAO achievement (z-score)", zeroline = TRUE,
                     range = y_range, autorange = FALSE,
                     domain = if (nrow(hidden)) c(0.25, 1) else c(0, 1)),
        yaxis2 = list(domain = c(0.06, 0.12), range = c(0, 1), anchor = "x",
                      title = "", showticklabels = FALSE, showgrid = FALSE,
                      zeroline = FALSE, fixedrange = TRUE),
        shapes = shapes, annotations = annotations,
        legend = list(orientation = "h", x = 0, y = 1.18,
                      font = list(size = 11)),
        autosize = TRUE,
        margin = list(t = 50, b = 65, l = 65, r = 15)) |>
        plotly::config(
          displaylogo = FALSE, displayModeBar = TRUE, scrollZoom = FALSE,
          modeBarButtonsToRemove = c("zoom2d", "pan2d", "lasso2d", "zoomIn2d",
                                    "zoomOut2d", "autoScale2d")
        )
      plotly::event_register(p, "plotly_selected") |>
        plotly::event_register("plotly_deselect")
    })

    shiny::observeEvent(plotly::event_data("plotly_selected", source = source_id, priority = "event"), {
      e <- plotly::event_data("plotly_selected", source = source_id, priority = "event")
      keys <- as.character(e$key)
      valid <- as.character(schools()$school_number)
      state$brushed <- unique(keys[!is.na(keys) & keys %in% valid])
    }, ignoreNULL = TRUE)

    shiny::observeEvent(plotly::event_data("plotly_deselect", source = source_id), {
      state$brushed <- character(0)
    }, ignoreNULL = TRUE)

    shiny::observeEvent(input$clear, {
      state$brushed <- character(0)
      plotly::plotlyProxy("plot", session) |>
        plotly::plotlyProxyInvoke("restyle", list(selectedpoints = NULL))
    })

    shiny::observeEvent(list(state$year, state$grade, state$subject, state$board), {
      state$brushed <- character(0)
    }, ignoreInit = TRUE)
  })
}
