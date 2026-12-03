# app.R: the dashboard. Run in RStudio with the "Run App" button, or shiny::runApp().
# Shiny loads everything in R/ automatically (theme, data, state, one file per view).
library(shiny)
library(bslib)

ui <- page_fillable(
  theme = app_theme,
  title = "How Does Your School Board Compare?",
  padding = 12, gap = 10,
  
  # Check the first visit.
  tags$script(
    HTML("
      $(document).on('shiny:connected', function() {
        var seen = localStorage.getItem('sta313_guide_seen');
        var firstVisit = seen !== 'yes';

        Shiny.setInputValue('first_visit', firstVisit);

        localStorage.setItem('sta313_guide_seen', 'yes');
      });
    ")
  ),

  # header + selectors (shared by all four views)
  card(
    fill = FALSE,
    class = "border-0 bg-light",
    
    layout_columns(
      fill = FALSE,
      col_widths = c(2, 2, 2, 3, 3),
      
      selectInput(
        inputId = "year",
        label = "Year",
        choices = YEARS
      ),
      
      selectInput(
        inputId = "grade",
        label = "Grade",
        choices = GRADES
      ),
      
      selectInput(
        inputId = "subject",
        label = "Subject",
        choices = SUBJECTS
      ),
      
      selectInput(
        inputId = "board",
        label = "School board",
        choices = BOARD_CHOICES
      )
    ),
    
    # Keep both buttons on a separate row.
    div(
      class = "d-flex justify-content-end gap-2",

      actionButton(
        inputId = "help",
        label = "Start here",
        class = "btn-sm btn-outline-dark"
      ),

      actionButton(
        inputId = "reset",
        label = "Reset all",
        class = "btn-sm btn-outline-dark"
      )
    )
  ),

  layout_columns(col_widths = c(6, 6), mod_map_ui("map"),       mod_scatter_ui("scatter")),
  layout_columns(col_widths = c(6, 6), mod_enrolment_ui("enrol"), mod_profile_ui("profile")),

  tags$small(class = "text-muted",
             "Hatched grey = hidden by Ontario for privacy (too few students). Shown as context, not as a ranking.")
)

server <- function(input, output, session) {
  state <- new_state()
  
  #New
  # Show the guide once per session.
  # Define the guide.
  show_guide <- function() {
    showModal(
      modalDialog(
        title = "Welcome!",
        
        tags$p(
          "Explore Ontario school boards in four linked panels."
        ),
        
        tags$ol(
          tags$li(
            "Choose a year, grade and subject."
          ),
          
          tags$li(
            "Select a school board from the dropdown or click it on the map."
          ),
          
          tags$li(
            "Drag a box on the scatter plot to highlight schools."
          ),
          
          tags$li(
            "Click Reset all to return to the default selections."
          )
        ),
        
        footer = modalButton(
          "Start exploring"
        ),
        
        easyClose = TRUE
      )
    )
  }
  
  # Open automatically on the first visit.
  observeEvent(
    input$first_visit,
    {
      if (isTRUE(input$first_visit)) {
        show_guide()
      }
    },
    once = TRUE
  )
  
  # Open when the help button is clicked.
  observeEvent(
    input$help,
    {
      show_guide()
    }
  )
  
  # selectors -> state
  observeEvent(input$year,    state$year    <- input$year)
  observeEvent(input$grade,   state$grade   <- input$grade)
  observeEvent(input$subject, state$subject <- input$subject)
  observeEvent(input$board,   state$board   <- input$board, ignoreInit = TRUE)

  # state -> board dropdown (so clicking the map updates the dropdown)
  observe(updateSelectInput(session, "board", selected = state$board))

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
