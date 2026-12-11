# Tests for utils/workload.R.

source(file.path("..", "utils", "workload.R"))

la <- function(x) as.POSIXct(x, tz = "America/Los_Angeles")

# --- is_public_call -----------------------------------------------------------

test_that("officer-generated sources are not workload, public ones are", {
  src <- c("911 Call", "Telephone", "OnLine", "Officer Initiated",
           "On View", "Traffic Stop", "Alarm")
  expect_equal(is_public_call(src),
               c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, TRUE))
})

test_that("missing or empty sources give NA", {
  expect_equal(is_public_call(c(NA, "", "Telephone")), c(NA, NA, TRUE))
})

# --- hourly_counts ------------------------------------------------------------

test_that("every hour is kept, with 0 for hours without events", {
  times <- la(c("2024-05-01 08:10:00", "2024-05-01 08:59:59",
                "2024-05-01 10:00:00"))
  h <- hourly_counts(times, la("2024-05-01 07:00:00"), la("2024-05-01 11:30:00"))
  expect_equal(nrow(h), 5)                       # 7, 8, 9, 10, 11 a.m.
  expect_equal(h$n, c(0L, 2L, 0L, 1L, 0L))
  expect_equal(format(h$hour_start[2], "%H:%M"), "08:00")
})

test_that("events outside the period and NA times are dropped", {
  times <- la(c("2024-05-01 06:59:59", "2024-05-01 07:00:00", NA,
                "2024-05-01 09:00:00"))
  h <- hourly_counts(times, la("2024-05-01 07:00:00"), la("2024-05-01 08:00:00"))
  expect_equal(h$n, c(1L, 0L))
})

test_that("the spring-forward day has 23 hours and the fall-back day 25", {
  spring <- hourly_counts(la(character(0)), la("2024-03-10 00:00:00"),
                          la("2024-03-10 23:00:00"))
  fall <- hourly_counts(la(character(0)), la("2024-11-03 00:00:00"),
                        la("2024-11-03 23:00:00"))
  expect_equal(nrow(spring), 23)
  expect_false("02" %in% format(spring$hour_start, "%H"))
  expect_equal(nrow(fall), 25)
  expect_equal(sum(format(fall$hour_start, "%H") == "01"), 2)
})

# --- expected_counts ----------------------------------------------------------

test_that("a count that is exactly slot level x period level is returned as is", {
  slot <- rep(c("a", "b", "c"), times = 4)
  period <- rep(c("p1", "p2", "p3", "p4"), each = 3)
  y <- c(a = 1, b = 2, c = 5)[slot] * c(p1 = 2, p2 = 4, p3 = 6, p4 = 10)[period]
  expect_equal(expected_counts(unname(y), slot, period), unname(y), tolerance = 1e-6)
})

test_that("expected counts match the Poisson regression y ~ slot + period", {
  set.seed(1)
  slot <- rep(1:6, times = 20)
  period <- rep(1:20, each = 6)
  y <- rpois(length(slot), lambda = slot * (1 + period / 10))
  e <- expected_counts(y, slot, period)
  fit <- glm(y ~ factor(slot) + factor(period), family = poisson)
  expect_equal(e, unname(fitted(fit)), tolerance = 1e-5)
  # Totals per slot and per period are kept.
  expect_equal(as.numeric(tapply(e, slot, sum)), as.numeric(tapply(y, slot, sum)),
               tolerance = 1e-6)
})

test_that("a period with no events gets expected counts of 0", {
  y <- c(1, 2, 0, 0, 3, 4)
  period <- c("p1", "p1", "p2", "p2", "p3", "p3")
  slot <- c("a", "b", "a", "b", "a", "b")
  e <- expected_counts(y, slot, period)
  expect_equal(e[period == "p2"], c(0, 0))
  expect_false(anyNA(e))
})

# --- busy_bins ----------------------------------------------------------------

test_that("hours are split into equal groups ordered by excess", {
  b <- busy_bins(excess = c(5, 1, 3, 2, 4, 6), observed = rep(1, 6),
                 expected = rep(1, 6), n_bins = 3)
  expect_equal(b$n_hours, c(2L, 2L, 2L))
  expect_equal(b$mean_excess, c(1.5, 3.5, 5.5))
})

test_that("the ratio is observed over expected stops within each group", {
  b <- busy_bins(excess = 1:4, observed = c(2, 2, 0, 1),
                 expected = c(1, 1, 1, 1), n_bins = 2)
  expect_equal(b$observed, c(4, 1))
  expect_equal(b$ratio, c(2, 0.5))
  expect_true(all(b$lower <= b$ratio & b$ratio <= b$upper))
})

test_that("tied excess values still give equal-sized groups", {
  b <- busy_bins(excess = rep(0, 10), observed = rep(1, 10),
                 expected = rep(1, 10), n_bins = 5)
  expect_equal(b$n_hours, rep(2L, 5))
})

test_that("a group with no stops gets a lower bound of 0", {
  b <- busy_bins(excess = 1:2, observed = c(0, 3), expected = c(1, 1), n_bins = 2)
  expect_equal(b$lower[1], 0)
  expect_gt(b$upper[1], 0)
})

# --- glm_rate_ratio -----------------------------------------------------------

test_that("the rate ratio recovers a known effect", {
  set.seed(2)
  x <- runif(5000, 0, 10)
  y <- rpois(5000, exp(0.5 - 0.05 * x))        # each unit of x: about -5%
  fit <- glm(y ~ x, family = quasipoisson)
  rr <- glm_rate_ratio(fit, "x", per = 10)
  expect_equal(rr$rate_ratio, exp(-0.5), tolerance = 0.05)
  expect_true(rr$lower < exp(-0.5) && exp(-0.5) < rr$upper)
  expect_lt(rr$p_value, 0.001)
})

test_that("per = 1 gives exp of the coefficient and asking for a missing term fails", {
  set.seed(3)
  x <- rnorm(200)
  y <- rpois(200, exp(1 + 0.2 * x))
  fit <- glm(y ~ x, family = poisson)
  expect_equal(glm_rate_ratio(fit, "x")$rate_ratio, exp(unname(coef(fit)["x"])))
  expect_error(glm_rate_ratio(fit, "z"), "no coefficient")
})
