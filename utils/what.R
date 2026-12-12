# Helpers for comparing stop and collision timing by Vehicle Code section.

# what_hourly_counts
# Purpose: Count events on the same section-by-hour grid for each dataset.
# Inputs: records (data frame with vc_section and hour), sections (character
#   vector of unique codes), hours (integer vector of unique local hours).
# Output: Integer matrix with sections as rows and hours as columns.
#   Empty cells are zero. Records outside the grid or with missing codes or
#   hours are omitted. The default leaves out the missing midnight hour.
what_hourly_counts <- function(records, sections, hours = 1:23) {
  stopifnot(all(c("vc_section", "hour") %in% names(records)))
  counts <- table(
    factor(records$vc_section, levels = sections),
    factor(records$hour, levels = hours)
  )
  matrix(as.integer(counts), nrow = length(sections), ncol = length(hours),
         dimnames = list(sections, as.character(hours)))
}

# what_hourly_shares
# Purpose: Normalize counts separately for each Vehicle Code section.
# Input: counts (nonnegative numeric matrix with one section per row).
# Output: Numeric matrix with the same dimensions. Empty rows are NA
#   because no hourly distribution can be estimated for those sections.
what_hourly_shares <- function(counts) {
  totals <- rowSums(counts)
  totals[totals == 0] <- NA_real_
  sweep(counts, 1, totals, "/")
}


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