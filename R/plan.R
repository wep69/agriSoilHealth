.sh_infer_design <- function(d) {
  col_or_null <- function(z) if (z %in% names(d)) z else NULL
  sample_unit <- if ("plot" %in% names(d)) "plot" else "sample_id"
  coords <- if (all(c("longitude", "latitude") %in% names(d))) c("longitude", "latitude") else NULL
  soilhealth_design(
    d,
    treatment = col_or_null("treatment"), block = col_or_null("block"), plot = col_or_null("plot"),
    replicate = col_or_null("replicate"), time = col_or_null("time"), site = col_or_null("site"),
    sample_unit = sample_unit, coordinates = coords
  )
}

#' Build a design-aware analysis plan
#'
#' Version 1.2.0 returns the consolidated staged workflow from data semantics
#' through diagnosis, reporting, and reproducibility while preserving explicit
#' scientific choices at every analytical layer.
#'
#' @param x A data frame or `SoilHealthData` object.
#' @param design Optional explicit `SoilHealthDesign`. If omitted, the function
#'   makes a conservative inference from canonical column names and reports this.
#' @return A `SoilHealthPlan` object.
#' @export
soilhealth_plan <- function(x, design = NULL) {
  d <- .sh_df(x)
  inferred <- is.null(design)
  if (inferred) design <- .sh_infer_design(d)
  if (!.sh_is_design(design)) stop("`design` must be a SoilHealthDesign object.", call. = FALSE)
  audit <- soilhealth_validate(d, design, quiet = TRUE)
  reg <- soilhealth_indicators()
  canon <- .sh_match_indicator(unique(d$indicator), reg)
  known <- reg[match(na.omit(canon), reg$name), , drop = FALSE]
  domain_counts <- if (nrow(known)) table(known$domain) else integer()
  mixed_units <- unique(audit$indicator[audit$code == "mixed_units"])
  mixed_methods <- unique(audit$indicator[audit$code == "mixed_methods"])

  rec <- character()
  rec <- c(rec, "Preserve sample hierarchy and confirm the independent experimental or monitoring unit before inference.")
  if (length(mixed_units)) rec <- c(rec, "Harmonise compatible measurement units before comparing indicator values.")
  if (length(mixed_methods)) rec <- c(rec, "Stratify, calibrate, or otherwise justify analytical-method comparability before pooling results.")
  if (all(c("depth_top", "depth_bottom") %in% names(d))) rec <- c(rec, "Analyse or harmonise sampling depths explicitly; do not average depth intervals without a defensible rule.")
  if (length(design@treatment) && !isTRUE(design@repeated)) rec <- c(rec, "For treatment inference, use soilhealth_model() with block fixed or soilhealth_mixed() when a defensible random-effects structure is required.")
  if (isTRUE(design@repeated)) rec <- c(rec, "Use soilhealth_repeated() so repeated measurements of the same experimental unit are not treated as independent replicates.")
  if (length(design@coordinates)) rec <- c(rec,
    "Declare the coordinate reference system explicitly with soilhealth_spatial(); use a projected CRS before distance-based spatial diagnostics.",
    "Evaluate global or local spatial dependence before interpolation and inspect an empirical variogram before fitting a geostatistical model.",
    "Validate kriging predictions and report prediction variance or standard error together with estimate maps."
  )
  if (any(reg$domain[match(na.omit(canon), reg$name)] %in% c("biological", "microbiological"), na.rm = TRUE)) {
    rec <- c(rec,
      "Preserve incubation, moisture, temperature, extraction, and assay metadata for biological indicators when available.",
      "Use soilhealth_respiration() or soilhealth_microbial_biomass() only when the laboratory quantities and conversion coefficients are explicitly documented.",
      "For PLFA, provide an explicit marker-to-group map; do not assume universal biomarker specificity.",
      "For processed microbiome tables, treat alpha diversity and dissimilarity as descriptive unless a design-aware inferential model appropriate to sequencing depth and compositional structure is supplied separately.",
      "Aggregate biological functions only from already scored indicators, not directly from raw enzyme, PLFA, or sequencing abundances."
    )
  }
  rec <- c(rec,
    "After QC, define a defensible reference population with soilhealth_reference() before scoring individual indicators.",
    "Use empirical percentile scoring automatically only for more-is-better or less-is-better indicators; optimum and range indicators require explicit scientific rules.",
    "Screen indicator quality and redundancy before selecting a minimum data set.",
    "Assess MDS selection stability before treating a reduced indicator set as fixed.",
    "Report soil-function profiles before any optional integrated soil health index.",
    "Treat integrated indices as summaries, not replacements for indicators or soil functions.",
    "Quantify sampling uncertainty by resampling independent analysis units or complete blocks rather than long-format indicator rows.",
    "Use soilhealth_propagate() when uncertainty from reference construction, scoring, MDS, weighting, and downstream analysis must be carried through the declared workflow.",
    "Keep reference/scoring-rule scenarios and weight-perturbation sensitivity distinct from sampling-based confidence intervals.",
    "Report rank stability or probability of superiority when management ordering is a substantive conclusion.",
    "For monitoring data, declare persistent monitoring units and time explicitly before baseline, change, trajectory, or trend analysis.",
    "Use minimum detectable mean change only for paired group-level monitoring questions, not as an individual sample threshold.",
    "Keep spatial interpolation distinct from treatment-effect inference; a kriged surface does not create experimental replication.",
    "Keep raw amplicon/metagenomic bioinformatics outside agriSoilHealth; import only processed abundance tables with documented preprocessing when microbiome summaries are required.",
    "Use soilhealth_diagnose() only after component scores are scientifically defensible; supply an explicit SoilHealthIndex if an overall condition is required.",
    "Interpret soilhealth_drivers() as diagnostic attribution and limiting pressure, never as causal effect decomposition.",
    "Use soilhealth_provenance() and soilhealth_export() when moving results into manuscripts, external workflows, or other packages.",
    "Generate soilhealth_report() or soilhealth_dashboard() only from an auditable SoilHealthDiagnosis object so component profiles and provenance remain visible.",
    "For publication or audit, archive final typed objects, session information, random seeds, scoring/reference definitions, and the checksum of the validated 1.2.0 tarball."
  )

  warnings <- unique(audit$message[audit$severity %in% c("error", "warning")])
  if (inferred) warnings <- c("Design metadata were inferred from canonical column names. Confirm them explicitly with soilhealth_design().", warnings)
  data_summary <- list(
    n_rows = nrow(d),
    n_samples = length(unique(d$sample_id)),
    n_indicators = length(unique(d$indicator)),
    registered_indicators = sum(!is.na(.sh_match_indicator(unique(d$indicator), reg))),
    domains = as.list(domain_counts),
    missing_values = sum(is.na(d$value)),
    depth_metadata = all(c("depth_top", "depth_bottom") %in% names(d)),
    depth_unit_metadata = "depth_unit" %in% names(d),
    composite_metadata = "composite_id" %in% names(d),
    subsample_metadata = "subsample_id" %in% names(d),
    method_metadata = "method" %in% names(d),
    coordinate_metadata = all(c("longitude", "latitude") %in% names(d))
  )
  design_summary <- list(
    inferred = inferred,
    treatment = design@treatment,
    block = design@block,
    plot = design@plot,
    replicate = design@replicate,
    time = design@time,
    site = design@site,
    sample_unit = design@sample_unit,
    repeated = design@repeated,
    coordinates = design@coordinates
  )
  SoilHealthPlan(
    data_summary = data_summary,
    design_summary = design_summary,
    recommendations = unique(rec),
    warnings = unique(warnings),
    metadata = utils::modifyList(.sh_default_metadata("analysis_plan"), list(package_stage = "1.2.0-stable-consolidated-workflow"))
  )
}
