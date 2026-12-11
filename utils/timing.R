# Functions for comparing when stops and collisions happen.
#
# Stops and collisions are on very different scales (about 16,000
# enforcement stops vs 4,500 collisions), so we compare their timing as
# shares: of all stops, what fraction fall on Fridays at 5 p.m., and of all
# collisions, what fraction fall then? Each dataset is spread over the same
# grid of hour-of-day x day-of-week cells, so the two grids can be compared
# cell by cell.
#
# The collision data have no records between midnight and 1 a.m. (a gap in
# the source, see 01_clean.ipynb), so by default hour 0 is left out of both
# datasets.

WEEKDAYS <- c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")


# time_grid_shares
# Purpose: count events in each hour x weekday cell and turn the counts into
#   shares of the total. Cells with no events are kept with a count of 0, so
#   two datasets always give grids with the same cells in the same order.
# Inputs:
#   df    (data frame): one row per event, with columns
#         hour    (integer, 0-23): local clock hour
#         weekday (character or factor): "Mon", "Tue", ..., "Sun"
#   hours (integer vector): hours to keep. Default 1:23, which leaves out
#         hour 0 because the collision data have no records in it.
# Output: data frame with length(hours) * 7 rows, one per cell, and columns
#   hour    (integer)
#   weekday (factor, levels Mon ... Sun)
#   n       (integer): number of events in the cell
#   share   (numeric): n / total events kept; sums to 1
#   Rows are ordered by weekday, then hour.
time_grid_shares <- function(df, hours = 1:23) {
  stopifnot(all(c("hour", "weekday") %in% names(df)))
  weekday <- factor(as.character(df$weekday), levels = WEEKDAYS)
  if (anyNA(weekday[!is.na(df$weekday)])) {
    stop("weekday must be one of: ", paste(WEEKDAYS, collapse = ", "))
  }
  keep <- df$hour %in% hours & !is.na(weekday)
  counts <- table(hour = factor(df$hour[keep], levels = hours),
                  weekday = weekday[keep])
  out <- as.data.frame(counts, responseName = "n", stringsAsFactors = FALSE)
  out$hour <- as.integer(as.character(out$hour))
  out$weekday <- factor(out$weekday, levels = WEEKDAYS)
  out$n <- as.integer(out$n)
  if (sum(out$n) == 0) stop("no events fall in the requested hours")
  out$share <- out$n / sum(out$n)
  out
}


# tvd
# Purpose: measure how different two distributions over the same cells are,
#   with the total variation distance: the share of one distribution that
#   would have to move to other cells to make it identical to the other.
# Inputs:
#   p (numeric vector): share of events in each cell; no NA, all >= 0,
#     summing to 1 (e.g. the share column of time_grid_shares())
#   q (numeric vector): shares for the same cells, in the same order
# Output: numeric, length 1, between 0 (identical distributions) and 1 (no
#   cell has events in both): sum(abs(p - q)) / 2.
tvd <- function(p, q) {
  stopifnot(length(p) == length(q), !anyNA(p), !anyNA(q),
            all(p >= 0), all(q >= 0),
            isTRUE(all.equal(sum(p), 1)), isTRUE(all.equal(sum(q), 1)))
  sum(abs(p - q)) / 2
}


# time_cell_index
# Purpose: give each event the number of its hour x weekday cell, numbered in
#   the same order as the rows of time_grid_shares() (Monday's hours first,
#   then Tuesday's, ...). With these numbers, events can be counted per cell
#   quickly with tabulate(), which the permutation test needs.
# Inputs:
#   df    (data frame): one row per event, with columns hour (integer 0-23)
#         and weekday (character or factor, "Mon" ... "Sun")
#   hours (integer vector): hours to keep, as in time_grid_shares()
# Output: integer vector, one value per row of df, between 1 and
#   7 * length(hours). NA for events whose hour is not in hours or whose
#   weekday is missing.
time_cell_index <- function(df, hours = 1:23) {
  stopifnot(all(c("hour", "weekday") %in% names(df)))
  day <- match(as.character(df$weekday), WEEKDAYS)
  if (anyNA(day[!is.na(df$weekday)])) {
    stop("weekday must be one of: ", paste(WEEKDAYS, collapse = ", "))
  }
  hour <- match(df$hour, hours)
  as.integer((day - 1) * length(hours) + hour)
}