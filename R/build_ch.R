# build_ch.R
# Turn per-site detections into Cormack-Jolly-Seber capture histories.
#
# A capture history is a string of 0s and 1s, one character per detection
# occasion, in downstream order. "1011" means: released (occasion 1), missed
# at occasion 2, detected at occasions 3 and 4.

#' Default detection occasions, upstream to downstream
#'
#' Lower Granite (LWG) is occasion 1 and acts as the "release": we only keep
#' fish that were detected there, so every history starts with "1". This is
#' DART's "virtual release" idea and matches the reach the project is about
#' (Lower Granite to Bonneville).
#'
#' Ice Harbor (IHA) is left out by default, as in DART's standard group list,
#' because its juvenile detection is sparse in many years. TWX is the estuary
#' trawl below Bonneville: it exists so survival to Bonneville can be
#' separated from detection at Bonneville (the last occasion's phi and p
#' cannot be split).
#' @export
default_sites <- c("LWG", "LGS", "LMN", "MCN", "JDA", "BON", "TWX")

#' Build capture histories from DART detections
#'
#' @param obs Detections from read_dart_year(): one row per fish per project.
#' @param sites Character vector of project codes in downstream order. The
#'   first one is treated as the release.
#' @param stage Keep only detections DART classed as this life stage.
#'   Default "J" (juvenile), so adults returning years later are ignored.
#' @return A data frame with one row per fish: `ch` (the capture history
#'   string, the column name marked expects), `tag_id`, `release_date` (date
#'   first detected at the first site), `length_mm`, `release_site` and
#'   `sp_rrt`.
#' @export
build_ch <- function(obs, sites = default_sites, stage = "J") {
  # Keep juvenile detections at the sites we model. %in% is R's "isin".
  # The .data$ prefix says "this name is a column", which keeps R CMD check
  # quiet and avoids clashing with the function arguments of the same names.
  obs <- dplyr::filter(obs, .data$stage == !!stage, .data$project %in% sites)

  # One row per fish per site. DART's file is already first-detection-per-
  # site, but de-duplicating protects against overlapping exports.
  obs <- dplyr::distinct(obs, .data$tag_id, .data$project, .keep_all = TRUE)

  # Release group: fish seen at the first site.
  released <- dplyr::filter(obs, .data$project == sites[1])
  obs <- dplyr::filter(obs, .data$tag_id %in% released$tag_id)

  # Pivot to wide: one row per fish, one column per site, 1 if detected.
  # This is pandas' pivot_table(..., aggfunc="size") followed by fillna(0).
  wide <- obs |>
    dplyr::mutate(seen = 1L) |>
    dplyr::select("tag_id", "project", "seen") |>
    tidyr::pivot_wider(names_from = "project", values_from = "seen",
                       values_fill = 0L)

  # Make sure every site has a column (a site with zero detections would be
  # missing after the pivot) and put them in downstream order.
  for (s in setdiff(sites, names(wide))) wide[[s]] <- 0L
  det <- as.matrix(wide[, sites])

  # Paste each row's 0/1 values into one string. apply(..., 1, ...) runs a
  # function over rows (MARGIN = 1); columns would be MARGIN = 2.
  ch <- apply(det, 1, paste0, collapse = "")

  # Attach fish-level info from the release detection, used later for
  # grouping (rear type, release site) and covariates (date, size).
  info <- released |>
    dplyr::transmute(
      tag_id = .data$tag_id,
      release_date = as.Date(.data$obs_time),
      length_mm = .data$length_mm,
      release_site = .data$release_site,
      sp_rrt = .data$sp_rrt
    )

  out <- dplyr::left_join(
    data.frame(tag_id = wide$tag_id, ch = ch, stringsAsFactors = FALSE),
    info, by = "tag_id"
  )
  # marked wants a plain data.frame with a character `ch` column.
  as.data.frame(out)
}
