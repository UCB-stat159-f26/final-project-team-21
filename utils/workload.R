# Functions for asking whether traffic enforcement drops when police are
# busy with other calls.
#
# The idea: officers who are answering calls for service are not free to
# make traffic stops. If that matters, then in hours with more calls than
# usual we should see fewer enforcement stops than usual. "Usual" is the
# key word: calls and stops both follow the daily and weekly cycle (few at
# 4 a.m., many at 5 p.m.), so comparing raw hourly counts mostly measures
# the clock. These functions build an hour-by-hour table, work out what
# each hour would normally have, and summarise stops in busier-than-usual
# hours.

# Call sources that record police activity rather than a request from the
# public. "Officer Initiated" includes every "CFS T - Traffic Stop" record,
# i.e. the traffic stops themselves, so counting these as workload would
# make stops and workload rise together by construction.
OFFICER_SOURCES <- c("Officer Initiated", "On View", "Traffic Stop")


# is_public_call
# Purpose: flag calls for service that come from the public (911, telephone,
#   online reports, alarms, transfers) and so measure demand on officers'
#   time that they did not choose.
# Inputs:
#   source (character vector): the calls data's `source` column
# Output: logical vector of the same length. FALSE for the sources in
#   OFFICER_SOURCES, TRUE for every other source, NA where source is NA or "".
is_public_call <- function(source) {
  source <- as.character(source)
  out <- !(source %in% OFFICER_SOURCES)
  out[is.na(source) | source == ""] <- NA
  out
}


# hourly_counts
# Purpose: count events in every clock hour of a period, keeping hours with
#   no events as 0, so that several datasets give tables with exactly the
#   same rows and can be joined hour by hour.
# Inputs:
#   times (POSIXct vector): event times; NA allowed (dropped)
#   start (POSIXct, length 1): start of the first hour (rounded down to the
#         hour)
#   end   (POSIXct, length 1): any time in the last hour to include
# Output: data frame with one row per hour from start to end and columns
#   hour_start (POSIXct, America/Los_Angeles): start of the hour
#   n          (integer): number of events in [hour_start, hour_start + 1h)
#   Events outside the period are dropped. Hours are counted in absolute
#   time, so the day clocks spring forward has 23 rows (no 2 a.m.) and the
#   day they fall back has 25 (1 a.m. appears twice), as in reality.
hourly_counts <- function(times, start, end) {
  stopifnot(inherits(times, "POSIXct"), inherits(start, "POSIXct"),
            inherits(end, "POSIXct"), length(start) == 1, length(end) == 1,
            start <= end)
  # Berkeley's UTC offset is always a whole number of hours, so rounding
  # seconds since 1970 down to a multiple of 3600 gives the local hour too.
  first <- floor(as.numeric(start) / 3600)
  last  <- floor(as.numeric(end) / 3600)
  n_hours <- last - first + 1
  idx <- floor(as.numeric(times) / 3600) - first + 1
  idx <- idx[!is.na(idx) & idx >= 1 & idx <= n_hours]
  data.frame(
    hour_start = as.POSIXct((first + seq_len(n_hours) - 1) * 3600,
                            origin = "1970-01-01", tz = "America/Los_Angeles"),
    n = tabulate(idx, nbins = n_hours)
  )
}


# expected_counts
# Purpose: estimate how many events each hour would normally have, given
#   its time slot (e.g. Friday 5 p.m.) and its period (e.g. March 2024).
#   The estimate is multiplicative: expected = slot level x period level, so
#   a slot that is twice as busy as average stays twice as busy in a quiet
#   month. The levels are chosen so that, for every slot and every period,
#   expected counts add up to the observed counts. This is the fit of a
#   Poisson regression y ~ slot + period, computed by iterative proportional
#   fitting, which is much faster than glm() on tens of thousands of hours.
# Inputs:
#   y      (numeric vector): count per hour; no NA, all >= 0
#   slot   (vector, same length): time-slot label per hour, e.g.
#          paste(weekday, hour)
#   period (vector, same length): period label per hour, e.g. "2024-03"
#   tol    (numeric): stop when expected slot totals are within tol of the
#          observed ones; max_iter (integer): give up after this many rounds
# Output: numeric vector of the same length as y with each hour's expected
#   count. 0 for hours whose slot or period has no events at all.
expected_counts <- function(y, slot, period, tol = 1e-8, max_iter = 1000) {
  stopifnot(length(y) == length(slot), length(y) == length(period),
            !anyNA(y), all(y >= 0), !anyNA(slot), !anyNA(period))
  slot <- as.factor(slot)
  period <- as.factor(period)
  obs_slot <- tapply(y, slot, sum)
  obs_period <- tapply(y, period, sum)
  e <- rep(mean(y), length(y))
  for (i in seq_len(max_iter)) {
    # Scale each period so its expected total matches the observed total ...
    f <- obs_period / tapply(e, period, sum)
    e <- e * ifelse(is.finite(f), f, 0)[period]
    # ... then each slot. Repeat until both sets of totals match.
    f <- obs_slot / tapply(e, slot, sum)
    e <- e * ifelse(is.finite(f), f, 0)[slot]
    gap <- max(abs(tapply(e, period, sum) - obs_period))
    if (gap < tol * max(1, sum(y))) return(as.vector(e))
  }
  warning("expected_counts did not converge in ", max_iter, " rounds")
  as.vector(e)
}


# busy_bins
# Purpose: split hours into equal-sized groups by how much busier than usual
#   they were (e.g. calls minus expected calls), and in each group compare
#   the stops that happened with the stops that would normally happen. A
#   ratio below 1 in the busiest groups means fewer stops than usual when
#   officers are busy.
# Inputs:
#   excess   (numeric vector): how much busier than usual each hour was
#   observed (numeric vector, same length): stops in each hour
#   expected (numeric vector, same length): stops each hour would normally
#            have, e.g. from expected_counts()
#   n_bins   (integer): number of groups; default 10 (deciles)
#   level    (numeric): confidence level for the interval; default 0.95
# Output: data frame with n_bins rows (least busy first) and columns
#   bin         (integer, 1 = least busy)
#   n_hours     (integer): hours in the group (sizes differ by at most 1)
#   mean_excess (numeric): average excess in the group
#   observed    (numeric): total stops in the group
#   expected    (numeric): total expected stops in the group
#   ratio       (numeric): observed / expected
#   lower, upper (numeric): exact Poisson confidence interval for the ratio,
#               treating the expected total as known
busy_bins <- function(excess, observed, expected, n_bins = 10, level = 0.95) {
  stopifnot(length(excess) == length(observed),
            length(excess) == length(expected),
            !anyNA(excess), !anyNA(observed), !anyNA(expected),
            n_bins >= 1, length(excess) >= n_bins)
  # Rank first so that ties cannot make the groups unequal in size.
  bin <- ceiling(rank(excess, ties.method = "first") * n_bins / length(excess))
  obs <- as.numeric(tapply(observed, bin, sum))
  exp <- as.numeric(tapply(expected, bin, sum))
  alpha <- 1 - level
  data.frame(
    bin = seq_len(n_bins),
    n_hours = as.integer(tabulate(bin, nbins = n_bins)),
    mean_excess = as.numeric(tapply(excess, bin, mean)),
    observed = obs,
    expected = exp,
    ratio = obs / exp,
    lower = ifelse(obs == 0, 0, qgamma(alpha / 2, obs)) / exp,
    upper = qgamma(1 - alpha / 2, obs + 1) / exp
  )
}


# glm_rate_ratio
# Purpose: turn a coefficient of a Poisson or quasi-Poisson regression into
#   a rate ratio that is easy to read: "per `per` more units of the
#   predictor, the expected count is multiplied by rate_ratio".
# Inputs:
#   fit   (glm object): fitted with a log link, e.g.
#         glm(stops ~ calls + slot, family = quasipoisson)
#   term  (character, length 1): name of the coefficient to report
#   per   (numeric, length 1): size of the change in the predictor
#   level (numeric): confidence level; default 0.95
# Output: data frame with one row and columns
#   term, per, rate_ratio (exp(per * estimate)), lower, upper (Wald
#   confidence interval, using the dispersion that summary() reports), and
#   p_value (from summary(): a z test for Poisson, a t test for
#   quasi-Poisson).
glm_rate_ratio <- function(fit, term, per = 1, level = 0.95) {
  stopifnot(inherits(fit, "glm"), fit$family$link == "log")
  tab <- summary(fit)$coefficients
  if (!term %in% rownames(tab)) stop("no coefficient named ", term)
  est <- tab[term, 1]
  se <- tab[term, 2]
  z <- qnorm(1 - (1 - level) / 2)
  data.frame(term = term, per = per,
             rate_ratio = exp(per * est),
             lower = exp(per * (est - z * se)),
             upper = exp(per * (est + z * se)),
             p_value = tab[term, 4])
}
