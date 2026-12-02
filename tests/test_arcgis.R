# Tests for utils/arcgis.R. They run offline: the ArcGIS API is replaced by
# a fake fetch() function, and the item download reads a local file.

source(file.path("..", "utils", "arcgis.R"))

# --- helpers: a fake point layer with 3 records, served 2 per page ---------

fake_meta <- '{"fields": [
  {"name": "ObjectId", "type": "esriFieldTypeOID"},
  {"name": "DateTime", "type": "esriFieldTypeDate"},
  {"name": "PCF_Category", "type": "esriFieldTypeString"}]}'

fake_page <- function(ids, more) {
  feats <- vapply(ids, function(i) sprintf(
    '{"attributes": {"ObjectId": %d, "DateTime": %s, "PCF_Category": "Speeding"},
      "geometry": {"x": -122.27, "y": 37.87}}',
    i, if (i == 3) "null" else "1704067200000"), character(1))
  sprintf('{"features": [%s], "exceededTransferLimit": %s}',
          paste(feats, collapse = ","), tolower(more))
}

fake_fetch <- function(url) {
  if (grepl("\\?f=json$", url)) return(jsonlite::fromJSON(fake_meta))
  offset <- as.integer(sub(".*resultOffset=([0-9]+).*", "\\1", url))
  json <- switch(as.character(offset),
                 "0" = fake_page(1:2, TRUE),
                 "2" = fake_page(3, FALSE),
                 '{"features": []}')
  jsonlite::fromJSON(json)
}

# --- arcgis_query_url ------------------------------------------------------

test_that("arcgis_query_url pages by offset and asks for lon/lat JSON", {
  url <- arcgis_query_url("https://x/FeatureServer/0", offset = 2000, page_size = 1000)
  expect_match(url, "^https://x/FeatureServer/0/query\\?")
  expect_match(url, "resultOffset=2000&")
  expect_match(url, "resultRecordCount=1000&")
  expect_match(url, "orderByFields=ObjectId")
  expect_match(url, "outSR=4326")
  expect_match(url, "f=json$")
})

test_that("arcgis_query_url does not write large offsets in scientific notation", {
  expect_match(arcgis_query_url("u", offset = 1e5), "resultOffset=100000&")
})

# --- esri_ms_to_utc --------------------------------------------------------

test_that("esri_ms_to_utc converts epoch milliseconds to UTC ISO strings", {
  expect_equal(esri_ms_to_utc(c(0, 1704067200000, NA)),
               c("1970-01-01T00:00:00Z", "2024-01-01T00:00:00Z", NA))
})

# --- features_to_df --------------------------------------------------------

test_that("features_to_df returns attributes plus longitude/latitude", {
  page <- jsonlite::fromJSON(fake_page(1:2, FALSE))
  df <- features_to_df(page, date_fields = "DateTime")
  expect_equal(nrow(df), 2)
  expect_true(all(c("ObjectId", "DateTime", "PCF_Category",
                    "longitude", "latitude") %in% names(df)))
  expect_equal(df$DateTime[1], "2024-01-01T00:00:00Z")
  expect_equal(df$latitude, c(37.87, 37.87))
})

test_that("features_to_df gives 0 rows for an empty page", {
  expect_equal(nrow(features_to_df(jsonlite::fromJSON('{"features": []}'))), 0)
})

# --- download_arcgis_layer -------------------------------------------------

test_that("download_arcgis_layer follows pages until the last one", {
  dest <- tempfile(fileext = ".csv")
  out <- suppressMessages(
    download_arcgis_layer("https://x/FeatureServer/0", dest,
                          page_size = 2, fetch = fake_fetch))
  expect_equal(out$ObjectId, 1:3)
  expect_true(is.na(out$DateTime[3]))
  written <- readr::read_csv(dest, show_col_types = FALSE)
  expect_equal(nrow(written), 3)
  expect_equal(written$longitude, rep(-122.27, 3))
})

test_that("download_arcgis_layer stops on an ArcGIS error response", {
  err_fetch <- function(url) {
    if (grepl("\\?f=json$", url)) return(jsonlite::fromJSON(fake_meta))
    jsonlite::fromJSON('{"error": {"code": 400, "message": "Invalid query"}}')
  }
  expect_error(download_arcgis_layer("u", tempfile(), fetch = err_fetch),
               "Invalid query")
})

# --- download_arcgis_item --------------------------------------------------

make_item <- function(contents, zip = FALSE) {
  base <- tempfile()
  dir.create(file.path(base, "abc123"), recursive = TRUE)
  target <- file.path(base, "abc123", "data")
  if (zip) {
    csv <- file.path(tempfile(), "stops.csv")
    dir.create(dirname(csv))
    writeLines(contents, csv)
    # -j stores the file without its folder path
    utils::zip(paste0(target, ".zip"), csv, flags = "-qj",
               zip = Sys.which("zip"))
    file.rename(paste0(target, ".zip"), target)
  } else {
    writeLines(contents, target)
  }
  paste0("file://", base)
}

test_that("download_arcgis_item saves a plain CSV item", {
  base <- make_item(c("LEA_RecordID,TypeOfStop", "1,Vehicle"))
  dest <- tempfile(fileext = ".csv")
  download_arcgis_item("abc123", dest, base_url = base)
  expect_equal(readLines(dest)[1], "LEA_RecordID,TypeOfStop")
})

test_that("download_arcgis_item extracts the CSV from a zipped item", {
  skip_if(Sys.which("zip") == "", "zip utility not available")
  base <- make_item(c("LEA_RecordID,TypeOfStop", "1,Vehicle"), zip = TRUE)
  dest <- tempfile(fileext = ".csv")
  download_arcgis_item("abc123", dest, base_url = base)
  expect_equal(readLines(dest)[2], "1,Vehicle")
})

test_that("download_arcgis_item rejects a download that is not a CSV", {
  base <- make_item('{"error": {"code": 403, "message": "Not authorized"}}')
  expect_error(download_arcgis_item("abc123", tempfile(), base_url = base),
               "does not look like a CSV")
})
