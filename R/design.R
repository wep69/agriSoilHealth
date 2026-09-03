#' Describe the experimental or monitoring design
#'
#' The function records design semantics without fitting a statistical model.
#' This separation is intentional: version 0.4.0 still identifies the correct
#' observational and experimental units before inferential methods are added.
#'
#' @param data A data frame or `SoilHealthData` object.
#' @param treatment,block,plot,replicate,time,site Column names or `NULL`.
#' @param sample_unit Column identifying the independent sampling or
#'   experimental unit used for design checks.
#' @param coordinates Optional pair of coordinate column names.
#' @param repeated Logical. If `NULL`, repeated structure is inferred only when
#'   a time column exists and `sample_unit` occurs at multiple times.
#' @param metadata Optional design metadata.
#' @return A `SoilHealthDesign` object.
#' @export
soilhealth_design <- function(data, treatment = NULL, block = NULL, plot = NULL,
                              replicate = NULL, time = NULL, site = NULL,
                              sample_unit = "sample_id", coordinates = NULL,
                              repeated = NULL, metadata = list()) {
  d <- .sh_df(data)
  treatment <- .sh_scalar_name(treatment, "treatment")
  block <- .sh_scalar_name(block, "block")
  plot <- .sh_scalar_name(plot, "plot")
  replicate <- .sh_scalar_name(replicate, "replicate")
  time <- .sh_scalar_name(time, "time")
  site <- .sh_scalar_name(site, "site")
  sample_unit <- .sh_scalar_name(sample_unit, "sample_unit", allow_null = FALSE)
  if (is.null(coordinates)) coordinates <- character()
  if (!is.character(coordinates) || !(length(coordinates) %in% c(0L, 2L))) {
    stop("`coordinates` must be NULL or exactly two column names.", call. = FALSE)
  }
  cols <- c(treatment, block, plot, replicate, time, site, sample_unit, coordinates)
  .sh_assert_columns(d, cols, "design columns")

  if (is.null(repeated)) {
    repeated <- FALSE
    if (length(time)) {
      pairs <- unique(d[c(sample_unit, time)])
      counts <- table(pairs[[sample_unit]])
      repeated <- any(counts > 1L)
    }
  }
  if (!is.logical(repeated) || length(repeated) != 1L || is.na(repeated)) {
    stop("`repeated` must be NULL, TRUE, or FALSE.", call. = FALSE)
  }
  md <- utils::modifyList(.sh_default_metadata("design"), metadata)
  md$n_sample_units <- length(unique(d[[sample_unit]]))
  if (length(treatment)) md$n_treatments <- length(unique(d[[treatment]]))
  if (length(block)) md$n_blocks <- length(unique(d[[block]]))
  if (length(time)) md$n_times <- length(unique(d[[time]]))
  SoilHealthDesign(
    treatment = treatment,
    block = block,
    plot = plot,
    replicate = replicate,
    time = time,
    site = site,
    sample_unit = sample_unit,
    coordinates = coordinates,
    repeated = repeated,
    metadata = md
  )
}
