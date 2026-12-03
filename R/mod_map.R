# mod_map.R: board map (Q1)
# Shades each board by the % of students meeting the provincial standard.
# Click a board to select it (click again to clear). Schools of the selected board
# (or schools brushed on the scatter) show as orange dots.

SYSTEMS <- c("English public"   = "SCHOOL_BOARD_ENGLISH_PUBLIC.shp",
             "English Catholic" = "SCHOOL_BOARD_ENGLISH_CATHOLIC.shp",
             "French public"    = "SCHOOL_BOARD_FRENCH_PUBLIC.shp",
             "French Catholic"  = "SCHOOL_BOARD_FRENCH_CATHOLIC.shp")

mod_map_ui <- function(id) {
  ns <- shiny::NS(id)
  
  bslib::card(
    bslib::card_header("1a Board map Q1: Achievement by school board"),
    leaflet::leafletOutput(ns("map"), height = 400),
    bslib::card_footer(
      shiny::div(
        style = "display: flex; align-items: center; gap: 8px 12px; flex-wrap: wrap;",
        shiny::tags$label(`for` = ns("system"), class = "mb-0", "Board type"),
        shiny::div(
          class = "mb-0",
          shiny::selectInput(
            ns("system"),
            label = NULL,
            choices = names(SYSTEMS),
            width = "180px",
            selectize = FALSE
          )
        ),
        shiny::actionButton(ns("zoom_gta"), "Zoom to GTA", class = "btn-sm"),
        shiny::tags$small("Click a board to select it. Click again to clear.")
      )
    )
  )
}



mod_map_server <- function(id, state) {
  shiny::moduleServer(id, function(input, output, session) {

    pal <- leaflet::colorNumeric(seq_blues, domain = c(0, 100), na.color = col_hidden)

    # boards of the chosen type, with this year's average
    shapes_now <- shiny::reactive({
      shiny::req(input$system)
      s <- DATA$shapes[DATA$shapes$source_file == SYSTEMS[[input$system]], ]
      b <- DATA$boards[DATA$boards$year == state$year & DATA$boards$grade == state$grade &
                         DATA$boards$subject == state$subject,
                       c("board_number", "mean_pct_meeting", "n_schools_results")]
      dplyr::left_join(s, b, by = "board_number")
    })
    shiny::observeEvent(input$zoom_gta,{
      leaflet::leafletProxy("map",session = session) |>
        leaflet::fitBounds(
          lng1 = -80.1,lat1 = 43.3,
          lng2 = -78.8, lat2 = 44.2
        )
    })

    output$map <- leaflet::renderLeaflet({
      leaflet::leaflet() |>
        
        leaflet::addProviderTiles("Esri.WorldGrayCanvas") |>
        leaflet::setView(lng = -80.5, lat = 45, zoom = 5) |>
        leaflet::addLegend(
          position = "bottomright",
          pal = pal,
          values = c(0, 100),
          bins = c(0, 20, 40, 60, 80, 100),
          title = "Avg. school %"
        ) |>
        leaflet::addLegend(
          position = "bottomleft",
          colors = col_hidden,
          labels = "No data",
          opacity = 1
        )
    })
    

    # boards: shaded, with the selected one outlined
    shiny::observe({
      s <- shapes_now()
      sel <- nzchar(state$board) & s$board_number == state$board
      leaflet::leafletProxy("map", session) |>
        leaflet::clearGroup("boards") |>
        leaflet::addPolygons(
          data = s, group = "boards", layerId = ~board_number,
          fillColor = ~pal(mean_pct_meeting), fillOpacity = ~ifelse(is.na(mean_pct_meeting),1,0.85),
          color = ifelse(sel, col_outline, "white"), weight = ifelse(sel, 3, 1),
          label = ~paste0(
            board_name, ": ",
            ifelse(
              is.na(mean_pct_meeting),
              "No data",
              sprintf("%.0f%% meeting standard", mean_pct_meeting)
            ),
            " | Schools with results: ",
            ifelse(is.na(n_schools_results), "Unknown", n_schools_results)
          )
        )
    })

    # schools of the selected board / brushed schools only
    shiny::observe({
      shiny::req(shapes_now())
      dot_only_boards <- c("B15148", "B15199", "B15202", "B79910")
      
      d <- DATA$schools_wide
      d <- d[
        d$year == state$year & !is.na(d$latitude) & !is.na(d$longitude),
      ]
      d <- d[
        d$board_number %in% dot_only_boards |
          (nzchar(state$board) & d$board_number == state$board) |
          d$school_number %in% state$brushed,
      ]
      p <- leaflet::leafletProxy("map", session) |> leaflet::clearGroup("schools")
      if (nrow(d) == 0) return()          # nothing selected: no dots
      d$highlighted <- (nzchar(state$board) & d$board_number == state$board) | 
        d$school_number %in% state$brushed
      p |> leaflet::addCircleMarkers(data = d, lng = ~longitude, lat = ~latitude, group = "schools",
                                     radius = 4, weight = 1, color = col_outline,
                                     fillColor = ~ifelse(highlighted,col_selected,col_outline), fillOpacity = 1, label = ~school_name)
    }, priority = -10)

    # click a board to select it; click again to clear
    shiny::observeEvent(input$map_shape_click, {
      id <- input$map_shape_click$id
      state$board <- if (identical(state$board, id)) "" else id
    })
  })
}
