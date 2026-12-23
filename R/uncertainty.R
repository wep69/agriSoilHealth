.sh_check_B <- function(B, minimum = 20L) {
  if (!is.numeric(B) || length(B) != 1L || is.na(B) || !is.finite(B) || B < minimum || B %% 1 != 0) {
    stop(sprintf("`B` must be one integer of at least %d.", minimum), call. = FALSE)
  }
  as.integer(B)
}

.sh_check_conf <- function(conf) {
  if (!is.numeric(conf) || length(conf) != 1L || is.na(conf) || !is.finite(conf) || conf <= 0 || conf >= 1) {
    stop("`conf` must be one number in (0, 1).", call. = FALSE)
  }
  as.numeric(conf)
}

.sh_check_seed <- function(seed) {
  if (!is.numeric(seed) || length(seed) != 1L || is.na(seed) || !is.finite(seed) || seed < 0 || seed > .Machine$integer.max || seed %% 1 != 0) {
    stop("`seed` must be one finite non-negative integer.", call. = FALSE)
  }
  as.integer(seed)
}

.sh_rng_preserve <- function(seed, fun) {
  seed <- .sh_check_seed(seed)
  had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = .GlobalEnv, inherits = FALSE) else NULL
  on.exit({
    if (had_seed) assign(".Random.seed", old_seed, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  set.seed(seed)
  fun()
}

.sh_uncertainty_input <- function(x, value_col = NULL, unit_col = NULL) {
  level <- "data"
  if (.sh_is_index(x)) {
    d <- x@index
    if (is.null(value_col)) value_col <- "soil_health_index"
    level <- "index"
  } else if (.sh_is_functions(x)) {
    d <- x@scores
    if (is.null(value_col)) value_col <- "function_score"
    level <- "function"
  } else if (.sh_is_scores(x)) {
    d <- x@scores
    if (is.null(value_col)) value_col <- "score"
    level <- "indicator"
  } else if (is.data.frame(x)) {
    d <- x
    if (is.null(value_col)) stop("`value_col` is required for a data-frame input.", call. = FALSE)
  } else {
    stop("`x` must be a SoilHealthScores, SoilHealthFunctions, SoilHealthIndex, or data-frame object.", call. = FALSE)
  }
  if (is.null(unit_col)) stop("`unit_col` must be declared explicitly as the independent resampling unit.", call. = FALSE)
  .sh_assert_columns(d, c(value_col, unit_col), "uncertainty columns")
  if (!is.numeric(d[[value_col]])) stop("The uncertainty response must be numeric.", call. = FALSE)
  list(data = d, value_col = value_col, unit_col = unit_col, level = level)
}

.sh_unit_frame <- function(d, unit_col, strata = NULL) {
  strata <- unique(as.character(strata))
  if (length(strata)) .sh_assert_columns(d, strata, "bootstrap strata")
  .sh_assert_columns(d, unit_col, "bootstrap unit")
  u <- as.character(d[[unit_col]])
  if (any(is.na(u) | !nzchar(u))) stop("Bootstrap unit identifiers cannot be missing or empty.", call. = FALSE)
  cols <- c(unit_col, strata)
  units <- unique(d[cols])
  if (length(strata)) {
    bad_strata <- vapply(strata, function(z) any(is.na(units[[z]]) | !nzchar(trimws(as.character(units[[z]])))), logical(1))
    if (any(bad_strata)) stop("Bootstrap strata cannot contain missing or empty values.", call. = FALSE)
  }
  if (length(strata) && anyDuplicated(as.character(units[[unit_col]]))) {
    stop("Each bootstrap unit must belong to exactly one stratum.", call. = FALSE)
  }
  units[[unit_col]] <- as.character(units[[unit_col]])
  units
}

.sh_warn_singleton_strata <- function(d, unit_col, strata) {
  strata <- unique(as.character(strata))
  if (!length(strata)) return(invisible(FALSE))
  units <- .sh_unit_frame(d, unit_col, strata)
  sizes <- table(.sh_safe_key(units, strata))
  if (any(sizes == 1L)) {
    warning(sprintf("%d resampling stratum/strata contain a single unit; that unit is retained in every replicate and contributes no resampling variability. Interpret intervals for those strata with caution.",
                    sum(sizes == 1L)), call. = FALSE)
    return(invisible(TRUE))
  }
  invisible(FALSE)
}

.sh_check_delta <- function(delta) {
  if (!is.numeric(delta) || length(delta) != 1L || is.na(delta) || !is.finite(delta) || delta < 0) {
    stop("`delta` must be one finite non-negative number (the practical-difference threshold, in response units).", call. = FALSE)
  }
  as.numeric(delta)
}

# Aggregate rows to one value per experimental unit (and summary group):
# the within-unit mean of finite rows. Subsamples therefore never outweigh
# units with fewer rows; the estimand is a mean over units.
.sh_unit_aggregate <- function(d, value_col, unit_col, group = NULL, strata = NULL, na_rm = TRUE) {
  group <- unique(as.character(group)); strata <- unique(as.character(strata))
  vals <- d[[value_col]]
  if (any(is.infinite(vals))) stop("Uncertainty responses cannot be infinite; correct or remove non-finite values before resampling.", call. = FALSE)
  if (!any(is.finite(vals))) stop("No finite uncertainty responses are available; every value is missing.", call. = FALSE)
  key_cols <- unique(c(unit_col, group))
  spl <- .sh_split_rows(d, key_cols)
  rows <- lapply(spl, function(ii) {
    z <- vals[ii]
    finite <- z[is.finite(z)]
    base <- d[ii[1L], unique(c(unit_col, group, strata)), drop = FALSE]
    base[[value_col]] <- if (!length(finite) || (!isTRUE(na_rm) && anyNA(z))) NA_real_ else mean(finite)
    base$.sh_n_rows <- length(ii)
    base$.sh_n_finite_rows <- length(finite)
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out
}

# Guardrails shared by bootstrap/rank/superiority on unit-level data.
# Returns a data frame with one row per group: n_units and status.
.sh_guard_group_units <- function(agg, value_col, group = NULL, context = "bootstrap") {
  group <- unique(as.character(group))
  spl <- if (length(group)) .sh_split_rows(agg, group) else list(all = seq_len(nrow(agg)))
  rows <- lapply(spl, function(ii) {
    z <- agg[[value_col]][ii]; z <- z[is.finite(z)]
    base <- if (length(group)) agg[ii[1L], group, drop = FALSE] else data.frame(.all = "all", stringsAsFactors = FALSE)
    base$n_units <- length(z)
    base$status <- if (length(z) >= 2L && stats::sd(z) == 0) "constant_values" else "ok"
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  if (any(out$n_units < 2L)) {
    stop(sprintf("At least two experimental units with finite values are required per group for %s intervals/probabilities; %d group(s) have fewer. A single unit cannot support an uncertainty statement.",
                 context, sum(out$n_units < 2L)), call. = FALSE)
  }
  if (any(out$status == "constant_values")) {
    warning("At least one group has constant unit-level values; its bootstrap interval is degenerate (zero width) and is flagged with status = \"constant_values\", not evidence of certainty.", call. = FALSE)
  }
  out
}

.sh_resample_plan <- function(d, unit_col, strata = NULL, clone_cols = NULL) {
  units <- .sh_unit_frame(d, unit_col, strata)
  strata <- unique(as.character(strata))
  clone_cols <- unique(c(unit_col, as.character(clone_cols)))
  clone_cols <- clone_cols[nzchar(clone_cols)]
  .sh_assert_columns(d, clone_cols, "bootstrap clone columns")
  groups <- if (!length(strata)) list(all = seq_len(nrow(units))) else .sh_split_rows(units, strata)
  unit_ids <- as.character(units[[unit_col]])
  rows_by_unit <- split(seq_len(nrow(d)), factor(as.character(d[[unit_col]]), levels = unit_ids))
  list(units = units, unit_ids = unit_ids, groups = groups,
       rows_by_unit = rows_by_unit, clone_cols = clone_cols)
}

.sh_resample_units <- function(d, unit_col, strata = NULL, clone_cols = NULL, replicate = 1L, plan = NULL) {
  if (is.null(plan)) plan <- .sh_resample_plan(d, unit_col, strata, clone_cols)
  chosen <- unlist(lapply(plan$groups, .sh_sample_indices), use.names = FALSE)
  lens <- lengths(plan$rows_by_unit[chosen])
  row_idx <- unlist(plan$rows_by_unit[chosen], use.names = FALSE)
  copy_id <- rep(seq_along(chosen), lens)
  out <- d[row_idx, , drop = FALSE]
  suffix <- paste0("__b", replicate, "_", copy_id)
  for (nm in plan$clone_cols) {
    v <- as.character(out[[nm]])
    out[[nm]] <- ifelse(is.na(v), NA_character_, paste0(v, suffix))
  }
  out$.bootstrap_original_unit <- rep(plan$unit_ids[chosen], lens)
  out$.bootstrap_copy <- copy_id
  rownames(out) <- NULL
  out
}

.sh_group_stat <- function(d, value_col, group = NULL, statistic = c("mean", "median"), na_rm = TRUE) {
  statistic <- match.arg(statistic)
  group <- unique(as.character(group))
  if (length(group)) {
    .sh_assert_columns(d, group, "summary groups")
    bad_group <- vapply(group, function(z) any(is.na(d[[z]]) | !nzchar(trimws(as.character(d[[z]])))), logical(1))
    if (any(bad_group)) stop("Summary grouping columns cannot contain missing or empty values.", call. = FALSE)
  }
  spl <- if (length(group)) .sh_split_rows(d, group) else list(all = seq_len(nrow(d)))
  rows <- lapply(spl, function(ii) {
    z <- d[[value_col]][ii]
    zf <- z[is.finite(z)]
    val <- if (!length(zf) || (!isTRUE(na_rm) && anyNA(z))) NA_real_
           else if (statistic == "mean") mean(zf) else stats::median(zf)
    base <- if (length(group)) d[ii[1], group, drop = FALSE] else data.frame(.all = "all", stringsAsFactors = FALSE)
    base$estimate <- val
    base$n_units <- length(zf)
    base$n_observations <- if (".sh_n_finite_rows" %in% names(d)) sum(d$.sh_n_finite_rows[ii]) else length(zf)
    base$se <- if (statistic == "mean" && length(zf) > 1L) stats::sd(zf) / sqrt(length(zf)) else NA_real_
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  if (!length(group)) out$.all <- NULL
  out
}

.sh_bca_interval <- function(observed, vals, jack, conf) {
  alpha <- (1 - conf) / 2
  prop <- mean(vals < observed)
  if (!is.finite(prop) || prop <= 0 || prop >= 1 || length(jack) < 3L || any(!is.finite(jack))) return(NULL)
  z0 <- stats::qnorm(prop)
  jm <- mean(jack)
  denom <- sum((jm - jack)^2)
  if (!is.finite(denom) || denom <= 0) return(NULL)
  acc <- sum((jm - jack)^3) / (6 * denom^1.5)
  if (!is.finite(acc)) return(NULL)
  za <- stats::qnorm(c(alpha, 1 - alpha))
  adj <- stats::pnorm(z0 + (z0 + za) / (1 - acc * (z0 + za)))
  if (any(!is.finite(adj)) || any(adj <= 0 | adj >= 1)) return(NULL)
  stats::quantile(vals, probs = adj, names = FALSE, type = 7)
}

# Monte Carlo standard error of a bootstrap probability. When every
# replicate agrees (p = 0 or p = 1) the plug-in standard error is zero,
# which would falsely claim no Monte Carlo error; report instead the
# conventional upper-bound floor 1/B, flagged through the companion
# `*_mc_se_type` column ("upper_bound_1_over_B" vs "standard_error").
.sh_mc_se <- function(ind) {
  ind <- ind[is.finite(ind)]
  n <- length(ind)
  if (n < 2L) return(list(se = NA_real_, type = NA_character_))
  se <- stats::sd(ind) / sqrt(n)
  if (!is.finite(se) || se <= 0) {
    return(list(se = 1 / n, type = "upper_bound_1_over_B"))
  }
  list(se = se, type = "standard_error")
}

.sh_uncertainty_summary <- function(observed, draws, group, conf, interval = "percentile",
                                    jackknife = NULL, guard = NULL, B = NULL,
                                    support = NULL) {
  group <- unique(as.character(group))
  alpha <- (1 - conf) / 2
  # Cross-frame matching (observed vs draws vs guard, plus the jackknife
  # and support lookups below) must key on group VALUES, never on
  # first-appearance codes: with strata crossing the summary groups, the
  # draws frame starts with whichever group was resampled first, so
  # positional/code matching permutes bootstrap means and intervals
  # between groups.
  draw_split <- if (length(group)) split(seq_len(nrow(draws)), .sh_value_key(draws, group)) else list(all = seq_len(nrow(draws)))
  obs_key <- if (length(group)) .sh_value_key(observed, group) else rep("all", nrow(observed))
  guard_key <- if (!is.null(guard) && length(group)) .sh_value_key(guard, group) else NULL
  rows <- lapply(seq_len(nrow(observed)), function(oi) {
    k <- obs_key[oi]
    di <- draw_split[[k]]
    vals_all <- if (is.null(di)) numeric() else draws$estimate[di]
    keep <- is.finite(vals_all)
    vals <- vals_all[keep]
    base <- if (length(group)) observed[oi, group, drop = FALSE] else data.frame(.all = "all", stringsAsFactors = FALSE)
    base$observed <- observed$estimate[oi]
    base$bootstrap_mean <- if (length(vals)) mean(vals) else NA_real_
    base$bootstrap_sd <- if (length(vals) > 1L) stats::sd(vals) else NA_real_
    base$n_units <- observed$n_units[oi]
    status <- "ok"
    if (!is.null(guard)) {
      gi <- if (length(group)) match(k, guard_key) else 1L
      if (!is.na(gi)) status <- guard$status[gi]
    }
    q <- c(NA_real_, NA_real_); used <- interval
    if (length(vals)) {
      q <- stats::quantile(vals, probs = c(alpha, 1 - alpha), names = FALSE, type = 7)
      if (identical(interval, "studentized")) {
        se_obs <- observed$se[oi]
        se_draw <- if (!is.null(di) && "se" %in% names(draws)) draws$se[di][keep] else numeric()
        tt <- if (length(se_draw) == length(vals)) (vals - base$observed) / se_draw else numeric()
        tt <- tt[is.finite(tt)]
        if (is.finite(se_obs) && se_obs > 0 && length(tt) >= 50L) {
          qt <- stats::quantile(tt, probs = c(alpha, 1 - alpha), names = FALSE, type = 7)
          q <- c(base$observed - qt[2L] * se_obs, base$observed - qt[1L] * se_obs)
        } else {
          used <- "percentile_fallback"
          if (identical(status, "ok")) status <- "studentized_unavailable_percentile_used"
        }
      } else if (identical(interval, "bca")) {
        jack <- if (!is.null(jackknife)) jackknife[[k]] else NULL
        qb <- .sh_bca_interval(base$observed, vals, jack, conf)
        if (!is.null(qb)) q <- qb else {
          used <- "percentile_fallback"
          if (identical(status, "ok")) status <- "bca_unavailable_percentile_used"
        }
      }
    }
    # Truncate to the declared support (scores in [0, 1]) when the caller
    # established that every observed unit value lies inside it: a
    # studentized endpoint outside the support is impossible for the
    # estimand. Truncation is declared, never silent.
    truncated <- FALSE
    sup <- if (is.null(support)) NULL else support[[k]]
    if (!is.null(sup) && all(is.finite(q))) {
      q_trunc <- c(max(sup[1L], q[1L]), min(sup[2L], q[2L]))
      truncated <- any(q_trunc != q)
      q <- q_trunc
      if (truncated) {
        status <- if (identical(status, "ok")) "interval_truncated_to_support"
                  else paste0(status, ";interval_truncated_to_support")
      }
    }
    base$lower <- q[1L]; base$upper <- q[2L]
    base$interval_type <- used
    base$interval_truncated_to_support <- truncated
    base$successful_bootstraps <- length(vals)
    base$B <- if (!is.null(B)) as.integer(B) else length(unique(draws$replicate))
    base$status <- status
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  if (!length(group)) out$.all <- NULL
  out
}

#' Cluster-aware nonparametric bootstrap for soil health summaries
#'
#' Resampling is performed at the declared analysis-unit level, never by
#' individual indicator rows. Rows within a unit (subsamples, depths, repeated
#' rows for the same summary group) are first averaged within the unit, so the
#' estimand is a summary over experimental units and units with more rows do
#' not outweigh units with fewer rows. When `group` is supplied and `strata`
#' is `NULL`, resampling is stratified by the grouping columns that are
#' constant within a unit (for example treatment), preserving group sample
#' sizes; this is a behaviour change from version 1.0.0, where the default was
#' pooled resampling. Optional explicit strata preserve declared sampling or
#' experimental strata; a stratum with a single unit retains that unit in every
#' replicate and triggers a warning. At least two units with finite values per
#' group are required. This function estimates uncertainty for descriptive
#' summaries; causal interpretation still depends on the experimental design.
#'
#' @param x Soil-health score, function, index, or compatible data frame.
#' @param value_col Numeric response column. Inferred for package objects.
#' @param unit_col Independent resampling-unit identifier.
#' @param group Optional columns defining summaries.
#' @param strata Optional unit-level strata used during resampling. If `NULL`
#'   and `group` is supplied, unit-level grouping columns are used as strata.
#' @param clone_cols Additional identifier columns that must be made unique when
#'   the same resampling unit is drawn more than once.
#' @param statistic `mean` or `median` over unit-level values.
#' @param interval Interval type: `studentized` (bootstrap-t, mean only),
#'   `percentile`, or `bca`. The default is `studentized` for the mean and
#'   `percentile` for the median. The studentized interval was closest to
#'   nominal coverage in package simulations, but coverage is
#'   scenario-dependent: roughly 92-96% for a nominal 95% interval across
#'   Beta/Normal scenarios at n = 4-10 per group (94.6-96.0% in a
#'   2000-replicate prototype simulation; 92.2% at n = 6 and 93.3% at
#'   n = 4 in an independent Beta(2,5) verification simulation), with
#'   residual undercoverage at small group sizes under skewness. It must
#'   not be read as a guaranteed 95% interval. Percentile intervals
#'   undercover more strongly (about 80-90% in the same simulations); the
#'   median's percentile interval warns about this explicitly. Endpoints
#'   are truncated to \[0, 1\] when every observed unit value lies in that
#'   support, declared in `interval_truncated_to_support` and `status`.
#'   Fallbacks to the percentile interval are flagged in `interval_type` and
#'   `status`.
#' @param B Number of bootstrap replicates. Use at least 999 for reported
#'   intervals; small `B` adds Monte Carlo error to the interval endpoints.
#' @param conf Interval confidence level.
#' @param seed Reproducibility seed. The caller's random-number state is restored.
#' @param na_rm Remove missing responses within unit aggregation and summaries.
#' @return A `SoilHealthUncertainty` object with observed estimates (including
#'   `n_units`, `interval_type`, `successful_bootstraps` counting only finite
#'   replicates, and `status`) and draws.
#' @export
soilhealth_bootstrap <- function(x, value_col = NULL, unit_col = NULL, group = NULL, strata = NULL,
                                 clone_cols = NULL, statistic = c("mean", "median"), B = 999L,
                                 conf = 0.95, seed = 1L, na_rm = TRUE,
                                 interval = c("studentized", "percentile", "bca")) {
  statistic <- match.arg(statistic); B <- .sh_check_B(B); conf <- .sh_check_conf(conf)
  if (missing(interval)) interval <- if (statistic == "mean") "studentized" else "percentile"
  interval <- match.arg(interval)
  if (interval == "studentized" && statistic != "mean") {
    stop("The studentized (bootstrap-t) interval is implemented for the mean; use `interval = \"percentile\"` or `\"bca\"` for the median.", call. = FALSE)
  }
  w <- .sh_uncertainty_input(x, value_col = value_col, unit_col = unit_col)
  d <- w$data
  if (is.null(group) && identical(w$level, "indicator") && "indicator" %in% names(d)) group <- "indicator"
  if (is.null(group) && identical(w$level, "function") && "function_name" %in% names(d)) group <- "function_name"
  group <- unique(as.character(group)); strata <- unique(as.character(strata))
  if (length(group)) .sh_assert_columns(d, group, "bootstrap summary groups")
  if (length(strata)) .sh_assert_columns(d, strata, "bootstrap strata")
  # Default stratification: grouping columns constant within a unit.
  strata_defaulted <- FALSE
  if (!length(strata) && length(group)) {
    unit_level <- vapply(group, function(g) {
      all(vapply(split(as.character(d[[g]]), as.character(d[[w$unit_col]])),
                 function(z) length(unique(z)) == 1L, logical(1)))
    }, logical(1))
    if (any(unit_level)) { strata <- group[unit_level]; strata_defaulted <- TRUE }
  }
  .sh_unit_frame(d, w$unit_col, strata)
  .sh_warn_singleton_strata(d, w$unit_col, strata)
  agg <- .sh_unit_aggregate(d, w$value_col, w$unit_col, group = group, strata = strata, na_rm = na_rm)
  guard <- .sh_guard_group_units(agg, w$value_col, group = group, context = "bootstrap")
  observed <- .sh_group_stat(agg, w$value_col, group = group, statistic = statistic, na_rm = na_rm)
  plan <- .sh_resample_plan(agg, w$unit_col, strata, clone_cols)
  draws <- .sh_rng_preserve(seed, function() {
    ans <- vector("list", B)
    for (b in seq_len(B)) {
      bd <- .sh_resample_units(agg, w$unit_col, strata = strata, clone_cols = clone_cols, replicate = b, plan = plan)
      z <- .sh_group_stat(bd, w$value_col, group = group, statistic = statistic, na_rm = na_rm)
      z$replicate <- b
      ans[[b]] <- z
    }
    out <- do.call(rbind, ans); rownames(out) <- NULL; out
  })
  jackknife <- NULL
  if (interval == "bca") {
    units <- unique(as.character(agg[[w$unit_col]]))
    jackknife <- list()
    for (u in units) {
      sub <- agg[as.character(agg[[w$unit_col]]) != u, , drop = FALSE]
      z <- .sh_group_stat(sub, w$value_col, group = group, statistic = statistic, na_rm = na_rm)
      keys <- if (length(group)) .sh_value_key(z, group) else rep("all", nrow(z))
      for (i in seq_len(nrow(z))) jackknife[[keys[i]]] <- c(jackknife[[keys[i]]], z$estimate[i])
    }
  }
  # Support truncation: only for groups whose observed unit values all lie
  # in [0, 1] (scores/indices). Other responses keep untruncated endpoints.
  support <- NULL
  agg_key <- if (length(group)) .sh_value_key(agg, group) else rep("all", nrow(agg))
  support <- lapply(split(agg[[w$value_col]], agg_key), function(z) {
    z <- z[is.finite(z)]
    if (length(z) && all(z >= 0 & z <= 1)) c(0, 1) else NULL
  })
  support <- support[!vapply(support, is.null, logical(1))]
  if (!length(support)) support <- NULL
  estimates <- .sh_uncertainty_summary(observed, draws, group = group, conf = conf,
                                       interval = interval, jackknife = jackknife,
                                       guard = guard, B = B, support = support)
  if (identical(statistic, "median") &&
      any(estimates$interval_type %in% c("percentile", "percentile_fallback"))) {
    warning("The median interval uses the percentile bootstrap (the studentized ",
            "interval is implemented for the mean only). Percentile intervals ",
            "undercover the nominal level at small group sizes (in package ",
            "simulations, roughly 80-90% for a nominal 95% interval with ",
            "4-10 units per group); read the median interval as approximate, ",
            "not as a calibrated 95% interval.", call. = FALSE)
  }
  SoilHealthUncertainty(
    estimates = estimates,
    draws = draws,
    method = paste0("cluster_bootstrap_", statistic),
    source = w$level,
    metadata = utils::modifyList(.sh_default_metadata("uncertainty_bootstrap"), list(
      B = B, conf = conf, seed = as.integer(seed), unit_col = w$unit_col, value_col = w$value_col,
      group = group, strata = strata, strata_defaulted_from_group = strata_defaulted,
      clone_cols = clone_cols, interval = interval,
      estimand = "summary_over_experimental_units_within_unit_mean_aggregation"
    ))
  )
}

#' Estimate uncertainty for soil-health summaries
#'
#' Convenience front end to [soilhealth_bootstrap()]. It deliberately requires
#' the resampling unit to be identifiable and does not bootstrap individual rows
#' of long-format indicator data.
#'
#' @inheritParams soilhealth_bootstrap
#' @return A `SoilHealthUncertainty` object.
#' @export
soilhealth_uncertainty <- function(x, value_col = NULL, unit_col = NULL, group = NULL, strata = NULL,
                                   clone_cols = NULL, statistic = c("mean", "median"), B = 999L,
                                   conf = 0.95, seed = 1L, na_rm = TRUE,
                                   interval = c("studentized", "percentile", "bca")) {
  if (missing(interval)) {
    soilhealth_bootstrap(x, value_col = value_col, unit_col = unit_col, group = group,
                         strata = strata, clone_cols = clone_cols, statistic = match.arg(statistic),
                         B = B, conf = conf, seed = seed, na_rm = na_rm)
  } else {
    soilhealth_bootstrap(x, value_col = value_col, unit_col = unit_col, group = group,
                         strata = strata, clone_cols = clone_cols, statistic = match.arg(statistic),
                         B = B, conf = conf, seed = seed, na_rm = na_rm, interval = match.arg(interval))
  }
}

.sh_pipeline_result <- function(z) {
  if (is.numeric(z) && !is.null(names(z)) && all(nzchar(names(z)))) {
    if (anyDuplicated(names(z))) stop("Pipeline output names must be unique.", call. = FALSE)
    if (any(!is.finite(z) & !is.na(z))) stop("Pipeline estimates cannot be infinite.", call. = FALSE)
    return(data.frame(estimand = names(z), estimate = as.numeric(z), stringsAsFactors = FALSE))
  }
  if (is.data.frame(z) && all(c("estimand", "estimate") %in% names(z))) {
    out <- z[c("estimand", "estimate")]
    out$estimand <- as.character(out$estimand)
    if (!is.numeric(out$estimate) || any(is.na(out$estimand) | !nzchar(out$estimand)) || anyDuplicated(out$estimand)) {
      stop("Pipeline data-frame output must have unique non-empty estimands and numeric estimates.", call. = FALSE)
    }
    if (any(!is.finite(out$estimate) & !is.na(out$estimate))) stop("Pipeline estimates cannot be infinite.", call. = FALSE)
    return(out)
  }
  stop("`pipeline` must return a uniquely named numeric vector or a data frame with estimand and estimate.", call. = FALSE)
}

#' Propagate uncertainty through a declared soil-health analysis pipeline
#'
#' The user supplies a deterministic function that can include reference
#' construction, scoring, MDS selection, function aggregation, weighting,
#' integrated indices, or fitted models. The package resamples declared units
#' and reruns the complete function for each replicate. Failed replicates are
#' retained in provenance rather than silently discarded.
#'
#' @param x Raw study data or a `SoilHealthData` object.
#' @param pipeline Function receiving a resampled data frame as its first argument.
#'   It must return a uniquely named numeric vector or a data frame with columns
#'   `estimand` and `estimate`.
#' @param unit_col Cluster/resampling-unit identifier.
#' @param strata Optional unit-level resampling strata.
#' @param clone_cols Additional identifiers to clone when units are redrawn.
#' @param B Number of bootstrap replicates.
#' @param conf Percentile interval confidence level.
#' @param seed Reproducibility seed.
#' @param min_success Minimum acceptable fraction of successful pipeline runs.
#' @param ... Additional fixed arguments passed to `pipeline`.
#' @return A `SoilHealthUncertainty` object.
#' @export
soilhealth_propagate <- function(x, pipeline, unit_col, strata = NULL, clone_cols = NULL,
                                 B = 499L, conf = 0.95, seed = 1L, min_success = 0.80, ...) {
  if (!is.function(pipeline)) stop("`pipeline` must be a function.", call. = FALSE)
  B <- .sh_check_B(B); conf <- .sh_check_conf(conf)
  if (!is.numeric(min_success) || length(min_success) != 1L || is.na(min_success) || min_success <= 0 || min_success > 1) {
    stop("`min_success` must be in (0, 1].", call. = FALSE)
  }
  d <- .sh_df(x); .sh_unit_frame(d, unit_col, strata)
  .sh_warn_singleton_strata(d, unit_col, strata)
  observed <- .sh_pipeline_result(pipeline(d, ...))
  if (any(!is.finite(observed$estimate))) {
    stop("The observed pipeline returned non-finite estimates; uncertainty cannot be propagated around a missing or infinite observed value.", call. = FALSE)
  }
  plan <- .sh_resample_plan(d, unit_col, strata, clone_cols)
  result <- .sh_rng_preserve(seed, function() {
    draws <- vector("list", B); failures <- character(B)
    for (b in seq_len(B)) {
      bd <- .sh_resample_units(d, unit_col, strata = strata, clone_cols = clone_cols, replicate = b, plan = plan)
      z <- try(pipeline(bd, ...), silent = TRUE)
      if (inherits(z, "try-error")) {
        failures[b] <- as.character(z)
        next
      }
      z <- try(.sh_pipeline_result(z), silent = TRUE)
      if (inherits(z, "try-error")) {
        failures[b] <- as.character(z)
        next
      }
      z$replicate <- b; draws[[b]] <- z
    }
    good <- draws[vapply(draws, function(z) !is.null(z) && nrow(z) > 0L, logical(1))]
    list(draws = if (length(good)) do.call(rbind, good) else data.frame(), failures = failures)
  })
  n_success <- length(unique(result$draws$replicate))
  if (!nrow(result$draws) || n_success / B < min_success) {
    stop(sprintf("Only %d of %d pipeline bootstrap replicates succeeded; required success fraction is %.2f.", n_success, B, min_success), call. = FALSE)
  }
  expected <- sort(observed$estimand)
  got <- split(as.character(result$draws$estimand), result$draws$replicate)
  inconsistent <- vapply(got, function(z) !identical(sort(unique(z)), expected), logical(1))
  if (any(inconsistent)) stop("Successful pipeline replicates must return the same estimand names as the observed analysis.", call. = FALSE)
  alpha <- (1 - conf) / 2
  rows <- lapply(seq_len(nrow(observed)), function(i) {
    nm <- observed$estimand[i]; z <- result$draws$estimate[result$draws$estimand == nm]; z <- z[is.finite(z)]
    q <- if (length(z)) stats::quantile(z, c(alpha, 1 - alpha), names = FALSE, type = 7) else c(NA_real_, NA_real_)
    data.frame(estimand = nm, observed = observed$estimate[i], bootstrap_mean = if (length(z)) mean(z) else NA_real_,
               bootstrap_sd = if (length(z) > 1L) stats::sd(z) else NA_real_, lower = q[1], upper = q[2],
               interval_type = "percentile", successful_bootstraps = length(z), B = B,
               status = if (length(z) > 1L && stats::sd(z) == 0) "constant_values" else "ok",
               stringsAsFactors = FALSE)
  })
  estimates <- do.call(rbind, rows); rownames(estimates) <- NULL
  fail <- result$failures[nzchar(result$failures)]
  SoilHealthUncertainty(
    estimates = estimates, draws = result$draws, method = "pipeline_cluster_bootstrap", source = "pipeline",
    metadata = utils::modifyList(.sh_default_metadata("uncertainty_propagation"), list(
      B = B, conf = conf, seed = as.integer(seed), unit_col = unit_col, strata = strata,
      clone_cols = clone_cols, successful = n_success, failed = B - n_success,
      failure_messages = unique(fail), min_success = min_success, interval = "percentile"
    ))
  )
}

.sh_sensitivity_result <- function(z) {
  if (is.numeric(z) && !is.null(names(z)) && all(nzchar(names(z)))) return(.sh_pipeline_result(z))
  if (is.data.frame(z) && all(c("estimand", "estimate") %in% names(z))) return(.sh_pipeline_result(z))
  stop("Sensitivity evaluator output must be a named numeric vector or estimand/estimate data frame.", call. = FALSE)
}

#' One-at-a-time sensitivity analysis
#'
#' @param x Object passed unchanged to `evaluator`.
#' @param parameter Name of the perturbed parameter.
#' @param values Candidate parameter values.
#' @param evaluator Function with arguments `(x, value, ...)` returning named
#'   numeric estimands.
#' @param ... Additional arguments passed to `evaluator`.
#' @return A `SoilHealthUncertainty` object describing deterministic scenarios.
#' @export
soilhealth_sensitivity <- function(x, parameter, values, evaluator, ...) {
  if (!is.character(parameter) || length(parameter) != 1L || is.na(parameter) || !nzchar(parameter)) stop("`parameter` must be one non-empty name.", call. = FALSE)
  if (!length(values)) stop("`values` must contain at least one scenario.", call. = FALSE)
  value_list <- if (is.list(values)) values else as.list(values)
  valid_values <- vapply(value_list, function(z) length(z) == 1L && is.atomic(z) && !is.na(z), logical(1))
  if (!all(valid_values)) stop("Each sensitivity scenario value must be one non-missing atomic value.", call. = FALSE)
  if (!is.function(evaluator)) stop("`evaluator` must be a function.", call. = FALSE)
  ans <- lapply(seq_along(value_list), function(i) {
    z <- .sh_sensitivity_result(evaluator(x, value_list[[i]], ...)); z$scenario <- i; z$parameter_value <- as.character(value_list[[i]]); z
  })
  draws <- do.call(rbind, ans); rownames(draws) <- NULL
  spl <- split(draws$estimate, draws$estimand)
  estimates <- do.call(rbind, lapply(names(spl), function(nm) {
    z <- spl[[nm]]; z <- z[is.finite(z)]
    data.frame(estimand = nm, scenario_mean = if (length(z)) mean(z) else NA_real_, scenario_sd = if (length(z) > 1L) stats::sd(z) else NA_real_,
               scenario_min = if (length(z)) min(z) else NA_real_, scenario_max = if (length(z)) max(z) else NA_real_,
               scenario_range = if (length(z)) diff(range(z)) else NA_real_, stringsAsFactors = FALSE)
  })); rownames(estimates) <- NULL
  SoilHealthUncertainty(estimates = estimates, draws = draws, method = "one_at_a_time", source = "sensitivity",
                        metadata = utils::modifyList(.sh_default_metadata("sensitivity"), list(parameter = parameter, values = value_list, stochastic = FALSE)))
}

#' Quantify sensitivity of integrated indices to feature weights
#'
#' Weight vectors are perturbed with a Dirichlet distribution centred on the
#' declared baseline weights. The concentration parameter controls perturbation
#' magnitude; this is a sensitivity device, not a probability model for expert
#' uncertainty unless scientifically calibrated.
#'
#' @param x Indicator or soil-function scores.
#' @param method Integrated-index method. `minimum` is excluded because weights
#'   do not affect that aggregator.
#' @param weights Optional baseline weights. Defaults to equal weights.
#' @param id_col Sampling-unit identifier.
#' @param concentration Positive Dirichlet concentration. Larger values imply
#'   smaller perturbations around baseline weights.
#' @param B Number of perturbed weight vectors.
#' @param conf Central sensitivity-quantile interval retained for the index distribution.
#'   This interval is descriptive of weight perturbation scenarios and is not a
#'   sampling confidence interval.
#' @param seed Reproducibility seed.
#' @param min_features Minimum features passed to [soilhealth_index()].
#' @return A `SoilHealthUncertainty` object. Weight draws are retained in metadata.
#' @export
soilhealth_weight_sensitivity <- function(x, method = c("weighted_mean", "geometric", "topsis"), weights = NULL,
                                          id_col = "sample_id", concentration = 50, B = 499L,
                                          conf = 0.95, seed = 1L, min_features = 2L) {
  method <- match.arg(method); B <- .sh_check_B(B); conf <- .sh_check_conf(conf)
  if (!is.numeric(concentration) || length(concentration) != 1L || is.na(concentration) || !is.finite(concentration) || concentration <= 0) stop("`concentration` must be positive and finite.", call. = FALSE)
  wide <- .sh_index_matrix(x, id_col = id_col)
  base <- .sh_weight_vector(weights, wide$features)
  baseline <- soilhealth_index(x, method = method, weights = base, id_col = id_col, min_features = min_features)
  res <- .sh_rng_preserve(seed, function() {
    wd <- vector("list", B); idraw <- vector("list", B)
    positive <- base > 0
    for (b in seq_len(B)) {
      g <- numeric(length(base)); names(g) <- names(base)
      g[positive] <- stats::rgamma(sum(positive), shape = base[positive] * concentration, rate = 1)
      if (sum(g) <= 0) g[positive] <- base[positive]
      w <- g / sum(g)
      wd[[b]] <- data.frame(replicate = b, feature = names(w), weight = unname(w), stringsAsFactors = FALSE)
      idx <- soilhealth_index(x, method = method, weights = w, id_col = id_col, min_features = min_features)
      z <- idx@index[c(id_col, "soil_health_index")]; z$replicate <- b; idraw[[b]] <- z
    }
    list(weights = do.call(rbind, wd), index = do.call(rbind, idraw))
  })
  alpha <- (1 - conf) / 2; draws <- res$index
  spl <- split(draws$soil_health_index, as.character(draws[[id_col]]))
  estimates <- do.call(rbind, lapply(names(spl), function(id) {
    z <- spl[[id]]; z <- z[is.finite(z)]
    q <- if (length(z)) stats::quantile(z, c(alpha, 1 - alpha), names = FALSE, type = 7) else c(NA_real_, NA_real_)
    obs <- baseline@index$soil_health_index[match(id, as.character(baseline@index[[id_col]]))]
    data.frame(.id = id, observed = obs, sensitivity_mean = if (length(z)) mean(z) else NA_real_, sensitivity_sd = if (length(z) > 1L) stats::sd(z) else NA_real_, scenario_lower = q[1], scenario_upper = q[2], scenario_range = if (length(z)) diff(range(z)) else NA_real_, stringsAsFactors = FALSE)
  })); names(estimates)[1] <- id_col; rownames(estimates) <- NULL
  SoilHealthUncertainty(estimates = estimates, draws = draws, method = "dirichlet_weight_perturbation", source = "weights",
                        metadata = utils::modifyList(.sh_default_metadata("weight_sensitivity"), list(
                          B = B, conf = conf, seed = as.integer(seed), method = method, concentration = concentration,
                          baseline_weights = data.frame(feature = names(base), weight = unname(base), stringsAsFactors = FALSE),
                          weight_draws = res$weights, id_col = id_col, min_features = min_features,
                          interpretation = "sensitivity_not_calibrated_probability",
                          interval_type = "sensitivity_quantile_not_confidence"
                        )))
}

.sh_score_scenario_summary <- function(draws, id_col, scenario_col) {
  if (!nrow(draws)) stop("No successful scores are available across the requested sensitivity scenarios.", call. = FALSE)
  keys <- c(id_col, "indicator")
  spl <- .sh_split_rows(draws, keys)
  out <- lapply(spl, function(ii) {
    z <- draws$score[ii]; z <- z[is.finite(z)]
    base <- draws[ii[1], keys, drop = FALSE]
    base$n_scenarios <- length(unique(draws[[scenario_col]][ii]))
    base$scenario_mean <- if (length(z)) mean(z) else NA_real_
    base$scenario_sd <- if (length(z) > 1L) stats::sd(z) else NA_real_
    base$scenario_min <- if (length(z)) min(z) else NA_real_
    base$scenario_max <- if (length(z)) max(z) else NA_real_
    base$scenario_range <- if (length(z)) diff(range(z)) else NA_real_
    base
  })
  ans <- do.call(rbind, out); rownames(ans) <- NULL; ans
}

#' Compare indicator scores across alternative reference populations
#'
#' @param x Study data.
#' @param references Named list of at least two `SoilHealthReference` objects.
#' @param direction Optional percentile-scoring direction override.
#' @param ties Percentile convention.
#' @param id_col Row identifier used to align scenario scores.
#' @return A `SoilHealthUncertainty` scenario object. Scenario ranges are not
#'   confidence intervals.
#' @export
soilhealth_reference_sensitivity <- function(x, references, direction = NULL,
                                             ties = c("midrank", "upper", "lower"), id_col = "sample_id") {
  ties <- match.arg(ties); d <- .sh_df(x); .sh_assert_columns(d, c(id_col, "indicator"), "reference-sensitivity identifier")
  if (anyDuplicated(paste(as.character(d[[id_col]]), as.character(d$indicator), sep = "\r"))) stop("Reference sensitivity requires one row per identifier-indicator combination. Use a more specific identifier or aggregate upstream.", call. = FALSE)
  if (!is.list(references) || length(references) < 2L || !all(vapply(references, .sh_is_reference, logical(1)))) stop("`references` must contain at least two SoilHealthReference objects.", call. = FALSE)
  nm <- names(references); if (is.null(nm) || any(is.na(nm) | !nzchar(nm))) nm <- paste0("reference", seq_along(references))
  if (anyDuplicated(nm)) stop("Reference scenario names must be unique.", call. = FALSE)
  draws <- lapply(seq_along(references), function(i) {
    sc <- soilhealth_score(d, method = "percentile", reference = references[[i]], direction = direction, ties = ties)
    z <- sc@scores[c(id_col, "indicator", "score", "score_status")]
    z$scenario <- nm[i]; z
  })
  draws <- do.call(rbind, draws); rownames(draws) <- NULL
  estimates <- .sh_score_scenario_summary(draws[draws$score_status == "ok" & !is.na(draws$score_status), , drop = FALSE], id_col, "scenario")
  SoilHealthUncertainty(estimates = estimates, draws = draws, method = "reference_scenarios", source = "reference",
                        metadata = utils::modifyList(.sh_default_metadata("reference_sensitivity"), list(scenarios = nm, ties = ties, stochastic = FALSE, id_col = id_col)))
}

#' Compare indicator scores across alternative scoring-rule sets
#'
#' @param x Study data.
#' @param rulesets Named list of at least two named scoring-rule lists accepted by
#'   [soilhealth_score()].
#' @param id_col Identifier used to align scenario scores.
#' @return A `SoilHealthUncertainty` scenario object.
#' @export
soilhealth_scoring_sensitivity <- function(x, rulesets, id_col = "sample_id") {
  d <- .sh_df(x); .sh_assert_columns(d, c(id_col, "indicator"), "scoring-sensitivity identifier")
  if (anyDuplicated(paste(as.character(d[[id_col]]), as.character(d$indicator), sep = "\r"))) stop("Scoring sensitivity requires one row per identifier-indicator combination. Use a more specific identifier or aggregate upstream.", call. = FALSE)
  if (!is.list(rulesets) || length(rulesets) < 2L) stop("`rulesets` must contain at least two scoring-rule scenarios.", call. = FALSE)
  nm <- names(rulesets); if (is.null(nm) || any(is.na(nm) | !nzchar(nm))) nm <- paste0("rules", seq_along(rulesets))
  if (anyDuplicated(nm)) stop("Scoring scenario names must be unique.", call. = FALSE)
  draws <- lapply(seq_along(rulesets), function(i) {
    sc <- soilhealth_score(d, method = "rules", rules = rulesets[[i]])
    z <- sc@scores[c(id_col, "indicator", "score", "score_status")]
    z$scenario <- nm[i]; z
  })
  draws <- do.call(rbind, draws); rownames(draws) <- NULL
  good <- draws[draws$score_status == "ok" & !is.na(draws$score_status), , drop = FALSE]
  estimates <- .sh_score_scenario_summary(good, id_col, "scenario")
  SoilHealthUncertainty(estimates = estimates, draws = draws, method = "scoring_rule_scenarios", source = "scoring",
                        metadata = utils::modifyList(.sh_default_metadata("scoring_sensitivity"), list(scenarios = nm, stochastic = FALSE, id_col = id_col)))
}

.sh_rank_resample <- function(d, unit_col, group, block = NULL, replicate = 1L) {
  .sh_assert_columns(d, c(unit_col, group), "ranking columns")
  units <- unique(d[c(unit_col, group, if (!is.null(block)) block else character())])
  if (anyDuplicated(as.character(units[[unit_col]]))) stop("Each ranking unit must belong to exactly one treatment/group and block.", call. = FALSE)
  if (is.null(block)) {
    out <- list(); k <- 0L
    for (g in unique(as.character(units[[group]]))) {
      uu <- as.character(units[[unit_col]][as.character(units[[group]]) == g])
      chosen <- uu[sample.int(length(uu), length(uu), replace = TRUE)]
      for (u in chosen) { k <- k + 1L; z <- d[as.character(d[[unit_col]]) == u, , drop = FALSE]; z[[unit_col]] <- paste0(as.character(z[[unit_col]]), "__r", replicate, "_", k); out[[k]] <- z }
    }
    ans <- do.call(rbind, out); rownames(ans) <- NULL; return(ans)
  }
  .sh_assert_columns(d, block, "ranking block")
  blocks <- unique(as.character(units[[block]])); blocks <- blocks[!is.na(blocks) & nzchar(blocks)]
  if (length(blocks) < 2L) stop("At least two blocks are required for block bootstrap ranking.", call. = FALSE)
  chosen <- blocks[sample.int(length(blocks), length(blocks), replace = TRUE)]
  out <- lapply(seq_along(chosen), function(k) {
    z <- d[!is.na(d[[block]]) & as.character(d[[block]]) == chosen[k], , drop = FALSE]
    z[[block]] <- paste0(as.character(z[[block]]), "__r", replicate, "_", k)
    z[[unit_col]] <- paste0(as.character(z[[unit_col]]), "__r", replicate, "_", k)
    z
  })
  ans <- do.call(rbind, out); rownames(ans) <- NULL; ans
}

.sh_group_means_rank <- function(d, value_col, group, higher_better = TRUE) {
  spl <- split(d[[value_col]], as.character(d[[group]]))
  means <- vapply(spl, function(z) mean(z[is.finite(z)]), numeric(1))
  sds <- vapply(spl, function(z) { z <- z[is.finite(z)]; if (length(z) > 1L) stats::sd(z) else NA_real_ }, numeric(1))
  ns <- vapply(spl, function(z) sum(is.finite(z)), integer(1))
  means[!is.finite(means)] <- NA_real_
  rk <- rank(if (isTRUE(higher_better)) -means else means, ties.method = "min", na.last = "keep")
  best <- if (isTRUE(higher_better)) max(means, na.rm = TRUE) else min(means, na.rm = TRUE)
  is_best <- is.finite(means) & means == best
  credit <- ifelse(is_best, 1 / sum(is_best), 0)
  data.frame(group = names(means), mean = unname(means), sd = unname(sds), n_units = unname(ns),
             rank = unname(rk), best_credit = unname(credit), stringsAsFactors = FALSE)
}

#' Bootstrap stability of treatment or management rankings
#'
#' Without `block`, analysis units are resampled within each group to preserve
#' group sample sizes. With `block`, whole blocks are resampled so the joint
#' treatment structure within each block is retained. Rows within a unit are
#' first averaged, so subsamples do not outweigh experimental units. At least
#' two units with finite values per group are required.
#'
#' `probability_best` is a bootstrap frequency (the fraction of resamples in
#' which the group ranks first, with ties sharing the credit so probabilities
#' sum to one), reported with its Monte Carlo standard error. It is not a
#' posterior probability.
#'
#' @param x Index, function score, indicator score, or data frame.
#' @param group One grouping/treatment column to rank.
#' @param value_col Numeric response. Inferred for package objects.
#' @param unit_col Experimental/resampling-unit identifier.
#' @param block Optional block column for block bootstrap.
#' @param higher_better Whether larger values define a better rank.
#' @param B Number of bootstrap replicates. Use at least 999 for reported
#'   probabilities; small `B` adds Monte Carlo error (see `mc_se` columns).
#' @param conf Central interval for bootstrap ranks.
#' @param seed Reproducibility seed.
#' @return A `SoilHealthUncertainty` object with rank distributions.
#' @export
soilhealth_rank_stability <- function(x, group, value_col = NULL, unit_col = NULL, block = NULL,
                                      higher_better = TRUE, B = 999L, conf = 0.95, seed = 1L) {
  if (!is.character(group) || length(group) != 1L || is.na(group) || !nzchar(group)) stop("`group` must be one column name.", call. = FALSE)
  B <- .sh_check_B(B); conf <- .sh_check_conf(conf)
  w <- .sh_uncertainty_input(x, value_col = value_col, unit_col = unit_col); d <- w$data
  .sh_assert_columns(d, c(group, w$unit_col, if (!is.null(block)) block else character()), "ranking columns")
  if (any(is.na(d[[w$unit_col]]) | !nzchar(trimws(as.character(d[[w$unit_col]]))))) stop("Ranking unit identifiers cannot be missing or empty.", call. = FALSE)
  if (any(is.na(d[[group]]) | !nzchar(trimws(as.character(d[[group]]))))) stop("Ranking groups cannot be missing or empty.", call. = FALSE)
  if (!is.null(block) && any(is.na(d[[block]]) | !nzchar(trimws(as.character(d[[block]]))))) stop("Ranking block identifiers cannot be missing or empty.", call. = FALSE)
  if (length(unique(as.character(d[[group]]))) < 2L) stop("Ranking requires at least two groups.", call. = FALSE)
  # Subsample rows of one outcome are averaged within the unit, but distinct
  # indicators/functions must never be averaged into one ranking outcome.
  for (nm in intersect(c("indicator", "function_name"), names(d))) {
    if (length(unique(as.character(d[[nm]]))) > 1L) {
      stop("Ranking requires one outcome per analysis unit. Filter one indicator, function, time, or depth, or aggregate upstream with a documented rule.", call. = FALSE)
    }
  }
  agg <- .sh_unit_aggregate(d, w$value_col, w$unit_col, group = group,
                            strata = if (!is.null(block)) block else NULL)
  guard <- .sh_guard_group_units(agg, w$value_col, group = group, context = "ranking")
  if (!is.null(block)) {
    tab <- table(as.character(agg[[block]]), as.character(agg[[group]]))
    if (!length(tab) || any(tab == 0L)) stop("Block ranking requires every declared block to contain every ranked group.", call. = FALSE)
    if (nrow(tab) < 2L) stop("At least two blocks are required for block bootstrap ranking.", call. = FALSE)
  }
  observed <- .sh_group_means_rank(agg, w$value_col, group, higher_better = higher_better)
  draws <- .sh_rng_preserve(seed, function() {
    z <- vector("list", B)
    for (b in seq_len(B)) {
      bd <- .sh_rank_resample(agg, w$unit_col, group, block = block, replicate = b)
      rr <- .sh_group_means_rank(bd, w$value_col, group, higher_better = higher_better); rr$replicate <- b; z[[b]] <- rr
    }
    out <- do.call(rbind, z); rownames(out) <- NULL; out
  })
  alpha <- (1 - conf) / 2
  estimates <- do.call(rbind, lapply(observed$group, function(g) {
    z <- draws[draws$group == g, , drop = FALSE]; ranks <- z$rank[is.finite(z$rank)]; vals <- z$mean[is.finite(z$mean)]
    credit <- z$best_credit[is.finite(z$best_credit)]
    rq <- stats::quantile(ranks, c(alpha, 0.5, 1 - alpha), names = FALSE, type = 7)
    p_best <- mean(credit); mc_best <- .sh_mc_se(credit)
    data.frame(group = g, observed_mean = observed$mean[observed$group == g], observed_rank = observed$rank[observed$group == g],
               n_units = observed$n_units[observed$group == g], observed_sd = observed$sd[observed$group == g],
               bootstrap_mean = mean(vals), bootstrap_sd = stats::sd(vals), mean_rank = mean(ranks), median_rank = rq[2],
               rank_lower = rq[1], rank_upper = rq[3], probability_best = p_best,
               probability_best_mc_se = mc_best$se,
               probability_best_mc_se_type = mc_best$type,
               probability_type = "bootstrap_frequency_not_posterior",
               status = guard$status[match(g, as.character(guard[[group]]))],
               stringsAsFactors = FALSE)
  })); rownames(estimates) <- NULL
  SoilHealthUncertainty(estimates = estimates, draws = draws, method = if (is.null(block)) "group_stratified_rank_bootstrap" else "block_rank_bootstrap", source = "ranking",
                        metadata = utils::modifyList(.sh_default_metadata("rank_stability"), list(
                          B = B, conf = conf, seed = as.integer(seed), group = group, value_col = w$value_col,
                          unit_col = w$unit_col, block = block, higher_better = isTRUE(higher_better),
                          probability_type = "bootstrap_frequency_not_posterior",
                          estimand = "group_mean_over_experimental_units_within_unit_mean_aggregation"
                        )))
}

#' Bootstrap probability that one management group outperforms another
#'
#' Probabilities are bootstrap frequencies over resampled experimental units,
#' not posterior probabilities. `probability_a_better` uses a zero threshold
#' (ties count one half); `probability_a_better_by_delta` is the frequency
#' with which group A beats group B by more than the practical threshold
#' `delta`, in response units. Both carry Monte Carlo standard errors, which
#' shrink with `B`. A probability near a decision threshold such as 0.95 must
#' be read together with its Monte Carlo error and with the estimated
#' difference and its interval.
#'
#' @inheritParams soilhealth_rank_stability
#' @param reference_group Optional group name. If supplied, every other group is
#'   compared with this reference; otherwise all pairwise comparisons are returned.
#' @param delta Practical-difference threshold in response units (default 0).
#' @param interval Interval for the difference: `studentized` (bootstrap-t
#'   with Welch standard errors, default) or `percentile`.
#' @return A data frame with bootstrap differences, intervals, probabilities,
#'   Monte Carlo standard errors, an explicit probability-type label, and
#'   `n_units_a`/`n_units_b`: the number of experimental units with finite
#'   values in each compared group.
#' @export
soilhealth_superiority <- function(x, group, value_col = NULL, unit_col = NULL, block = NULL,
                                   reference_group = NULL, higher_better = TRUE, B = 999L,
                                   conf = 0.95, seed = 1L, delta = 0,
                                   interval = c("studentized", "percentile")) {
  interval <- match.arg(interval); delta <- .sh_check_delta(delta); conf <- .sh_check_conf(conf)
  rs <- soilhealth_rank_stability(x, group = group, value_col = value_col, unit_col = unit_col,
                                  block = block, higher_better = higher_better, B = B, conf = conf, seed = seed)
  dr <- rs@draws; groups <- sort(unique(dr$group))
  if (!is.null(reference_group)) {
    if (length(reference_group) != 1L || !as.character(reference_group) %in% groups) stop("`reference_group` was not found among ranked groups.", call. = FALSE)
    pairs <- lapply(setdiff(groups, as.character(reference_group)), function(g) c(g, as.character(reference_group)))
  } else {
    cm <- utils::combn(groups, 2L); pairs <- lapply(seq_len(ncol(cm)), function(j) cm[, j])
  }
  alpha <- (1 - conf) / 2
  obs <- rs@estimates
  out <- lapply(pairs, function(p) {
    a <- dr[dr$group == p[1], c("replicate", "mean", "sd", "n_units")]
    b <- dr[dr$group == p[2], c("replicate", "mean", "sd", "n_units")]
    m <- merge(a, b, by = "replicate", suffixes = c("_a", "_b"))
    diff <- m$mean_a - m$mean_b
    keep <- is.finite(diff); m <- m[keep, , drop = FALSE]; diff <- diff[keep]
    better <- if (isTRUE(higher_better)) diff else -diff
    obs_diff <- obs$observed_mean[match(p[1], obs$group)] - obs$observed_mean[match(p[2], obs$group)]
    q <- stats::quantile(diff, c(alpha, 1 - alpha), names = FALSE, type = 7)
    used <- "percentile"
    if (interval == "studentized") {
      oa <- obs[match(p[1], obs$group), ]; ob <- obs[match(p[2], obs$group), ]
      se_draw <- sqrt(m$sd_a^2 / m$n_units_a + m$sd_b^2 / m$n_units_b)
      se_obs <- sqrt(oa$observed_sd^2 / oa$n_units + ob$observed_sd^2 / ob$n_units)
      tt <- (diff - obs_diff) / se_draw; tt <- tt[is.finite(tt)]
      if (is.finite(se_obs) && se_obs > 0 && length(tt) >= 50L) {
        qt <- stats::quantile(tt, c(alpha, 1 - alpha), names = FALSE, type = 7)
        q <- c(obs_diff - qt[2L] * se_obs, obs_diff - qt[1L] * se_obs)
        used <- "studentized"
      } else used <- "percentile_fallback"
    }
    ind_better <- (better > 0) + 0.5 * (better == 0)
    ind_delta <- as.numeric(better > delta)
    p_better <- mean(ind_better); p_delta <- mean(ind_delta)
    mc_better <- .sh_mc_se(ind_better); mc_delta <- .sh_mc_se(ind_delta)
    # Difference of scores in [0, 1] lies in [-1, 1]: truncate a studentized
    # endpoint outside that support and declare it.
    truncated <- FALSE
    if (all(is.finite(obs$observed_mean)) && all(obs$observed_mean >= 0 & obs$observed_mean <= 1) &&
        all(dr$mean[is.finite(dr$mean)] >= 0 & dr$mean[is.finite(dr$mean)] <= 1) &&
        all(is.finite(q))) {
      q_trunc <- c(max(-1, q[1]), min(1, q[2]))
      truncated <- any(q_trunc != q); q <- q_trunc
    }
    data.frame(group_a = p[1], group_b = p[2], observed_difference = obs_diff,
               bootstrap_mean_difference = mean(diff), lower = q[1], upper = q[2],
               interval_type = used,
               interval_truncated_to_support = truncated,
               probability_a_better = p_better,
               probability_a_better_mc_se = mc_better$se,
               probability_a_better_mc_se_type = mc_better$type,
               delta = delta,
               probability_a_better_by_delta = p_delta,
               probability_a_better_by_delta_mc_se = mc_delta$se,
               probability_a_better_by_delta_mc_se_type = mc_delta$type,
               probability_type = "bootstrap_frequency_not_posterior",
               B = nrow(m),
               n_units_a = obs$n_units[match(p[1], obs$group)],
               n_units_b = obs$n_units[match(p[2], obs$group)],
               stringsAsFactors = FALSE)
  })
  ans <- do.call(rbind, out); rownames(ans) <- NULL; ans
}
