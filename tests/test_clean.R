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
