# ---
# jupyter:
#   jupytext:
#     formats: R:percent
#     text_representation:
#       extension: .R
#       format_name: percent
#       format_version: '1.3'
#       jupytext_version: 1.19.5
#   kernelspec:
#     display_name: R
#     language: R
#     name: ir
# ---

# %%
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
