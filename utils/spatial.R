# Functions for comparing where stops and collisions happen.
#
# Stops and collisions cannot be matched by address: stop locations are
# written as blocks ("2100 BLOCK OF SHATTUCK AVE") before 2024 and are
# missing after, while collisions are written as intersections. Both have
# coordinates, so we compare them on a common grid of square-ish cells.
# Stop coordinates are rounded to 0.001 degrees (about 100 m), so cell
# sizes should be whole multiples of 0.001 degrees.


# grid_cell
# Purpose: assign each point to a rectangular grid cell, so that stops and
#   collisions can be counted on the same spatial units.
# Inputs:
#   lat      (numeric vector): latitude in degrees; NA allowed
#   lon      (numeric vector): longitude in degrees, same length as lat
#   cell_lat (numeric, length 1): cell height in degrees of latitude
#   cell_lon (numeric, length 1): cell width in degrees of longitude
#            (default cell_lat / cos(37.87 deg), which makes cells about
#            square at Berkeley's latitude, rounded to 0.001 degrees)
# Output: data frame with one row per point and columns
#   cell     (character): cell id "row_col", NA where lat or lon is NA
#   cell_lat (numeric): latitude of the cell centre
#   cell_lon (numeric): longitude of the cell centre
grid_cell <- function(lat, lon, cell_lat = 0.004,
                      cell_lon = round(cell_lat / cos(37.87 * pi / 180), 3)) {
  # Round before flooring so that a stop recorded at exactly a cell edge
  # (e.g. 37.852 with cells of 0.004) is not pushed into the cell below by
  # floating-point error.
  row <- floor(round(lat / cell_lat, 6))
  col <- floor(round(lon / cell_lon, 6))
  data.frame(
    cell = ifelse(is.na(row) | is.na(col), NA_character_, paste(row, col, sep = "_")),
    cell_lat = round((row + 0.5) * cell_lat, 6),
    cell_lon = round((col + 0.5) * cell_lon, 6)
  )
}
