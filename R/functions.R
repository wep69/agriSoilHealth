#' Define a soil-function mapping
#'
#' @param name Soil function name.
#' @param indicators Character vector of indicator names.
#' @param weights Optional positive weights. They are normalised within the
#'   function when aggregation is performed.
#' @param description Optional description.
#' @return A long data frame suitable for [soilhealth_function_score()].
#' @export
soilhealth_function <- function(name, indicators, weights = NULL, description = "") {
  if (!is.character(name) || length(name) != 1L || is.na(name) || !nzchar(name)) stop("`name` must be one non-empty function name.", call. = FALSE)
  indicators <- unique(as.character(indicators))
  if (!length(indicators) || any(is.na(indicators) | !nzchar(indicators))) stop("`indicators` must contain non-empty names.", call. = FALSE)
  if (is.null(weights)) weights <- rep(1, length(indicators))
  if (!is.numeric(weights) || length(weights) != length(indicators) || any(!is.finite(weights)) || any(weights <= 0)) stop("`weights` must contain one positive finite weight per indicator.", call. = FALSE)
  data.frame(function_name = name, indicator = indicators, weight = weights / sum(weights), description = as.character(description)[1L], stringsAsFactors = FALSE)
}

.sh_default_function_mapping <- function() {
  m <- soilhealth_function_map()
  m <- m[!is.na(m$function_name) & m$function_name != "context", c("function_name", "indicator"), drop = FALSE]
  m$weight <- 1
  m$description <- "Registry-derived mapping"
  m
}

.sh_mds_indicators <- function(mds) {
  if (is.null(mds)) return(NULL)
  if (!.sh_is_mds(mds)) stop("`mds` must be a SoilHealthMDS object.", call. = FALSE)
  unique(as.character(mds@selected$indicator))
}

.sh_score_long <- function(x, require_ok = TRUE) {
  if (.sh_is_scores(x)) d <- x@scores
  else if (is.data.frame(x)) d <- x
  else stop("`x` must be SoilHealthScores or a data frame.", call. = FALSE)
  .sh_assert_columns(d, c("sample_id", "indicator", "score"), "function-score columns")
  if (!is.numeric(d$score)) stop("`score` must be numeric.", call. = FALSE)
  if (any(d$score < 0 | d$score > 1, na.rm = TRUE)) stop("Soil-function aggregation requires scores in [0, 1].", call. = FALSE)
  if (isTRUE(require_ok) && "score_status" %in% names(d)) d <- d[d$score_status == "ok" & !is.na(d$score_status), , drop = FALSE]
  d
}

.sh_group_metadata <- function(d, id_col) {
  candidates <- intersect(c("site", "field", "plot", "block", "treatment", "replicate", "time", "date", "soil_class", "texture", "crop", "system", "depth_top", "depth_bottom", "depth_unit", "longitude", "latitude", "x_m", "y_m"), names(d))
  out <- data.frame(.sh_id = unique(as.character(d[[id_col]])), stringsAsFactors = FALSE)
  names(out)[1] <- id_col
  for (nm in candidates) {
    vals <- lapply(out[[id_col]], function(id) unique(d[[nm]][as.character(d[[id_col]]) == id & !is.na(d[[nm]])]))
    good <- vapply(vals, length, integer(1)) <= 1L
    if (all(good)) out[[nm]] <- vapply(vals, function(z) if (length(z)) as.character(z[1]) else NA_character_, character(1))
  }
  out
}

#' Aggregate indicator scores into soil-function scores
#'
#' @param x Indicator scores as a `SoilHealthScores` object or data frame.
#' @param mapping Indicator-to-function mapping. Defaults to the package registry.
#' @param mds Optional `SoilHealthMDS`; when supplied, only its selected
#'   indicators contribute.
#' @param id_col Sampling-unit identifier.
#' @param method `weighted_mean`, `geometric`, or `minimum`.
#' @param min_indicators Minimum number of observed indicators required per function.
#' @param require_ok Retain only successful indicator scores.
#' @return A `SoilHealthFunctions` object.
#' @export
soilhealth_function_score <- function(x, mapping = NULL, mds = NULL, id_col = "sample_id",
                                      method = c("weighted_mean", "geometric", "minimum"),
                                      min_indicators = 1L, require_ok = TRUE) {
  method <- match.arg(method)
  if (!is.numeric(min_indicators) || length(min_indicators) != 1L || is.na(min_indicators) || min_indicators < 1) stop("`min_indicators` must be at least 1.", call. = FALSE)
  d <- .sh_score_long(x, require_ok = require_ok)
  .sh_assert_columns(d, id_col, "function-score identifier")
  ids <- as.character(d[[id_col]])
  if (any(is.na(ids) | !nzchar(ids))) stop("Function-score identifiers cannot be missing or empty.", call. = FALSE)
  if (anyDuplicated(paste(ids, as.character(d$indicator), sep = "\r"))) {
    stop("Function aggregation requires one score per identifier-indicator combination. Use a more specific identifier or aggregate upstream with a documented scientific rule.", call. = FALSE)
  }
  if (is.null(mapping)) mapping <- .sh_default_function_mapping()
  if (!is.data.frame(mapping) || !all(c("function_name", "indicator") %in% names(mapping))) stop("`mapping` must contain function_name and indicator.", call. = FALSE)
  if (!"weight" %in% names(mapping)) mapping$weight <- 1
  if (!is.numeric(mapping$weight) || any(!is.finite(mapping$weight)) || any(mapping$weight <= 0)) stop("Mapping weights must be positive finite numbers.", call. = FALSE)
  selected <- .sh_mds_indicators(mds)
  if (!is.null(selected)) mapping <- mapping[mapping$indicator %in% selected, , drop = FALSE]
  if (!nrow(mapping)) stop("No indicator-to-function mappings remain after filtering.", call. = FALSE)
  mapping <- mapping[!duplicated(mapping[c("function_name", "indicator")]), , drop = FALSE]
  pieces <- lapply(seq_len(nrow(mapping)), function(i) {
    z <- d[!is.na(d$indicator) & as.character(d$indicator) == as.character(mapping$indicator[i]), , drop = FALSE]
    if (!nrow(z)) return(NULL)
    z$function_name <- as.character(mapping$function_name[i])
    z$.sh_weight <- mapping$weight[i]
    z
  })
  pieces <- pieces[vapply(pieces, function(z) !is.null(z) && nrow(z) > 0L, logical(1))]
  if (!length(pieces)) stop("No mapped indicators were found in the score data.", call. = FALSE)
  d <- do.call(rbind, pieces); rownames(d) <- NULL
  d <- d[!is.na(d$score), , drop = FALSE]
  if (!nrow(d)) stop("No non-missing scores are available for mapped indicators.", call. = FALSE)
  key <- paste(as.character(d[[id_col]]), d$function_name, sep = "\r")
  spl <- split(seq_len(nrow(d)), key)
  rows <- lapply(spl, function(ii) {
    z <- d$score[ii]; w <- d$.sh_weight[ii]; ind <- as.character(d$indicator[ii])
    keep <- !is.na(z) & is.finite(z)
    z <- z[keep]; w <- w[keep]; ind <- ind[keep]
    parts <- strsplit(key[ii[1]], "\r", fixed = TRUE)[[1]]
    if (length(z) < min_indicators) val <- NA_real_
    else if (method == "weighted_mean") val <- sum(z * w) / sum(w)
    else if (method == "geometric") {
      if (any(z < 0 | z > 1)) stop("Geometric function aggregation expects scores in [0, 1].", call. = FALSE)
      val <- if (any(z == 0)) 0 else exp(sum(w * log(z)) / sum(w))
    } else val <- min(z)
    data.frame(.sh_id = parts[1], function_name = parts[2], function_score = val,
               n_indicators = length(z), indicators = paste(sort(unique(ind)), collapse = ";"), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL; names(out)[1] <- id_col
  meta <- .sh_group_metadata(d, id_col)
  out <- merge(out, meta, by = id_col, all.x = TRUE, sort = FALSE)
  out <- out[order(match(out[[id_col]], unique(d[[id_col]])), out$function_name), , drop = FALSE]
  SoilHealthFunctions(
    scores = out,
    mapping = mapping,
    method = method,
    metadata = utils::modifyList(.sh_default_metadata("soil_functions"), list(id_col = id_col, min_indicators = as.integer(min_indicators), mds_method = if (is.null(mds)) NA_character_ else mds@method))
  )
}

#' Calculate soil-function scores
#'
#' @inheritParams soilhealth_function_score
#' @return A `SoilHealthFunctions` object.
#' @export
soilhealth_functions <- function(x, mapping = NULL, mds = NULL, id_col = "sample_id",
                                 method = c("weighted_mean", "geometric", "minimum"),
                                 min_indicators = 1L, require_ok = TRUE) {
  soilhealth_function_score(x, mapping = mapping, mds = mds, id_col = id_col, method = match.arg(method), min_indicators = min_indicators, require_ok = require_ok)
}

#' Summarise a soil-function profile
#'
#' @param x A `SoilHealthFunctions` object.
#' @param by Optional grouping columns present in the function-score table.
#' @return Descriptive statistics by soil function and requested groups.
#' @export
soilhealth_function_profile <- function(x, by = NULL) {
  if (!.sh_is_functions(x)) stop("`x` must be a SoilHealthFunctions object.", call. = FALSE)
  d <- x@scores
  if (!is.null(by)) .sh_assert_columns(d, by, "profile grouping columns")
  grp <- c(by, "function_name")
  key <- do.call(interaction, c(d[grp], list(drop = TRUE, lex.order = TRUE)))
  spl <- split(seq_len(nrow(d)), key)
  rows <- lapply(spl, function(ii) {
    z <- d$function_score[ii]; z <- z[is.finite(z)]
    base <- if (length(by)) d[ii[1], by, drop = FALSE] else data.frame(.dummy = 1)[, FALSE, drop = FALSE]
    base$function_name <- d$function_name[ii[1]]
    base$n <- length(z); base$mean <- if (length(z)) mean(z) else NA_real_
    base$sd <- if (length(z) > 1L) stats::sd(z) else NA_real_
    base$median <- if (length(z)) stats::median(z) else NA_real_
    base$min <- if (length(z)) min(z) else NA_real_; base$max <- if (length(z)) max(z) else NA_real_
    base
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL; out
}

#' Calculate threshold-based soil multifunctionality
#'
#' @param x A `SoilHealthFunctions` object.
#' @param threshold Function-score threshold in [0, 1].
#' @param id_col Sampling-unit identifier.
#' @param min_functions Minimum number of non-missing functions required.
#' @return A data frame with mean function score and the fraction of functions
#'   meeting or exceeding the threshold.
#' @export
soilhealth_multifunction <- function(x, threshold = 0.70, id_col = "sample_id", min_functions = 2L) {
  if (!.sh_is_functions(x)) stop("`x` must be a SoilHealthFunctions object.", call. = FALSE)
  if (!is.numeric(threshold) || length(threshold) != 1L || is.na(threshold) || threshold < 0 || threshold > 1) stop("`threshold` must be in [0, 1].", call. = FALSE)
  if (!is.numeric(min_functions) || length(min_functions) != 1L || is.na(min_functions) || min_functions < 1) stop("`min_functions` must be at least 1.", call. = FALSE)
  d <- x@scores; .sh_assert_columns(d, id_col, "multifunction identifier")
  spl <- split(seq_len(nrow(d)), as.character(d[[id_col]]))
  rows <- lapply(names(spl), function(id) {
    z <- d$function_score[spl[[id]]]; z <- z[is.finite(z)]
    ok <- length(z) >= min_functions
    data.frame(.sh_id = id, n_functions = length(z), mean_function_score = if (ok) mean(z) else NA_real_,
               multifunction_fraction = if (ok) mean(z >= threshold) else NA_real_, threshold = threshold, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); names(out)[1] <- id_col; rownames(out) <- NULL; out
}
