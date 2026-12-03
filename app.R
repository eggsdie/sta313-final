# app.R: the dashboard. Run in RStudio with the "Run App" button, or shiny::runApp().
# Shiny loads everything in R/ automatically (theme, data, state, one file per view).
library(shiny)
library(bslib)

ui <- page_fillable(
  theme = app_theme,
  title = "How Does Your School Board Compare?",
  padding = 12, gap = 10,

  # header + selectors (shared by all four views)
  card(
    class = "border-0 bg-light",
    layout_columns(
      col_widths = c(2, 2, 2, 3, 3),
      selectInput("year", "Year", YEARS),
      selectInput("grade", "Grade", GRADES),
      selectInput("subject", "Subject", SUBJECTS),
      selectInput("board", "School board", BOARD_CHOICES),
      div(tags$b("How to use"), br(),
          tags$small("Pick year, grade and subject. Click a board on the map (or use the dropdown) ",
                     "and every panel filters to it. Drag a box on the scatter to pick schools."),
          br(), actionButton("reset", "Reset all", class = "btn-sm btn-outline-dark mt-1"))
    )
  ),

  layout_columns(col_widths = c(6, 6), mod_map_ui("map"),       mod_scatter_ui("scatter")),
  layout_columns(col_widths = c(6, 6), mod_enrolment_ui("enrol"), mod_profile_ui("profile")),

  tags$small(class = "text-muted",
             "Hatched grey = hidden by Ontario for privacy (too few students). Shown as context, not as a ranking.")
)

server <- function(input, output, session) {
  state <- new_state()

  # selectors -> state
  observeEvent(input$year,    state$year    <- input$year)
  observeEvent(input$grade,   state$grade   <- input$grade)
  observeEvent(input$subject, state$subject <- input$subject)
  observeEvent(input$board,   state$board   <- input$board, ignoreInit = TRUE)

  # state -> board dropdown (so clicking the map updates the dropdown)
  observe(updateSelectInput(session, "board", selected = state$board))
  # state -> year dropdown (so clicking the heatmap updates the dropdown)
  observe(updateSelectInput(session, "year", selected = state$year))

  observeEvent(input$reset, {
    state$board <- ""; state$brushed <- character(0)
    state$year <- YEARS[1]; state$grade <- "Grade 3"; state$subject <- "Math"
    updateSelectInput(session, "year", selected = YEARS[1])
    updateSelectInput(session, "grade", selected = "Grade 3")
    updateSelectInput(session, "subject", selected = "Math")
  })

  mod_map_server("map", state)
  mod_scatter_server("scatter", state)
  mod_enrolment_server("enrol", state)
  mod_profile_server("profile", state)
}

shinyApp(ui, server)
