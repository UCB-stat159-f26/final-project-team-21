# Tests for utils/timing.R.

source(file.path("..", "utils", "timing.R"))

# --- time_grid_shares ---------------------------------------------------------

test_that("every hour x weekday cell is present, even with no events", {
  df <- data.frame(hour = c(8, 8, 17), weekday = c("Mon", "Mon", "Fri"))
  g <- time_grid_shares(df)
  expect_equal(nrow(g), 23 * 7)          # hours 1-23, seven days
  expect_equal(sum(g$n == 0), 23 * 7 - 2) # only two cells have events
})

