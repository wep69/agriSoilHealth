#' Construct a soil health indicator definition
#'
#' @param name Canonical snake_case name.
#' @param domain One of physical, chemical, carbon, biological,
#'   microbiological, or inherent.
#' @param functions Soil functions informed by the indicator.
#' @param unit Preferred unit.
#' @param unit_dimension Physical dimension used by [soilhealth_convert()].
#' @param direction Interpretation direction metadata. Empirical percentile
#'   scoring uses only declared `more` and `less` directions; optimum and range
#'   indicators still require explicit rules.
#' @param context Context variables needed for interpretation.
#' @param description Short description.
#' @param aliases Alternative indicator names.
#' @return A `SoilHealthIndicator` object.
#' @export
soilhealth_indicator <- function(name, domain, functions, unit, unit_dimension,
                                 direction = c("more", "less", "optimum", "range", "context", "none"),
                                 context = character(), description = "", aliases = character()) {
  direction <- match.arg(direction)
  if (!grepl("^[a-z][a-z0-9_]*$", name)) stop("`name` must be snake_case.", call. = FALSE)
  SoilHealthIndicator(
    name = name,
    domain = domain,
    functions = as.character(functions),
    unit = .sh_normalize_unit(unit),
    unit_dimension = as.character(unit_dimension),
    direction = direction,
    context = as.character(context),
    description = as.character(description),
    aliases = as.character(aliases)
  )
}

#' List the indicator registry
#'
#' @param domain Optional domain filter.
#' @param names_only Return only canonical names.
#' @return A data frame or character vector.
#' @export
soilhealth_indicators <- function(domain = NULL, names_only = FALSE) {
  out <- .sh_registry_with_user()
  if (!is.null(domain)) out <- out[out$domain %in% domain, , drop = FALSE]
  if (isTRUE(names_only)) return(out$name)
  out
}

#' Register a custom indicator for the current R session
#'
#' Custom registrations are session-local by design. A future release may add
#' a serialised project registry, but version 0.4.0 avoids writing silently to
#' user files.
#'
#' @param indicator A `SoilHealthIndicator` object.
#' @param overwrite Allow replacement of an existing canonical name.
#' @return Invisibly, the updated registry.
#' @export
soilhealth_register <- function(indicator, overwrite = FALSE) {
  if (!.sh_is_indicator(indicator)) stop("`indicator` must be a SoilHealthIndicator object.", call. = FALSE)
  row <- data.frame(
    name = indicator@name,
    domain = indicator@domain,
    preferred_unit = indicator@unit,
    unit_dimension = indicator@unit_dimension,
    direction = indicator@direction,
    functions = I(list(indicator@functions)),
    context = I(list(indicator@context)),
    description = indicator@description,
    aliases = I(list(indicator@aliases)),
    stringsAsFactors = FALSE
  )
  current <- .sh_registry_with_user()
  exists <- row$name %in% current$name
  if (exists && !isTRUE(overwrite)) stop("Indicator already exists. Use `overwrite = TRUE` to replace it for this session.", call. = FALSE)
  user <- .sh_env$user_registry
  if (is.null(user)) user <- current[0, , drop = FALSE]
  user <- user[user$name != row$name, , drop = FALSE]
  .sh_env$user_registry <- rbind(user, row)
  invisible(.sh_registry_with_user())
}

#' Map indicators to soil functions
#'
#' @param registry Indicator registry.
#' @return A long data frame with one indicator-function relation per row.
#' @export
soilhealth_function_map <- function(registry = soilhealth_indicators()) {
  if (!is.data.frame(registry) || !all(c("name", "domain", "functions") %in% names(registry))) {
    stop("`registry` must contain name, domain, and functions.", call. = FALSE)
  }
  rows <- lapply(seq_len(nrow(registry)), function(i) {
    f <- registry$functions[[i]]
    if (!length(f)) f <- NA_character_
    data.frame(indicator = registry$name[i], domain = registry$domain[i], function_name = f, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}
