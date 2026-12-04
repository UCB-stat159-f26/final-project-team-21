# Tests for utils/clean.R.

source(file.path("..", "utils", "clean.R"))

# --- parse_bpd_datetime -----------------------------------------------------

test_that("UTC 'Z' strings are converted to Berkeley local time", {
  x <- parse_bpd_datetime("2022-01-02T03:38:00Z", orders = "Ymd HMSz")
  expect_equal(format(x, "%Y-%m-%d %H:%M"), "2022-01-01 19:38")
  expect_equal(attr(x, "tzone"), "America/Los_Angeles")
})

test_that("strings with a UTC offset keep their clock time", {
  x <- parse_bpd_datetime(c("2026-11-30 04:40:16-08:00",
                            "2026-07-01 04:40:16-07:00"),
                          orders = "Ymd HMSz")
  expect_equal(format(x, "%H:%M:%S"), c("04:40:16", "04:40:16"))
})

test_that("local clock times are kept as local, across daylight saving", {
  x <- parse_bpd_datetime(c("10/01/2020 00:13", "01/15/2021 23:59"),
                          orders = "mdy HM", input_tz = "America/Los_Angeles")
  expect_equal(format(x, "%Y-%m-%d %H:%M %Z"),
               c("2020-10-01 00:13 PDT", "2021-01-15 23:59 PST"))
})

test_that("missing, empty and unparseable strings give NA", {
  x <- parse_bpd_datetime(c(NA, "", "not a date"), orders = "Ymd HMSz")
  expect_length(x, 3)
  expect_true(all(is.na(x)))
})

# --- add_time_features ------------------------------------------------------

test_that("time features use the local date, not the UTC date", {
  # 19:38 on Saturday 1 Jan 2022 in Berkeley is already 2 Jan in UTC
  df <- data.frame(id = 1)
  df$t <- parse_bpd_datetime("2022-01-02T03:38:00Z", orders = "Ymd HMSz")
  out <- add_time_features(df, "t")
  expect_equal(out$date, as.Date("2022-01-01"))
  expect_equal(out$year, 2022L)
  expect_equal(out$month, 1L)
  expect_equal(out$hour, 19L)
  expect_equal(as.character(out$weekday), "Sat")
  expect_true(out$weekend)
})

test_that("weekday is an ordered factor starting on Monday", {
  df <- data.frame(id = 1:2)
  df$t <- parse_bpd_datetime(c("2024-03-04 08:00", "2024-03-10 08:00"),
                             orders = "Ymd HM", input_tz = "America/Los_Angeles")
  out <- add_time_features(df, "t")
  expect_true(is.ordered(out$weekday))
  expect_equal(levels(out$weekday)[1], "Mon")
  expect_equal(as.character(out$weekday), c("Mon", "Sun"))
  expect_equal(out$weekend, c(FALSE, TRUE))
})

# --- standardize_street -----------------------------------------------------

test_that("different spellings of one street become the same", {
  x <- c("7th Street", "7th St.", "Seventh Street", "7TH ST", " 7th  st ")
  expect_equal(unique(standardize_street(x)), "7TH ST")
})

test_that("street types and MLK Jr Way are abbreviated consistently", {
  expect_equal(standardize_street(c("Ashby Avenue", "Dwight Wy",
                                    "MLK Jr Way", "Martin Luther King Jr Way")),
               c("ASHBY AVE", "DWIGHT WAY",
                 "MARTIN LUTHER KING JR WAY", "MARTIN LUTHER KING JR WAY"))
})

test_that("whole words only are replaced and NA stays NA", {
  # "AV" -> "AVE" must not touch the "AV" inside "AVALON"
  expect_equal(standardize_street(c("Avalon Avenue", NA)), c("AVALON AVE", NA))
})

# --- standardize_intersection -----------------------------------------------

test_that("street order and separator do not change the intersection key", {
  x <- c("Ashby Avenue & 7th Street", "7th St and Ashby Ave",
         "ASHBY AVE  &  7TH ST", "Ashby Ave / Seventh Street")
  expect_equal(unique(standardize_intersection(x)), "7TH ST & ASHBY AVE")
})

test_that("non-intersections and NA are handled", {
  expect_equal(standardize_intersection(c("2100 7th Street", NA)),
               c("2100 7TH ST", NA))
})

# --- clean_coordinates ------------------------------------------------------

test_that("points outside Berkeley become NA in both columns", {
  out <- clean_coordinates(lat = c(37.87, 0, 38.45, NA),
                           lon = c(-122.27, 0, -122.27, -122.27))
  expect_equal(out$lat, c(37.87, NA, NA, NA))
  expect_equal(out$lon, c(-122.27, NA, NA, NA))
})

test_that("character input is converted to numeric", {
  out <- clean_coordinates("37.866", "-122.294")
  expect_equal(out$lat, 37.866)
})
