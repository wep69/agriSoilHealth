#' Score a more-is-better indicator
#'
#' @param value Numeric measurement values.
#' @param low Value associated with the low end of the scoring scale.
#' @param high Value associated with the high end of the scoring scale.
#' @param curve Linear or logistic response.
#' @param steepness Logistic steepness on the standardised low-to-high interval.
#' @param clamp Constrain scores to [0, 1].
#' @return Numeric scores.
#' @export
soilhealth_score_more <- function(value, low, high, curve = c("linear", "logistic"), steepness = 8, clamp = TRUE) {
  curve <- match.arg(curve)
  if (!is.numeric(value)) stop("`value` must be numeric.", call. = FALSE)
  if (!is.numeric(low) || !is.numeric(high) || length(low) != 1L || length(high) != 1L ||
      is.na(low) || is.na(high) || !is.finite(low) || !is.finite(high) || high <= low) {
    stop("`low` and `high` must be finite scalar anchors with high > low.", call. = FALSE)
  }
  if (!is.numeric(steepness) || length(steepness) != 1L || is.na(steepness) || !is.finite(steepness) || steepness <= 0) stop("`steepness` must be finite and positive.", call. = FALSE)
  z <- (value - low) / (high - low)
  score <- if (curve == "linear") z else 1 / (1 + exp(-steepness * (z - 0.5)))
  if (isTRUE(clamp)) score <- .sh_clip01(score)
  score
}

#' Score a less-is-better indicator
#'
#' @inheritParams soilhealth_score_more
#' @return Numeric scores.
#' @export
soilhealth_score_less <- function(value, low, high, curve = c("linear", "logistic"), steepness = 8, clamp = TRUE) {
  1 - soilhealth_score_more(value, low = low, high = high, curve = curve, steepness = steepness, clamp = clamp)
}

#' Score an indicator around a declared optimum
#'
#' @param value Numeric values.
#' @param optimum Declared optimum.
#' @param tolerance Positive distance controlling decline away from the optimum.
#' @param shape Triangular or Gaussian response.
#' @return Numeric scores in [0, 1].
#' @export
soilhealth_score_optimum <- function(value, optimum, tolerance, shape = c("triangular", "gaussian")) {
  shape <- match.arg(shape)
  if (!is.numeric(value)) stop("`value` must be numeric.", call. = FALSE)
  if (!is.numeric(optimum) || length(optimum) != 1L || is.na(optimum) || !is.finite(optimum)) stop("`optimum` must be one finite numeric value.", call. = FALSE)
  if (!is.numeric(tolerance) || length(tolerance) != 1L || is.na(tolerance) || !is.finite(tolerance) || tolerance <= 0) stop("`tolerance` must be finite and positive.", call. = FALSE)
  z <- abs(value - optimum) / tolerance
  if (shape == "triangular") .sh_clip01(1 - z) else exp(-0.5 * z^2)
}

#' Score an indicator with an ideal range
#'
#' @param value Numeric values.
#' @param outer_low,ideal_low,ideal_high,outer_high Ordered anchors. The ideal
#'   interval receives score 1 and values outside the outer interval score 0.
#' @return Numeric scores in [0, 1].
#' @export
soilhealth_score_range <- function(value, outer_low, ideal_low, ideal_high, outer_high) {
  if (!is.numeric(value)) stop("`value` must be numeric.", call. = FALSE)
  anchors <- list(outer_low, ideal_low, ideal_high, outer_high)
  if (any(vapply(anchors, length, integer(1)) != 1L)) stop("Range anchors must be numeric scalars.", call. = FALSE)
  a <- unlist(anchors, use.names = FALSE)
  if (!is.numeric(a) || any(is.na(a)) || any(!is.finite(a)) || !all(diff(a) > 0)) stop("Range anchors must satisfy outer_low < ideal_low < ideal_high < outer_high.", call. = FALSE)
  out <- rep(NA_real_, length(value))
  ok <- !is.na(value)
  out[ok & value <= outer_low] <- 0
  out[ok & value >= outer_high] <- 0
  left <- ok & value > outer_low & value < ideal_low
  out[left] <- (value[left] - outer_low) / (ideal_low - outer_low)
  mid <- ok & value >= ideal_low & value <= ideal_high
  out[mid] <- 1
  right <- ok & value > ideal_high & value < outer_high
  out[right] <- (outer_high - value[right]) / (outer_high - ideal_high)
  out
}

#' Trapezoidal fuzzy membership score
#'
#' @param value Numeric values.
#' @param a,b,c,d Ordered trapezoidal anchors with a < b <= c < d.
#' @return Numeric membership scores in [0, 1].
#' @export
soilhealth_score_fuzzy <- function(value, a, b, c, d) {
  if (!is.numeric(value)) stop("`value` must be numeric.", call. = FALSE)
  vals <- list(a, b, c, d)
  if (any(vapply(vals, length, integer(1)) != 1L)) stop("Fuzzy anchors must be numeric scalars.", call. = FALSE)
  anchors <- unlist(vals, use.names = FALSE)
  if (!is.numeric(anchors) || any(is.na(anchors)) || any(!is.finite(anchors)) || !(a < b && b <= c && c < d)) stop("Fuzzy anchors must satisfy a < b <= c < d.", call. = FALSE)
  out <- rep(NA_real_, length(value)); ok <- !is.na(value)
  out[ok & (value <= a | value >= d)] <- 0
  left <- ok & value > a & value < b; out[left] <- (value[left] - a) / (b - a)
  mid <- ok & value >= b & value <= c; out[mid] <- 1
  right <- ok & value > c & value < d; out[right] <- (d - value[right]) / (d - c)
  out
}

#' Apply a user-defined scoring function
#'
#' @param value Numeric values.
#' @param fun Function returning one score per input value.
#' @param ... Additional arguments passed to `fun`.
#' @param clamp Constrain returned scores to [0, 1].
#' @return Numeric scores.
#' @export
soilhealth_score_custom <- function(value, fun, ..., clamp = TRUE) {
  if (!is.numeric(value)) stop("`value` must be numeric.", call. = FALSE)
  if (!is.function(fun)) stop("`fun` must be a function.", call. = FALSE)
  out <- fun(value, ...)
  if (!is.numeric(out) || length(out) != length(value)) stop("`fun` must return one numeric score per input value.", call. = FALSE)
  if (any(!is.finite(out) & !is.na(out))) stop("Custom scoring returned non-finite values.", call. = FALSE)
  if (isTRUE(clamp)) out <- .sh_clip01(out)
  out
}

#' Score observations by empirical reference percentile
#'
#' Percentile scoring is automatic only for registry directions `more` and
#' `less`. Indicators declared `optimum`, `range`, `context`, or `none` are not
#' assigned an empirical score because a reference distribution alone does not
#' establish an agronomic optimum.
#'
#' @param x Study data.
#' @param reference A `SoilHealthReference` object.
#' @param direction Optional scalar or named character vector overriding
#'   registry direction. Only `more` and `less` are accepted here.
#' @param ties Empirical percentile convention.
#' @return A row-aligned data frame with score provenance.
#' @export
soilhealth_score_reference <- function(x, reference, direction = NULL, ties = c("midrank", "upper", "lower")) {
  ties <- match.arg(ties)
  d <- .sh_df(x)
  pct <- soilhealth_percentile(d, reference, ties = ties)
  reg <- soilhealth_indicators()
  dir <- rep(NA_character_, nrow(d))
  canon <- .sh_match_indicator(d$indicator, reg)
  hit <- !is.na(canon)
  dir[hit] <- reg$direction[match(canon[hit], reg$name)]
  if (!is.null(direction)) {
    direction <- as.character(direction)
    if (any(is.na(direction) | !direction %in% c("more", "less"))) {
      stop("`direction` overrides for empirical scoring must be `more` or `less`.", call. = FALSE)
    }
    if (length(direction) == 1L && is.null(names(direction))) dir[] <- direction
    else {
      if (is.null(names(direction)) || any(!nzchar(names(direction)))) stop("Multi-value `direction` must be named by indicator.", call. = FALSE)
      for (nm in names(direction)) dir[as.character(d$indicator) == nm] <- direction[[nm]]
    }
  }
  score <- rep(NA_real_, nrow(d)); status <- pct$status
  ok <- pct$status == "ok" & dir %in% c("more", "less")
  score[ok & dir == "more"] <- pct$percentile[ok & dir == "more"]
  score[ok & dir == "less"] <- 1 - pct$percentile[ok & dir == "less"]
  unsupported <- pct$status == "ok" & (is.na(dir) | !dir %in% c("more", "less"))
  status[unsupported] <- "direction_requires_explicit_rule"
  data.frame(row = seq_len(nrow(d)), indicator = as.character(d$indicator), direction = dir,
             percentile = pct$percentile, score = score, reference_n = pct$reference_n,
             reference_unit = pct$reference_unit, score_status = status, stringsAsFactors = FALSE)
}

.sh_apply_score_rule <- function(value, rule) {
  type <- .sh_rule_type(rule)
  args <- rule; args$type <- NULL; args$unit <- NULL
  if (type == "more") return(do.call(soilhealth_score_more, c(list(value = value), args)))
  if (type == "less") return(do.call(soilhealth_score_less, c(list(value = value), args)))
  if (type == "optimum") return(do.call(soilhealth_score_optimum, c(list(value = value), args)))
  if (type == "range") return(do.call(soilhealth_score_range, c(list(value = value), args)))
  if (type == "fuzzy") return(do.call(soilhealth_score_fuzzy, c(list(value = value), args)))
  if (type == "custom") return(do.call(soilhealth_score_custom, c(list(value = value), args)))
  stop(paste0("Unsupported scoring rule type: ", type, "."), call. = FALSE)
}

#' Score individual soil health indicators with explicit provenance
#'
#' @param x Study data.
#' @param method `percentile` for empirical reference scoring or `rules` for
#'   explicit user-supplied scoring rules.
#' @param reference Required for percentile scoring.
#' @param rules Named list of indicator scoring rules when `method = "rules"`.
#' @param direction Optional direction override for percentile scoring.
#' @param ties Percentile convention.
#' @param metadata Optional provenance metadata.
#' @return A `SoilHealthScores` object. This function does not combine scores;
#'   optional synthesis is performed separately by the version 0.3.0 API.
#' @export
soilhealth_score <- function(x, method = c("percentile", "rules"), reference = NULL, rules = NULL,
                             direction = NULL, ties = c("midrank", "upper", "lower"), metadata = list()) {
  method <- match.arg(method); ties <- match.arg(ties)
  d <- .sh_df(x)
  .sh_assert_columns(d, c("indicator", "value", "unit"), "scoring columns")
  if (!is.numeric(d$value)) stop("`value` must be numeric.", call. = FALSE)
  out <- d
  out$score <- NA_real_
  out$scoring_method <- method
  out$score_status <- "not_scored"
  out$score_direction <- NA_character_
  out$score_rule_unit <- NA_character_
  out$reference_percentile <- NA_real_
  out$reference_n <- NA_integer_
  out$reference_unit <- NA_character_
  ref_list <- list()
  if (method == "percentile") {
    if (!.sh_is_reference(reference)) stop("`reference` is required for percentile scoring.", call. = FALSE)
    z <- soilhealth_score_reference(d, reference, direction = direction, ties = ties)
    out$score <- z$score
    out$score_status <- z$score_status
    out$score_direction <- z$direction
    out$reference_percentile <- z$percentile
    out$reference_n <- z$reference_n
    out$reference_unit <- z$reference_unit
    ref_list <- list(object = reference, type = reference@type, strata = reference@strata)
  } else {
    if (!is.list(rules) || !length(rules) || is.null(names(rules)) || any(!nzchar(names(rules)))) stop("`rules` must be a named list indexed by indicator.", call. = FALSE)
    reg <- soilhealth_indicators()
    for (nm in names(rules)) {
      idx <- !is.na(out$indicator) & as.character(out$indicator) == nm
      if (!any(idx)) next
      rule <- rules[[nm]]
      target_unit <- if (!is.null(rule$unit)) .sh_normalize_unit(rule$unit) else NULL
      source_units <- unique(.sh_normalize_unit(out$unit[idx]))
      source_units <- source_units[!is.na(source_units) & nzchar(source_units)]
      if (is.null(target_unit) && length(source_units) > 1L) {
        stop(paste0("Rule-based scoring for `", nm, "` found multiple units. Harmonise first or declare `unit` in the rule."), call. = FALSE)
      }
      vals <- out$value[idx]
      if (!is.null(target_unit)) {
        if (length(target_unit) != 1L || is.na(target_unit) || !nzchar(target_unit)) stop("Scoring-rule `unit` must be one non-empty unit.", call. = FALSE)
        canon <- .sh_match_indicator(nm, reg)
        dim <- if (!is.na(canon)) reg$unit_dimension[match(canon, reg$name)] else NA_character_
        positions <- which(idx)
        for (j in seq_along(positions)) {
          src <- .sh_normalize_unit(out$unit[positions[j]])
          if (identical(src, target_unit)) next
          if (is.na(dim)) stop(paste0("Cannot convert units for unregistered indicator `", nm, "`; harmonise externally before scoring."), call. = FALSE)
          vals[j] <- soilhealth_convert(vals[j], src, target_unit, dimension = dim)
        }
      } else if (length(source_units) == 1L) {
        target_unit <- source_units
      }
      out$score[idx] <- .sh_apply_score_rule(vals, rule)
      out$score_status[idx] <- "ok"
      out$score_direction[idx] <- .sh_rule_type(rule)
      out$score_rule_unit[idx] <- if (is.null(target_unit)) NA_character_ else target_unit
    }
  }
  md <- utils::modifyList(.sh_default_metadata("scoring"), metadata)
  md$method <- method; md$ties <- ties; md$n_scored <- sum(!is.na(out$score)); md$n_total <- nrow(out)
  SoilHealthScores(scores = out, scoring = method, reference = ref_list, metadata = md)
}
