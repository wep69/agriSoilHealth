.sh_monitor_empty <- function() data.frame(stringsAsFactors = FALSE)

.sh_monitor_time_numeric <- function(x, time_unit = c("native", "year", "occasion")) {
  time_unit <- match.arg(time_unit)
  if (any(is.na(x))) stop("Monitoring time cannot contain missing values.", call. = FALSE)
  if (is.numeric(x)) {
    z <- as.numeric(x)
    unit <- "native_numeric"
  } else if (inherits(x, "Date")) {
    z <- as.numeric(x)
    unit <- "day"
    if (time_unit == "year") {
      z <- z / 365.25
      unit <- "year"
    }
  } else if (inherits(x, "POSIXt")) {
    z <- as.numeric(x) / 86400
    unit <- "day"
    if (time_unit == "year") {
      z <- z / 365.25
      unit <- "year"
    }
  } else {
    ch <- as.character(x)
    num <- suppressWarnings(as.numeric(ch))
    if (all(is.finite(num))) {
      z <- num
      unit <- "native_numeric"
    } else if (is.ordered(x) && time_unit == "occasion") {
      z <- as.numeric(x)
      unit <- "ordered_occasion"
    } else {
      stop("Monitoring time must be numeric, Date, POSIXt, numeric-like text, or an ordered factor used with `time_unit = \"occasion\"`.", call. = FALSE)
    }
  }
  if (length(unique(z)) < 2L) stop("Monitoring requires at least two distinct time points.", call. = FALSE)
  list(value = z, unit = unit)
}

.sh_monitor_source <- function(x, value_col = NULL, unit_col, time_col,
                               indicator = NULL, function_name = NULL,
                               require_ok = TRUE, time_unit = c("native", "year", "occasion")) {
  if (missing(unit_col) || is.null(unit_col) || !is.character(unit_col) || length(unit_col) != 1L || is.na(unit_col) || !nzchar(unit_col)) {
    stop("`unit_col` must explicitly identify the repeatedly observed or independently sampled monitoring unit.", call. = FALSE)
  }
  if (missing(time_col) || is.null(time_col) || !is.character(time_col) || length(time_col) != 1L || is.na(time_col) || !nzchar(time_col)) {
    stop("`time_col` must explicitly identify monitoring time.", call. = FALSE)
  }
  src <- .sh_model_source(x, response = value_col, indicator = indicator,
                          function_name = function_name, require_ok = require_ok)
  d <- src$data
  .sh_assert_columns(d, c(unit_col, time_col), "monitoring columns")
  u <- as.character(d[[unit_col]])
  if (any(is.na(u) | !nzchar(trimws(u)))) stop("Monitoring-unit identifiers cannot be missing or empty.", call. = FALSE)
  if (any(is.na(d[[time_col]]))) stop("Monitoring time cannot be missing.", call. = FALSE)
  key <- paste(u, as.character(d[[time_col]]), sep = "\r")
  if (anyDuplicated(key)) {
    stop("More than one response was found for a monitoring-unit by time combination. Resolve depths, subsamples, technical replicates, or duplicated records before monitoring analysis.", call. = FALSE)
  }
  ti <- .sh_monitor_time_numeric(d[[time_col]], time_unit = match.arg(time_unit))
  d$.sh_monitor_time <- ti$value
  list(data = d, response = src$response, kind = src$kind,
       unit_col = unit_col, time_col = time_col, time_unit = ti$unit)
}

.sh_monitor_groups <- function(d, unit_col, group = NULL) {
  group <- unique(as.character(group))
  group <- group[nzchar(group)]
  if (!length(group)) return(character())
  .sh_assert_columns(d, group, "monitoring group columns")
  for (g in group) {
    if (any(is.na(d[[g]]) | !nzchar(trimws(as.character(d[[g]]))))) {
      stop("Monitoring group columns cannot contain missing or empty values.", call. = FALSE)
    }
    spl <- split(as.character(d[[g]]), as.character(d[[unit_col]]))
    if (any(vapply(spl, function(z) length(unique(z)) > 1L, logical(1)))) {
      stop(sprintf("Monitoring group `%s` changes within at least one monitoring unit. Static grouping variables must remain constant within units.", g), call. = FALSE)
    }
  }
  group
}

.sh_monitor_select_time <- function(d, unit_col, time_col, selector = c("first", "last"), target = NULL, complete = TRUE) {
  selector <- match.arg(selector)
  units <- unique(as.character(d[[unit_col]]))
  out <- vector("list", length(units))
  missing_units <- character()
  for (i in seq_along(units)) {
    u <- units[i]
    ii <- which(as.character(d[[unit_col]]) == u)
    if (!is.null(target)) {
      hit <- ii[as.character(d[[time_col]][ii]) == as.character(target)]
      if (!length(hit)) {
        missing_units <- c(missing_units, u)
        next
      }
      if (length(hit) > 1L) stop("A requested monitoring time occurs more than once within one unit.", call. = FALSE)
      j <- hit[1L]
    } else {
      ord <- order(d$.sh_monitor_time[ii], na.last = NA)
      j <- if (selector == "first") ii[ord[1L]] else ii[ord[length(ord)]]
    }
    out[[i]] <- d[j, , drop = FALSE]
  }
  if (isTRUE(complete) && length(missing_units)) {
    stop(sprintf("Requested monitoring time is absent for %d unit(s): %s.", length(missing_units), paste(utils::head(missing_units, 8L), collapse = ", ")), call. = FALSE)
  }
  out <- out[!vapply(out, is.null, logical(1))]
  if (!length(out)) return(d[FALSE, , drop = FALSE])
  ans <- do.call(rbind, out)
  rownames(ans) <- NULL
  ans
}

.sh_monitor_baseline_table <- function(src, group = NULL, baseline_time = NULL, complete = TRUE) {
  d <- src$data
  group <- .sh_monitor_groups(d, src$unit_col, group)
  b <- .sh_monitor_select_time(d, src$unit_col, src$time_col, selector = "first", target = baseline_time, complete = complete)
  keep <- unique(c(src$unit_col, group, src$time_col, src$response, ".sh_monitor_time"))
  b <- b[keep]
  names(b)[names(b) == src$time_col] <- "baseline_time"
  names(b)[names(b) == src$response] <- "baseline_value"
  names(b)[names(b) == ".sh_monitor_time"] <- ".baseline_time_numeric"
  b
}

.sh_monitor_change_table <- function(src, group = NULL, baseline_time = NULL,
                                     followup_time = NULL, complete = TRUE) {
  d <- src$data
  group <- .sh_monitor_groups(d, src$unit_col, group)
  b <- .sh_monitor_baseline_table(src, group = group, baseline_time = baseline_time, complete = complete)
  f <- .sh_monitor_select_time(d, src$unit_col, src$time_col, selector = "last", target = followup_time, complete = complete)
  keep <- unique(c(src$unit_col, src$time_col, src$response, ".sh_monitor_time"))
  f <- f[keep]
  names(f)[names(f) == src$time_col] <- "followup_time"
  names(f)[names(f) == src$response] <- "followup_value"
  names(f)[names(f) == ".sh_monitor_time"] <- ".followup_time_numeric"
  z <- merge(b, f, by = src$unit_col, all = FALSE, sort = FALSE)
  if (!nrow(z)) stop("No monitoring units contain both baseline and follow-up observations.", call. = FALSE)
  if (any(z$.followup_time_numeric <= z$.baseline_time_numeric)) {
    stop("Follow-up time must occur after baseline time for every analysed unit.", call. = FALSE)
  }
  z$change_absolute <- z$followup_value - z$baseline_value
  zero <- is.finite(z$baseline_value) & z$baseline_value == 0
  z$change_relative <- ifelse(zero, NA_real_, z$change_absolute / z$baseline_value)
  z$change_percent <- 100 * z$change_relative
  z$change_status <- ifelse(zero, "baseline_zero_relative_undefined",
                            ifelse(is.finite(z$change_absolute), "ok", "nonfinite_change"))
  z$.baseline_time_numeric <- NULL
  z$.followup_time_numeric <- NULL
  z
}

.sh_monitor_metadata <- function(source, src, group = NULL, extra = list()) {
  utils::modifyList(.sh_default_metadata(source), c(list(
    input_kind = src$kind,
    response = src$response,
    unit_col = src$unit_col,
    time_col = src$time_col,
    time_unit = src$time_unit,
    group = unique(as.character(group))
  ), extra))
}

#' Establish monitoring baselines for soil health outcomes
#'
#' Selects one baseline observation per declared monitoring unit. When
#' `baseline_time` is omitted, the earliest defensibly ordered observation is
#' used for each unit. A common baseline can be required by supplying an exact
#' `baseline_time`.
#'
#' @param x Soil-health data, scores, functions, index, or compatible data frame.
#' @param value_col Numeric response column. Inferred for package objects.
#' @param unit_col Monitoring-unit identifier.
#' @param time_col Monitoring-time column.
#' @param baseline_time Optional exact common baseline time.
#' @param group Optional static grouping columns.
#' @param indicator Optional indicator selected from long-format input.
#' @param function_name Optional soil function selected from function scores.
#' @param require_ok For score objects, retain only rows with `score_status == "ok"`.
#' @param time_unit Time scale used to order observations.
#' @param complete Require every monitoring unit to contain the requested baseline.
#' @return A `SoilHealthMonitoring` object.
#' @export
soilhealth_baseline <- function(x, value_col = NULL, unit_col, time_col,
                                baseline_time = NULL, group = NULL,
                                indicator = NULL, function_name = NULL,
                                require_ok = TRUE,
                                time_unit = c("native", "year", "occasion"),
                                complete = TRUE) {
  src <- .sh_monitor_source(x, value_col, unit_col, time_col, indicator, function_name,
                            require_ok, time_unit = match.arg(time_unit))
  b <- .sh_monitor_baseline_table(src, group = group, baseline_time = baseline_time, complete = complete)
  SoilHealthMonitoring(
    observations = src$data, estimates = b, baseline = b,
    changes = .sh_monitor_empty(), fit = NULL, method = "baseline",
    response = src$response, unit = src$unit_col, time = src$time_col,
    metadata = .sh_monitor_metadata("monitoring_baseline", src, group,
      list(baseline_mode = if (is.null(baseline_time)) "unit_first" else "common_time",
           baseline_time = baseline_time, complete = complete))
  )
}

#' Calculate paired changes through time
#'
#' Computes absolute, relative, and percent change within each declared
#' monitoring unit. Relative and percent change are undefined when baseline is
#' zero. The function does not interpret within-group significance.
#'
#' @inheritParams soilhealth_baseline
#' @param followup_time Optional exact follow-up time. If omitted, the latest
#'   ordered observation for each unit is used.
#' @param scale Change scale copied to the generic `change` column.
#' @return A `SoilHealthMonitoring` object.
#' @export
soilhealth_change <- function(x, value_col = NULL, unit_col, time_col,
                              baseline_time = NULL, followup_time = NULL,
                              group = NULL, indicator = NULL, function_name = NULL,
                              require_ok = TRUE,
                              time_unit = c("native", "year", "occasion"),
                              complete = TRUE,
                              scale = c("absolute", "relative", "percent")) {
  scale <- match.arg(scale)
  src <- .sh_monitor_source(x, value_col, unit_col, time_col, indicator, function_name,
                            require_ok, time_unit = match.arg(time_unit))
  b <- .sh_monitor_baseline_table(src, group = group, baseline_time = baseline_time, complete = complete)
  z <- .sh_monitor_change_table(src, group = group, baseline_time = baseline_time,
                                followup_time = followup_time, complete = complete)
  z$change <- z[[paste0("change_", scale)]]
  SoilHealthMonitoring(
    observations = src$data, estimates = z, baseline = b, changes = z,
    fit = NULL, method = "change", response = src$response,
    unit = src$unit_col, time = src$time_col,
    metadata = .sh_monitor_metadata("monitoring_change", src, group,
      list(baseline_time = baseline_time, followup_time = followup_time,
           change_scale = scale, complete = complete))
  )
}

#' Describe unit-level soil health trajectories
#'
#' Fits a separate descriptive linear trajectory to every monitoring unit.
#' Slopes are summaries, not treatment-effect tests. At least `min_times`
#' distinct observations are required for a slope.
#'
#' @inheritParams soilhealth_baseline
#' @param min_times Minimum distinct times required per unit.
#' @return A `SoilHealthMonitoring` object containing unit-level slopes and
#'   first-to-last changes.
#' @export
soilhealth_trajectory <- function(x, value_col = NULL, unit_col, time_col,
                                  group = NULL, indicator = NULL, function_name = NULL,
                                  require_ok = TRUE,
                                  time_unit = c("native", "year", "occasion"),
                                  min_times = 3L) {
  if (!is.numeric(min_times) || length(min_times) != 1L || is.na(min_times) || min_times < 2L || min_times %% 1 != 0) {
    stop("`min_times` must be one integer of at least 2.", call. = FALSE)
  }
  src <- .sh_monitor_source(x, value_col, unit_col, time_col, indicator, function_name,
                            require_ok, time_unit = match.arg(time_unit))
  d <- src$data
  group <- .sh_monitor_groups(d, src$unit_col, group)
  units <- unique(as.character(d[[src$unit_col]]))
  rows <- lapply(units, function(u) {
    ii <- which(as.character(d[[src$unit_col]]) == u & is.finite(d[[src$response]]))
    z <- d[ii, , drop = FALSE]
    z <- z[order(z$.sh_monitor_time), , drop = FALSE]
    n_time <- length(unique(z$.sh_monitor_time))
    base <- data.frame(unit_id = u, n_time = n_time, stringsAsFactors = FALSE)
    names(base)[1L] <- src$unit_col
    if (length(group) && nrow(z)) for (g in group) base[[g]] <- z[[g]][1L]
    if (!nrow(z)) {
      base$first_time <- NA_character_; base$last_time <- NA_character_
      base$first_value <- NA_real_; base$last_value <- NA_real_; base$change_absolute <- NA_real_
      base$slope <- NA_real_; base$r_squared <- NA_real_; base$status <- "no_finite_values"
      return(base)
    }
    base$first_time <- as.character(z[[src$time_col]][1L])
    base$last_time <- as.character(z[[src$time_col]][nrow(z)])
    base$first_value <- z[[src$response]][1L]
    base$last_value <- z[[src$response]][nrow(z)]
    base$change_absolute <- base$last_value - base$first_value
    if (n_time < min_times) {
      base$slope <- NA_real_; base$r_squared <- NA_real_; base$status <- "insufficient_times"
    } else {
      # Closed-form slope/R-squared: summary(lm()) leaks an
      # "essentially perfect fit" warning for exact trajectories; the
      # perfect/constant cases are reported through `status` instead.
      tt <- z$.sh_monitor_time; yy <- z[[src$response]]
      sxx <- sum((tt - mean(tt))^2); syy <- sum((yy - mean(yy))^2)
      base$slope <- if (sxx > 0) sum((tt - mean(tt)) * (yy - mean(yy))) / sxx else NA_real_
      base$r_squared <- if (syy > 0 && is.finite(base$slope)) (base$slope^2 * sxx) / syy else NA_real_
      base$status <- if (syy == 0) "constant_values"
                     else if (is.finite(base$r_squared) && base$r_squared >= 1 - 1e-12) "perfect_linear_fit"
                     else "ok"
    }
    base
  })
  est <- do.call(rbind, rows); rownames(est) <- NULL
  SoilHealthMonitoring(
    observations = d, estimates = est, baseline = .sh_monitor_empty(),
    changes = .sh_monitor_empty(), fit = NULL, method = "trajectory",
    response = src$response, unit = src$unit_col, time = src$time_col,
    metadata = .sh_monitor_metadata("monitoring_trajectory", src, group,
      list(min_times = as.integer(min_times), slope_interpretation = "descriptive_unit_level"))
  )
}

.sh_monitor_coef_table <- function(fit, engine) {
  if (engine == "lm") {
    tb <- as.data.frame(summary(fit)$coefficients)
    tb$term <- rownames(tb); rownames(tb) <- NULL
    names(tb)[1:4] <- c("estimate", "std_error", "statistic", "p_value")
    tb <- tb[c("term", "estimate", "std_error", "statistic", "p_value")]
    tb$df <- stats::df.residual(fit)
    return(tb[c("term", "estimate", "std_error", "df", "statistic", "p_value")])
  }
  tb <- as.data.frame(summary(fit)$tTable)
  tb$term <- rownames(tb); rownames(tb) <- NULL
  nms <- names(tb)
  names(tb)[match("Value", nms)] <- "estimate"
  names(tb)[match("Std.Error", nms)] <- "std_error"
  names(tb)[match("DF", nms)] <- "df"
  names(tb)[match("t-value", nms)] <- "statistic"
  names(tb)[match("p-value", nms)] <- "p_value"
  tb[c("term", "estimate", "std_error", "df", "statistic", "p_value")]
}

#' Estimate temporal trends in soil health outcomes
#'
#' Fits a linear time trend. With repeated observations of the same monitoring
#' unit, `method = "mixed"` uses a random unit intercept and an explicit residual
#' correlation structure through `nlme`. `method = "lm"` is permitted only when
#' monitoring units are independent across time.
#'
#' @inheritParams soilhealth_baseline
#' @param method `auto`, `mixed`, or `lm`. `auto` selects `mixed` when units are
#'   repeatedly observed and `lm` otherwise.
#' @param correlation Residual correlation for mixed longitudinal models.
#' @param block Optional static block column included as a fixed adjustment.
#' @param min_times Minimum number of distinct monitoring times.
#' @param ... Additional arguments passed to `nlme::lme()` for mixed trends.
#' @return A `SoilHealthMonitoring` object with coefficient estimates and the
#'   fitted model retained in `@fit`.
#' @export
soilhealth_trend <- function(x, value_col = NULL, unit_col, time_col,
                             group = NULL, block = NULL,
                             indicator = NULL, function_name = NULL,
                             require_ok = TRUE,
                             time_unit = c("native", "year", "occasion"),
                             method = c("auto", "mixed", "lm"),
                             correlation = c("ar1", "compound_symmetry", "independent"),
                             min_times = 3L, ...) {
  method <- match.arg(method); correlation <- match.arg(correlation)
  if (!is.numeric(min_times) || length(min_times) != 1L || is.na(min_times) || min_times < 2L || min_times %% 1 != 0) stop("`min_times` must be one integer of at least 2.", call. = FALSE)
  src <- .sh_monitor_source(x, value_col, unit_col, time_col, indicator, function_name,
                            require_ok, time_unit = match.arg(time_unit))
  d <- src$data
  if (length(unique(d$.sh_monitor_time)) < min_times) stop("Too few distinct monitoring times for the requested trend model.", call. = FALSE)
  group <- .sh_monitor_groups(d, src$unit_col, group)
  if (length(group) > 1L) stop("`soilhealth_trend()` accepts at most one primary grouping column for the time interaction.", call. = FALSE)
  block <- unique(as.character(block)); block <- block[nzchar(block)]
  if (length(block) > 1L) stop("`block` must be NULL or one column name.", call. = FALSE)
  if (length(block)) .sh_monitor_groups(d, src$unit_col, block)
  repeated <- anyDuplicated(as.character(d[[src$unit_col]])) > 0L
  if (method == "auto") method <- if (repeated) "mixed" else "lm"
  if (method == "lm" && repeated) stop("Repeated monitoring units cannot be analysed with `method = \"lm\"`. Use a mixed longitudinal trend.", call. = FALSE)
  if (method == "mixed" && !repeated) stop("A mixed longitudinal trend requires at least one monitoring unit observed at multiple times.", call. = FALSE)

  terms <- ".sh_monitor_time"
  if (length(group)) terms <- paste(.sh_bt(group), "* .sh_monitor_time")
  if (length(block)) terms <- paste(terms, "+", .sh_bt(block))
  fm <- stats::as.formula(paste(.sh_bt(src$response), "~", terms), env = parent.frame())
  if (length(group)) d[[group]] <- as.factor(d[[group]])
  if (length(block)) d[[block]] <- as.factor(d[[block]])

  if (method == "lm") {
    fit <- stats::lm(fm, data = d, na.action = stats::na.exclude)
    est <- .sh_monitor_coef_table(fit, "lm")
    cor_label <- "independent"
  } else {
    .sh_require_optional("nlme", "for repeated longitudinal trend models")
    random <- stats::as.formula(paste("~ 1 |", .sh_bt(src$unit_col)), env = parent.frame())
    cor_obj <- NULL
    if (correlation == "ar1") cor_obj <- nlme::corAR1(form = stats::as.formula(paste("~ .sh_monitor_time |", .sh_bt(src$unit_col))))
    if (correlation == "compound_symmetry") cor_obj <- nlme::corCompSymm(form = stats::as.formula(paste("~ 1 |", .sh_bt(src$unit_col))))
    fit <- nlme::lme(fixed = fm, random = random, correlation = cor_obj, data = d,
                     method = "REML", na.action = stats::na.exclude, ...)
    est <- .sh_monitor_coef_table(fit, "nlme")
    cor_label <- correlation
  }
  SoilHealthMonitoring(
    observations = d, estimates = est, baseline = .sh_monitor_empty(),
    changes = .sh_monitor_empty(), fit = fit, method = "trend",
    response = src$response, unit = src$unit_col, time = src$time_col,
    metadata = .sh_monitor_metadata("monitoring_trend", src, group,
      list(engine = method, correlation = cor_label, block = block,
           min_times = as.integer(min_times), trend_form = paste(deparse(fm), collapse = " "),
           inference_note = "Trend coefficients describe the declared time model; treatment effects require the design and interaction structure to be scientifically defensible."))
  )
}

#' Minimum detectable mean change for paired soil monitoring
#'
#' Estimates the smallest paired mean difference detectable with the declared
#' sample size, variance of within-unit differences, significance level, and
#' power. This is a group-level detectable mean change, not an individual
#' measurement-error threshold.
#'
#' @inheritParams soilhealth_change
#' @param alpha Type I error rate.
#' @param power Target statistical power.
#' @param direction `two.sided`, `increase`, or `decrease`.
#' @param planning_sd Optional planning standard deviation of within-unit
#'   differences, from a pilot study or design calculation. When supplied, the
#'   minimum detectable change is computed from this a priori value
#'   (`mdc_basis = "planning_sd"`) instead of the observed sample standard
#'   deviation (`mdc_basis = "posthoc_observed_sd"`). A post-hoc MDC computed
#'   from the same sample it then classifies is descriptive only and is
#'   typically far above the threshold at which the confidence interval
#'   excludes zero; prefer a planning value for decisions.
#' @return A `SoilHealthMonitoring` object with observed paired change,
#'   confidence interval, and minimum detectable mean change.
#' @export
soilhealth_mdc <- function(x, value_col = NULL, unit_col, time_col,
                           baseline_time = NULL, followup_time = NULL,
                           group = NULL, indicator = NULL, function_name = NULL,
                           require_ok = TRUE,
                           time_unit = c("native", "year", "occasion"),
                           complete = TRUE, alpha = 0.05, power = 0.80,
                           direction = c("two.sided", "increase", "decrease"),
                           planning_sd = NULL) {
  direction <- match.arg(direction)
  if (!is.numeric(alpha) || length(alpha) != 1L || is.na(alpha) || alpha <= 0 || alpha >= 1) stop("`alpha` must be one number in (0, 1).", call. = FALSE)
  if (!is.numeric(power) || length(power) != 1L || is.na(power) || power <= 0 || power >= 1) stop("`power` must be one number in (0, 1).", call. = FALSE)
  if (!is.null(planning_sd) && (!is.numeric(planning_sd) || length(planning_sd) != 1L || !is.finite(planning_sd) || planning_sd <= 0)) {
    stop("`planning_sd` must be NULL or one positive finite planning standard deviation.", call. = FALSE)
  }
  src <- .sh_monitor_source(x, value_col, unit_col, time_col, indicator, function_name,
                            require_ok, time_unit = match.arg(time_unit))
  group <- .sh_monitor_groups(src$data, src$unit_col, group)
  b <- .sh_monitor_baseline_table(src, group = group, baseline_time = baseline_time, complete = complete)
  z <- .sh_monitor_change_table(src, group = group, baseline_time = baseline_time,
                                followup_time = followup_time, complete = complete)
  if (!length(group)) {
    spl <- list(all = seq_len(nrow(z)))
  } else {
    key <- .sh_safe_key(z, group)
    spl <- split(seq_len(nrow(z)), key)
  }
  rows <- lapply(spl, function(ii) {
    zz <- z$change_absolute[ii]
    zz <- zz[is.finite(zz)]
    n <- length(zz)
    base <- if (length(group)) z[ii[1L], group, drop = FALSE] else data.frame(.all = "all", stringsAsFactors = FALSE)
    base$n_pairs <- n
    base$observed_mean_change <- if (n) mean(zz) else NA_real_
    base$sd_difference <- if (n > 1L) stats::sd(zz) else NA_real_
    base$se_mean_change <- if (n > 1L) base$sd_difference / sqrt(n) else NA_real_
    base$mdc_basis <- if (!is.null(planning_sd)) "planning_sd" else "posthoc_observed_sd"
    if (n < 3L || !is.finite(base$sd_difference)) {
      base$lower <- NA_real_; base$upper <- NA_real_; base$minimum_detectable_mean_change <- NA_real_
      base$power_message <- NA_character_; base$status <- "insufficient_pairs"
      return(base)
    }
    crit <- stats::qt(1 - alpha / 2, df = n - 1L)
    base$lower <- base$observed_mean_change - crit * base$se_mean_change
    base$upper <- base$observed_mean_change + crit * base$se_mean_change
    alt <- if (direction == "two.sided") "two.sided" else "one.sided"
    sd_for_mdc <- if (!is.null(planning_sd)) planning_sd else base$sd_difference
    if (sd_for_mdc == 0) {
      # Identical paired differences carry no variability information; an
      # MDC of zero would manufacture certainty.
      warning("Paired differences have zero variance in at least one group; the minimum detectable change is not estimable there (status = \"zero_variance\"), not zero.", call. = FALSE)
      mdc <- NA_real_
      power_message <- NA_character_
      status <- "zero_variance"
    } else {
      pw <- tryCatch(
        stats::power.t.test(
          n = n, delta = NULL, sd = sd_for_mdc, sig.level = alpha,
          power = power, type = "paired", alternative = alt
        ),
        error = function(e) e
      )
      if (inherits(pw, "error")) {
        mdc <- NA_real_
        power_message <- conditionMessage(pw)
        status <- "power_calculation_failed"
      } else {
        mdc <- pw$delta
        power_message <- NA_character_
        status <- "ok"
      }
    }
    base$minimum_detectable_mean_change <- abs(as.numeric(mdc))
    base$power_message <- power_message
    base$status <- status
    base
  })
  est <- do.call(rbind, rows); rownames(est) <- NULL
  if (!length(group)) est$.all <- NULL
  SoilHealthMonitoring(
    observations = src$data, estimates = est, baseline = b, changes = z,
    fit = NULL, method = "mdc", response = src$response,
    unit = src$unit_col, time = src$time_col,
    metadata = .sh_monitor_metadata("monitoring_mdc", src, group,
      list(alpha = alpha, power = power, direction = direction, planning_sd = planning_sd,
           mdc_basis = if (!is.null(planning_sd)) "planning_sd" else "posthoc_observed_sd",
           baseline_time = baseline_time, followup_time = followup_time,
           estimand = "minimum_detectable_mean_change_paired_design",
           interpretation = "group_mean_change_not_individual_measurement_error"))
  )
}

#' Classify mean changes relative to a detectable-change threshold
#'
#' Applies directional interpretation to the group-level results returned by
#' [soilhealth_mdc()]. Classification is three-way so that positive evidence
#' below the detectable-change threshold is never hidden: a change can exceed
#' the MDC, fall below the MDC while its confidence interval still excludes
#' zero (`*_below_mdc_ci_excludes_zero`), or be inconclusive
#' (`inconclusive_within_mdc`, interval includes zero). This replaces the
#' version 1.0.0 `within_mdc` label, which merged the last two situations.
#'
#' @param x A `SoilHealthMonitoring` object returned by [soilhealth_mdc()].
#' @param direction `higher_better`, `lower_better`, or `neutral`.
#' @return A `SoilHealthMonitoring` object with a `change_classification` column.
#' @export
soilhealth_change_classify <- function(x, direction = c("higher_better", "lower_better", "neutral")) {
  direction <- match.arg(direction)
  if (!.sh_is_monitoring(x) || !identical(x@method, "mdc")) stop("`x` must be a SoilHealthMonitoring object returned by soilhealth_mdc().", call. = FALSE)
  z <- x@estimates
  need <- c("observed_mean_change", "minimum_detectable_mean_change", "status")
  .sh_assert_columns(z, need, "MDC result columns")
  if (!all(c("lower", "upper") %in% names(z))) { z$lower <- NA_real_; z$upper <- NA_real_ }
  cls <- rep("not_estimable", nrow(z))
  ok <- z$status == "ok" & is.finite(z$observed_mean_change) & is.finite(z$minimum_detectable_mean_change)
  mdc <- z$minimum_detectable_mean_change
  chg <- z$observed_mean_change
  ci_pos <- is.finite(z$lower) & z$lower > 0
  ci_neg <- is.finite(z$upper) & z$upper < 0
  labels <- switch(direction,
    neutral = c(pos = "increase", neg = "decrease"),
    higher_better = c(pos = "improvement", neg = "degradation"),
    lower_better = c(pos = "degradation", neg = "improvement"))
  cls[ok & chg > mdc] <- paste0(labels[["pos"]], "_exceeds_mdc")
  cls[ok & chg < -mdc] <- paste0(labels[["neg"]], "_exceeds_mdc")
  within <- ok & abs(chg) <= mdc
  cls[within & ci_pos] <- paste0(labels[["pos"]], "_below_mdc_ci_excludes_zero")
  cls[within & ci_neg] <- paste0(labels[["neg"]], "_below_mdc_ci_excludes_zero")
  cls[within & !ci_pos & !ci_neg] <- "inconclusive_within_mdc"
  z$change_classification <- cls
  SoilHealthMonitoring(
    observations = x@observations, estimates = z, baseline = x@baseline,
    changes = x@changes, fit = x@fit, method = "change_classification",
    response = x@response, unit = x@unit, time = x@time,
    metadata = utils::modifyList(x@metadata, list(classification_direction = direction,
      classification_note = "Three-way group mean classification relative to the design-specific MDC and its confidence interval; not an individual soil-sample threshold. A post-hoc MDC (mdc_basis = posthoc_observed_sd) is descriptive only."))
  )
}

.sh_monitor_time_summary <- function(d, response, time_col, group = NULL, conf = 0.95) {
  conf <- .sh_check_conf(conf)
  group <- unique(as.character(group))
  by <- c(group, time_col)
  key <- .sh_safe_key(d, by)
  spl <- split(seq_len(nrow(d)), key)
  rows <- lapply(spl, function(ii) {
    z <- d[[response]][ii]
    z <- z[is.finite(z)]
    base <- d[ii[1L], by, drop = FALSE]
    n <- length(z)
    base$.sh_order <- d$.sh_monitor_time[ii[1L]]
    base$n_units <- n
    base$mean <- if (n) mean(z) else NA_real_
    base$sd <- if (n > 1L) stats::sd(z) else NA_real_
    base$se <- if (n > 1L) base$sd / sqrt(n) else NA_real_
    if (n > 1L) {
      crit <- stats::qt(1 - (1 - conf) / 2, df = n - 1L)
      base$lower <- base$mean - crit * base$se
      base$upper <- base$mean + crit * base$se
    } else {
      base$lower <- NA_real_; base$upper <- NA_real_
    }
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  ord <- do.call(order, c(out[group], list(out$.sh_order)))
  out <- out[ord, , drop = FALSE]
  out$.sh_order <- NULL
  rownames(out) <- NULL
  out
}

#' Build a descriptive soil health monitoring summary
#'
#' Combines time-specific summaries with explicit baseline and first-to-last or
#' requested paired changes. Inferential treatment-by-time analysis remains the
#' responsibility of [soilhealth_trend()] or [soilhealth_repeated()].
#'
#' @inheritParams soilhealth_change
#' @param conf Confidence level for descriptive mean intervals at each time.
#' @return A `SoilHealthMonitoring` object containing time summaries, baseline,
#'   and paired change tables.
#' @export
soilhealth_monitor <- function(x, value_col = NULL, unit_col, time_col,
                               group = NULL, baseline_time = NULL,
                               followup_time = NULL, indicator = NULL,
                               function_name = NULL, require_ok = TRUE,
                               time_unit = c("native", "year", "occasion"),
                               complete = TRUE, conf = 0.95) {
  src <- .sh_monitor_source(x, value_col, unit_col, time_col, indicator, function_name,
                            require_ok, time_unit = match.arg(time_unit))
  group <- .sh_monitor_groups(src$data, src$unit_col, group)
  b <- .sh_monitor_baseline_table(src, group = group, baseline_time = baseline_time, complete = complete)
  z <- .sh_monitor_change_table(src, group = group, baseline_time = baseline_time,
                                followup_time = followup_time, complete = complete)
  est <- .sh_monitor_time_summary(src$data, src$response, src$time_col, group = group, conf = conf)
  SoilHealthMonitoring(
    observations = src$data, estimates = est, baseline = b, changes = z,
    fit = NULL, method = "monitor", response = src$response,
    unit = src$unit_col, time = src$time_col,
    metadata = .sh_monitor_metadata("monitoring_summary", src, group,
      list(conf = conf, interval = "t_based_descriptive_mean_interval",
           baseline_time = baseline_time, followup_time = followup_time,
           inference_note = "Descriptive time intervals do not replace a design-aware treatment-by-time model."))
  )
}
