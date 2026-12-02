# Download the raw BPD datasets into data/raw/.
#
# Run from the repository root:   make data
#                         (or)    Rscript utils/download_data.R
#
# Sources are on the BPD Transparency Hub
# (https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/), which is
# hosted on ArcGIS Online. Item IDs and layer URLs below were looked up with
# the ArcGIS search API (owner: gis_apiservice_pd) on 2026-12-02.
#
# Every run downloads fresh copies (the Hub updates continuously) and appends
# one line per file to data/raw/download_log.csv, so we know which version of
# the data each analysis used.

if (!file.exists(file.path("utils", "arcgis.R"))) {
  stop("Run this script from the repository root (where the Makefile is).")
}
source(file.path("utils", "arcgis.R"))

raw_dir <- file.path("data", "raw")
dir.create(raw_dir, showWarnings = FALSE, recursive = TRUE)

layer_base <- "https://services7.arcgis.com/vIHhVXjE1ToSg0Fz/arcgis/rest/services"

datasets <- list(
  list(file   = "stops_2020-10_to_2023-12.csv",
       title  = "Berkeley PD - Stop Data (October 1, 2020 - December 31, 2023)",
       item   = "35cc0ccb17ba400b93cba5db5a37b140"),
  list(file   = "stops_2024_to_current.csv",
       title  = "Berkeley PD Stop Data (2024 - Current)",
       item   = "078f7d987228453ca30cf7a99311d8de"),
  list(file   = "calls_for_service_2019_to_current.csv",
       title  = "Berkeley PD Calls for Service (2019 - Current)",
       item   = "272dfb0d5c5144679368fb2f97422a35",
       # Same data as a feature layer; used only if the CSV item fails.
       layer  = file.path(layer_base, "callsforservice_csv/FeatureServer/0")),
  list(file   = "collisions_2011_to_current.csv",
       title  = "Collision Data (2011 to Current)",
       layer  = file.path(layer_base, "Collision_Data_(2011_to_Current)/FeatureServer/0"))
)

log_file <- file.path(raw_dir, "download_log.csv")

for (d in datasets) {
  dest <- file.path(raw_dir, d$file)
  message("\n==> ", d$title)

  source_used <- NULL
  if (!is.null(d$item)) {
    ok <- tryCatch({
      download_arcgis_item(d$item, dest)
      TRUE
    }, error = function(e) {
      message("  CSV item download failed: ", conditionMessage(e))
      FALSE
    })
    if (ok) source_used <- paste0("item ", d$item)
  }
  if (is.null(source_used) && !is.null(d$layer)) {
    message("  Downloading from the feature layer (1000 records per request)...")
    download_arcgis_layer(d$layer, dest)
    source_used <- d$layer
  }
  if (is.null(source_used)) stop("Could not download ", d$title)

  n_rows <- nrow(readr::read_csv(dest, show_col_types = FALSE, progress = FALSE))
  size_mb <- file.size(dest) / 1024^2
  message(sprintf("  saved %s: %s rows, %.1f MB", dest,
                  format(n_rows, big.mark = ","), size_mb))
  if (size_mb > 50) {
    message("  NOTE: over 50 MB. GitHub warns above 50 MB and rejects files ",
            "above 100 MB; consider committing only a processed subset.")
  }

  entry <- data.frame(file = d$file, title = d$title, source = source_used,
                      downloaded_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
                      rows = n_rows, size_mb = round(size_mb, 1))
  readr::write_csv(entry, log_file, append = file.exists(log_file))
}

message("\nDone. Download log: ", log_file)
