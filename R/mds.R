.sh_feature_long <- function(x, value_col = NULL, require_ok = TRUE) {
  if (.sh_is_scores(x)) {
    d <- x@scores
    if (is.null(value_col)) value_col <- "score"
    if (isTRUE(require_ok) && "score_status" %in% names(d)) {
      d <- d[!is.na(d$score_status) & d$score_status == "ok", , drop = FALSE]
    }
  } else {
    d <- .sh_df(x)
    if (is.null(value_col)) value_col <- "value"
  }
  .sh_assert_columns(d, c("sample_id", "indicator", value_col), "MDS input columns")
  if (isTRUE(require_ok) && identical(value_col, "score") && "score_status" %in% names(d)) {
    d <- d[!is.na(d$score_status) & d$score_status == "ok", , drop = FALSE]
  }
  if (!nrow(d)) stop("No usable rows remain after MDS input filtering.", call. = FALSE)
  if (!is.numeric(d[[value_col]])) stop(sprintf("`%s` must be numeric.", value_col), call. = FALSE)
  d$.sh_value <- d[[value_col]]
  d
}

.sh_wide_matrix <- function(x, value_col = NULL, id_col = "sample_id", require_ok = TRUE,
                            duplicate = c("error", "mean", "median")) {
  duplicate <- match.arg(duplicate)
  d <- .sh_feature_long(x, value_col = value_col, require_ok = require_ok)
  .sh_assert_columns(d, id_col, "MDS identifier")
  id <- as.character(d[[id_col]])
  ind <- as.character(d$indicator)
  if (any(is.na(id) | !nzchar(id))) stop("MDS identifiers cannot be missing or empty.", call. = FALSE)
  if (any(is.na(ind) | !nzchar(ind))) stop("Indicator names cannot be missing or empty.", call. = FALSE)
  key <- paste(id, ind, sep = "\r")
  if (anyDuplicated(key)) {
    if (duplicate == "error") {
      stop("More than one observation was found for an identifier-indicator combination. Declare a defensible `duplicate` aggregation or use a more specific identifier.", call. = FALSE)
    }
    spl <- split(seq_len(nrow(d)), key)
    fun <- if (duplicate == "mean") function(z) mean(z, na.rm = TRUE) else function(z) stats::median(z, na.rm = TRUE)
    vals <- vapply(spl, function(ii) {
      z <- d$.sh_value[ii]
      if (all(is.na(z))) NA_real_ else fun(z)
    }, numeric(1))
    parts <- strsplit(names(vals), "\r", fixed = TRUE)
    d <- data.frame(
      .sh_id = vapply(parts, function(z) z[1L], character(1)),
      indicator = vapply(parts, function(z) z[2L], character(1)),
      .sh_value = unname(vals),
      stringsAsFactors = FALSE
    )
  } else {
    d$.sh_id <- id
  }
  ids <- unique(d$.sh_id)
  inds <- sort(unique(as.character(d$indicator)))
  mat <- matrix(NA_real_, nrow = length(ids), ncol = length(inds), dimnames = list(ids, inds))
  ri <- match(d$.sh_id, ids)
  ci <- match(as.character(d$indicator), inds)
  mat[cbind(ri, ci)] <- d$.sh_value
  list(matrix = mat, ids = ids, indicators = inds, value_col = value_col, id_col = id_col)
}

.sh_prepare_matrix <- function(mat, na_action = c("complete", "median"), scale = TRUE) {
  na_action <- match.arg(na_action)
  if (!is.matrix(mat) || !is.numeric(mat)) stop("Internal analysis matrix must be numeric.", call. = FALSE)
  if (ncol(mat) < 2L) stop("At least two indicators are required.", call. = FALSE)
  sds <- apply(mat, 2L, stats::sd, na.rm = TRUE)
  usable <- is.finite(sds) & sds > sqrt(.Machine$double.eps)
  if (sum(usable) < 2L) stop("At least two non-constant indicators are required.", call. = FALSE)
  mat <- mat[, usable, drop = FALSE]
  if (na_action == "complete") {
    keep <- stats::complete.cases(mat)
    mat <- mat[keep, , drop = FALSE]
  } else {
    for (j in seq_len(ncol(mat))) {
      miss <- is.na(mat[, j])
      if (any(miss)) {
        med <- stats::median(mat[, j], na.rm = TRUE)
        if (!is.finite(med)) stop("Median imputation is impossible for an all-missing indicator.", call. = FALSE)
        mat[miss, j] <- med
      }
    }
  }
  if (nrow(mat) < 3L) stop("At least three usable sampling units are required.", call. = FALSE)
  if (isTRUE(scale)) {
    z <- scale(mat, center = TRUE, scale = TRUE)
    z <- as.matrix(z)
  } else {
    z <- mat
  }
  list(matrix = z, raw = mat, n = nrow(mat), p = ncol(mat))
}

#' Screen candidate indicators before minimum-data-set selection
#'
#' Screening reports missingness, dispersion, and the number of unique values.
#' It does not remove indicators from the original object.
#'
#' @param x A `SoilHealthScores`, `SoilHealthData`, or long data frame.
#' @param value_col Numeric column to screen. Defaults to `score` for
#'   `SoilHealthScores` and `value` otherwise.
#' @param max_missing Maximum tolerated missing proportion.
#' @param min_sd Minimum standard deviation.
#' @param min_unique Minimum number of distinct non-missing values.
#' @param require_ok For scored data, use only rows with `score_status == "ok"`.
#' @return A data frame with one row per indicator and an `eligible` flag.
#' @export
soilhealth_screen <- function(x, value_col = NULL, max_missing = 0.20,
                              min_sd = sqrt(.Machine$double.eps), min_unique = 3L,
                              require_ok = TRUE) {
  if (!is.numeric(max_missing) || length(max_missing) != 1L || is.na(max_missing) || max_missing < 0 || max_missing >= 1) {
    stop("`max_missing` must be one number in [0, 1).", call. = FALSE)
  }
  if (!is.numeric(min_sd) || length(min_sd) != 1L || is.na(min_sd) || min_sd < 0) stop("`min_sd` must be non-negative.", call. = FALSE)
  if (!is.numeric(min_unique) || length(min_unique) != 1L || is.na(min_unique) || min_unique < 2) stop("`min_unique` must be at least 2.", call. = FALSE)
  d <- .sh_feature_long(x, value_col = value_col, require_ok = require_ok)
  spl <- split(d$.sh_value, as.character(d$indicator))
  rows <- lapply(names(spl), function(nm) {
    z <- spl[[nm]]
    n <- length(z); miss <- sum(is.na(z)); nz <- z[!is.na(z)]
    sdv <- if (length(nz) > 1L) stats::sd(nz) else NA_real_
    data.frame(
      indicator = nm, n = n, n_missing = miss, missing_fraction = if (n) miss / n else NA_real_,
      n_unique = length(unique(nz)), sd = sdv,
      eligible = n > 0L && miss / n <= max_missing && length(unique(nz)) >= as.integer(min_unique) && is.finite(sdv) && sdv > min_sd,
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out$reason <- ifelse(out$eligible, "eligible",
    ifelse(out$missing_fraction > max_missing, "excess_missingness",
      ifelse(out$n_unique < min_unique, "insufficient_unique_values", "insufficient_variation")))
  out
}

#' Diagnose redundancy among soil health indicators
#'
#' @param x Long soil health data or scores.
#' @param value_col Numeric column to analyse.
#' @param id_col Identifier defining one row of the analysis matrix.
#' @param method Correlation method.
#' @param threshold Absolute-correlation threshold used to flag redundancy.
#' @param use Missing-value strategy passed to [stats::cor()].
#' @param require_ok For scored data, retain only successful scores.
#' @param duplicate Handling of repeated identifier-indicator combinations.
#' @return A list containing the correlation matrix, flagged pairs, and metadata.
#' @export
soilhealth_redundancy <- function(x, value_col = NULL, id_col = "sample_id",
                                  method = c("spearman", "pearson", "kendall"), threshold = 0.80,
                                  use = "pairwise.complete.obs", require_ok = TRUE,
                                  duplicate = c("error", "mean", "median")) {
  method <- match.arg(method); duplicate <- match.arg(duplicate)
  if (!is.numeric(threshold) || length(threshold) != 1L || is.na(threshold) || threshold <= 0 || threshold >= 1) {
    stop("`threshold` must be one number between 0 and 1.", call. = FALSE)
  }
  w <- .sh_wide_matrix(x, value_col = value_col, id_col = id_col, require_ok = require_ok, duplicate = duplicate)
  keep <- vapply(seq_len(ncol(w$matrix)), function(j) {
    z <- w$matrix[, j]; length(unique(z[!is.na(z)])) >= 2L
  }, logical(1))
  mat <- w$matrix[, keep, drop = FALSE]
  if (ncol(mat) < 2L) stop("At least two varying indicators are required for redundancy analysis.", call. = FALSE)
  cr <- stats::cor(mat, use = use, method = method)
  ij <- which(upper.tri(cr) & is.finite(cr) & abs(cr) >= threshold, arr.ind = TRUE)
  pairs <- if (!nrow(ij)) {
    data.frame(indicator1 = character(), indicator2 = character(), correlation = numeric(), abs_correlation = numeric(), stringsAsFactors = FALSE)
  } else {
    data.frame(
      indicator1 = rownames(cr)[ij[, 1]], indicator2 = colnames(cr)[ij[, 2]],
      correlation = cr[ij], abs_correlation = abs(cr[ij]), stringsAsFactors = FALSE
    )
  }
  if (nrow(pairs)) pairs <- pairs[order(-pairs$abs_correlation, pairs$indicator1, pairs$indicator2), , drop = FALSE]
  list(correlation = cr, pairs = pairs, threshold = threshold, method = method, id_col = id_col, value_col = w$value_col)
}

.sh_pca_mds_core <- function(mat, cumulative = 0.80, eigen_min = 1.0, loading_fraction = 0.90,
                             corr_threshold = 0.80, na_action = "complete", scale = TRUE) {
  prep <- .sh_prepare_matrix(mat, na_action = na_action, scale = scale)
  fit <- stats::prcomp(prep$matrix, center = FALSE, scale. = FALSE)
  eig <- fit$sdev^2
  prop <- eig / sum(eig)
  cum <- cumsum(prop)
  retained <- which(eig >= eigen_min)
  kcum <- which(cum >= cumulative)[1L]
  if (is.na(kcum)) kcum <- length(eig)
  retained <- sort(unique(c(retained, seq_len(kcum))))
  retained <- retained[retained <= ncol(fit$rotation)]
  if (!length(retained)) retained <- 1L
  load <- fit$rotation[, retained, drop = FALSE]
  cand <- character()
  pc_source <- list()
  for (j in seq_along(retained)) {
    a <- abs(load[, j]); mx <- max(a, na.rm = TRUE)
    pick <- names(a)[a >= loading_fraction * mx]
    cand <- union(cand, pick)
    pc_source[[paste0("PC", retained[j])]] <- pick
  }
  importance <- rowSums(abs(load) * matrix(prop[retained], nrow = nrow(load), ncol = length(retained), byrow = TRUE))
  names(importance) <- rownames(load)
  cr <- stats::cor(prep$raw, use = "pairwise.complete.obs", method = "spearman")
  selected <- cand
  removed <- data.frame(indicator = character(), retained = character(), abs_correlation = numeric(), reason = character(), stringsAsFactors = FALSE)
  if (length(selected) > 1L) {
    repeat {
      sub <- abs(cr[selected, selected, drop = FALSE]); diag(sub) <- 0
      mx <- suppressWarnings(max(sub, na.rm = TRUE))
      if (!is.finite(mx) || mx < corr_threshold) break
      pos <- which(sub == mx, arr.ind = TRUE)[1L, ]
      a <- rownames(sub)[pos[1]]; b <- colnames(sub)[pos[2]]
      if (importance[a] > importance[b]) { keep <- a; drop <- b }
      else if (importance[b] > importance[a]) { keep <- b; drop <- a }
      else { keep <- sort(c(a, b))[1L]; drop <- sort(c(a, b))[2L] }
      removed <- rbind(removed, data.frame(indicator = drop, retained = keep, abs_correlation = mx, reason = "redundant_candidate", stringsAsFactors = FALSE))
      selected <- setdiff(selected, drop)
      if (length(selected) < 2L) break
    }
  }
  candidates <- data.frame(
    indicator = rownames(fit$rotation),
    importance = unname(importance[rownames(fit$rotation)]),
    candidate = rownames(fit$rotation) %in% cand,
    selected = rownames(fit$rotation) %in% selected,
    stringsAsFactors = FALSE
  )
  candidates <- candidates[order(!candidates$selected, !candidates$candidate, -candidates$importance, candidates$indicator), , drop = FALSE]
  list(selected = selected, candidates = candidates, removed = removed, fit = fit,
       eigenvalues = eig, variance = prop, cumulative = cum, retained = retained,
       pc_candidates = pc_source, correlation = cr, n = prep$n, p = prep$p)
}

#' Select a minimum data set using transparent PCA rules
#'
#' Retained components include all components with eigenvalues at least
#' `eigen_min` and, when needed, additional leading components until the
#' requested cumulative variance is reached. Candidate indicators are those
#' whose absolute loading is within `loading_fraction` of the largest absolute
#' loading on at least one retained component. Highly correlated candidates are
#' then resolved deterministically by retained-component loading importance.
#'
#' @param x Long soil health data or scores.
#' @param value_col Numeric column used for selection.
#' @param id_col Sampling-unit identifier.
#' @param cumulative Target cumulative explained variance.
#' @param eigen_min Minimum eigenvalue for automatic component retention.
#' @param loading_fraction Fraction of the largest absolute loading on a component.
#' @param corr_threshold Correlation threshold for resolving redundant candidates.
#' @param na_action `complete` or median imputation.
#' @param scale Standardise indicators before PCA.
#' @param require_ok For scores, retain only successful scores.
#' @param duplicate Handling of repeated identifier-indicator combinations.
#' @return A `SoilHealthMDS` object.
#' @export
soilhealth_mds_pca <- function(x, value_col = NULL, id_col = "sample_id", cumulative = 0.80,
                               eigen_min = 1.0, loading_fraction = 0.90, corr_threshold = 0.80,
                               na_action = c("complete", "median"), scale = TRUE,
                               require_ok = TRUE, duplicate = c("error", "mean", "median")) {
  na_action <- match.arg(na_action); duplicate <- match.arg(duplicate)
  for (z in list(cumulative = cumulative, loading_fraction = loading_fraction, corr_threshold = corr_threshold)) {
    if (!is.numeric(z) || length(z) != 1L || is.na(z) || z <= 0 || z > 1) stop("`cumulative`, `loading_fraction`, and `corr_threshold` must be numbers in (0, 1].", call. = FALSE)
  }
  if (!is.numeric(eigen_min) || length(eigen_min) != 1L || is.na(eigen_min) || eigen_min < 0) stop("`eigen_min` must be non-negative.", call. = FALSE)
  w <- .sh_wide_matrix(x, value_col = value_col, id_col = id_col, require_ok = require_ok, duplicate = duplicate)
  core <- .sh_pca_mds_core(w$matrix, cumulative = cumulative, eigen_min = eigen_min,
                           loading_fraction = loading_fraction, corr_threshold = corr_threshold,
                           na_action = na_action, scale = scale)
  selected <- data.frame(
    indicator = core$selected,
    importance = unname(core$candidates$importance[match(core$selected, core$candidates$indicator)]),
    stringsAsFactors = FALSE
  )
  selected <- selected[order(-selected$importance, selected$indicator), , drop = FALSE]
  diag <- list(
    eigenvalues = core$eigenvalues, variance_explained = core$variance,
    cumulative_variance = core$cumulative, retained_components = core$retained,
    pc_candidates = core$pc_candidates, removed_redundancy = core$removed,
    correlation = core$correlation, n_units = core$n, n_indicators = core$p,
    settings = list(cumulative = cumulative, eigen_min = eigen_min, loading_fraction = loading_fraction,
                    corr_threshold = corr_threshold, na_action = na_action, scale = scale,
                    duplicate = duplicate, id_col = id_col, value_col = w$value_col)
  )
  SoilHealthMDS(
    selected = selected,
    candidates = core$candidates,
    method = "pca",
    stability = data.frame(),
    diagnostics = diag,
    metadata = .sh_default_metadata("mds_pca")
  )
}

#' Select a minimum data set using common-factor analysis
#'
#' Factor analysis is provided as an alternative latent-structure selector.
#' Candidate indicators have absolute loadings within `loading_fraction` of the
#' largest absolute loading on at least one retained factor. Redundant candidates
#' are resolved by communality and then alphabetically for exact ties.
#'
#' @param x Long soil health data or scores.
#' @param value_col Numeric column used for selection.
#' @param id_col Sampling-unit identifier.
#' @param factors Number of common factors. If `NULL`, the package uses the
#'   number of correlation-matrix eigenvalues above one, constrained to a
#'   factor-analysis model with non-negative degrees of freedom.
#' @param loading_fraction Fraction of the largest absolute loading defining
#'   factor candidates.
#' @param corr_threshold Correlation threshold for resolving redundant candidates.
#' @param rotation `varimax` or `none`.
#' @param na_action `complete` or median imputation.
#' @param require_ok For scores, retain only successful scores.
#' @param duplicate Handling of repeated identifier-indicator combinations.
#' @return A `SoilHealthMDS` object.
#' @export
soilhealth_mds_factor <- function(x, value_col = NULL, id_col = "sample_id", factors = NULL,
                                  loading_fraction = 0.90, corr_threshold = 0.80,
                                  rotation = c("varimax", "none"), na_action = c("complete", "median"),
                                  require_ok = TRUE, duplicate = c("error", "mean", "median")) {
  rotation <- match.arg(rotation); na_action <- match.arg(na_action); duplicate <- match.arg(duplicate)
  if (!is.numeric(loading_fraction) || length(loading_fraction) != 1L || is.na(loading_fraction) || loading_fraction <= 0 || loading_fraction > 1) stop("`loading_fraction` must be in (0, 1].", call. = FALSE)
  if (!is.numeric(corr_threshold) || length(corr_threshold) != 1L || is.na(corr_threshold) || corr_threshold <= 0 || corr_threshold > 1) stop("`corr_threshold` must be in (0, 1].", call. = FALSE)
  w <- .sh_wide_matrix(x, value_col = value_col, id_col = id_col, require_ok = require_ok, duplicate = duplicate)
  prep <- .sh_prepare_matrix(w$matrix, na_action = na_action, scale = FALSE)
  p <- ncol(prep$raw)
  if (p < 3L) stop("Factor MDS requires at least three non-constant indicators.", call. = FALSE)
  allowed <- seq_len(p - 1L)
  df <- ((p - allowed)^2 - p - allowed) / 2
  allowed <- allowed[df >= 0]
  if (!length(allowed)) stop("No identifiable common-factor model is available for this number of indicators.", call. = FALSE)
  cr <- stats::cor(prep$raw, use = "complete.obs", method = "pearson")
  if (is.null(factors)) {
    eig <- eigen(cr, symmetric = TRUE, only.values = TRUE)$values
    k <- max(1L, sum(eig > 1))
    k <- min(k, max(allowed))
  } else {
    if (!is.numeric(factors) || length(factors) != 1L || is.na(factors) || !is.finite(factors) || factors < 1 || factors > (p - 1L) || factors %% 1 != 0) stop("`factors` must be one positive integer or NULL.", call. = FALSE)
    k <- as.integer(factors)
    if (!k %in% allowed) stop("Requested factor count is not identifiable for the available number of indicators.", call. = FALSE)
  }
  fit <- stats::factanal(prep$raw, factors = k, rotation = rotation)
  load <- as.matrix(fit$loadings)
  cand <- character(); factor_source <- list()
  for (j in seq_len(ncol(load))) {
    a <- abs(load[, j]); mx <- max(a, na.rm = TRUE)
    pick <- names(a)[a >= loading_fraction * mx]
    cand <- union(cand, pick)
    factor_source[[paste0("Factor", j)]] <- pick
  }
  communality <- 1 - fit$uniquenesses
  selected <- cand
  removed <- data.frame(indicator = character(), retained = character(), abs_correlation = numeric(), reason = character(), stringsAsFactors = FALSE)
  rank_cr <- stats::cor(prep$raw, use = "pairwise.complete.obs", method = "spearman")
  if (length(selected) > 1L) {
    repeat {
      sub <- abs(rank_cr[selected, selected, drop = FALSE]); diag(sub) <- 0
      mx <- suppressWarnings(max(sub, na.rm = TRUE))
      if (!is.finite(mx) || mx < corr_threshold) break
      pos <- which(sub == mx, arr.ind = TRUE)[1L, ]
      a <- rownames(sub)[pos[1]]; b <- colnames(sub)[pos[2]]
      if (communality[a] > communality[b]) { keep <- a; drop <- b }
      else if (communality[b] > communality[a]) { keep <- b; drop <- a }
      else { keep <- sort(c(a, b))[1L]; drop <- sort(c(a, b))[2L] }
      removed <- rbind(removed, data.frame(indicator = drop, retained = keep, abs_correlation = mx, reason = "redundant_factor_candidate", stringsAsFactors = FALSE))
      selected <- setdiff(selected, drop)
      if (length(selected) < 2L) break
    }
  }
  candidates <- data.frame(
    indicator = rownames(load), communality = unname(communality[rownames(load)]),
    max_abs_loading = apply(abs(load), 1L, max), candidate = rownames(load) %in% cand,
    selected = rownames(load) %in% selected, stringsAsFactors = FALSE
  )
  candidates <- candidates[order(!candidates$selected, !candidates$candidate, -candidates$communality, candidates$indicator), , drop = FALSE]
  selected_df <- candidates[candidates$selected, c("indicator", "communality", "max_abs_loading"), drop = FALSE]
  SoilHealthMDS(
    selected = selected_df,
    candidates = candidates,
    method = "factor",
    stability = data.frame(),
    diagnostics = list(
      factors = k, rotation = rotation, loadings = load, uniquenesses = fit$uniquenesses,
      correlation = rank_cr, factor_candidates = factor_source, removed_redundancy = removed,
      n_units = nrow(prep$raw), n_indicators = ncol(prep$raw),
      settings = list(loading_fraction = loading_fraction, corr_threshold = corr_threshold,
                      na_action = na_action, duplicate = duplicate, id_col = id_col, value_col = w$value_col)
    ),
    metadata = .sh_default_metadata("mds_factor")
  )
}

#' Select a correlation-cluster minimum data set
#'
#' Indicators are clustered using `1 - abs(correlation)`. One representative per
#' cluster is selected as the indicator with the largest mean absolute
#' correlation to the other members of that cluster, with alphabetical tie
#' breaking. This method is descriptive and does not imply causal importance.
#'
#' @param x Long soil health data or scores.
#' @param value_col Numeric column used for selection.
#' @param id_col Sampling-unit identifier.
#' @param corr_threshold Absolute correlation defining a cluster.
#' @param method Correlation method.
#' @param require_ok For scores, retain only successful scores.
#' @param duplicate Handling of repeated identifier-indicator combinations.
#' @return A `SoilHealthMDS` object.
#' @export
soilhealth_mds_cluster <- function(x, value_col = NULL, id_col = "sample_id", corr_threshold = 0.80,
                                   method = c("spearman", "pearson"), require_ok = TRUE,
                                   duplicate = c("error", "mean", "median")) {
  method <- match.arg(method); duplicate <- match.arg(duplicate)
  if (!is.numeric(corr_threshold) || length(corr_threshold) != 1L || is.na(corr_threshold) || corr_threshold <= 0 || corr_threshold >= 1) stop("`corr_threshold` must be between 0 and 1.", call. = FALSE)
  w <- .sh_wide_matrix(x, value_col = value_col, id_col = id_col, require_ok = require_ok, duplicate = duplicate)
  prep <- .sh_prepare_matrix(w$matrix, na_action = "median", scale = FALSE)
  cr <- stats::cor(prep$raw, use = "pairwise.complete.obs", method = method)
  if (any(!is.finite(cr))) stop("Correlation-cluster MDS requires finite pairwise correlations among retained indicators.", call. = FALSE)
  dist <- stats::as.dist(1 - abs(cr))
  hc <- stats::hclust(dist, method = "average")
  cl <- stats::cutree(hc, h = 1 - corr_threshold)
  selected <- character(); importance <- numeric()
  for (g in sort(unique(cl))) {
    members <- names(cl)[cl == g]
    if (length(members) == 1L) {
      pick <- members; imp <- 1
    } else {
      sub <- abs(cr[members, members, drop = FALSE]); diag(sub) <- NA_real_
      central <- rowMeans(sub, na.rm = TRUE)
      mx <- max(central)
      pick <- sort(names(central)[abs(central - mx) < sqrt(.Machine$double.eps)])[1L]
      imp <- central[pick]
    }
    selected <- c(selected, pick); importance <- c(importance, imp)
  }
  selected_df <- data.frame(indicator = selected, importance = unname(importance), cluster = unname(cl[selected]), stringsAsFactors = FALSE)
  cand <- data.frame(indicator = names(cl), cluster = unname(cl), selected = names(cl) %in% selected, stringsAsFactors = FALSE)
  SoilHealthMDS(
    selected = selected_df,
    candidates = cand,
    method = "cluster",
    stability = data.frame(),
    diagnostics = list(correlation = cr, hclust = hc, cluster = cl, corr_threshold = corr_threshold,
                       correlation_method = method, id_col = id_col, value_col = w$value_col),
    metadata = .sh_default_metadata("mds_cluster")
  )
}

#' Select a minimum data set
#'
#' @param x Long soil health data or scores.
#' @param method `pca`, `factor`, or `cluster`.
#' @param ... Arguments passed to the method-specific selector.
#' @return A `SoilHealthMDS` object.
#' @export
soilhealth_mds <- function(x, method = c("pca", "factor", "cluster"), ...) {
  method <- match.arg(method)
  if (method == "pca") return(soilhealth_mds_pca(x, ...))
  if (method == "factor") return(soilhealth_mds_factor(x, ...))
  soilhealth_mds_cluster(x, ...)
}

#' Bootstrap stability of minimum-data-set selection
#'
#' Sampling units are resampled with replacement. Inclusion probability is the
#' proportion of successful bootstrap selections containing each indicator.
#' This quantifies selection stability only; it is not the full uncertainty
#' propagation can be carried downstream with `soilhealth_propagate()`.
#'
#' @param x Long soil health data or scores.
#' @param B Number of bootstrap replicates.
#' @param method MDS selection method.
#' @param id_col Sampling-unit identifier.
#' @param value_col Numeric column used in each bootstrap MDS fit.
#' @param seed Reproducibility seed.
#' @param ... Additional arguments passed to [soilhealth_mds()].
#' @return A data frame with inclusion probabilities and bootstrap diagnostics.
#' @export
soilhealth_mds_stability <- function(x, B = 200L, method = c("pca", "factor", "cluster"), id_col = "sample_id", value_col = NULL, seed = 1L, ...) {
  method <- match.arg(method)
  if (!is.numeric(B) || length(B) != 1L || is.na(B) || !is.finite(B) || B < 20) stop("`B` must be at least 20.", call. = FALSE)
  if (B != as.integer(B)) stop("`B` must be an integer.", call. = FALSE)
  B <- as.integer(B)
  if (!is.numeric(seed) || length(seed) != 1L || is.na(seed) || !is.finite(seed) || seed < 0 || seed > .Machine$integer.max || seed %% 1 != 0) stop("`seed` must be one finite integer.", call. = FALSE)
  seed <- as.integer(seed)
  scored_input <- .sh_is_scores(x)
  d <- if (scored_input) x@scores else .sh_df(x)
  if (scored_input && "score_status" %in% names(d)) d <- d[!is.na(d$score_status) & d$score_status == "ok", , drop = FALSE]
  if (is.null(value_col)) value_col <- if (scored_input) "score" else "value"
  .sh_assert_columns(d, c(id_col, value_col), "bootstrap identifier/value")
  ids <- unique(as.character(d[[id_col]])); ids <- ids[!is.na(ids) & nzchar(ids)]
  if (length(ids) < 4L) stop("At least four sampling units are required for MDS stability analysis.", call. = FALSE)
  old_seed <- if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) get(".Random.seed", envir = .GlobalEnv) else NULL
  on.exit({
    if (is.null(old_seed)) {
      if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) rm(".Random.seed", envir = .GlobalEnv)
    } else assign(".Random.seed", old_seed, envir = .GlobalEnv)
  }, add = TRUE)
  set.seed(seed)
  selected <- vector("list", B); failures <- character(B)
  for (b in seq_len(B)) {
    draw <- sample(ids, length(ids), replace = TRUE)
    pieces <- lapply(seq_along(draw), function(k) {
      z <- d[as.character(d[[id_col]]) == draw[k], , drop = FALSE]
      z[[id_col]] <- paste0("boot", b, "_", k)
      z
    })
    bd <- do.call(rbind, pieces); rownames(bd) <- NULL
    obj <- try(soilhealth_mds(bd, method = method, id_col = id_col, value_col = value_col, ...), silent = TRUE)
    if (inherits(obj, "try-error")) failures[b] <- as.character(obj)
    else selected[[b]] <- obj@selected$indicator
  }
  good <- which(vapply(selected, length, integer(1)) > 0L)
  if (!length(good)) stop("All bootstrap MDS fits failed.", call. = FALSE)
  all_ind <- sort(unique(as.character(d$indicator)))
  count <- vapply(all_ind, function(nm) sum(vapply(selected[good], function(z) nm %in% z, logical(1))), integer(1))
  out <- data.frame(
    indicator = all_ind, selected_count = count, successful_bootstraps = length(good),
    inclusion_probability = count / length(good), B = B, failures = B - length(good),
    stringsAsFactors = FALSE
  )
  out[order(-out$inclusion_probability, out$indicator), , drop = FALSE]
}

#' Compare minimum data sets
#'
#' @param ... `SoilHealthMDS` objects or a single named list of them.
#' @return A list with selections and pairwise Jaccard similarities.
#' @export
soilhealth_mds_compare <- function(...) {
  xs <- list(...)
  if (length(xs) == 1L && is.list(xs[[1]]) && !S7::S7_inherits(xs[[1]], SoilHealthMDS)) xs <- xs[[1]]
  if (length(xs) < 2L || !all(vapply(xs, .sh_is_mds, logical(1)))) stop("Provide at least two SoilHealthMDS objects.", call. = FALSE)
  nm <- names(xs); if (is.null(nm) || any(!nzchar(nm))) nm <- paste0("mds", seq_along(xs))
  sets <- lapply(xs, function(z) unique(as.character(z@selected$indicator)))
  comb <- utils::combn(seq_along(sets), 2L)
  pair <- lapply(seq_len(ncol(comb)), function(j) {
    ii <- comb[, j]
    a <- sets[[ii[1]]]; b <- sets[[ii[2]]]
    den <- length(union(a, b))
    data.frame(method1 = nm[ii[1]], method2 = nm[ii[2]],
               n1 = length(a), n2 = length(b), intersection = length(intersect(a, b)),
               union = den, jaccard = if (den) length(intersect(a, b)) / den else NA_real_,
               stringsAsFactors = FALSE)
  })
  list(selections = stats::setNames(sets, nm), pairwise = do.call(rbind, pair))
}
