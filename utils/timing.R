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
