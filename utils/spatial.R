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


# top_share
# Purpose: measure how concentrated events are across locations: the share
#   of all events that fall in the busiest p (e.g. 10%) of locations.
# Inputs:
#   counts (numeric vector): event count per location, including zeros for
#          locations with no events; NA not allowed
#   p      (numeric, length 1, between 0 and 1): fraction of locations to
#          keep, counted from the busiest; the number kept is ceiling(p * n)
# Output: numeric, length 1, between 0 and 1. Equal to p when events are
#   spread evenly and near 1 when a few locations hold nearly all of them.
top_share <- function(counts, p = 0.1) {
  stopifnot(!anyNA(counts), all(counts >= 0), p > 0, p <= 1, sum(counts) > 0)
  k <- ceiling(p * length(counts))
  sum(sort(counts, decreasing = TRUE)[seq_len(k)]) / sum(counts)
}


# concentration_curve
# Purpose: compute the points of a concentration (Lorenz-type) curve: the
#   cumulative share of events against the cumulative share of locations,
#   with locations sorted from busiest to quietest.
# Inputs:
#   counts (numeric vector): event count per location, zeros included; no NA
# Output: data frame with length(counts) + 1 rows (starting at 0, 0) and
#   columns share_locations and share_events (numeric, 0 to 1).
concentration_curve <- function(counts) {
  stopifnot(!anyNA(counts), all(counts >= 0), sum(counts) > 0)
  sorted <- sort(counts, decreasing = TRUE)
  data.frame(share_locations = c(0, seq_along(sorted) / length(sorted)),
             share_events    = c(0, cumsum(sorted) / sum(sorted)))
}


# enforcement_ratio
# Purpose: compare each location's share of stops with its share of
#   collisions. A ratio of 1 means the location gets stops in proportion to
#   its collisions; below 1 means fewer stops than its collisions would
#   suggest (a possible enforcement gap); above 1 means more.
# Inputs:
#   stops      (numeric vector): stop count per location; no NA
#   collisions (numeric vector): collision count per location, same length
#              and order as stops; no NA
# Output: numeric vector of the same length:
#   (stops / sum(stops)) / (collisions / sum(collisions)).
#   NA for locations with no collisions (the ratio is undefined there).
enforcement_ratio <- function(stops, collisions) {
  stopifnot(length(stops) == length(collisions),
            !anyNA(stops), !anyNA(collisions),
            sum(stops) > 0, sum(collisions) > 0)
  stop_share <- stops / sum(stops)
  collision_share <- collisions / sum(collisions)
  ifelse(collisions == 0, NA_real_, stop_share / collision_share)
}
