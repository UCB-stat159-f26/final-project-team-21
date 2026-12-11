# Tests for utils/timing.R.

source(file.path("..", "utils", "timing.R"))

# --- time_grid_shares ---------------------------------------------------------

test_that("every hour x weekday cell is present, even with no events", {
  df <- data.frame(hour = c(8, 8, 17), weekday = c("Mon", "Mon", "Fri"))
  g <- time_grid_shares(df)
  expect_equal(nrow(g), 23 * 7)          # hours 1-23, seven days
  expect_equal(sum(g$n == 0), 23 * 7 - 2) # only two cells have events
})


test_that("events are counted in the right cell and shares sum to 1", {
  df <- data.frame(hour = c(8, 8, 17), weekday = c("Mon", "Mon", "Fri"))
  g <- time_grid_shares(df)
  expect_equal(g$n[g$hour == 8 & g$weekday == "Mon"], 2L)
  expect_equal(g$n[g$hour == 17 & g$weekday == "Fri"], 1L)
  expect_equal(g$share[g$hour == 8 & g$weekday == "Mon"], 2 / 3)
  expect_equal(sum(g$share), 1)
})


test_that("hour 0 is left out by default and the shares use what is kept", {
  df <- data.frame(hour = c(0, 0, 9), weekday = c("Sun", "Sun", "Sun"))
  g <- time_grid_shares(df)
  expect_false(0 %in% g$hour)
  expect_equal(g$share[g$hour == 9 & g$weekday == "Sun"], 1)
  expect_equal(nrow(time_grid_shares(df, hours = 0:23)), 24 * 7)
})

test_that("two datasets give grids in the same order", {
  a <- time_grid_shares(data.frame(hour = 3, weekday = "Tue"))
  b <- time_grid_shares(data.frame(hour = c(22, 5), weekday = c("Sat", "Wed")))
  expect_equal(a$hour, b$hour)
  expect_equal(a$weekday, b$weekday)
  expect_equal(levels(a$weekday), c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"))
})


test_that("a misspelled weekday is an error, not silently dropped", {
  df <- data.frame(hour = 9, weekday = "Monday")
  expect_error(time_grid_shares(df), "weekday must be one of")
})


# --- tvd ----------------------------------------------------------------------

test_that("tvd is 0 for identical distributions and 1 for no overlap", {
  expect_equal(tvd(c(0.2, 0.3, 0.5), c(0.2, 0.3, 0.5)), 0)
  expect_equal(tvd(c(1, 0, 0), c(0, 0.4, 0.6)), 1)
})

test_that("tvd matches a hand calculation and is symmetric", {
  p <- c(0.5, 0.5, 0)
  q <- c(0.25, 0.25, 0.5)
  # |0.25| + |0.25| + |0.5| = 1, halved = 0.5
  expect_equal(tvd(p, q), 0.5)
  expect_equal(tvd(p, q), tvd(q, p))
})


test_that("tvd rejects inputs that are not matching distributions", {
  expect_error(tvd(c(0.5, 0.5), c(1/3, 1/3, 1/3)))   # different lengths
  expect_error(tvd(c(0.5, 0.6), c(0.5, 0.5)))        # does not sum to 1
  expect_error(tvd(c(1.5, -0.5), c(0.5, 0.5)))       # negative share
})


# --- time_cell_index ----------------------------------------------------------

test_that("cell numbers follow the row order of time_grid_shares()", {
  df <- data.frame(hour = c(1, 23, 1, 9), weekday = c("Mon", "Mon", "Tue", "Sun"))
  idx <- time_cell_index(df)
  expect_equal(idx, c(1L, 23L, 24L, 6L * 23L + 9L))
  g <- time_grid_shares(df)
  expect_equal(g$hour[idx], df$hour)
  expect_equal(as.character(g$weekday[idx]), df$weekday)
})

test_that("events outside the kept hours get NA", {
  df <- data.frame(hour = c(0, 5), weekday = c("Fri", "Fri"))
  expect_equal(is.na(time_cell_index(df)), c(TRUE, FALSE))
})


# --- perm_test_tvd ------------------------------------------------------------

test_that("the observed TVD matches tvd() of the two grids", {
  a <- data.frame(hour = c(8, 8, 17, 22), weekday = c("Mon", "Tue", "Fri", "Sat"))
  b <- data.frame(hour = c(8, 17, 17), weekday = c("Mon", "Fri", "Fri"))
  set.seed(1)
  res <- perm_test_tvd(a, b, B = 50)
  expect_equal(res$observed,
               tvd(time_grid_shares(a)$share, time_grid_shares(b)$share))
  expect_length(res$null, 50)
  expect_true(res$p_value > 0 && res$p_value <= 1)
})

test_that("identical data give TVD 0 and p-value 1", {
  a <- data.frame(hour = c(8, 12, 17), weekday = c("Mon", "Wed", "Fri"))
  set.seed(2)
  res <- perm_test_tvd(a, a, B = 100)
  expect_equal(res$observed, 0)
  expect_equal(res$p_value, 1)
})


test_that("completely different timing gives the smallest possible p-value", {
  a <- data.frame(hour = rep(8, 40), weekday = rep("Mon", 40))
  b <- data.frame(hour = rep(20, 40), weekday = rep("Sat", 40))
  set.seed(3)
  res <- perm_test_tvd(a, b, B = 200)
  expect_equal(res$observed, 1)
  expect_equal(res$p_value, 1 / 201)
})

test_that("the same seed gives the same result", {
  a <- data.frame(hour = c(8, 9, 17, 22, 23), weekday = c("Mon", "Tue", "Fri", "Sat", "Sun"))
  b <- data.frame(hour = c(8, 17, 17, 18), weekday = c("Mon", "Fri", "Fri", "Thu"))
  set.seed(159); r1 <- perm_test_tvd(a, b, B = 100)
  set.seed(159); r2 <- perm_test_tvd(a, b, B = 100)
  expect_identical(r1, r2)
})


# --- monthly_average ----------------------------------------------------------

test_that("the default window counts January-April six times, the rest five", {
  m <- monthly_average(data.frame(month = 1:12))
  expect_equal(m$n_months, c(6, 6, 6, 6, 5, 5, 5, 5, 5, 5, 5, 5))
  expect_equal(nrow(m), 12)
  expect_equal(m$month_name[c(1, 12)], c("Jan", "Dec"))
})


test_that("monthly totals are divided by how often each month occurs", {
  # 6 events in January (one per year) and 5 in May (one per year) are the
  # same rate: one per month
  df <- data.frame(month = c(rep(1, 6), rep(5, 5)))
  m <- monthly_average(df)
  expect_equal(m$avg_per_month[c(1, 5)], c(1, 1))
  expect_equal(m$share[1], m$share[5])
  expect_equal(sum(m$share), 1)
  expect_equal(m$n[2], 0L)   # months without events are kept as 0
})


test_that("monthly_average rejects impossible months and windows", {
  expect_error(monthly_average(data.frame(month = 13)))
  expect_error(monthly_average(data.frame(month = 1),
                               first_month = as.Date("2026-01-01"),
                               last_month = as.Date("2025-01-01")))
})