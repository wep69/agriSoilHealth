#' Construct a context-aware soil health reference population
#'
#' A reference population is an empirical comparison set, not an agronomic
#' sufficiency threshold. Version 0.2.0 supports local references, selected
#' groups within the study data, and externally supplied paired, historical, or
#' user reference data.
#'
#' @param x Study data as a data frame or `SoilHealthData` object.
#' @param type Reference type: `local`, `group`, `paired`, `historical`, or `user`.
#' @param reference_data Optional external reference data for paired, historical,
#'   or user references.
#' @param group Column used when `type = "group"`.
#' @param reference One or more values identifying the reference group.
#' @param strata Context columns used to stratify empirical reference distributions.
#' @param min_n Minimum number of reference observations required for scoring.
#' @param probs Quantiles retained in the reference summary.
#' @param harmonize Harmonise registered compatible units before constructing
#'   the reference. Defaults to `FALSE` to avoid silent transformations.
#' @param metadata Optional provenance metadata.
#' @return A `SoilHealthReference` object.
#' @export
soilhealth_reference <- function(x, type = c("local", "group", "paired", "historical", "user"),
                                 reference_data = NULL, group = NULL, reference = NULL,
                                 strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
                                 min_n = 5L, probs = c(0.05, 0.25, 0.50, 0.75, 0.95),
                                 harmonize = FALSE, metadata = list()) {
  type <- match.arg(type)
  study <- .sh_df(x)
  if (!is.numeric(min_n) || length(min_n) != 1L || is.na(min_n) || min_n < 2) stop("`min_n` must be at least 2.", call. = FALSE)
  min_n <- as.integer(min_n)
  if (!is.numeric(probs) || any(is.na(probs)) || any(probs < 0 | probs > 1) || anyDuplicated(probs)) {
    stop("`probs` must be unique probabilities between 0 and 1.", call. = FALSE)
  }
  if (type == "local") {
    refd <- study
  } else if (type == "group") {
    if (is.null(group) || length(group) != 1L || !is.character(group) || !nzchar(group)) stop("`group` must identify one column for a group reference.", call. = FALSE)
    .sh_assert_columns(study, group, "group column")
    if (is.null(reference) || !length(reference)) stop("`reference` must identify at least one reference-group value.", call. = FALSE)
    refd <- study[!is.na(study[[group]]) & as.character(study[[group]]) %in% as.character(reference), , drop = FALSE]
    if (!nrow(refd)) stop("No observations match the requested reference group.", call. = FALSE)
  } else {
    if (is.null(reference_data)) stop("`reference_data` is required for paired, historical, and user reference types.", call. = FALSE)
    refd <- .sh_df(reference_data)
  }
  .sh_assert_columns(refd, c("indicator", "value", "unit"), "reference columns")
  if (!is.numeric(refd$value)) stop("Reference `value` must be numeric. Use soilhealth_data() for safe coercion.", call. = FALSE)
  refd$indicator <- as.character(refd$indicator)
  refd$unit <- .sh_normalize_unit(refd$unit)
  if (isTRUE(harmonize)) refd <- .sh_df(soilhealth_harmonize(refd, on_error = "stop"))
  audit <- soilhealth_validate(refd, quiet = TRUE)
  mixed <- audit[audit$code == "mixed_units", , drop = FALSE]
  if (nrow(mixed)) stop("Reference construction requires one compatible unit per indicator within the supplied data. Harmonise explicitly or use `harmonize = TRUE`.", call. = FALSE)
  strata <- .sh_validate_strata(refd, strata)
  group_cols <- c("indicator", strata, "unit")
  keys <- unique(refd[group_cols])
  sum_rows <- vector("list", nrow(keys))
  qnames <- make.unique(paste0("q", sprintf("%03d", round(probs * 1000))))
  for (i in seq_len(nrow(keys))) {
    keep <- rep(TRUE, nrow(refd))
    for (z in group_cols) keep <- keep & .sh_equal_context(refd[[z]], keys[[z]][i])
    vals <- refd$value[keep & !is.na(refd$value)]
    qs <- if (length(vals)) stats::quantile(vals, probs = probs, names = FALSE, type = 7, na.rm = TRUE) else rep(NA_real_, length(probs))
    row <- keys[i, , drop = FALSE]
    row$n <- length(vals)
    row$mean <- if (length(vals)) mean(vals) else NA_real_
    row$sd <- if (length(vals) > 1L) stats::sd(vals) else NA_real_
    row$min <- if (length(vals)) min(vals) else NA_real_
    row$max <- if (length(vals)) max(vals) else NA_real_
    for (j in seq_along(qnames)) row[[qnames[j]]] <- qs[j]
    row$eligible <- length(vals) >= min_n
    sum_rows[[i]] <- row
  }
  summary <- do.call(rbind, sum_rows)
  rownames(summary) <- NULL
  md <- utils::modifyList(.sh_default_metadata("reference"), metadata)
  md$type <- type
  md$min_n <- min_n
  md$probs <- probs
  md$group <- group
  md$reference <- reference
  md$n_reference_rows <- nrow(refd)
  md$n_reference_samples <- if ("sample_id" %in% names(refd)) length(unique(refd$sample_id)) else NA_integer_
  SoilHealthReference(data = refd, summary = summary, type = type, strata = strata,
                      context = list(group = group, reference = reference), metadata = md)
}

#' Build a local empirical reference
#'
#' @inheritParams soilhealth_reference
#' @return A `SoilHealthReference` object.
#' @export
soilhealth_reference_local <- function(x, strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
                                       min_n = 5L, probs = c(0.05, 0.25, 0.50, 0.75, 0.95),
                                       harmonize = FALSE, metadata = list()) {
  soilhealth_reference(x, type = "local", strata = strata, min_n = min_n, probs = probs,
                       harmonize = harmonize, metadata = metadata)
}

#' Build an empirical reference from a declared group
#'
#' @inheritParams soilhealth_reference
#' @return A `SoilHealthReference` object.
#' @export
soilhealth_reference_group <- function(x, group, reference,
                                       strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
                                       min_n = 5L, probs = c(0.05, 0.25, 0.50, 0.75, 0.95),
                                       harmonize = FALSE, metadata = list()) {
  soilhealth_reference(x, type = "group", group = group, reference = reference, strata = strata,
                       min_n = min_n, probs = probs, harmonize = harmonize, metadata = metadata)
}

#' Extract empirical benchmark summaries
#'
#' @param reference A `SoilHealthReference` object.
#' @param indicator Optional indicator filter.
#' @param context Optional named list of stratum values.
#' @param eligible_only Return only reference strata meeting `min_n`.
#' @return A reference-summary data frame.
#' @export
soilhealth_benchmark <- function(reference, indicator = NULL, context = list(), eligible_only = FALSE) {
  if (!.sh_is_reference(reference)) stop("`reference` must be a SoilHealthReference object.", call. = FALSE)
  out <- reference@summary
  if (!is.null(indicator)) out <- out[!is.na(out$indicator) & out$indicator %in% as.character(indicator), , drop = FALSE]
  if (!is.list(context) || (length(context) && (is.null(names(context)) || any(!nzchar(names(context)))))) {
    stop("`context` must be a named list.", call. = FALSE)
  }
  if (length(context)) {
    unknown <- setdiff(names(context), names(out))
    if (length(unknown)) stop(paste0("Unknown benchmark context column(s): ", paste(unknown, collapse = ", "), "."), call. = FALSE)
    keep <- rep(TRUE, nrow(out))
    for (z in names(context)) keep <- keep & .sh_equal_context(out[[z]], context[[z]])
    out <- out[keep, , drop = FALSE]
  }
  if (isTRUE(eligible_only)) out <- out[!is.na(out$eligible) & out$eligible, , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Compute empirical percentiles against a reference population
#'
#' @param x Study data as a data frame or `SoilHealthData` object.
#' @param reference A `SoilHealthReference` object.
#' @param ties Empirical-CDF convention for ties: midpoint, upper, or lower.
#' @return A row-aligned data frame with percentile, reference sample size, unit,
#'   eligibility, and status.
#' @export
soilhealth_percentile <- function(x, reference, ties = c("midrank", "upper", "lower")) {
  ties <- match.arg(ties)
  if (!.sh_is_reference(reference)) stop("`reference` must be a SoilHealthReference object.", call. = FALSE)
  d <- .sh_df(x)
  .sh_assert_columns(d, c("indicator", "value", "unit"), "scoring columns")
  if (!is.numeric(d$value)) stop("`value` must be numeric.", call. = FALSE)
  strata <- reference@strata
  .sh_assert_columns(d, strata, "reference strata in study data")
  out <- data.frame(row = seq_len(nrow(d)), percentile = NA_real_, reference_n = NA_integer_,
                    reference_unit = NA_character_, eligible = FALSE, status = "no_reference_match",
                    stringsAsFactors = FALSE)
  reg <- soilhealth_indicators()
  for (i in seq_len(nrow(d))) {
    k <- !is.na(reference@data$indicator) & reference@data$indicator == as.character(d$indicator[i])
    for (z in strata) k <- k & .sh_equal_context(reference@data[[z]], d[[z]][i])
    rr <- reference@data[k & !is.na(reference@data$value), , drop = FALSE]
    if (!nrow(rr)) next
    units <- unique(rr$unit[!is.na(rr$unit) & nzchar(rr$unit)])
    if (length(units) != 1L) { out$status[i] <- "ambiguous_reference_unit"; next }
    target <- units[1]
    val <- d$value[i]
    source <- .sh_normalize_unit(d$unit[i])
    if (!identical(source, target)) {
      canon <- .sh_match_indicator(d$indicator[i], reg)
      if (is.na(canon)) { out$status[i] <- "unit_conversion_unavailable"; next }
      dim <- reg$unit_dimension[match(canon, reg$name)]
      val2 <- try(soilhealth_convert(val, source, target, dimension = dim), silent = TRUE)
      if (inherits(val2, "try-error")) { out$status[i] <- "unit_conversion_failed"; next }
      val <- val2
    }
    vals <- rr$value
    n <- length(vals)
    out$reference_n[i] <- n
    out$reference_unit[i] <- target
    eligible <- n >= reference@metadata$min_n
    out$eligible[i] <- eligible
    if (!eligible) { out$status[i] <- "insufficient_reference"; next }
    pct <- switch(ties,
      midrank = (sum(vals < val) + 0.5 * sum(vals == val)) / n,
      upper = sum(vals <= val) / n,
      lower = sum(vals < val) / n
    )
    out$percentile[i] <- .sh_clip01(pct)
    out$status[i] <- "ok"
  }
  out
}
