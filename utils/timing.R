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



# perm_test_tvd
# Purpose: test whether two sets of events (e.g. stops and collisions) have
#   different timing. Under the null hypothesis both come from the same
#   hour x weekday distribution, so the labels "stop" and "collision" are
#   interchangeable: shuffling them and recomputing the TVD many times shows
#   how large the TVD gets by chance alone, given these sample sizes.
# Inputs:
#   a, b  (data frames): one row per event, with columns hour and weekday
#   B     (integer, length 1): number of shuffles; default 1000
#   hours (integer vector): hours to keep, as in time_grid_shares()
# Output: list with
#   observed (numeric): TVD between a and b, as tvd() of their grid shares
#   null     (numeric vector, length B): TVD of each shuffled split
#   p_value  (numeric): (1 + number of shuffles with TVD >= observed) / (B + 1)
# Uses random numbers: call set.seed() first for reproducible results.
perm_test_tvd <- function(a, b, B = 1000, hours = 1:23) {
  cells_a <- time_cell_index(a, hours)
  cells_b <- time_cell_index(b, hours)
  cells_a <- cells_a[!is.na(cells_a)]
  cells_b <- cells_b[!is.na(cells_b)]
  stopifnot(length(cells_a) > 0, length(cells_b) > 0, B >= 1)

  n_cells <- 7 * length(hours)
  shares <- function(cells) tabulate(cells, nbins = n_cells) / length(cells)
  observed <- tvd(shares(cells_a), shares(cells_b))

  pooled <- c(cells_a, cells_b)
  null <- replicate(B, {
    in_a <- sample(length(pooled), length(cells_a))
    tvd(shares(pooled[in_a]), shares(pooled[-in_a]))
  })
  list(observed = observed, null = null,
       p_value = (1 + sum(null >= observed)) / (B + 1))
}


# monthly_average
# Purpose: compare how events spread over the calendar year when the study
#   window does not contain every month equally often. January 2021 - April
#   2026 contains January to April six times but May to December only five
#   times, so raw monthly totals would favour January to April. This
#   function divides each month's total by the number of times that month
#   occurs in the window.
# Inputs:
#   df          (data frame): one row per event, already restricted to the
#               window, with column month (integer 1-12)
#   first_month (Date, length 1): first day of the window's first month;
#               default 2021-01-01
#   last_month  (Date, length 1): first day of the window's last month;
#               default 2026-04-01 (the window ends 30 April 2026)
# Output: data frame with 12 rows (January to December) and columns
#   month         (integer, 1-12)
#   month_name    (character): "Jan", "Feb", ...
#   n             (integer): events in that month, all years together
#   n_months      (integer): times that month occurs in the window
#   avg_per_month (numeric): n / n_months
#   share         (numeric): avg_per_month / sum(avg_per_month); sums to 1
monthly_average <- function(df, first_month = as.Date("2021-01-01"),
                            last_month = as.Date("2026-04-01")) {
  stopifnot("month" %in% names(df), all(df$month %in% 1:12),
            first_month <= last_month)
  months_in_window <- as.integer(format(seq(first_month, last_month, by = "month"), "%m"))
  n_months <- tabulate(months_in_window, nbins = 12)
  n <- tabulate(df$month, nbins = 12)
  avg <- ifelse(n_months > 0, n / n_months, NA_real_)
  data.frame(month = 1:12, month_name = month.abb, n = n,
             n_months = n_months, avg_per_month = avg,
             share = avg / sum(avg, na.rm = TRUE))
}