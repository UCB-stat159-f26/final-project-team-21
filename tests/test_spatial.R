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
