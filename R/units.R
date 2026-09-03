#' Supported unit conversions
#'
#' Unit conversion is deliberately conservative. Conversions are only allowed
#' between units with the same declared physical dimension. Method-specific
#' analytical transformations are outside the scope of this function.
#'
#' @return A data frame with unit, dimension and multiplicative factor to a base unit.
#' @export
soilhealth_units <- function() {
  data.frame(
    unit = c(
      "kg kg-1", "g kg-1", "mg kg-1", "%",
      "%", "proportion",
      "kg m-3", "Mg m-3", "g cm-3",
      "Pa", "kPa", "MPa",
      "m", "cm", "mm",
      "S m-1", "dS m-1", "mS cm-1",
      "m s-1", "mm h-1", "cm h-1",
      "molc kg-1", "cmolc kg-1", "mmolc kg-1",
      "pH", "ratio",
      "mg CO2-C kg-1 d-1", "umol pNP g-1 h-1", "mg g-1"
    ),
    dimension = c(
      rep("mass_fraction", 4),
      rep("proportion_percent", 2),
      rep("bulk_density", 3),
      rep("pressure", 3),
      rep("length", 3),
      rep("electrical_conductivity", 3),
      rep("infiltration_rate", 3),
      rep("exchange_charge_mass", 3),
      "ph_index", "ratio", "respiration_specific", "enzyme_activity_pnp", "mass_fraction"
    ),
    to_base = c(
      1, 1e-3, 1e-6, 1e-2,
      1e-2, 1,
      1, 1000, 1000,
      1, 1e3, 1e6,
      1, 1e-2, 1e-3,
      1, 0.1, 0.1,
      1, 1e-3 / 3600, 1e-2 / 3600,
      1, 1e-2, 1e-3,
      1, 1, 1, 1, 1e-3
    ),
    base_unit = c(
      rep("kg kg-1", 4),
      rep("proportion", 2),
      rep("kg m-3", 3),
      rep("Pa", 3),
      rep("m", 3),
      rep("S m-1", 3),
      rep("m s-1", 3),
      rep("molc kg-1", 3),
      "pH", "ratio", "mg CO2-C kg-1 d-1", "umol pNP g-1 h-1", "kg kg-1"
    ),
    stringsAsFactors = FALSE
  )
}

#' Convert soil measurement units
#'
#' @param value Numeric values.
#' @param from,to Unit labels.
#' @param dimension Optional physical dimension. Required only when the unit
#'   pair is ambiguous.
#' @return Numeric converted values.
#' @export
soilhealth_convert <- function(value, from, to, dimension = NULL) {
  if (!is.numeric(value)) stop("`value` must be numeric.", call. = FALSE)
  from <- .sh_normalize_unit(from)
  to <- .sh_normalize_unit(to)
  if (length(from) != 1L || length(to) != 1L || is.na(from) || is.na(to)) {
    stop("`from` and `to` must each be one non-missing unit.", call. = FALSE)
  }
  if (identical(from, to)) return(value)
  tab <- soilhealth_units()
  f <- tab[tab$unit == from, , drop = FALSE]
  t <- tab[tab$unit == to, , drop = FALSE]
  if (!nrow(f)) stop(sprintf("Unsupported source unit: %s.", from), call. = FALSE)
  if (!nrow(t)) stop(sprintf("Unsupported target unit: %s.", to), call. = FALSE)
  shared <- intersect(f$dimension, t$dimension)
  if (!is.null(dimension)) shared <- intersect(shared, as.character(dimension))
  if (!length(shared)) stop("The requested units do not share a compatible dimension.", call. = FALSE)
  if (length(shared) > 1L) stop("The unit pair is ambiguous. Supply `dimension`.", call. = FALSE)
  f <- f[f$dimension == shared, , drop = FALSE][1, ]
  t <- t[t$dimension == shared, , drop = FALSE][1, ]
  value * f$to_base / t$to_base
}
