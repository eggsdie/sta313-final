# 03_deploy.R: publish the app to shinyapps.io. Run from the project root. Eddie only.
#
# One-time setup (get the three values from shinyapps.io > Account > Tokens > Show secret):
#   rsconnect::setAccountInfo(name = "<account>", token = "<token>", secret = "<secret>")
# Never commit the token or secret.
#
# Then:
#   source("scripts/03_deploy.R")

library(rsconnect)

# Only ship what the app reads (not data/raw, not the cleaning scripts)
rsconnect::deployApp(
  appDir = ".",
  appFiles = c("app.R",
               list.files("R", full.names = TRUE),
               list.files("data/clean", pattern = "\\.rds$", full.names = TRUE)),
  appName = "school-board-compare",
  forceUpdate = TRUE
)
