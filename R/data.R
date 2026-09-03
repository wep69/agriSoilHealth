#' Create a typed soil health data object
#'
#' Data must be in long format with one measurement per row. The required
#' columns are `sample_id`, `indicator`, `value`, and `unit`. Additional design,
#' spatial, temporal, sampling-hierarchy, and analytical provenance columns are
#' preserved. When depth boundaries are present, `depth_unit` should also be
#' supplied so that depth intervals remain interpretable across studies.
#'
#' @param data A data frame.
#' @param metadata Optional named list of provenance metadata.
#' @param normalize_indicators Match known aliases to canonical names.
#' @return A `SoilHealthData` object.
#' @export
soilhealth_data <- function(data, metadata = list(), normalize_indicators = TRUE) {
  if (!is.data.frame(data)) stop("`data` must be a data.frame.", call. = FALSE)
  required <- c("sample_id", "indicator", "value", "unit")
  .sh_assert_columns(data, required, "required columns")
  out <- data
  out$sample_id <- as.character(out$sample_id)
  if ("composite_id" %in% names(out)) out$composite_id <- as.character(out$composite_id)
  if ("subsample_id" %in% names(out)) out$subsample_id <- as.character(out$subsample_id)
  out$indicator <- as.character(out$indicator)
  out$unit <- .sh_normalize_unit(out$unit)
  out$value <- .sh_as_numeric_safe(out$value, "value")
  if (isTRUE(normalize_indicators)) {
    canon <- .sh_match_indicator(out$indicator)
    use <- !is.na(canon)
    out$indicator[use] <- canon[use]
  }
  for (nm in c("depth_top", "depth_bottom", "latitude", "longitude", "detection_limit")) {
    if (nm %in% names(out)) out[[nm]] <- .sh_as_numeric_safe(out[[nm]], nm)
  }
  if ("depth_unit" %in% names(out)) out$depth_unit <- .sh_normalize_depth_unit(out$depth_unit)
  if ("censored" %in% names(out)) out$censored <- as.logical(out$censored)
  if ("date" %in% names(out) && !inherits(out$date, "Date")) {
    original <- out$date
    parsed <- suppressWarnings(as.Date(as.character(original)))
    bad <- is.na(parsed) & !is.na(original) & nzchar(trimws(as.character(original)))
    if (any(bad)) {
      warning("Some values in `date` could not be parsed; the original column was preserved.", call. = FALSE)
    } else {
      out$date <- parsed
    }
  }
  audit <- soilhealth_validate(out, design = NULL, quiet = TRUE)
  md <- utils::modifyList(.sh_default_metadata("user"), metadata)
  md$n_rows <- nrow(out)
  md$n_samples <- length(unique(out$sample_id))
  md$n_indicators <- length(unique(out$indicator))
  SoilHealthData(data = out, schema = soilhealth_dictionary(), metadata = md, audit = audit)
}

#' Extract package metadata from a soil health object
#'
#' @param x A package object.
#' @return A named list.
#' @export
soilhealth_metadata <- function(x) {
  if (.sh_is_data(x)) return(x@metadata)
  if (.sh_is_design(x)) return(x@metadata)
  if (S7::S7_inherits(x, SoilHealthPlan)) return(x@metadata)
  if (.sh_is_reference(x)) return(x@metadata)
  if (.sh_is_scores(x)) return(x@metadata)
  if (.sh_is_indicator(x)) {
    return(list(
      name = x@name, domain = x@domain, functions = x@functions, unit = x@unit,
      unit_dimension = x@unit_dimension, direction = x@direction, context = x@context,
      description = x@description, aliases = x@aliases
    ))
  }
  stop("Unsupported object for `soilhealth_metadata()`.", call. = FALSE)
}

#' Select a soil depth interval without inventing depth transformations
#'
#' @param x A data frame or `SoilHealthData` object with `depth_top` and
#'   `depth_bottom` columns.
#' @param top,bottom Requested depth interval.
#' @param unit Optional unit for `top` and `bottom`. If `depth_unit` is present
#'   and contains more than one unit, `unit` is required. Supported units are
#'   `m`, `cm`, and `mm`.
#' @param mode `exact`, `contained`, or `overlap`.
#' @return An object of the same broad type as `x`.
#' @export
soilhealth_depth <- function(x, top, bottom, unit = NULL, mode = c("exact", "contained", "overlap")) {
  mode <- match.arg(mode)
  if (!is.numeric(top) || !is.numeric(bottom) || length(top) != 1L || length(bottom) != 1L ||
      is.na(top) || is.na(bottom) || top < 0 || bottom <= top) {
    stop("`top` and `bottom` must define a non-negative interval with bottom > top.", call. = FALSE)
  }
  d <- .sh_df(x)
  .sh_assert_columns(d, c("depth_top", "depth_bottom"), "depth columns")
  dt <- d$depth_top
  db <- d$depth_bottom
  target_unit <- unit
  if ("depth_unit" %in% names(d)) {
    du <- .sh_normalize_depth_unit(d$depth_unit)
    present <- unique(du[!is.na(du) & nzchar(du)])
    if (is.null(target_unit)) {
      if (length(present) > 1L) stop("Multiple `depth_unit` values are present; supply `unit`.", call. = FALSE)
      if (length(present) == 1L) target_unit <- present
    } else {
      target_unit <- .sh_normalize_depth_unit(target_unit)
    }
    if (!is.null(target_unit) && length(target_unit)) {
      for (u in present) {
        idx <- !is.na(du) & du == u
        dt[idx] <- soilhealth_convert(dt[idx], u, target_unit, dimension = "length")
        db[idx] <- soilhealth_convert(db[idx], u, target_unit, dimension = "length")
      }
    }
  } else if (!is.null(target_unit)) {
    stop("`unit` cannot be used because the data have no `depth_unit` column.", call. = FALSE)
  }
  keep <- switch(
    mode,
    exact = dt == top & db == bottom,
    contained = dt >= top & db <= bottom,
    overlap = dt < bottom & db > top
  )
  keep[is.na(keep)] <- FALSE
  d2 <- d[keep, , drop = FALSE]
  rownames(d2) <- NULL
  if (!.sh_is_data(x)) return(d2)
  md <- x@metadata
  md$depth_filter <- list(top = top, bottom = bottom, unit = target_unit, mode = mode)
  SoilHealthData(data = d2, schema = x@schema, metadata = md, audit = soilhealth_validate(d2, quiet = TRUE))
}

#' Set analytical method provenance
#'
#' @param x A data frame or `SoilHealthData` object.
#' @param indicator Indicator to update.
#' @param method Analytical method label.
#' @param laboratory Optional laboratory label.
#' @param overwrite Replace non-missing existing values.
#' @return An object of the same broad type as `x`.
#' @export
soilhealth_method <- function(x, indicator, method, laboratory = NULL, overwrite = FALSE) {
  d <- .sh_df(x)
  indicator <- as.character(indicator)
  if (length(indicator) != 1L || is.na(indicator) || !nzchar(indicator)) stop("`indicator` must be one name.", call. = FALSE)
  if (!is.character(method) || length(method) != 1L || is.na(method) || !nzchar(method)) stop("`method` must be one non-empty label.", call. = FALSE)
  if (!"method" %in% names(d)) d$method <- NA_character_
  if (!"laboratory" %in% names(d)) d$laboratory <- NA_character_
  idx <- !is.na(d$indicator) & as.character(d$indicator) == indicator
  if (!any(idx)) stop("No rows match `indicator`.", call. = FALSE)
  current_method <- as.character(d$method)
  method_idx <- idx & (isTRUE(overwrite) | is.na(current_method) | !nzchar(current_method))
  d$method[method_idx] <- method
  if (!is.null(laboratory)) {
    if (!is.character(laboratory) || length(laboratory) != 1L || is.na(laboratory) || !nzchar(laboratory)) {
      stop("`laboratory` must be NULL or one non-empty label.", call. = FALSE)
    }
    current_lab <- as.character(d$laboratory)
    lab_idx <- idx & (isTRUE(overwrite) | is.na(current_lab) | !nzchar(current_lab))
    d$laboratory[lab_idx] <- laboratory
  }
  if (!.sh_is_data(x)) return(d)
  md <- x@metadata
  md$last_method_update <- list(indicator = indicator, method = method, laboratory = laboratory, overwrite = overwrite)
  SoilHealthData(data = d, schema = x@schema, metadata = md, audit = soilhealth_validate(d, quiet = TRUE))
}
