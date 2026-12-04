# Functions for cleaning the BPD stop, collision and calls-for-service data.
#
# The three datasets store time and place differently:
#   - collisions: UTC timestamps ending in "Z" (e.g. "2022-01-02T03:38:00Z");
#   - calls for service: timestamps with a UTC offset ("...04:40:16-08:00");
#   - stops: Berkeley local clock time with no zone ("10/01/2020 00:13").
# Street names are also written many ways ("7th St", "7th Street",
# "Seventh Street", "7TH ST"). These functions put everything on one clock
# (America/Los_Angeles) and one street-name spelling.

library(lubridate)
library(stringr)

BERKELEY_TZ <- "America/Los_Angeles"


# parse_bpd_datetime
# Purpose: parse BPD date-time strings and return them in Berkeley local time.
# Inputs:
#   x        (character vector): date-time strings; NA and "" allowed
#   orders   (character vector): lubridate orders describing the format,
#            e.g. "Ymd HMSz" for "2022-01-02T03:38:00Z" or
#            "2026-11-30 04:40:16-08:00", and "mdy HM" for "10/01/2020 00:13"
#   input_tz (character, length 1): time zone of strings that carry no zone
#            or offset. Use "UTC" for UTC strings and "America/Los_Angeles"
#            for local clock times. Ignored for strings with "Z" or an offset.
# Output: POSIXct vector of the same length in America/Los_Angeles, with NA
#   where a string is missing or cannot be parsed.
parse_bpd_datetime <- function(x, orders, input_tz = "UTC") {
  x[x == ""] <- NA_character_
  parsed <- parse_date_time(x, orders = orders, tz = input_tz, quiet = TRUE)
  with_tz(parsed, BERKELEY_TZ)
}
