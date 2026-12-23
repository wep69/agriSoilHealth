.sh_index_long <- function(x, id_col = "sample_id") {
  if (.sh_is_scores(x)) {
    d <- x@scores
    .sh_assert_columns(d, c(id_col, "indicator", "score"), "index columns")
    if ("score_status" %in% names(d)) d <- d[d$score_status == "ok" & !is.na(d$score_status), , drop = FALSE]
    out <- data.frame(.sh_id = as.character(d[[id_col]]), feature = as.character(d$indicator), score = d$score, stringsAsFactors = FALSE)
    level <- "indicator"
    meta_source <- d
  } else if (.sh_is_functions(x)) {
    d <- x@scores
    .sh_assert_columns(d, c(id_col, "function_name", "function_score"), "index columns")
    out <- data.frame(.sh_id = as.character(d[[id_col]]), feature = as.character(d$function_name), score = d$function_score, stringsAsFactors = FALSE)
    level <- "function"
    meta_source <- d
  } else if (is.data.frame(x)) {
    d <- x
    if (all(c(id_col, "indicator", "score") %in% names(d))) {
      out <- data.frame(.sh_id = as.character(d[[id_col]]), feature = as.character(d$indicator), score = d$score, stringsAsFactors = FALSE); level <- "indicator"
    } else if (all(c(id_col, "function_name", "function_score") %in% names(d))) {
      out <- data.frame(.sh_id = as.character(d[[id_col]]), feature = as.character(d$function_name), score = d$function_score, stringsAsFactors = FALSE); level <- "function"
    } else stop("Data-frame index input must contain indicator/score or function_name/function_score columns.", call. = FALSE)
    meta_source <- d
  } else stop("`x` must contain indicator or soil-function scores.", call. = FALSE)
  if (!nrow(out)) stop("No usable scores are available for integrated synthesis.", call. = FALSE)
  if (!is.numeric(out$score)) stop("Index inputs must be numeric scores.", call. = FALSE)
  if (any(is.na(out$.sh_id) | !nzchar(out$.sh_id))) stop("Index identifiers cannot be missing or empty.", call. = FALSE)
  if (any(is.na(out$feature) | !nzchar(out$feature))) stop("Index feature names cannot be missing or empty.", call. = FALSE)
  if (anyDuplicated(paste(out$.sh_id, out$feature, sep = "\r"))) stop("Integrated indices require one score per sampling-unit/feature combination.", call. = FALSE)
  list(data = out, level = level, source = meta_source, id_col = id_col)
}

.sh_index_matrix <- function(x, id_col = "sample_id") {
  long <- .sh_index_long(x, id_col = id_col)
  d <- long$data
  ids <- unique(d$.sh_id); feat <- sort(unique(d$feature))
  mat <- matrix(NA_real_, nrow = length(ids), ncol = length(feat), dimnames = list(ids, feat))
  mat[cbind(match(d$.sh_id, ids), match(d$feature, feat))] <- d$score
  list(matrix = mat, ids = ids, features = feat, level = long$level, source = long$source, id_col = id_col)
}

.sh_weight_vector <- function(weights, features) {
  if (is.null(weights)) return(stats::setNames(rep(1 / length(features), length(features)), features))
  if (is.data.frame(weights)) {
    if (!all(c("feature", "weight") %in% names(weights))) stop("Weight data frames must contain feature and weight.", call. = FALSE)
    w <- weights$weight; names(w) <- as.character(weights$feature)
  } else {
    w <- weights
    if (!is.numeric(w) || is.null(names(w))) stop("Numeric `weights` must be named by feature.", call. = FALSE)
  }
  if (anyDuplicated(names(w)) || any(!is.finite(w)) || any(w < 0)) stop("Weights must be unique, finite, and non-negative.", call. = FALSE)
  miss <- setdiff(features, names(w)); if (length(miss)) stop(paste0("Missing weights for: ", paste(miss, collapse = ", "), "."), call. = FALSE)
  extra <- setdiff(names(w), features)
  if (length(extra)) stop(paste0("Weights supplied for unknown features: ", paste(extra, collapse = ", "), ". Remove them or correct the feature names; unknown weights are never silently ignored."), call. = FALSE)
  w <- w[features]
  if (sum(w) <= 0) stop("Weights must have a positive sum.", call. = FALSE)
  w / sum(w)
}

.sh_impute_matrix <- function(mat, method = c("median", "none")) {
  method <- match.arg(method)
  out <- mat
  if (method == "median") {
    for (j in seq_len(ncol(out))) {
      miss <- is.na(out[, j])
      if (any(miss)) {
        med <- stats::median(out[, j], na.rm = TRUE)
        if (!is.finite(med)) stop("Cannot impute an all-missing feature.", call. = FALSE)
        out[miss, j] <- med
      }
    }
  }
  out
}

#' Derive transparent feature weights for soil health aggregation
#'
#' @param x Indicator scores or soil-function scores.
#' @param method `equal`, `entropy`, or `pca`.
#' @param id_col Sampling-unit identifier.
#' @param cumulative Cumulative variance used for PCA-derived weights.
#' @param impute Missing-value strategy for weight derivation.
#' @return A data frame with one normalised weight per feature.
#' @export
soilhealth_weights <- function(x, method = c("equal", "entropy", "pca"), id_col = "sample_id",
                               cumulative = 0.80, impute = c("median", "none")) {
  method <- match.arg(method); impute <- match.arg(impute)
  w <- .sh_index_matrix(x, id_col = id_col); mat <- w$matrix
  if (ncol(mat) < 2L) stop("At least two features are required to derive weights.", call. = FALSE)
  if (method == "equal") wt <- rep(1 / ncol(mat), ncol(mat))
  else {
    mat2 <- .sh_impute_matrix(mat, impute)
    if (anyNA(mat2)) mat2 <- mat2[stats::complete.cases(mat2), , drop = FALSE]
    if (nrow(mat2) < 3L) stop("At least three complete or imputed units are required to derive data-driven weights.", call. = FALSE)
    if (method == "entropy") {
      if (any(mat2 < 0 | mat2 > 1, na.rm = TRUE)) stop("Entropy weighting expects harmonised scores in [0, 1].", call. = FALSE)
      n <- nrow(mat2); eps <- .Machine$double.eps
      p <- sweep(mat2 + eps, 2L, colSums(mat2 + eps), "/")
      ent <- -colSums(p * log(p)) / log(n)
      div <- pmax(0, 1 - ent)
      wt <- if (sum(div) <= sqrt(.Machine$double.eps)) rep(1 / ncol(mat2), ncol(mat2)) else div / sum(div)
    } else {
      if (!is.numeric(cumulative) || length(cumulative) != 1L || is.na(cumulative) || cumulative <= 0 || cumulative > 1) stop("`cumulative` must be in (0, 1].", call. = FALSE)
      sds <- apply(mat2, 2L, stats::sd)
      if (any(!is.finite(sds) | sds <= sqrt(.Machine$double.eps))) stop("PCA weighting requires non-constant features.", call. = FALSE)
      fit <- stats::prcomp(mat2, center = TRUE, scale. = TRUE)
      eig <- fit$sdev^2; prop <- eig / sum(eig); k <- which(cumsum(prop) >= cumulative)[1L]; if (is.na(k)) k <- length(prop)
      load <- abs(fit$rotation[, seq_len(k), drop = FALSE])
      imp <- rowSums(load * matrix(prop[seq_len(k)], nrow = nrow(load), ncol = k, byrow = TRUE))
      wt <- imp / sum(imp)
    }
  }
  data.frame(feature = colnames(mat), weight = unname(wt), method = method, level = w$level, stringsAsFactors = FALSE)
}

.sh_index_object <- function(wide, values, method, weights, metadata = list()) {
  out <- data.frame(.sh_id = wide$ids, soil_health_index = values$index, n_features = values$n,
                    completeness = values$n / length(wide$features), stringsAsFactors = FALSE)
  names(out)[1] <- wide$id_col
  meta <- .sh_group_metadata(wide$source, wide$id_col)
  out <- merge(out, meta, by = wide$id_col, all.x = TRUE, sort = FALSE)
  out <- out[match(wide$ids, as.character(out[[wide$id_col]])), , drop = FALSE]
  SoilHealthIndex(index = out, method = method, weights = weights,
                  metadata = utils::modifyList(.sh_default_metadata("integrated_index"), c(list(level = wide$level, id_col = wide$id_col), metadata)))
}

#' Calculate an integrated soil health index
#'
#' Integrated indices are optional summaries. They should be reported together
#' with component indicator or function scores and must not replace them.
#'
#' @param x `SoilHealthScores`, `SoilHealthFunctions`, or compatible data frame.
#' @param method `weighted_mean`, `geometric`, `minimum`, or `topsis`.
#' @param weights Optional feature weights. Defaults to equal weights.
#' @param id_col Sampling-unit identifier.
#' @param min_features Minimum number of non-missing features required.
#' @return A `SoilHealthIndex` object.
#' @export
soilhealth_index <- function(x, method = c("weighted_mean", "geometric", "minimum", "topsis"),
                             weights = NULL, id_col = "sample_id", min_features = 2L) {
  method <- match.arg(method)
  if (!is.numeric(min_features) || length(min_features) != 1L || is.na(min_features) || min_features < 1) stop("`min_features` must be at least 1.", call. = FALSE)
  wide <- .sh_index_matrix(x, id_col = id_col); mat <- wide$matrix
  if (ncol(mat) < min_features) stop("Fewer features are available than `min_features`.", call. = FALSE)
  if (any(mat < 0 | mat > 1, na.rm = TRUE)) stop("Integrated index inputs must be scores in [0, 1].", call. = FALSE)
  wt <- .sh_weight_vector(weights, wide$features)
  vals <- rep(NA_real_, nrow(mat)); nobs <- rowSums(!is.na(mat))
  status <- rep("ok", nrow(mat))
  if (method == "topsis") {
    complete <- stats::complete.cases(mat)
    if (sum(complete) < 2L) stop("TOPSIS requires at least two complete sampling units.", call. = FALSE)
    z <- mat[complete, , drop = FALSE]
    denom <- sqrt(colSums(z^2)); if (any(denom <= sqrt(.Machine$double.eps))) stop("TOPSIS cannot normalise a zero-information feature.", call. = FALSE)
    v <- sweep(z, 2L, denom, "/"); v <- sweep(v, 2L, wt, "*")
    ideal_best <- apply(v, 2L, max); ideal_worst <- apply(v, 2L, min)
    dp <- sqrt(rowSums((v - matrix(ideal_best, nrow(v), ncol(v), byrow = TRUE))^2))
    dm <- sqrt(rowSums((v - matrix(ideal_worst, nrow(v), ncol(v), byrow = TRUE))^2))
    vals[complete] <- ifelse(dp + dm > 0, dm / (dp + dm), 0.5)
    status[!complete] <- "incomplete_features_topsis"
    status[complete][dp + dm == 0] <- "identical_units_topsis_midpoint"
  } else {
    for (i in seq_len(nrow(mat))) {
      ok <- !is.na(mat[i, ])
      if (sum(ok) < min_features) { status[i] <- "insufficient_features"; next }
      z <- mat[i, ok]; wi <- wt[ok]
      if (sum(wi) <= 0) { status[i] <- "zero_available_weight"; next }
      wi <- wi / sum(wi)
      if (method == "weighted_mean") vals[i] <- sum(z * wi)
      else if (method == "geometric") vals[i] <- if (any(z == 0)) 0 else exp(sum(wi * log(z)))
      else vals[i] <- min(z)
    }
  }
  if (any(status == "zero_available_weight")) {
    warning("At least one unit has only zero-weight features available; its index is NA with index_status = \"zero_available_weight\", never a silent NaN.", call. = FALSE)
  }
  wdf <- data.frame(feature = names(wt), weight = unname(wt), stringsAsFactors = FALSE)
  out <- .sh_index_object(wide, list(index = vals, n = nobs), method = method, weights = wdf,
                   metadata = list(min_features = as.integer(min_features)))
  out@index$index_status <- status
  out
}

#' Linear weighted soil health index
#' @inheritParams soilhealth_index
#' @export
soilhealth_index_linear <- function(x, weights = NULL, id_col = "sample_id", min_features = 2L) {
  soilhealth_index(x, method = "weighted_mean", weights = weights, id_col = id_col, min_features = min_features)
}

#' PCA-weighted soil health index
#'
#' PCA-derived weights use absolute loading importance across leading components;
#' they are data-adaptive descriptive weights, not evidence of causal importance.
#' @inheritParams soilhealth_index
#' @param cumulative Cumulative variance used to derive PCA weights.
#' @export
soilhealth_index_pca <- function(x, id_col = "sample_id", min_features = 2L, cumulative = 0.80) {
  w <- soilhealth_weights(x, method = "pca", id_col = id_col, cumulative = cumulative)
  soilhealth_index(x, method = "weighted_mean", weights = w, id_col = id_col, min_features = min_features)
}

#' Entropy-weighted soil health index
#'
#' Entropy weights increase with between-unit information dispersion; they are
#' descriptive data-driven weights rather than agronomic priority weights.
#' @inheritParams soilhealth_index
#' @export
soilhealth_index_entropy <- function(x, id_col = "sample_id", min_features = 2L) {
  w <- soilhealth_weights(x, method = "entropy", id_col = id_col)
  soilhealth_index(x, method = "weighted_mean", weights = w, id_col = id_col, min_features = min_features)
}

#' Aggregate fuzzy membership scores into an integrated index
#'
#' This function does not perform fuzzy scoring; membership scoring belongs to
#' version 0.2.0 scoring layer. It aggregates already computed membership scores.
#' @inheritParams soilhealth_index
#' @export
soilhealth_index_fuzzy <- function(x, weights = NULL, id_col = "sample_id", min_features = 2L) {
  out <- soilhealth_index(x, method = "weighted_mean", weights = weights, id_col = id_col, min_features = min_features)
  SoilHealthIndex(index = out@index, method = "fuzzy_membership_mean", weights = out@weights,
                  metadata = utils::modifyList(out@metadata, list(synthesis = "fuzzy_membership_mean")))
}

#' TOPSIS soil health synthesis
#' @inheritParams soilhealth_index
#' @export
soilhealth_index_topsis <- function(x, weights = NULL, id_col = "sample_id", min_features = 2L) {
  soilhealth_index(x, method = "topsis", weights = weights, id_col = id_col, min_features = min_features)
}

#' Custom integrated soil health index
#'
#' @param x Indicator or function scores.
#' @param fun Function receiving a named numeric vector of non-missing feature
#'   scores and returning one finite number in [0, 1].
#' @param id_col Sampling-unit identifier.
#' @param min_features Minimum number of available features.
#' @param ... Additional arguments passed to `fun`.
#' @return A `SoilHealthIndex` object.
#' @export
soilhealth_index_custom <- function(x, fun, id_col = "sample_id", min_features = 2L, ...) {
  if (!is.function(fun)) stop("`fun` must be a function.", call. = FALSE)
  if (!is.numeric(min_features) || length(min_features) != 1L || is.na(min_features) || min_features < 1) stop("`min_features` must be at least 1.", call. = FALSE)
  wide <- .sh_index_matrix(x, id_col = id_col); mat <- wide$matrix
  if (ncol(mat) < min_features) stop("Fewer features are available than `min_features`.", call. = FALSE)
  if (any(mat < 0 | mat > 1, na.rm = TRUE)) stop("Integrated index inputs must be scores in [0, 1].", call. = FALSE)
  vals <- rep(NA_real_, nrow(mat)); nobs <- rowSums(!is.na(mat)); status <- rep("ok", nrow(mat))
  for (i in seq_len(nrow(mat))) {
    ok <- !is.na(mat[i, ])
    if (sum(ok) < min_features) { status[i] <- "insufficient_features"; next }
    z <- mat[i, ok]; names(z) <- colnames(mat)[ok]
    ans <- fun(z, ...)
    if (!is.numeric(ans) || length(ans) != 1L || !is.finite(ans) || ans < 0 || ans > 1) stop("`fun` must return one finite value in [0, 1].", call. = FALSE)
    vals[i] <- ans
  }
  out <- .sh_index_object(wide, list(index = vals, n = nobs), method = "custom", weights = data.frame(), metadata = list(min_features = as.integer(min_features)))
  out@index$index_status <- status
  out
}

#' Compare integrated soil health indices
#'
#' @param ... `SoilHealthIndex` objects or one named list of them.
#' @param id_col Identifier shared by the index objects.
#' @return A list containing aligned values and pairwise Pearson, Spearman, and
#'   absolute rank-difference summaries.
#' @export
soilhealth_index_compare <- function(..., id_col = "sample_id") {
  xs <- list(...)
  if (length(xs) == 1L && is.list(xs[[1]]) && !.sh_is_index(xs[[1]])) xs <- xs[[1]]
  if (length(xs) < 2L || !all(vapply(xs, .sh_is_index, logical(1)))) stop("Provide at least two SoilHealthIndex objects.", call. = FALSE)
  nm <- names(xs); if (is.null(nm) || any(!nzchar(nm))) nm <- paste0("index", seq_along(xs))
  vals <- lapply(xs, function(z) {
    d <- z@index; .sh_assert_columns(d, c(id_col, "soil_health_index"), "index comparison columns")
    data.frame(id = as.character(d[[id_col]]), value = d$soil_health_index, stringsAsFactors = FALSE)
  })
  wide <- Reduce(function(a, b) merge(a, b, by = "id", all = TRUE, sort = FALSE),
                 lapply(seq_along(vals), function(i) { z <- vals[[i]]; names(z)[2] <- nm[i]; z }))
  cmb <- utils::combn(nm, 2L)
  pair <- lapply(seq_len(ncol(cmb)), function(j) {
    n <- cmb[, j]
    a <- wide[[n[1]]]; b <- wide[[n[2]]]; ok <- is.finite(a) & is.finite(b)
    ra <- rank(a[ok], ties.method = "average"); rb <- rank(b[ok], ties.method = "average")
    data.frame(index1 = n[1], index2 = n[2], n = sum(ok),
               pearson = if (sum(ok) >= 3) stats::cor(a[ok], b[ok], method = "pearson") else NA_real_,
               spearman = if (sum(ok) >= 3) stats::cor(a[ok], b[ok], method = "spearman") else NA_real_,
               mean_abs_rank_difference = if (sum(ok)) mean(abs(ra - rb)) else NA_real_, stringsAsFactors = FALSE)
  })
  list(values = wide, pairwise = do.call(rbind, pair))
}
