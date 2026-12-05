# Tests for utils/spatial.R.

source(file.path("..", "utils", "spatial.R"))

# --- grid_cell ----------------------------------------------------------------

test_that("nearby points share a cell and distant points do not", {
  g <- grid_cell(lat = c(37.8691, 37.8699, 37.8801),
                 lon = c(-122.2681, -122.2689, -122.2681),
                 cell_lat = 0.004, cell_lon = 0.005)
  expect_equal(g$cell[1], g$cell[2])
  expect_false(g$cell[1] == g$cell[3])
})

test_that("points on a cell edge go to the cell above, despite rounding", {
  # 37.852 / 0.004 is 9463 exactly, but in floating point it is 9462.99999...
  g <- grid_cell(lat = c(37.852, 37.8519), lon = c(-122.27, -122.27),
                 cell_lat = 0.004, cell_lon = 0.005)
  expect_equal(g$cell[1], "9463_-24454")
  expect_false(g$cell[1] == g$cell[2])
})

test_that("cell centres lie inside their cell", {
  g <- grid_cell(lat = 37.8691, lon = -122.2681, cell_lat = 0.004, cell_lon = 0.005)
  expect_equal(g$cell_lat, 37.870)
  expect_equal(g$cell_lon, -122.2675)
})

test_that("the default cell width is about as wide as the cell is tall", {
  g <- grid_cell(lat = 37.87, lon = c(-122.2701, -122.2651), cell_lat = 0.004)
  expect_false(g$cell[1] == g$cell[2])   # 0.005 degrees apart in longitude
})

test_that("missing coordinates give a missing cell", {
  g <- grid_cell(lat = c(NA, 37.87), lon = c(-122.27, NA))
  expect_true(all(is.na(g$cell)))
  expect_equal(nrow(g), 2)
})

# --- top_share ----------------------------------------------------------------

test_that("even counts give a top share equal to p", {
  expect_equal(top_share(rep(5, 10), p = 0.1), 0.1)
  expect_equal(top_share(rep(5, 10), p = 0.5), 0.5)
})

test_that("one busy location among many gives a share near 1", {
  expect_equal(top_share(c(97, 1, 1, 1, 0, 0, 0, 0, 0, 0), p = 0.1), 0.97)
})

test_that("the number of locations kept is rounded up", {
  # 10% of 5 locations rounds up to 1 location
  expect_equal(top_share(c(4, 3, 2, 1, 0), p = 0.1), 0.4)
})

test_that("invalid input is rejected", {
  expect_error(top_share(c(1, NA, 3)))
  expect_error(top_share(c(0, 0, 0)))
  expect_error(top_share(c(1, 2), p = 0))
})

# --- concentration_curve ------------------------------------------------------

test_that("the curve starts at 0, ends at 1 and sorts busiest first", {
  cc <- concentration_curve(c(1, 3, 0, 6))
  expect_equal(nrow(cc), 5)
  expect_equal(cc$share_locations, c(0, 0.25, 0.5, 0.75, 1))
  expect_equal(cc$share_events, c(0, 0.6, 0.9, 1, 1))
})

# --- enforcement_ratio --------------------------------------------------------

test_that("proportional stops give a ratio of 1 everywhere", {
  expect_equal(enforcement_ratio(c(20, 40, 40), c(1, 2, 2)), c(1, 1, 1))
})

test_that("under- and over-enforced locations fall below and above 1", {
  r <- enforcement_ratio(stops = c(10, 90), collisions = c(50, 50))
  expect_equal(r, c(0.2, 1.8))
})

test_that("locations without collisions get NA", {
  r <- enforcement_ratio(stops = c(5, 5), collisions = c(0, 4))
  expect_true(is.na(r[1]))
  expect_equal(r[2], 0.5 / 1)
})

test_that("mismatched lengths are rejected", {
  expect_error(enforcement_ratio(c(1, 2), c(1, 2, 3)))
})
