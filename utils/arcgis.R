# Functions for downloading BPD Transparency Hub data from ArcGIS Online.
#
# The Hub publishes each dataset in one of two ways:
#   1. as a CSV "item" (a file uploaded to ArcGIS Online), downloaded whole
#      with download_arcgis_item();
#   2. as a hosted feature layer (a database table behind a REST API), which
#      returns at most 1000 records per request, so download_arcgis_layer()
#      pages through it.


# arcgis_query_url
# Purpose: build the REST URL that requests one page of records from a layer.
# Inputs:
#   layer_url (character, length 1): layer URL ending in ".../FeatureServer/0"
#   offset    (integer, length 1):   number of records to skip
#   page_size (integer, length 1):   number of records to return (max 1000)
# Output: character, length 1, the query URL. Records are ordered by ObjectId
#   so that pages never overlap or skip records. Geometry, when the layer has
#   it, is returned as longitude/latitude (WGS 84, spatial reference 4326).
arcgis_query_url <- function(layer_url, offset, page_size = 1000) {
  paste0(
    layer_url, "/query?where=1%3D1&outFields=*",
    "&returnGeometry=true&outSR=4326&orderByFields=ObjectId",
    "&resultOffset=", format(offset, scientific = FALSE),
    "&resultRecordCount=", page_size,
    "&f=json"
  )
}


# esri_ms_to_utc
# Purpose: convert ArcGIS date values (milliseconds since 1970-01-01 UTC)
#   into readable ISO 8601 timestamps. They are labelled UTC ("Z") on purpose:
#   converting to Berkeley local time is a cleaning decision, not a download one.
# Inputs:
#   ms (numeric vector): milliseconds since the Unix epoch; NA allowed
# Output: character vector of the same length, e.g. "2024-03-05T17:30:00Z",
#   with NA where the input is NA.
esri_ms_to_utc <- function(ms) {
  out <- format(as.POSIXct(ms / 1000, origin = "1970-01-01", tz = "UTC"),
                "%Y-%m-%dT%H:%M:%SZ")
  out[is.na(ms)] <- NA_character_
  out
}


# features_to_df
# Purpose: turn one page of an ArcGIS query response into a data frame.
# Inputs:
#   page (list): parsed JSON from jsonlite::fromJSON() with a "features"
#     element; each feature has "attributes" and, for point layers, "geometry"
#   date_fields (character vector): names of esriFieldTypeDate fields to
#     convert with esri_ms_to_utc()
# Output: data frame with one row per feature and one column per attribute;
#   point layers get extra columns longitude and latitude. A page with no
#   features gives a data frame with 0 rows.
features_to_df <- function(page, date_fields = character(0)) {
  feats <- page$features
  if (is.null(feats) || length(feats) == 0 || NROW(feats) == 0) {
    return(data.frame())
  }
  df <- feats$attributes
  if (!is.null(feats$geometry)) {
    df$longitude <- feats$geometry$x
    df$latitude  <- feats$geometry$y
  }
  for (f in intersect(date_fields, names(df))) {
    df[[f]] <- esri_ms_to_utc(df[[f]])
  }
  df
}


# download_arcgis_layer
# Purpose: download every record of an ArcGIS feature layer and save it as CSV.
# Inputs:
#   layer_url (character, length 1): layer URL ending in ".../FeatureServer/0"
#   dest      (character, length 1): path of the CSV file to write
#   page_size (integer, length 1):   records per request (default 1000, the
#     server's maximum)
#   fetch (function): reads a URL and returns parsed JSON; defaults to
#     jsonlite::fromJSON. Tests pass a fake function so no network is needed.
# Output: invisibly, the data frame that was written to dest.
download_arcgis_layer <- function(layer_url, dest, page_size = 1000,
                                  fetch = jsonlite::fromJSON) {
  meta <- fetch(paste0(layer_url, "?f=json"))
  date_fields <- meta$fields$name[meta$fields$type == "esriFieldTypeDate"]

  pages <- list()
  offset <- 0
  repeat {
    page <- fetch(arcgis_query_url(layer_url, offset, page_size))
    if (!is.null(page$error)) {
      stop("ArcGIS returned an error: ", page$error$message, call. = FALSE)
    }
    df <- features_to_df(page, date_fields)
    if (nrow(df) == 0) break
    pages[[length(pages) + 1]] <- df
    offset <- offset + nrow(df)
    message("  ", offset, " records downloaded")
    if (!isTRUE(page$exceededTransferLimit)) break
  }

  out <- dplyr::bind_rows(pages)
  readr::write_csv(out, dest, na = "")
  invisible(out)
}


# download_arcgis_item
# Purpose: download a CSV file that was uploaded to ArcGIS Online as an item.
#   If the item turns out to be a zip archive, the CSV inside is extracted.
# Inputs:
#   item_id  (character, length 1): 32-character ArcGIS item ID
#   dest     (character, length 1): path of the CSV file to write
#   base_url (character, length 1): ArcGIS content URL; tests point this at
#     a local folder via "file://"
# Output: invisibly, dest. Stops with an error if the download is not a CSV.
download_arcgis_item <- function(item_id, dest,
                                 base_url = "https://www.arcgis.com/sharing/rest/content/items") {
  url <- paste0(base_url, "/", item_id, "/data")
  tmp <- tempfile()
  on.exit(unlink(tmp), add = TRUE)
  utils::download.file(url, tmp, mode = "wb", quiet = TRUE)

  first_bytes <- readBin(tmp, "raw", n = 2)
  if (identical(first_bytes, charToRaw("PK"))) {          # zip archive
    inside <- utils::unzip(tmp, list = TRUE)$Name
    csv <- inside[grepl("\\.csv$", inside, ignore.case = TRUE)]
    if (length(csv) != 1) stop("Expected one CSV inside the zip from ", url)
    exdir <- tempfile()
    utils::unzip(tmp, files = csv, exdir = exdir)
    file.copy(file.path(exdir, csv), dest, overwrite = TRUE)
    unlink(exdir, recursive = TRUE)
  } else {
    header <- readLines(tmp, n = 1, warn = FALSE)
    if (length(header) == 0 || !grepl(",", header) || grepl("^\\s*[<{]", header)) {
      stop("Download from ", url, " does not look like a CSV file.", call. = FALSE)
    }
    file.copy(tmp, dest, overwrite = TRUE)
  }
  invisible(dest)
}
