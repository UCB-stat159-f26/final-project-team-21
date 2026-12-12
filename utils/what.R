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

# what_timing_gap
# Purpose: Measure how much of a section's distribution would have to shift
#   between hours to align the stop and collision profiles.
# Inputs: stop_share and crash_share (numeric matrices of proportions with
#   matching rows and columns in the same order).
# Output: Named numeric vector of distances in percentage points, one per
#   section. Missing shares give an NA distance.
what_timing_gap <- function(stop_share, crash_share) {
  stopifnot(identical(dim(stop_share), dim(crash_share)),
            identical(dimnames(stop_share), dimnames(crash_share)))
  50 * rowSums(abs(stop_share - crash_share))
}

# what_severity_by_hour
# Purpose: Count and summarize fatal or serious-injury collisions by hour.
# Inputs: collisions (data frame with integer year, integer hour, and logical
#   severe), hours (integer vector of local hours), first_year (integer).
# Output: Data frame with one row per requested hour and columns hour,
#   severe_crashes, crashes_with_known_severity, and severe_percent.
#   Unknown severity is excluded. Percentages with no known records are NA.
what_severity_by_hour <- function(collisions, hours = 1:23, first_year = 2023L) {
  stopifnot(all(c("year", "hour", "severe") %in% names(collisions)))
  keep <- which(collisions$year >= first_year &
                  collisions$hour %in% hours & !is.na(collisions$severe))
  hour_index <- match(collisions$hour[keep], hours)
  known <- tabulate(hour_index, nbins = length(hours))
  severe <- tabulate(hour_index[collisions$severe[keep]], nbins = length(hours))
  denominator <- replace(known, known == 0, NA_integer_)
  data.frame(hour = hours, severe_crashes = severe,
             crashes_with_known_severity = known,
             severe_percent = 100 * severe / denominator)
}