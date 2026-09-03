#' Harmonise units using indicator metadata
#'
#' @param x A data frame or `SoilHealthData` object.
#' @param target_units Optional named character vector mapping indicator names to
#'   target units. Registered preferred units are used otherwise.
#' @param on_error `warn`, `keep`, or `stop` for incompatible conversions.
#' @return An object of the same broad type as `x`.
#' @export
soilhealth_harmonize <- function(x, target_units = NULL, on_error = c("warn", "keep", "stop")) {
  on_error <- match.arg(on_error)
  d <- .sh_df(x)
  .sh_assert_columns(d, c("indicator", "value", "unit"), "harmonisation columns")
  if (!is.null(target_units)) {
    if (!is.character(target_units) || is.null(names(target_units)) || any(!nzchar(names(target_units)))) {
      stop("`target_units` must be a named character vector.", call. = FALSE)
    }
  }
  reg <- soilhealth_indicators()
  d$unit <- .sh_normalize_unit(d$unit)
  events <- list()
  for (i in seq_len(nrow(d))) {
    nm <- .sh_match_indicator(d$indicator[i], reg)
    if (is.na(nm)) next
    rr <- reg[reg$name == nm, , drop = FALSE][1, ]
    target <- rr$preferred_unit
    if (!is.null(target_units) && nm %in% names(target_units)) target <- target_units[[nm]]
    target <- .sh_normalize_unit(target)
    if (is.na(d$unit[i]) || identical(d$unit[i], target)) next
    attempt <- try(soilhealth_convert(d$value[i], d$unit[i], target, dimension = rr$unit_dimension), silent = TRUE)
    if (inherits(attempt, "try-error")) {
      msg <- paste0("Could not convert row ", i, " for `", nm, "` from `", d$unit[i], "` to `", target, "`.")
      if (on_error == "stop") stop(msg, call. = FALSE)
      if (on_error == "warn") warning(msg, call. = FALSE)
      events[[length(events) + 1L]] <- list(row = i, indicator = nm, status = "kept", from = d$unit[i], to = target)
      next
    }
    old <- d$unit[i]
    d$value[i] <- attempt
    d$unit[i] <- target
    events[[length(events) + 1L]] <- list(row = i, indicator = nm, status = "converted", from = old, to = target)
  }
  if (!.sh_is_data(x)) return(d)
  md <- x@metadata
  md$last_harmonisation <- list(target_units = target_units, events = events)
  SoilHealthData(data = d, schema = x@schema, metadata = md, audit = soilhealth_validate(d, quiet = TRUE))
}
