# theme.R: one look for the whole app. Zhiyu owns this file.
# Everyone uses these constants so the four views read as one product.

app_theme <- bslib::bs_theme(
  version = 5,
  bg = "#ffffff", fg = "#212529",
  primary = "#08519c",
  base_font = bslib::font_collection("Helvetica Neue", "Helvetica", "Arial", "sans-serif")
)

# Colours (match the mock design figures)
col_selected   <- "#f59f00"   # orange: selected board / brushed schools, everywhere
col_other      <- "#6c757d"   # grey: unselected schools / boards
col_outline    <- "#212529"
seq_blues      <- c("#eff3ff", "#bdd7e7", "#6baed6", "#3182bd", "#08519c")   # % meeting standard
div_purple_green <- c("#762a83", "#c2a5cf", "#f7f7f7", "#a6dba0", "#1b7837") # enrolment change

# Hatched pattern = hidden (suppressed) value. In leaflet / plotly use this grey + the
# legend entry "Hidden (too few students)". Never draw a hidden value as 0.
col_hidden     <- "#e9ecef"
hidden_label   <- "Hidden (too few students)"
