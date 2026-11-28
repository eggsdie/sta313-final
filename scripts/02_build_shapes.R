# 02_build_shapes.R
# Merges the four Ontario GeoHub board boundary files into one simplified sf layer.
# Needs the sf package (and rmapshaper if available). Run 01_clean_data.R first.
#
#   Rscript scripts/02_build_shapes.R
#
# Output: data/clean/board_shapes.rds  (sf, WGS84, one row per board)

suppressPackageStartupMessages({
  library(tidyverse)
  library(sf)
})

raw   <- "data/raw"
clean <- "data/clean"
board_lookup <- readRDS(file.path(clean, "board_lookup.rds"))

shp_files <- list.files(file.path(raw, "boundaries"), pattern = "\\.shp$", full.names = TRUE)
shapes <- map(shp_files, \(f) {
  st_read(f, quiet = TRUE) |>
    transmute(board_number = str_trim(BOARD_NUM),
              board_name_shape = BOARD_NAME,
              language = LANGUAGE,
              source_file = basename(f))
}) |> list_rbind() |> st_as_sf()

shapes <- st_transform(shapes, 4326)          # WGS84, what leaflet expects
shapes <- st_make_valid(shapes)

# Simplify so the deployed app stays fast (keeps 5% of vertices, topology preserved)
if (requireNamespace("rmapshaper", quietly = TRUE)) {
  shapes <- rmapshaper::ms_simplify(shapes, keep = 0.05, keep_shapes = TRUE)
} else {
  shapes <- st_simplify(shapes, dTolerance = 0.005, preserveTopology = TRUE)
}

# Simplifying can leave a few duplicate-edge polygons; repair them before saving
shapes <- suppressWarnings(st_make_valid(shapes)) |> st_cast("MULTIPOLYGON")

shapes <- shapes |>
  left_join(select(board_lookup, board_number, board_name, board_type), by = "board_number") |>
  mutate(board_name = coalesce(board_name, board_name_shape))

saveRDS(shapes, file.path(clean, "board_shapes.rds"))
message("Wrote ", nrow(shapes), " board polygons to ", file.path(clean, "board_shapes.rds"))
