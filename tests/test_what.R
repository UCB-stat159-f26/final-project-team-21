# Tests for utils/vehicle_code_timing.R.
source(file.path("..", "utils", "vehicle_code_timing.R"))

# --- what_hourly_counts ------------------------------------------------------
test_that("counts retain empty cells and omit events outside the grid", {
  records <- data.frame(
    vc_section = c("A", "A", "A", "B", NA, "C", "B"),
    hour = c(8, 8, 0, 9, 8, 8, NA)
  )
  counts <- what_hourly_counts(records, c("B", "A"), 8:10)
  expected <- matrix(c(0L, 1L, 0L, 2L, 0L, 0L), nrow = 2, byrow = TRUE,
                     dimnames = list(c("B", "A"), c("8", "9", "10")))
  expect_equal(counts, expected)
})

test_that("midnight is counted when explicitly included", {
  records <- data.frame(vc_section = c("A", "A"), hour = c(0L, 23L))
  counts <- what_hourly_counts(records, "A", c(0L, 23L))
  expect_equal(unname(counts[1, ]), c(1L, 1L))
})

test_that("an empty dataset still yields the requested grid", {
  records <- data.frame(vc_section = character(), hour = integer())
  counts <- what_hourly_counts(records, c("A", "B"), 8:9)
  expect_equal(dim(counts), c(2L, 2L))
  expect_equal(sum(counts), 0)
})

# --- what_hourly_shares ------------------------------------------------------
test_that("shares use each section's own total and preserve empty rows", {
  counts <- rbind(A = c(2, 2), B = c(3, 1), C = c(0, 0))
  shares <- what_hourly_shares(counts)
  expect_equal(unname(shares["A", ]), c(0.5, 0.5))
  expect_equal(unname(shares["B", ]), c(0.75, 0.25))
  expect_true(all(is.na(shares["C", ])))
})

test_that("nonempty shares sum to one and zero counts stay zero", {
  counts <- rbind(A = c(0, 4, 0), B = c(1, 0, 2))
  shares <- what_hourly_shares(counts)
  expect_equal(rowSums(shares), c(A = 1, B = 1))
  expect_equal(unname(shares["A", ]), c(0, 1, 0))
})

# --- what_timing_gap ---------------------------------------------------------
test_that("timing gaps range from zero to 100 for valid profiles", {
  stops <- rbind(A = c(0.5, 0.5), B = c(1, 0), C = c(0.75, 0.25))
  crashes <- rbind(A = c(0.5, 0.5), B = c(0, 1), C = c(0.5, 0.5))
  expect_equal(what_timing_gap(stops, crashes), c(A = 0, B = 100, C = 25))
})

test_that("timing gaps reject sections in a different order", {
  stops <- rbind(A = c(1, 0), B = c(0, 1))
  crashes <- stops[2:1, ]
  expect_error(what_timing_gap(stops, crashes))
})

test_that("timing gaps reject mismatched hours and are symmetric", {
  stops <- rbind(A = c("8" = 1, "9" = 0))
  crashes <- rbind(A = c("8" = 0.5, "9" = 0.5))
  expect_error(what_timing_gap(stops, crashes[, 2:1, drop = FALSE]))
  expect_equal(what_timing_gap(stops, crashes), what_timing_gap(crashes, stops))
})

# --- what_severity_by_hour ---------------------------------------------------
test_that("severity uses only known records in included hours and years", {
  records <- data.frame(
    year = c(2022, 2023, 2024, 2024, 2024, 2024, NA),
    hour = c(8, 8, 8, 8, 0, 9, 8),
    severe = c(TRUE, TRUE, FALSE, NA, TRUE, FALSE, TRUE)
  )
  result <- what_severity_by_hour(records, hours = 8:10)
  expect_equal(result$hour, 8:10)
  expect_equal(result$severe_crashes, c(1L, 0L, 0L))
  expect_equal(result$crashes_with_known_severity, c(2L, 1L, 0L))
  expect_equal(result$severe_percent, c(50, 0, NA_real_))
})

test_that("severity respects a custom first year and hour order", {
  records <- data.frame(
    year = c(2023L, 2024L, 2024L), hour = c(8L, 8L, 9L),
    severe = c(TRUE, FALSE, TRUE)
  )
  result <- what_severity_by_hour(records, hours = c(9L, 8L), first_year = 2024L)
  expect_equal(result$hour, c(9L, 8L))
  expect_equal(result$crashes_with_known_severity, c(1L, 1L))
  expect_equal(result$severe_percent, c(100, 0))
})

test_that("hours containing only unknown severity have no percentage", {
  records <- data.frame(year = 2024L, hour = 8L, severe = NA)
  result <- what_severity_by_hour(records, hours = 8L)
  expect_equal(result$severe_crashes, 0L)
  expect_equal(result$crashes_with_known_severity, 0L)
  expect_true(is.na(result$severe_percent))
})

# --- comparison ------------------------------------------------------
test_that("counts, shares, and timing gaps agree on a hand-worked example", {
  codes <- c("A", "B")
  stops <- data.frame(vc_section = c("A", "A", "B"), hour = c(8, 0, 8))
  crashes <- data.frame(vc_section = c("A", "A"), hour = c(8, 9))

  stop_shares <- what_hourly_shares(what_hourly_counts(stops, codes))
  crash_shares <- what_hourly_shares(what_hourly_counts(crashes, codes))

  # The default excludes midnight. A has a 50-point gap and B has no crash profile.
  expect_equal(what_timing_gap(stop_shares, crash_shares), c(A = 50, B = NA_real_))
})