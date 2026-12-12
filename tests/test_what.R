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
