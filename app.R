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

  # Show the data notes.
  tags$details(
    class = "text-muted flex-shrink-0",
    
    tags$summary(
      tags$b(
        "About the data"
      )
    ),
    
    tags$ul(
      tags$li(
        tags$b("Missing results: "),
        "Some school results are withheld for privacy when fewer than 10 individuals are represented.",
        "Some reported 0% and 100% values come from random rounding used to protect student privacy."
      ),
      
      tags$li(
        tags$b("Low-income data: "),
        "Recorded low-income percentages drop sharply in 2022–23. Compare schools within the same academic year."
      ),
      
      tags$li(
        tags$b("Repeated years: "),
        "EQAO results for 2019–20 and 2020–21 largely repeat 2018–19. ",
        "Enrolment counts for 2020–21 repeat 2019–20 for about 99% of boards."
      ),
      
      tags$li(
        tags$b("Board averages: "),
        "The map averages school achievement rates with equal weight for each school. ",
        "It displays an average when at least three schools have results."
      )
    ),
  )
)

server <- function(input, output, session) {
  state <- new_state()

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
