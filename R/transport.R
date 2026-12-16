# transport.R
# Daily juvenile transport (barging and trucking) at the collector dams.
#
# Why this matters: at Lower Granite, Little Goose and Lower Monumental (and
# McNary until 2012), fish collected in the juvenile bypass on a transport day
# can be loaded on a barge or truck and released below Bonneville. A barged
# fish never shows up at the downstream dams, so a CJS model that doesn't
# know about it counts it as dead, and in-river survival comes out too low.
#
# DART's per-fish export has no transport flag, but DART does publish daily
# counts of fish transported and bypassed (returned to the river) at each
# dam. We use them to find the days on which a fish detected in the bypass
# could have been transported.

#' Read DART's daily transport counts
#'
#' @param path CSV saved from DART's transport query with
#'   outputFormat = "csvSingle" (one value per row). See data-raw/README.md.
#' @return A tibble: year, date, project (LWG, LGS, LMN, MCN), transported,
#'   bypassed (fish per day; NA where DART has no value).
#' @export
read_dart_transport <- function(path) {
  # The file starts with a blank line; skip_empty_rows handles it.
  raw <- readr::read_csv(
    path,
    col_types = readr::cols(.default = readr::col_character()),
    skip_empty_rows = TRUE,
    progress = FALSE
  )

  raw |>
    dplyr::filter(.data$datatype %in% c("Transported", "Bypassed")) |>
    dplyr::mutate(
      # "4-24" plus year -> a Date. as.Date() parses "%Y-%m-%d".
      date = as.Date(paste(.data$year, .data$`mm-dd`, sep = "-")),
      year = as.integer(.data$year),
      # "NA" strings become real NA with suppressWarnings(as.numeric()).
      value = suppressWarnings(as.numeric(.data$value))
    ) |>
    dplyr::select("year", "date", project = "location", "datatype", "value") |>
    # One row per dam per day, with Transported and Bypassed side by side.
    tidyr::pivot_wider(names_from = "datatype", values_from = "value") |>
    dplyr::rename(transported = "Transported", bypassed = "Bypassed")
}

#' Days on which a bypassed fish may have been transported, by dam
#'
#' Two kinds of day count:
#' 1. Every day of the main transport season: from the first day more fish
#'    were transported than bypassed, to the last day anything was
#'    transported. Once the season starts, fish are held in raceways and
#'    barges often leave every other day, so a day with zero transported
#'    still sends that day's fish to the next barge. (Checked on 2019: fish
#'    detected at Lower Granite on "zero-transport" days in May were seen
#'    downstream as rarely as fish on barge days, about 25% versus 70%
#'    before the season.)
#' 2. Any earlier day with fish transported (DART shows occasional early
#'    trips, e.g. weekly in April 2019).
#'
#' A fish detected in a dam's bypass on one of these days may have been
#' barged, so we treat it as removed (censored). Censoring a fish that was
#' in fact returned to the river only throws away some information; it does
#' not bias survival, because whether a fish is censored depends on the day
#' it passed, not on whether it later survives.
#'
#' @param transport Output of read_dart_transport().
#' @return A tibble of project and date pairs, one per such day.
#' @export
transport_days <- function(transport) {
  tr <- dplyr::mutate(
    transport,
    transported = dplyr::coalesce(.data$transported, 0),
    bypassed = dplyr::coalesce(.data$bypassed, 0)
  )

  # Season start: the first day from which, over the next 7 days, more fish
  # were transported than bypassed. A 7-day window stops one early trip
  # (e.g. 4 April 2019: 10,720 transported vs 6,577 bypassed, then nothing
  # for a week) from being read as the start of the season.
  # forward_sum(x)[i] = x[i] + ... + x[i + 6]. stats::filter() with sides = 1
  # sums backwards, so we reverse, filter, and reverse back.
  forward_sum <- function(x, k = 7) {
    rev(as.numeric(stats::filter(rev(x), rep(1, k), sides = 1)))
  }

  seasons <- tr |>
    dplyr::arrange(.data$project, .data$date) |>
    dplyr::group_by(.data$project, .data$year) |>
    dplyr::mutate(
      fwd_t = forward_sum(.data$transported),
      fwd_b = forward_sum(.data$bypassed),
      starts = !is.na(.data$fwd_t) & .data$fwd_t > .data$fwd_b &
        .data$transported > 0
    ) |>
    # Years with no season (e.g. McNary after 2012) are dropped here, so
    # min()/max() below never see an empty selection.
    dplyr::filter(any(.data$starts)) |>
    dplyr::summarise(
      start = min(.data$date[.data$starts]),
      end = max(.data$date[.data$transported > 0]),
      .groups = "drop"
    )

  in_season <- tr |>
    dplyr::inner_join(seasons, by = c("project", "year")) |>
    dplyr::filter(.data$date >= .data$start, .data$date <= .data$end)

  any_trip <- dplyr::filter(tr, .data$transported > 0)

  dplyr::bind_rows(in_season, any_trip) |>
    dplyr::distinct(.data$project, .data$date)
}
