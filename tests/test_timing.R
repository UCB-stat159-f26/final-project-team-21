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