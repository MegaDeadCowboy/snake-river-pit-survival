# read_dart.R
# Reading DART "Columbia Basin ESU/DPS PIT Tag Observation Detail" CSV exports.
#
# Why this file exists: DART's CSV is not a clean table. After the data rows it
# appends a "Notes:" block (column definitions and a citation). readr would try
# to parse those lines as data, so we cut the file at the "Notes:" line first.

#' Read one DART ESU observation-detail CSV
#'
#' Each row is one tagged fish's first detection at one dam (or the estuary
#' trawl) in the query's year. The query that produced the file is recorded in
#' data-raw/README.md.
#'
#' @param path Path to a CSV saved from DART's esu_detail query.
#' @return A tibble with one row per fish per site, snake_case column names,
#'   and parsed dates. Columns: year, tag_file, n_fish, tag_id, sp_rrt,
#'   length_mm, release_site, total_rkm, release_date, obs_site, obs_time,
#'   stage, travel_days, not_first, min_time, max_time, location_days.
#' @export
read_dart_obs <- function(path) {
  # readLines() gives a character vector, one element per line (like
  # Python's f.read().splitlines()).
  lines <- readLines(path, warn = FALSE)

  # Find where the notes start. which() returns the (1-based!) positions
  # where the condition is TRUE; [1] takes the first one.
  notes_at <- which(trimws(lines) == "Notes:")[1]

  # If there is a notes block, keep only the lines before it. is.na() is how
  # R says "no match was found" here (which() returned nothing, so [1] is NA).
  if (!is.na(notes_at)) lines <- lines[seq_len(notes_at - 1)]

  # Drop blank lines that sit between the data and the notes.
  lines <- lines[nzchar(trimws(lines))]

  # Parse the remaining text as CSV. I() tells readr "this is literal data,
  # not a file path". We give every column type explicitly so a surprise in
  # DART's format fails loudly instead of being silently guessed.
  raw <- readr::read_csv(
    I(paste(lines, collapse = "\n")),
    col_types = readr::cols(
      Year = readr::col_integer(),
      `Tag File` = readr::col_character(),
      NFish = readr::col_integer(),
      `Tag ID` = readr::col_character(),
      SpRRT = readr::col_character(),
      Length = readr::col_double(),
      `Release Site` = readr::col_character(),
      `Total RKM` = readr::col_character(),   # can be a range like "522-600"
      `Release Date` = readr::col_date(),
      `Obs Site` = readr::col_character(),
      `Obs Time` = readr::col_datetime(),
      Stage = readr::col_character(),
      `Travel Days` = readr::col_double(),
      NotFirst = readr::col_character(),
      `Min Time` = readr::col_datetime(),
      `Max Time` = readr::col_datetime(),
      `Location Days` = readr::col_double()
    ),
    progress = FALSE
  )

  # Rename to snake_case. dplyr::rename() takes new_name = old_name, the
  # opposite order from pandas' df.rename(columns={old: new}).
  out <- dplyr::rename(
    raw,
    year = Year, tag_file = `Tag File`, n_fish = NFish, tag_id = `Tag ID`,
    sp_rrt = SpRRT, length_mm = Length, release_site = `Release Site`,
    total_rkm = `Total RKM`, release_date = `Release Date`,
    obs_site = `Obs Site`, obs_time = `Obs Time`, stage = Stage,
    travel_days = `Travel Days`, not_first = NotFirst, min_time = `Min Time`,
    max_time = `Max Time`, location_days = `Location Days`
  )

  # DART pads the stage code ("J "); trim it so comparisons like
  # stage == "J" work.
  out$stage <- trimws(out$stage)
  out
}

#' Read every DART observation file for one year and rear type
#'
#' Files are named esu_<ESU>_<rear>_<year>_<project>.csv by
#' data-raw/pull_dart.R. The project code (LWG, LGS, ...) comes from the file
#' name, because DART's Obs Site column holds the individual detector
#' (e.g. B2J or BCC at Bonneville) and we want one code per dam.
#'
#' @param dir Folder holding the CSVs.
#' @param year Migration year, e.g. 2018.
#' @param rear "W" (wild) or "H" (hatchery).
#' @param esu DART ESU code. Default "SR_Ch1" (Snake River spring/summer
#'   Chinook).
#' @return One tibble of all detections, with a `project` column added.
#' @export
read_dart_year <- function(dir, year, rear, esu = "SR_Ch1") {
  pattern <- sprintf("^esu_%s_%s_%d_([A-Z]+)\\.csv$", esu, rear, year)
  files <- list.files(dir, pattern = pattern, full.names = TRUE)
  if (length(files) == 0) {
    stop("No DART files match ", pattern, " in ", dir)
  }

  # purrr::map() applies a function to each element and returns a list
  # (like a Python list comprehension). We then stack the list of tibbles
  # with bind_rows(), the equivalent of pd.concat().
  pieces <- purrr::map(files, function(f) {
    d <- read_dart_obs(f)
    # sub() with a capture group pulls "LWG" out of the file name.
    d$project <- sub(pattern, "\\1", basename(f))
    d
  })
  dplyr::bind_rows(pieces)
}
