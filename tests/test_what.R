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