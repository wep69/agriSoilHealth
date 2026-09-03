.sh_diag_components <- function(x, id_col = "sample_id") {
  level <- "unknown"
  if (.sh_is_scores(x)) {
    d <- x@scores
    .sh_assert_columns(d, c(id_col, "indicator", "score"), "diagnostic score columns")
    if ("score_status" %in% names(d)) {
      d <- d[is.na(d$score_status) | d$score_status == "ok", , drop = FALSE]
    }
    out <- data.frame(.id = as.character(d[[id_col]]), component = as.character(d$indicator),
                      score = d$score, stringsAsFactors = FALSE)
    level <- "indicator"
  } else if (.sh_is_functions(x)) {
    d <- x@scores
    .sh_assert_columns(d, c(id_col, "function_name", "function_score"), "diagnostic function columns")
    out <- data.frame(.id = as.character(d[[id_col]]), component = as.character(d$function_name),
                      score = d$function_score, stringsAsFactors = FALSE)
    level <- "function"
  } else if (.sh_is_biology(x) && identical(x@method, "biofunction")) {
    d <- x@estimates
    .sh_assert_columns(d, c("sample_id", "biofunction", "biofunction_score"), "biological-function columns")
    if (!identical(id_col, "sample_id")) {
      stop("Biological-function diagnosis currently uses `sample_id` as its identifier.", call. = FALSE)
    }
    out <- data.frame(.id = as.character(d$sample_id), component = as.character(d$biofunction),
                      score = d$biofunction_score, stringsAsFactors = FALSE)
    level <- "biological_function"
  } else if (is.data.frame(x)) {
    d <- x
    if (all(c(id_col, "indicator", "score") %in% names(d))) {
      out <- data.frame(.id = as.character(d[[id_col]]), component = as.character(d$indicator),
                        score = d$score, stringsAsFactors = FALSE)
      level <- "indicator"
    } else if (all(c(id_col, "function_name", "function_score") %in% names(d))) {
      out <- data.frame(.id = as.character(d[[id_col]]), component = as.character(d$function_name),
                        score = d$function_score, stringsAsFactors = FALSE)
      level <- "function"
    } else if (all(c(id_col, "component", "score") %in% names(d))) {
      out <- data.frame(.id = as.character(d[[id_col]]), component = as.character(d$component),
                        score = d$score, stringsAsFactors = FALSE)
      level <- "component"
    } else {
      stop("Diagnostic data frames must contain id plus indicator/score, function_name/function_score, or component/score columns.", call. = FALSE)
    }
  } else {
    stop("`x` must contain bounded indicator, soil-function, or biological-function scores.", call. = FALSE)
  }
  if (!nrow(out)) stop("No usable components are available for diagnosis.", call. = FALSE)
  if (any(is.na(out$.id) | !nzchar(trimws(out$.id)))) stop("Diagnostic identifiers cannot be missing or empty.", call. = FALSE)
  if (any(is.na(out$component) | !nzchar(trimws(out$component)))) stop("Diagnostic component names cannot be missing or empty.", call. = FALSE)
  if (!is.numeric(out$score)) stop("Diagnostic scores must be numeric.", call. = FALSE)
  if (any(out$score < 0 | out$score > 1, na.rm = TRUE)) stop("Diagnostic scores must be in [0, 1].", call. = FALSE)
  if (anyDuplicated(paste(out$.id, out$component, sep = "\r"))) {
    stop("Diagnosis requires one score per identifier-component combination. Aggregate or stratify repeated observations explicitly upstream.", call. = FALSE)
  }
  finite_by_id <- tapply(is.finite(out$score), out$.id, any)
  if (any(!finite_by_id)) stop("Every diagnosis identifier must have at least one finite component score.", call. = FALSE)
  names(out)[1L] <- id_col
  list(data = out, level = level, id_col = id_col)
}

.sh_diag_classify <- function(score, thresholds = NULL, labels = NULL) {
  if (is.null(thresholds) && is.null(labels)) {
    out <- rep("not_classified_no_thresholds", length(score))
    out[!is.finite(score)] <- NA_character_
    return(out)
  }
  if (is.null(thresholds) || is.null(labels)) stop("`thresholds` and `labels` must be supplied together.", call. = FALSE)
  thresholds <- as.numeric(thresholds)
  if (!length(thresholds) || any(!is.finite(thresholds)) || any(thresholds <= 0 | thresholds >= 1) || is.unsorted(thresholds, strictly = TRUE)) {
    stop("`thresholds` must be strictly increasing finite values inside (0, 1).", call. = FALSE)
  }
  labels <- as.character(labels)
  if (length(labels) != length(thresholds) + 1L || any(is.na(labels) | !nzchar(labels))) {
    stop("`labels` must contain exactly one more non-empty label than `thresholds`.", call. = FALSE)
  }
  out <- rep(NA_character_, length(score))
  ok <- is.finite(score)
  out[ok] <- labels[findInterval(score[ok], thresholds, rightmost.closed = TRUE) + 1L]
  out
}

.sh_diag_weights <- function(components, weights = NULL) {
  features <- sort(unique(as.character(components)))
  if (!length(features)) stop("No diagnostic components are available for weighting.", call. = FALSE)
  if (is.null(weights)) return(stats::setNames(rep(1 / length(features), length(features)), features))
  if (is.data.frame(weights)) {
    if (!all(c("feature", "weight") %in% names(weights))) stop("Weight data frames must contain `feature` and `weight`.", call. = FALSE)
    w <- weights$weight
    names(w) <- as.character(weights$feature)
  } else {
    w <- weights
    if (!is.numeric(w) || is.null(names(w))) stop("Numeric `weights` must be named by diagnostic component.", call. = FALSE)
  }
  if (anyDuplicated(names(w)) || any(!is.finite(w)) || any(w < 0)) stop("Diagnostic weights must be unique, finite, and non-negative.", call. = FALSE)
  miss <- setdiff(features, names(w))
  if (length(miss)) stop(paste0("Missing diagnostic weights for: ", paste(miss, collapse = ", "), "."), call. = FALSE)
  w <- w[features]
  if (sum(w) <= 0) stop("Diagnostic weights must have a positive total.", call. = FALSE)
  w / sum(w)
}

#' Quantify diagnostic contributions and deficits
#'
#' Calculates transparent attained contribution and limiting pressure from
#' already harmonised scores. These quantities are diagnostic attributions and
#' must not be interpreted as causal effects.
#'
#' @param x Indicator, function, biological-function scores, or compatible data frame.
#' @param weights Optional non-negative weights by component.
#' @param id_col Sampling-unit identifier.
#' @param top_n Optional number of strongest attained and limiting components to retain per unit.
#' @return A data frame of diagnostic attributions.
#' @export
soilhealth_drivers <- function(x, weights = NULL, id_col = "sample_id", top_n = NULL) {
  z <- .sh_diag_components(x, id_col = id_col)
  d <- z$data
  w <- .sh_diag_weights(d$component, weights)
  ids <- unique(as.character(d[[id_col]]))
  rows <- lapply(ids, function(id) {
    a <- d[as.character(d[[id_col]]) == id, , drop = FALSE]
    ok <- is.finite(a$score)
    a <- a[ok, , drop = FALSE]
    if (!nrow(a)) return(NULL)
    wi_nominal <- w[a$component]
    available_weight_mass <- sum(wi_nominal)
    if (available_weight_mass <= 0) stop("Available diagnostic components have zero total weight for at least one identifier.", call. = FALSE)
    wi <- wi_nominal / available_weight_mass
    a$nominal_weight <- unname(wi_nominal)
    a$available_weight_mass <- available_weight_mass
    a$weight <- unname(wi)
    a$attained_contribution <- a$weight * a$score
    a$limiting_pressure <- a$weight * (1 - a$score)
    a$attained_rank <- rank(-a$attained_contribution, ties.method = "min")
    a$limiting_rank <- rank(-a$limiting_pressure, ties.method = "min")
    a$interpretation <- "diagnostic_attribution_not_causal"
    a
  })
  out <- do.call(rbind, rows)
  if (is.null(out)) out <- d[FALSE, , drop = FALSE]
  rownames(out) <- NULL
  if (!is.null(top_n)) {
    if (!is.numeric(top_n) || length(top_n) != 1L || is.na(top_n) || top_n < 1 || top_n %% 1 != 0) stop("`top_n` must be one positive integer.", call. = FALSE)
    keep <- out$attained_rank <= top_n | out$limiting_rank <= top_n
    out <- out[keep, , drop = FALSE]
  }
  out
}

#' Identify limiting soil-health components
#'
#' @param x Indicator, function, or biological-function scores.
#' @param threshold Score below which a component is flagged as below threshold.
#' @param top_n Maximum number of limiting components returned per identifier.
#' @param weights Optional diagnostic weights.
#' @param id_col Sampling-unit identifier.
#' @return A data frame ordered by weighted limiting pressure.
#' @export
soilhealth_limiting <- function(x, threshold = 0.5, top_n = 3L, weights = NULL, id_col = "sample_id") {
  if (!is.numeric(threshold) || length(threshold) != 1L || is.na(threshold) || threshold < 0 || threshold > 1) stop("`threshold` must be one number in [0, 1].", call. = FALSE)
  if (!is.numeric(top_n) || length(top_n) != 1L || is.na(top_n) || top_n < 1 || top_n %% 1 != 0) stop("`top_n` must be one positive integer.", call. = FALSE)
  d <- soilhealth_drivers(x, weights = weights, id_col = id_col)
  if (!nrow(d)) return(d)
  d$below_threshold <- d$score < threshold
  ids <- unique(as.character(d[[id_col]]))
  out <- do.call(rbind, lapply(ids, function(id) {
    a <- d[as.character(d[[id_col]]) == id, , drop = FALSE]
    a <- a[order(-a$limiting_pressure, a$score, a$component), , drop = FALSE]
    head(a, top_n)
  }))
  rownames(out) <- NULL
  out
}

.sh_diag_index <- function(index, id_col) {
  if (is.null(index)) return(NULL)
  if (.sh_is_index(index)) d <- index@index
  else if (is.data.frame(index)) d <- index
  else stop("`index` must be a SoilHealthIndex or compatible data frame.", call. = FALSE)
  .sh_assert_columns(d, c(id_col, "soil_health_index"), "integrated-index diagnosis columns")
  if (anyDuplicated(as.character(d[[id_col]]))) stop("Integrated diagnosis requires one index value per identifier.", call. = FALSE)
  if (any(d$soil_health_index < 0 | d$soil_health_index > 1, na.rm = TRUE)) stop("Integrated index values must be in [0, 1].", call. = FALSE)
  keep <- unique(c(id_col, "soil_health_index", intersect(c("n_features", "completeness"), names(d))))
  d[keep]
}

.sh_diag_uncertainty <- function(uncertainty, id_col) {
  if (is.null(uncertainty)) return(data.frame())
  d <- if (.sh_is_uncertainty(uncertainty)) uncertainty@estimates else if (is.data.frame(uncertainty)) uncertainty else stop("`uncertainty` must be SoilHealthUncertainty or a data frame.", call. = FALSE)
  if (!id_col %in% names(d)) stop("Supplied uncertainty does not contain the diagnosis identifier column.", call. = FALSE)
  bounds <- intersect(c("lower", "upper", "scenario_lower", "scenario_upper", "bootstrap_sd", "sensitivity_sd"), names(d))
  if (!length(bounds)) stop("Supplied uncertainty contains no recognised interval or dispersion columns for diagnosis alignment.", call. = FALSE)
  if (anyDuplicated(as.character(d[[id_col]]))) stop("Uncertainty alignment requires at most one uncertainty row per diagnosis identifier.", call. = FALSE)
  d[unique(c(id_col, bounds)), drop = FALSE]
}

#' Build an integrated but auditable soil-health diagnosis
#'
#' The component profile is always retained. An overall condition is produced
#' only when an explicit integrated index is supplied; the function never
#' manufactures an integrated index implicitly.
#'
#' @param x Indicator, function, or biological-function scores.
#' @param index Optional explicit `SoilHealthIndex` used for overall condition.
#' @param uncertainty Optional uncertainty table aligned to the overall index.
#' @param id_col Sampling-unit identifier.
#' @param thresholds Ordered classification thresholds inside (0, 1).
#' @param labels Condition labels, one more than `thresholds`.
#' @param weights Optional diagnostic component weights.
#' @param limit_threshold Component score threshold used for limitation flags.
#' @param top_n Number of limiting components retained per identifier.
#' @return A `SoilHealthDiagnosis` object.
#' @export
soilhealth_diagnose <- function(x, index = NULL, uncertainty = NULL, id_col = "sample_id",
                                thresholds = NULL, labels = NULL,
                                weights = NULL, limit_threshold = 0.50, top_n = 3L) {
  z <- .sh_diag_components(x, id_col = id_col)
  comp <- z$data
  comp$condition <- .sh_diag_classify(comp$score, thresholds, labels)
  drv <- soilhealth_drivers(x, weights = weights, id_col = id_col)
  lim <- soilhealth_limiting(x, threshold = limit_threshold, top_n = top_n, weights = weights, id_col = id_col)
  idx <- .sh_diag_index(index, id_col)
  ids <- unique(as.character(comp[[id_col]]))
  diag <- data.frame(stats::setNames(list(ids), id_col), stringsAsFactors = FALSE, check.names = FALSE)
  total_components <- length(unique(comp$component))
  observed <- vapply(ids, function(id) sum(is.finite(comp$score[as.character(comp[[id_col]]) == id])), integer(1))
  diag$n_components <- observed
  diag$profile_completeness <- if (total_components > 0) observed / total_components else NA_real_
  if (is.null(idx)) {
    diag$overall_score <- NA_real_
    diag$overall_condition <- "profile_only_no_integrated_index"
    diag$overall_basis <- "none"
  } else {
    missing_index_ids <- setdiff(ids, as.character(idx[[id_col]]))
    if (length(missing_index_ids)) stop(paste0("The supplied integrated index is missing diagnosis identifier(s): ", paste(missing_index_ids, collapse = ", "), "."), call. = FALSE)
    m <- match(ids, as.character(idx[[id_col]]))
    diag$overall_score <- idx$soil_health_index[m]
    if ("n_features" %in% names(idx)) diag$index_n_features <- idx$n_features[m]
    if ("completeness" %in% names(idx)) diag$index_completeness <- idx$completeness[m]
    diag$overall_condition <- .sh_diag_classify(diag$overall_score, thresholds, labels)
    method <- if (.sh_is_index(index)) index@method else "supplied_index"
    diag$overall_basis <- paste0("explicit_", method)
  }
  u <- .sh_diag_uncertainty(uncertainty, id_col)
  if (nrow(u)) diag <- merge(diag, u, by = id_col, all.x = TRUE, sort = FALSE)
  diag <- diag[match(ids, as.character(diag[[id_col]])), , drop = FALSE]
  SoilHealthDiagnosis(
    diagnosis = diag,
    components = comp,
    drivers = drv,
    limitations = lim,
    uncertainty = u,
    level = z$level,
    method = if (is.null(index)) "profile_diagnosis" else "profile_plus_explicit_index",
    metadata = utils::modifyList(.sh_default_metadata("integrated_diagnosis"), list(
      id_col = id_col, thresholds = if (is.null(thresholds)) numeric() else as.numeric(thresholds),
      labels = if (is.null(labels)) character() else as.character(labels),
      threshold_source = if (is.null(thresholds)) "none_no_universal_classification" else "user_supplied",
      limit_threshold = limit_threshold, top_n = as.integer(top_n),
      overall_index_required_for_overall_condition = TRUE,
      driver_interpretation = "diagnostic_attribution_not_causal",
      uncertainty_aligned = nrow(u) > 0
    ))
  )
}

#' Explain a soil-health diagnosis in auditable plain language
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param id Optional identifiers to explain. Defaults to all.
#' @param top_n Number of leading attained and limiting components mentioned.
#' @return A data frame with concise explanations and non-causal interpretation.
#' @export
soilhealth_explain <- function(x, id = NULL, top_n = 1L) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  if (!is.numeric(top_n) || length(top_n) != 1L || is.na(top_n) || top_n < 1 || top_n %% 1 != 0) stop("`top_n` must be one positive integer.", call. = FALSE)
  id_col <- x@metadata$id_col
  d <- x@diagnosis
  ids <- as.character(d[[id_col]])
  if (!is.null(id)) {
    id <- as.character(id)
    miss <- setdiff(id, ids)
    if (length(miss)) stop(paste0("Unknown diagnosis identifier(s): ", paste(miss, collapse = ", "), "."), call. = FALSE)
    ids <- id
  }
  rows <- lapply(ids, function(one) {
    row <- d[as.character(d[[id_col]]) == one, , drop = FALSE][1L, , drop = FALSE]
    drv <- x@drivers[as.character(x@drivers[[id_col]]) == one, , drop = FALSE]
    lim <- x@limitations[as.character(x@limitations[[id_col]]) == one, , drop = FALSE]
    drv <- drv[order(drv$attained_rank, drv$component), , drop = FALSE]
    lim <- lim[order(lim$limiting_rank, lim$component), , drop = FALSE]
    strong <- head(drv$component, top_n)
    weak <- head(lim$component, top_n)
    overall <- if (is.finite(row$overall_score)) {
      paste0("Explicit overall index = ", format(round(row$overall_score, 3), nsmall = 3), " (", row$overall_condition, ").")
    } else {
      "No integrated index was supplied; interpretation remains profile based."
    }
    text <- paste(
      overall,
      if (length(strong)) paste0("Strongest attained component(s): ", paste(strong, collapse = ", "), ".") else "",
      if (length(weak)) paste0("Largest diagnostic limitation(s): ", paste(weak, collapse = ", "), ".") else "",
      "Component attributions are descriptive diagnostics and are not causal effects."
    )
    ans <- data.frame(explanation = trimws(gsub("[[:space:]]+", " ", text)), stringsAsFactors = FALSE)
    ans[[id_col]] <- one
    ans[c(id_col, "explanation")]
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL; out
}

