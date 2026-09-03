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

.sh_resample_units <- function(d, unit_col, strata = NULL, clone_cols = NULL, replicate = 1L) {
  units <- .sh_unit_frame(d, unit_col, strata)
  strata <- unique(as.character(strata))
  clone_cols <- unique(c(unit_col, as.character(clone_cols)))
  clone_cols <- clone_cols[nzchar(clone_cols)]
  .sh_assert_columns(d, clone_cols, "bootstrap clone columns")
  if (!length(strata)) {
    groups <- list(all = seq_len(nrow(units)))
  } else {
    key <- do.call(interaction, c(units[strata], list(drop = TRUE, lex.order = TRUE)))
    groups <- split(seq_len(nrow(units)), key)
  }
  pieces <- list(); counter <- 0L
  for (g in groups) {
    chosen <- sample(g, length(g), replace = TRUE)
    for (j in chosen) {
      counter <- counter + 1L
      original <- as.character(units[[unit_col]][j])
      z <- d[as.character(d[[unit_col]]) == original, , drop = FALSE]
      suffix <- paste0("__b", replicate, "_", counter)
      for (nm in clone_cols) z[[nm]] <- ifelse(is.na(z[[nm]]), NA_character_, paste0(as.character(z[[nm]]), suffix))
      z$.bootstrap_original_unit <- original
      z$.bootstrap_copy <- counter
      pieces[[length(pieces) + 1L]] <- z
    }
  }
  out <- do.call(rbind, pieces)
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
  if (!length(group)) {
    spl <- list(all = seq_len(nrow(d)))
  } else {
    key <- do.call(interaction, c(d[group], list(drop = TRUE, lex.order = TRUE)))
    spl <- split(seq_len(nrow(d)), key)
  }
  rows <- lapply(spl, function(ii) {
    z <- d[[value_col]][ii]
    if (isTRUE(na_rm)) z <- z[!is.na(z)]
    val <- if (!length(z)) NA_real_ else if (statistic == "mean") mean(z, na.rm = na_rm) else stats::median(z, na.rm = na_rm)
    base <- if (length(group)) d[ii[1], group, drop = FALSE] else data.frame(.all = "all", stringsAsFactors = FALSE)
    base$estimate <- val
    base$n_observations <- sum(!is.na(d[[value_col]][ii]))
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  if (!length(group)) out$.all <- NULL
  out
}

.sh_uncertainty_summary <- function(observed, draws, group, conf) {
  group <- unique(as.character(group))
  alpha <- (1 - conf) / 2
  if (!length(group)) {
    draw_split <- list(all = seq_len(nrow(draws)))
    obs_split <- list(all = seq_len(nrow(observed)))
  } else {
    dk <- do.call(interaction, c(draws[group], list(drop = TRUE, lex.order = TRUE)))
    ok <- do.call(interaction, c(observed[group], list(drop = TRUE, lex.order = TRUE)))
    draw_split <- split(seq_len(nrow(draws)), dk)
    obs_split <- split(seq_len(nrow(observed)), ok)
  }
  rows <- lapply(names(obs_split), function(k) {
    oi <- obs_split[[k]][1L]
    di <- draw_split[[k]]
    vals <- if (is.null(di)) numeric() else draws$estimate[di]
    vals <- vals[is.finite(vals)]
    base <- if (length(group)) observed[oi, group, drop = FALSE] else data.frame(.all = "all", stringsAsFactors = FALSE)
    base$observed <- observed$estimate[oi]
    base$bootstrap_mean <- if (length(vals)) mean(vals) else NA_real_
    base$bootstrap_sd <- if (length(vals) > 1L) stats::sd(vals) else NA_real_
    q <- if (length(vals)) stats::quantile(vals, probs = c(alpha, 1 - alpha), names = FALSE, type = 7) else c(NA_real_, NA_real_)
    base$lower <- q[1L]; base$upper <- q[2L]
    base$successful_bootstraps <- length(unique(draws$replicate[di]))
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  if (!length(group)) out$.all <- NULL
  out
}

#' Cluster-aware nonparametric bootstrap for soil health summaries
#'
#' Resampling is performed at the declared analysis-unit level, never by
#' individual indicator rows. Optional strata preserve declared sampling or
#' experimental strata. This function estimates uncertainty for descriptive
#' summaries; causal interpretation still depends on the experimental design.
#'
#' @param x Soil-health score, function, index, or compatible data frame.
#' @param value_col Numeric response column. Inferred for package objects.
#' @param unit_col Independent resampling-unit identifier.
#' @param group Optional columns defining summaries.
#' @param strata Optional unit-level strata used during resampling.
#' @param clone_cols Additional identifier columns that must be made unique when
#'   the same resampling unit is drawn more than once.
#' @param statistic `mean` or `median`.
#' @param B Number of bootstrap replicates.
#' @param conf Percentile interval confidence level.
#' @param seed Reproducibility seed. The caller's random-number state is restored.
#' @param na_rm Remove missing responses within summaries.
#' @return A `SoilHealthUncertainty` object with observed estimates and draws.
#' @export
soilhealth_bootstrap <- function(x, value_col = NULL, unit_col = NULL, group = NULL, strata = NULL,
                                 clone_cols = NULL, statistic = c("mean", "median"), B = 999L,
                                 conf = 0.95, seed = 1L, na_rm = TRUE) {
  statistic <- match.arg(statistic); B <- .sh_check_B(B); conf <- .sh_check_conf(conf)
  w <- .sh_uncertainty_input(x, value_col = value_col, unit_col = unit_col)
  d <- w$data
  if (is.null(group) && identical(w$level, "indicator") && "indicator" %in% names(d)) group <- "indicator"
  if (is.null(group) && identical(w$level, "function") && "function_name" %in% names(d)) group <- "function_name"
  group <- unique(as.character(group)); strata <- unique(as.character(strata))
  if (length(group)) .sh_assert_columns(d, group, "bootstrap summary groups")
  .sh_unit_frame(d, w$unit_col, strata)
  observed <- .sh_group_stat(d, w$value_col, group = group, statistic = statistic, na_rm = na_rm)
  draws <- .sh_rng_preserve(seed, function() {
    ans <- vector("list", B)
    for (b in seq_len(B)) {
      bd <- .sh_resample_units(d, w$unit_col, strata = strata, clone_cols = clone_cols, replicate = b)
      z <- .sh_group_stat(bd, w$value_col, group = group, statistic = statistic, na_rm = na_rm)
      z$replicate <- b
      ans[[b]] <- z
    }
    out <- do.call(rbind, ans); rownames(out) <- NULL; out
  })
  estimates <- .sh_uncertainty_summary(observed, draws, group = group, conf = conf)
  SoilHealthUncertainty(
    estimates = estimates,
    draws = draws,
    method = paste0("cluster_bootstrap_", statistic),
    source = w$level,
    metadata = utils::modifyList(.sh_default_metadata("uncertainty_bootstrap"), list(
      B = B, conf = conf, seed = as.integer(seed), unit_col = w$unit_col, value_col = w$value_col,
      group = group, strata = strata, clone_cols = clone_cols, interval = "percentile"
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
                                   conf = 0.95, seed = 1L, na_rm = TRUE) {
  soilhealth_bootstrap(x, value_col = value_col, unit_col = unit_col, group = group,
                       strata = strata, clone_cols = clone_cols, statistic = match.arg(statistic),
                       B = B, conf = conf, seed = seed, na_rm = na_rm)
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
  observed <- .sh_pipeline_result(pipeline(d, ...))
  result <- .sh_rng_preserve(seed, function() {
    draws <- vector("list", B); failures <- character(B)
    for (b in seq_len(B)) {
      bd <- .sh_resample_units(d, unit_col, strata = strata, clone_cols = clone_cols, replicate = b)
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
               successful_bootstraps = length(z), stringsAsFactors = FALSE)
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
  key <- do.call(interaction, c(draws[keys], list(drop = TRUE, lex.order = TRUE)))
  spl <- split(seq_len(nrow(draws)), key)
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
      chosen <- sample(uu, length(uu), replace = TRUE)
      for (u in chosen) { k <- k + 1L; z <- d[as.character(d[[unit_col]]) == u, , drop = FALSE]; z[[unit_col]] <- paste0(as.character(z[[unit_col]]), "__r", replicate, "_", k); out[[k]] <- z }
    }
    ans <- do.call(rbind, out); rownames(ans) <- NULL; return(ans)
  }
  .sh_assert_columns(d, block, "ranking block")
  blocks <- unique(as.character(units[[block]])); blocks <- blocks[!is.na(blocks) & nzchar(blocks)]
  if (length(blocks) < 2L) stop("At least two blocks are required for block bootstrap ranking.", call. = FALSE)
  chosen <- sample(blocks, length(blocks), replace = TRUE)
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
  means <- vapply(spl, function(z) mean(z, na.rm = TRUE), numeric(1))
  means[!is.finite(means)] <- NA_real_
  rk <- rank(if (isTRUE(higher_better)) -means else means, ties.method = "min", na.last = "keep")
  data.frame(group = names(means), mean = unname(means), rank = unname(rk), stringsAsFactors = FALSE)
}

#' Bootstrap stability of treatment or management rankings
#'
#' Without `block`, analysis units are resampled within each group to preserve
#' group sample sizes. With `block`, whole blocks are resampled so the joint
#' treatment structure within each block is retained.
#'
#' @param x Index, function score, indicator score, or data frame.
#' @param group One grouping/treatment column to rank.
#' @param value_col Numeric response. Inferred for package objects.
#' @param unit_col Experimental/resampling-unit identifier.
#' @param block Optional block column for block bootstrap.
#' @param higher_better Whether larger values define a better rank.
#' @param B Number of bootstrap replicates.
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
  if (anyDuplicated(as.character(d[[w$unit_col]]))) stop("Ranking requires one outcome per analysis unit. Filter one indicator, function, time, or depth, or aggregate upstream with a documented rule.", call. = FALSE)
  if (any(!is.finite(d[[w$value_col]]))) stop("Ranking requires one finite outcome for every analysis unit.", call. = FALSE)
  if (!is.null(block)) {
    tab <- table(as.character(d[[block]]), as.character(d[[group]]))
    if (!length(tab) || any(tab == 0L)) stop("Block ranking requires every declared block to contain every ranked group.", call. = FALSE)
  }
  observed <- .sh_group_means_rank(d, w$value_col, group, higher_better = higher_better)
  draws <- .sh_rng_preserve(seed, function() {
    z <- vector("list", B)
    for (b in seq_len(B)) {
      bd <- .sh_rank_resample(d, w$unit_col, group, block = block, replicate = b)
      rr <- .sh_group_means_rank(bd, w$value_col, group, higher_better = higher_better); rr$replicate <- b; z[[b]] <- rr
    }
    out <- do.call(rbind, z); rownames(out) <- NULL; out
  })
  alpha <- (1 - conf) / 2
  estimates <- do.call(rbind, lapply(observed$group, function(g) {
    z <- draws[draws$group == g, , drop = FALSE]; ranks <- z$rank[is.finite(z$rank)]; vals <- z$mean[is.finite(z$mean)]
    rq <- stats::quantile(ranks, c(alpha, 0.5, 1 - alpha), names = FALSE, type = 7)
    data.frame(group = g, observed_mean = observed$mean[observed$group == g], observed_rank = observed$rank[observed$group == g],
               bootstrap_mean = mean(vals), bootstrap_sd = stats::sd(vals), mean_rank = mean(ranks), median_rank = rq[2],
               rank_lower = rq[1], rank_upper = rq[3], probability_best = mean(ranks == 1), stringsAsFactors = FALSE)
  })); rownames(estimates) <- NULL
  SoilHealthUncertainty(estimates = estimates, draws = draws, method = if (is.null(block)) "group_stratified_rank_bootstrap" else "block_rank_bootstrap", source = "ranking",
                        metadata = utils::modifyList(.sh_default_metadata("rank_stability"), list(
                          B = B, conf = conf, seed = as.integer(seed), group = group, value_col = w$value_col,
                          unit_col = w$unit_col, block = block, higher_better = isTRUE(higher_better)
                        )))
}

#' Bootstrap probability that one management group outperforms another
#'
#' @inheritParams soilhealth_rank_stability
#' @param reference_group Optional group name. If supplied, every other group is
#'   compared with this reference; otherwise all pairwise comparisons are returned.
#' @return A data frame with bootstrap differences and probability of being better.
#' @export
soilhealth_superiority <- function(x, group, value_col = NULL, unit_col = NULL, block = NULL,
                                   reference_group = NULL, higher_better = TRUE, B = 999L,
                                   conf = 0.95, seed = 1L) {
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
  out <- lapply(pairs, function(p) {
    a <- dr[dr$group == p[1], c("replicate", "mean")]; b <- dr[dr$group == p[2], c("replicate", "mean")]
    m <- merge(a, b, by = "replicate", suffixes = c("_a", "_b")); diff <- m$mean_a - m$mean_b; better <- if (isTRUE(higher_better)) diff else -diff
    q <- stats::quantile(diff, c(alpha, 1 - alpha), names = FALSE, type = 7)
    data.frame(group_a = p[1], group_b = p[2], observed_difference = rs@estimates$observed_mean[match(p[1], rs@estimates$group)] - rs@estimates$observed_mean[match(p[2], rs@estimates$group)],
               bootstrap_mean_difference = mean(diff), lower = q[1], upper = q[2],
               probability_a_better = mean(better > 0) + 0.5 * mean(better == 0), B = nrow(m), stringsAsFactors = FALSE)
  })
  ans <- do.call(rbind, out); rownames(ans) <- NULL; ans
}
