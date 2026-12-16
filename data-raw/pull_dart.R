# pull_dart.R
# Download DART per-fish detections used to build capture histories.
#
# Source: Columbia River DART, "Columbia Basin ESU/DPS PIT Tag Observation
# Detail" (https://www.cbr.washington.edu/dart/query/esu_detail).
# One request returns every juvenile detection, in one detection year, of one
# ESU and rear type, at one dam. We loop over years x rear types x dams.
#
# Run from the project root:  Rscript data-raw/pull_dart.R
# Files land in data-raw/dart/ as esu_<ESU>_<rear>_<year>_<project>.csv.

base_url <- "https://www.cbr.washington.edu/dart/cs/php/rpt/esu_detail.php"

years    <- 2018:2019            # extend to 2008:2025 once the method is settled
rears    <- c("W", "H")          # wild, hatchery
esu      <- "SR_Ch1"             # Snake River spring/summer Chinook ESU
projects <- c("LWG", "LGS", "LMN", "IHA", "MCN", "JDA", "BON", "TWX")

out_dir <- file.path("data-raw", "dart")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

for (yr in years) for (rt in rears) for (pj in projects) {
  dest <- file.path(out_dir, sprintf("esu_%s_%s_%d_%s.csv", esu, rt, yr, pj))
  if (file.exists(dest)) next   # don't re-download; delete a file to refresh it

  # The exact query parameters. Keep these in step with data-raw/README.md.
  query <- list(
    outputFormat = "csv",
    year = yr,
    proj = pj,
    esu_type = esu,
    stage = "J",           # juvenile detections only
    span = "no",           # within one calendar year
    startdate = "1/1",
    enddate = "12/31",
    rear_type = rt
  )
  url <- paste0(base_url, "?",
                paste(names(query), utils::URLencode(as.character(query),
                                                     reserved = TRUE),
                      sep = "=", collapse = "&"))
  message("Downloading ", basename(dest))
  utils::download.file(url, dest, quiet = TRUE, mode = "wb")
  Sys.sleep(2)  # be polite to DART's server
}
