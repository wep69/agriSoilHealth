#' Audit context variables used to interpret soil health indicators
#'
#' Context auditing does not create thresholds. It reports whether variables
#' such as texture, soil class, depth, crop, system, and site are available and
#' sufficiently populated to support later reference stratification.
#'
#' @param x A data frame or `SoilHealthData` object.
#' @param variables Context columns to audit.
#' @param require Optional subset that must be present.
#' @return A data frame with availability, missingness, and distinct-value counts.
#' @export
soilhealth_context <- function(x, variables = c("soil_class", "texture", "depth_top", "depth_bottom",
                                                "depth_unit", "crop", "system", "site"), require = NULL) {
  d <- .sh_df(x)
  variables <- unique(as.character(variables))
  if (any(is.na(variables) | !nzchar(variables))) stop("`variables` must contain non-empty names.", call. = FALSE)
  if (!is.null(require)) {
    require <- unique(as.character(require))
    miss <- setdiff(require, names(d))
    if (length(miss)) stop(paste0("Required context column(s) absent: ", paste(miss, collapse = ", "), "."), call. = FALSE)
  }
  rows <- lapply(variables, function(z) {
    available <- z %in% names(d)
    if (!available) {
      return(data.frame(variable = z, available = FALSE, n_missing = nrow(d), proportion_missing = 1,
                        n_unique = 0L, values_preview = "", stringsAsFactors = FALSE))
    }
    v <- d[[z]]
    vals <- unique(as.character(v[!is.na(v)]))
    data.frame(variable = z, available = TRUE, n_missing = sum(is.na(v)),
               proportion_missing = if (nrow(d)) sum(is.na(v)) / nrow(d) else NA_real_,
               n_unique = length(vals), values_preview = paste(utils::head(vals, 5L), collapse = " | "),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}
