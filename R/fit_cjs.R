# fit_cjs.R
# Fit Cormack-Jolly-Seber models with the `marked` package and return tidy
# estimates.
#
# CJS in one line: a fish that is not detected at a dam is either dead or
# passed undetected. Detections further downstream tell us which, so the model
# can estimate survival (Phi) and detection probability (p) separately.

#' Fit a CJS model and return tidy Phi and p estimates
#'
#' marked's workflow is two steps:
#' 1. process.data() packages the capture histories and says which model
#'    (CJS) and which grouping variables to use.
#' 2. make.design.data() builds one row per parameter per occasion (and per
#'    group). The formulas below are evaluated against that design data, so
#'    `~time` means "a separate value for each occasion".
#' crm() then fits the model by maximum likelihood.
#'
#' @param ch Output of build_ch(): a data frame with a `ch` column.
#' @param sites The site codes used to build `ch`, in the same order. Used to
#'   label reaches, e.g. "LWG-LGS".
#' @param phi Formula for survival. Default `~time`: one survival per reach.
#' @param p Formula for detection. Default `~time`: one detection
#'   probability per site.
#' @param groups Optional name of a factor column in `ch` (e.g. "rear") to
#'   fit separate estimates per group. Use with formulas like `~time * rear`.
#' @return A tibble with one row per estimate: parameter ("Phi" or "p"),
#'   reach or site label, group (if any), estimate, se, lcl, ucl.
#' @export
fit_cjs <- function(ch, sites, phi = ~time, p = ~time, groups = NULL) {
  # marked looks for factor grouping columns; convert if needed.
  if (!is.null(groups)) ch[[groups]] <- factor(ch[[groups]])

  # Only keep the columns marked needs, so it doesn't try to treat other
  # columns (dates, tag ids) as covariates.
  dat <- ch[, c("ch", groups), drop = FALSE]

  # Censoring possibly-transported fish ("loss on capture"). marked's design
  # data has one row per fish per occasion, so we can fix that fish's
  # detection probability to 0 for every occasion after its removal. Its
  # history then contributes "survived and was seen up to occasion k" and
  # nothing after, which is exactly the likelihood for a removed fish.
  # (Fixing Phi to 0 instead crashes marked 1.2.8.)
  # This needs one design row per fish, so capture histories can't be
  # collapsed (accumulate = FALSE): slower, but fine for ~10k fish.
  removed <- if ("removed" %in% names(ch)) ch$removed else rep(0L, nrow(ch))
  censor <- any(removed > 0)
  accumulate <- !censor

  proc <- marked::process.data(dat, model = "CJS", groups = groups,
                               accumulate = accumulate)
  ddl <- marked::make.design.data(proc)

  if (censor) {
    # ddl$p$id is the row number of the fish in `dat`; occ is the occasion.
    k <- removed[ddl$p$id]
    ddl$p$fix <- ifelse(k > 0 & ddl$p$occ > k, 0, NA)
  }

  # hessian = TRUE asks marked to compute the variance-covariance matrix,
  # which is where the standard errors come from. BFGS converges more
  # reliably here than marked's default optimiser.
  fit <- marked::crm(
    proc, ddl,
    model.parameters = list(Phi = list(formula = phi), p = list(formula = p)),
    hessian = TRUE, accumulate = accumulate, method = "BFGS"
  )

  # Real-scale (probability) estimates with SEs and 95% CIs.
  reals <- stats::predict(fit, ddl = ddl, se = TRUE)

  tidy_part <- function(df, param) {
    # With censoring, predict() also returns the p = 0 values we fixed for
    # removed fish, as extra rows for the same occasion. They are not
    # estimates, so drop them: keep rows that aren't an exact fixed 0.
    if (censor) {
      fixed_zero <- df$estimate == 0 & df$se == 0
      df <- df[!fixed_zero, ]
    }
    # marked numbers occasions with `time`. For Phi, time t is the reach from
    # site t to site t+1; for p, time t is detection at site t (t >= 2).
    t <- as.integer(as.character(df$time))
    label <- if (param == "Phi") {
      paste(sites[t], sites[t + 1], sep = "-")
    } else {
      sites[t]
    }
    out <- data.frame(
      parameter = param,
      label = label,
      occasion = t,
      estimate = df$estimate,
      se = df$se,
      lcl = df$lcl,
      ucl = df$ucl,
      stringsAsFactors = FALSE
    )
    if (!is.null(groups)) out$group <- as.character(df[[groups]])
    out
  }

  res <- rbind(tidy_part(reals$Phi, "Phi"), tidy_part(reals$p, "p"))
  attr(res, "fit") <- fit  # keep the model object for AIC, diagnostics
  tibble::as_tibble(res)
}

#' Cumulative survival over several reaches, with a delta-method SE
#'
#' Lower Granite to Bonneville survival is the product of the reach survivals
#' LWG-LGS x LGS-LMN x ... x JDA-BON. The SE uses the delta method and
#' ignores covariance between reaches (a small, usually conservative
#' approximation; DART and NOAA report SEs the same way for products).
#'
#' @param est Output of fit_cjs().
#' @param from,to Site codes bounding the stretch.
#' @return A one-row data frame: estimate, se.
#' @export
cumulative_survival <- function(est, from = "LWG", to = "BON") {
  phi <- est[est$parameter == "Phi", ]
  start <- phi$occasion[startsWith(phi$label, paste0(from, "-"))]
  end <- phi$occasion[endsWith(phi$label, paste0("-", to))]
  keep <- phi[phi$occasion >= start & phi$occasion <= end, ]
  s <- prod(keep$estimate)
  # Delta method for a product: var(S) ~ S^2 * sum((se_i / phi_i)^2).
  se <- s * sqrt(sum((keep$se / keep$estimate)^2))
  data.frame(from = from, to = to, estimate = s, se = se)
}
