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


# add_time_features
# Purpose: add the calendar and clock columns the analyses group by.
# Inputs:
#   df  (data frame): table with a date-time column
#   col (character, length 1): name of a POSIXct column in Berkeley local
#       time, e.g. the output of parse_bpd_datetime()
# Output: df with six extra columns:
#   date    (Date): local calendar date
#   year    (integer)
#   month   (integer, 1-12)
#   hour    (integer, 0-23): local clock hour
#   weekday (ordered factor, Mon < Tue < ... < Sun)
#   weekend (logical): TRUE on Saturday and Sunday
add_time_features <- function(df, col) {
  t <- with_tz(df[[col]], BERKELEY_TZ)
  df$date    <- as_date(t)   # as_date keeps the local zone; as.Date() would use UTC
  df$year    <- as.integer(year(t))
  df$month   <- as.integer(month(t))
  df$hour    <- as.integer(hour(t))
  df$weekday <- wday(t, label = TRUE, abbr = TRUE, week_start = 1,
                     locale = "C")
  df$weekend <- df$weekday %in% c("Sat", "Sun")
  df
}


# standardize_street
# Purpose: write one street name the same way across datasets, so that
#   "7th Street", "7th St.", "Seventh Street" and "7TH ST" all become "7TH ST".
# Inputs:
#   x (character vector): street names, with or without a house number
# Output: character vector of the same length: upper case, no periods,
#   single spaces, numbered streets as digits ("7TH"), street types
#   abbreviated (ST, AVE, BLVD, DR, RD, PL, CT, LN, TER, CIR) and
#   Martin Luther King Jr Way written "MARTIN LUTHER KING JR WAY". NA stays NA.
standardize_street <- function(x) {
  x <- toupper(x)
  x <- str_replace_all(x, "\\.", "")
  x <- str_squish(x)
  ordinals <- c(FIRST = "1ST", SECOND = "2ND", THIRD = "3RD", FOURTH = "4TH",
                FIFTH = "5TH", SIXTH = "6TH", SEVENTH = "7TH", EIGHTH = "8TH",
                NINTH = "9TH", TENTH = "10TH")
  types <- c(STREET = "ST", AVENUE = "AVE", AV = "AVE", BOULEVARD = "BLVD",
             DRIVE = "DR", ROAD = "RD", PLACE = "PL", COURT = "CT",
             LANE = "LN", TERRACE = "TER", CIRCLE = "CIR", WY = "WAY")
  for (w in names(ordinals)) x <- str_replace_all(x, paste0("\\b", w, "\\b"), ordinals[[w]])
  for (w in names(types))    x <- str_replace_all(x, paste0("\\b", w, "\\b"), types[[w]])
  x <- str_replace_all(x, "\\b(MLK|MARTIN LUTHER KING)( JR)?( WAY)?\\b",
                       "MARTIN LUTHER KING JR WAY")
  x
}


# standardize_intersection
# Purpose: give each intersection a single key, whatever the separator or
#   street order, so "Ashby Avenue & 7th Street", "7th St and Ashby Ave" and
#   "ASHBY AVE  &  7TH ST" all become "7TH ST & ASHBY AVE".
# Inputs:
#   x (character vector): locations; intersections separated by "&", "/",
#     " and " or " at "
# Output: character vector of the same length. Intersections are returned
#   as their standardized street names sorted alphabetically and joined by
#   " & ". Strings that are not intersections are returned as
#   standardize_street(x). NA stays NA.
standardize_intersection <- function(x) {
  # Work on the distinct values only: the calls data repeat each address
  # thousands of times, and the string work is slow per element.
  ux <- unique(x)
  parts <- str_split(ux, regex("\\s*(&|/|\\bAND\\b|\\bAT\\b)\\s*", ignore_case = TRUE))
  ids <- rep(seq_along(parts), lengths(parts))
  streets <- standardize_street(unlist(parts))
  keys <- vapply(split(streets, factor(ids, levels = seq_along(parts))), function(p) {
    if (length(p) == 1 && is.na(p)) return(NA_character_)
    paste(sort(unique(p[p != ""])), collapse = " & ")
  }, character(1), USE.NAMES = FALSE)
  keys[match(x, ux)]
}


# clean_coordinates
# Purpose: blank out coordinates that cannot be in Berkeley (e.g. 0, 0 or
#   points in other cities), so they are not plotted or counted by location.
# Inputs:
#   lat (numeric vector): latitude in degrees
#   lon (numeric vector): longitude in degrees, same length as lat
#   box (numeric, length 4): c(lat_min, lat_max, lon_min, lon_max); the
#       default is a box around the City of Berkeley with a small margin
# Output: data frame with columns lat and lon (numeric), with both set to NA
#   for points outside the box or with either value missing.
clean_coordinates <- function(lat, lon, box = c(37.84, 37.91, -122.33, -122.22)) {
  lat <- suppressWarnings(as.numeric(lat))
  lon <- suppressWarnings(as.numeric(lon))
  ok <- !is.na(lat) & !is.na(lon) &
    lat >= box[1] & lat <= box[2] & lon >= box[3] & lon <= box[4]
  data.frame(lat = ifelse(ok, lat, NA_real_), lon = ifelse(ok, lon, NA_real_))
}
