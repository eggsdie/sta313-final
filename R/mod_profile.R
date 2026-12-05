# mod_profile.R: panel 1d, student profile vs Ontario (Q4).
#
# What it does
#   - one row per measure; x = board share minus the Ontario share (percentage points)
#   - grey dots = every other board, orange dot = state$board; vertical line = Ontario
#
# The shaded band shows the middle 50% of the other boards for each measure.

PROFILE_MEASURES <- c("Newcomers" = "newcomer_non_eng",
                      "First language not English" = "first_lang_not_eng",
                      "Special education" = "special_ed")

profile_to_long <- function(profile) {
  do.call(rbind, lapply(names(PROFILE_MEASURES), function(measure) {
    share_col <- PROFILE_MEASURES[[measure]]
    data.frame(
      measure = measure,
      board_number = profile$board_number,
      board_name = profile$board_name,
      board_share = profile[[share_col]],
      ontario_share = profile[[paste0("ont_", share_col)]],
      diff = profile[[paste0(share_col, "_diff")]],
      stringsAsFactors = FALSE
    )
  }))
}

profile_middle_50 <- function(profile) {
  by_measure <- split(profile, profile$measure_id)
  do.call(rbind, lapply(by_measure, function(measure) {
    quartiles <- stats::quantile(measure$diff, c(0.25, 0.75), na.rm = TRUE)
    data.frame(
      measure_id = measure$measure_id[1],
      lower = quartiles[1],
      upper = quartiles[2]
    )
  }))
}

profile_band_shapes <- function(bands) {
  lapply(seq_len(nrow(bands)), function(i) {
    list(
      type = "rect", xref = "x", yref = "y", layer = "below",
      x0 = bands$lower[i], x1 = bands$upper[i],
      y0 = bands$measure_id[i] - 0.28, y1 = bands$measure_id[i] + 0.28,
      fillcolor = col_other, opacity = 0.15, line = list(width = 0)
    )
  })
}

mod_profile_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    bslib::card_header(shiny::tags$b("1d  Student profile")),
    plotly::plotlyOutput(ns("plot"), height = 430),
    bslib::card_footer(shiny::tags$small(
      "Dot = a board's share minus the Ontario share, in percentage points. ",
      "Shaded band = the middle 50% of other boards. ",
      "Boards with missing values are not displayed. ",
      "These describe student mix, not school performance."))
  )
}

mod_profile_server <- function(id, state) {
  shiny::moduleServer(id, function(input, output, session) {

    long <- shiny::reactive({
      p <- DATA$profile[DATA$profile$year == state$year, ]
      if (!nrow(p)) return(NULL)
      profile_to_long(p)
    })

    output$plot <- plotly::renderPlotly({
      x <- long()
      if (!is.null(x)) x <- x[!is.na(x$diff), ]
      if (is.null(x) || !nrow(x)) {
        return(
          plotly::plot_ly(
            x = numeric(0), y = numeric(0),
            type = "scatter", mode = "markers", hoverinfo = "skip"
          ) |>
            plotly::layout(
              xaxis = list(visible = FALSE),
              yaxis = list(visible = FALSE),
              annotations = list(list(
                x = 0.5, y = 0.5, xref = "paper", yref = "paper",
                text = "<b>No data available for this year.</b>",
                showarrow = FALSE,
                font = list(color = col_other, size = 16)
              )),
              showlegend = FALSE
            ) |>
            plotly::config(displaylogo = FALSE)
        )
      }

      x$sel <- nzchar(state$board) & x$board_number == state$board
      x$measure <- factor(x$measure, levels = rev(names(PROFILE_MEASURES)))
      x$measure_id <- as.numeric(x$measure)
      x$hover <- sprintf(
        "%s<br>%s<br>Board share: %.1f%%<br>Ontario share: %.1f%%<br>Difference: %+.1f points",
        x$board_name, x$measure, x$board_share, x$ontario_share, x$diff
      )

      other_boards <- x[!x$sel, ]
      selected_board <- x[x$sel, ]
      bands <- profile_middle_50(other_boards)
      x_span <- range(x$diff)
      label_padding <- max(5, diff(x_span) * 0.1)
      x_limits <- x_span + c(-label_padding, label_padding)
      selected_position <- (selected_board$diff - x_span[1]) / diff(x_span)
      selected_text_position <- ifelse(
        selected_position <= 0.1, "middle right",
        ifelse(
          selected_position >= 0.9, "middle left",
          ifelse(selected_board$diff >= 0, "middle right", "middle left")
        )
      )

      p <- plotly::plot_ly() |>
        plotly::add_markers(
          data = other_boards, x = ~diff, y = ~measure_id,
          marker = list(size = 6, color = col_other, opacity = 0.5),
          text = ~hover, hoverinfo = "text", name = "Other boards"
        )

      if (nrow(selected_board)) {
        p <- p |>
          plotly::add_trace(
            data = selected_board, x = ~diff, y = ~measure_id,
            type = "scatter", mode = "markers+text",
            marker = list(
              size = 13, color = col_selected,
              line = list(color = col_outline, width = 1.5)
            ),
            text = ~sprintf("%+.1f pts", diff),
            textposition = selected_text_position,
            textfont = list(color = col_outline),
            hovertext = ~hover, hoverinfo = "text",
            cliponaxis = FALSE, name = "Selected board"
          )
      }

      annotations <- list(list(
        x = 0, y = 1.02, xref = "x", yref = "paper",
        text = "Ontario", showarrow = FALSE, yanchor = "bottom",
        font = list(color = col_outline, size = 11)
      ))
      if (!nzchar(state$board)) {
        annotations <- c(annotations, list(list(
          x = 0.5, y = 1.12, xref = "paper", yref = "paper",
          text = "Pick a board to highlight it.", showarrow = FALSE,
          font = list(color = col_other, size = 12)
        )))
      }

      ontario_line <- list(
        type = "line", xref = "x", yref = "paper", layer = "below",
        x0 = 0, x1 = 0, y0 = 0, y1 = 1,
        line = list(color = col_outline, width = 2)
      )

      p |>
        plotly::layout(
          xaxis = list(
            title = "Difference from Ontario share (percentage points)",
            range = x_limits, zeroline = FALSE, automargin = TRUE
          ),
          yaxis = list(
            title = "", tickmode = "array",
            tickvals = seq_along(levels(x$measure)),
            ticktext = levels(x$measure),
            range = c(0.5, length(levels(x$measure)) + 0.5), automargin = TRUE
          ),
          margin = list(t = 55, r = 55),
          shapes = c(profile_band_shapes(bands), list(ontario_line)),
          annotations = annotations,
          showlegend = FALSE
        ) |>
        plotly::config(displaylogo = FALSE)
    })
  })
}
