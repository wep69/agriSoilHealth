#' Canonical soil health data dictionary
#'
#' Returns the columns recognised by version 0.4.0 and explains whether each
#' column is required. Additional columns are preserved by [soilhealth_data()].
#' `composite_id` and `subsample_id` are explicit hierarchy fields so that
#' compositing and laboratory or field subsampling are not mistaken for
#' independent experimental replication.
#'
#' @return A data frame.
#' @export
soilhealth_dictionary <- function() {
  data.frame(
    column = c(
      "sample_id", "composite_id", "subsample_id", "indicator", "value", "unit",
      "depth_top", "depth_bottom", "depth_unit",
      "site", "field", "plot", "block", "treatment", "replicate", "time", "date",
      "latitude", "longitude", "soil_class", "texture", "crop", "system",
      "method", "laboratory", "detection_limit", "censored"
    ),
    type = c(
      "character", "character", "character", "character", "numeric", "character",
      "numeric", "numeric", "character",
      "character", "character", "character", "character", "character", "character",
      "character", "Date", "numeric", "numeric",
      "character", "character", "character", "character", "character", "character",
      "numeric", "logical"
    ),
    required = c(TRUE, FALSE, FALSE, TRUE, TRUE, TRUE, rep(FALSE, 21)),
    role = c(
      "sample identity", "composite-sample hierarchy", "subsample hierarchy",
      "indicator identity", "measurement", "measurement unit",
      "sampling depth", "sampling depth", "sampling depth unit",
      "design", "design", "design", "design", "design", "design",
      "temporal design", "temporal design", "spatial context", "spatial context",
      "inherent context", "inherent context", "management context", "management context",
      "analytical provenance", "analytical provenance", "analytical provenance",
      "analytical provenance"
    ),
    stringsAsFactors = FALSE
  )
}
