.sh_bio_df <- function(x) {
  if (.sh_is_data(x)) return(x@data)
  if (.sh_is_scores(x)) return(x@scores)
  if (.sh_is_biology(x)) return(x@estimates)
  if (is.data.frame(x)) return(x)
  stop("`x` must be a data.frame, SoilHealthData, SoilHealthScores, or SoilHealthBiology object.", call. = FALSE)
}

.sh_bio_id_col <- function(d, id_col = NULL) {
  if (!is.null(id_col)) {
    id_col <- .sh_scalar_name(id_col, "id_col", allow_null = FALSE)
    .sh_assert_columns(d, id_col, "biological sample identifier")
    return(id_col)
  }
  candidates <- c("sample_id", "plot", "unit_id", "site")
  hit <- candidates[candidates %in% names(d)]
  if (!length(hit)) stop("`id_col` must be declared because no canonical sample identifier was found.", call. = FALSE)
  hit[1L]
}

.sh_bio_assert_id <- function(d, id_col) {
  z <- as.character(d[[id_col]])
  if (any(is.na(z) | !nzchar(trimws(z)))) stop("Biological sample identifiers cannot be missing or empty.", call. = FALSE)
  invisible(TRUE)
}

.sh_bio_assert_unique <- function(d, columns, message) {
  .sh_assert_columns(d, columns, "biological key columns")
  key <- do.call(paste, c(lapply(d[columns], as.character), sep = "\r"))
  if (anyDuplicated(key)) stop(message, call. = FALSE)
  invisible(TRUE)
}

.sh_bio_result <- function(data, estimates, method, unit = "mixed", components = list(), metadata = list()) {
  SoilHealthBiology(
    data = as.data.frame(data, stringsAsFactors = FALSE),
    estimates = as.data.frame(estimates, stringsAsFactors = FALSE),
    components = components,
    method = method,
    unit = as.character(unit)[1L],
    metadata = utils::modifyList(.sh_default_metadata(paste0("biology_", method)), metadata)
  )
}

.sh_bio_group_sum <- function(d, by, value, value_name) {
  key <- do.call(interaction, c(d[by], list(drop = TRUE, lex.order = TRUE)))
  spl <- split(seq_len(nrow(d)), key)
  out <- lapply(spl, function(ii) {
    row <- d[ii[1L], by, drop = FALSE]
    row[[value_name]] <- sum(d[[value]][ii], na.rm = FALSE)
    row
  })
  ans <- do.call(rbind, out)
  rownames(ans) <- NULL
  ans
}

#' Standardize already measured biological soil-health indicators
#'
#' Creates an auditable biological layer from long-format measurements. The
#' function does not invent laboratory conversions or collapse technical
#' replicates unless a replicate identifier is explicitly supplied.
#'
#' @param x Data frame or `SoilHealthData` object.
#' @param id_col Sample identifier. Inferred conservatively from canonical names.
#' @param indicator_col Indicator column.
#' @param value_col Numeric value column.
#' @param unit_col Measurement-unit column.
#' @param method_col Optional analytical-method column.
#' @param replicate_col Optional explicit technical-replicate identifier.
#' @param strict_registry Require every indicator to be registered.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_biology <- function(x, id_col = NULL, indicator_col = "indicator", value_col = "value",
                               unit_col = "unit", method_col = "method", replicate_col = NULL,
                               strict_registry = FALSE) {
  d <- .sh_bio_df(x)
  id_col <- .sh_bio_id_col(d, id_col)
  needed <- c(id_col, indicator_col, value_col, unit_col)
  if (!is.null(method_col) && method_col %in% names(d)) needed <- c(needed, method_col)
  if (!is.null(replicate_col)) needed <- c(needed, replicate_col)
  .sh_assert_columns(d, needed, "biological columns")
  .sh_bio_assert_id(d, id_col)
  value <- .sh_as_numeric_safe(d[[value_col]], value_col)
  if (any(!is.finite(value) & !is.na(value))) stop("Biological values must be finite or missing.", call. = FALSE)
  indicator <- as.character(d[[indicator_col]])
  if (any(is.na(indicator) | !nzchar(trimws(indicator)))) stop("Biological indicator names cannot be missing or empty.", call. = FALSE)
  unit <- as.character(d[[unit_col]])
  if (any(is.na(unit) | !nzchar(trimws(unit)))) stop("Biological measurement units cannot be missing or empty.", call. = FALSE)
  key_cols <- c(id_col, indicator_col)
  if (!is.null(replicate_col)) key_cols <- c(key_cols, replicate_col)
  .sh_bio_assert_unique(d, key_cols,
    "More than one biological observation was found for the declared sample-indicator key. Declare `replicate_col` or aggregate replicates explicitly upstream.")
  reg <- soilhealth_indicators()
  canonical <- .sh_match_indicator(indicator, reg)
  known_domain <- reg$domain[match(canonical, reg$name)]
  nonbio <- !is.na(canonical) & !known_domain %in% c("biological", "microbiological")
  if (any(nonbio)) {
    stop(sprintf("Registered non-biological indicator(s) cannot be routed through `soilhealth_biology()`: %s.", paste(unique(indicator[nonbio]), collapse = ", ")), call. = FALSE)
  }
  unknown <- unique(indicator[is.na(canonical)])
  if (isTRUE(strict_registry) && length(unknown)) {
    stop(sprintf("Unregistered biological indicator(s): %s.", paste(unknown, collapse = ", ")), call. = FALSE)
  }
  out <- data.frame(
    sample_id = as.character(d[[id_col]]),
    indicator = indicator,
    canonical_indicator = canonical,
    value = value,
    unit = unit,
    analytical_method = if (!is.null(method_col) && method_col %in% names(d)) as.character(d[[method_col]]) else NA_character_,
    stringsAsFactors = FALSE
  )
  if (!is.null(replicate_col)) out$replicate_id <- as.character(d[[replicate_col]])
  .sh_bio_result(d, out, "biology", unit = "mixed",
    components = list(registry = reg),
    metadata = list(id_col = id_col, indicator_col = indicator_col, value_col = value_col,
                    unit_col = unit_col, replicate_col = replicate_col,
                    unknown_indicators = unknown, raw_measurements_not_rescored = TRUE))
}

#' Calculate soil respiration rates from an incubation
#'
#' Converts cumulative carbon dioxide production to mg CO2-C kg-1 soil d-1.
#' If microbial biomass C is supplied in mg C kg-1, the metabolic quotient qCO2
#' is also reported as mg CO2-C per mg microbial C per day.
#'
#' @param x Data frame containing incubation measurements.
#' @param id_col Sample identifier.
#' @param co2_col Cumulative CO2 or CO2-C column.
#' @param soil_mass_col Dry soil mass column.
#' @param duration_col Incubation duration column.
#' @param co2_basis Whether `co2_col` represents CO2-C or molecular CO2.
#' @param co2_unit Unit of cumulative CO2: mg, ug, or g.
#' @param soil_mass_unit Unit of dry soil mass: g or kg.
#' @param duration_unit Incubation duration unit: h or d.
#' @param biomass_c_col Optional microbial biomass C in mg C kg-1.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_respiration <- function(x, id_col = NULL, co2_col, soil_mass_col, duration_col,
                                   co2_basis = c("CO2-C", "CO2"), co2_unit = c("mg", "ug", "g"),
                                   soil_mass_unit = c("g", "kg"), duration_unit = c("h", "d"),
                                   biomass_c_col = NULL) {
  co2_basis <- match.arg(co2_basis); co2_unit <- match.arg(co2_unit)
  soil_mass_unit <- match.arg(soil_mass_unit); duration_unit <- match.arg(duration_unit)
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  cols <- c(id_col, co2_col, soil_mass_col, duration_col, biomass_c_col)
  cols <- cols[!is.na(cols) & nzchar(cols)]
  .sh_assert_columns(d, cols, "respiration columns"); .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, id_col, "Respiration input must contain one incubation record per declared sample identifier.")
  co2 <- .sh_as_numeric_safe(d[[co2_col]], co2_col)
  mass <- .sh_as_numeric_safe(d[[soil_mass_col]], soil_mass_col)
  duration <- .sh_as_numeric_safe(d[[duration_col]], duration_col)
  if (any(co2 < 0 | !is.finite(co2), na.rm = TRUE)) stop("Cumulative CO2 must be non-negative and finite.", call. = FALSE)
  if (any(mass <= 0 | !is.finite(mass), na.rm = TRUE)) stop("Dry soil mass must be positive and finite.", call. = FALSE)
  if (any(duration <= 0 | !is.finite(duration), na.rm = TRUE)) stop("Incubation duration must be positive and finite.", call. = FALSE)
  co2_mg <- switch(co2_unit, mg = co2, ug = co2 / 1000, g = co2 * 1000)
  if (co2_basis == "CO2") co2_mg <- co2_mg * (12 / 44)
  soil_kg <- if (soil_mass_unit == "g") mass / 1000 else mass
  days <- if (duration_unit == "h") duration / 24 else duration
  rate <- co2_mg / soil_kg / days
  out <- data.frame(sample_id = as.character(d[[id_col]]), respiration = rate,
                    unit = "mg CO2-C kg-1 d-1", stringsAsFactors = FALSE)
  if (!is.null(biomass_c_col)) {
    mbc <- .sh_as_numeric_safe(d[[biomass_c_col]], biomass_c_col)
    if (any(mbc <= 0 | !is.finite(mbc), na.rm = TRUE)) stop("Microbial biomass C must be positive and finite when qCO2 is requested.", call. = FALSE)
    out$qco2 <- rate / mbc
    out$qco2_unit <- "mg CO2-C mg-1 microbial-C d-1"
  }
  .sh_bio_result(d, out, "respiration", unit = "mg CO2-C kg-1 d-1",
    metadata = list(id_col = id_col, co2_basis = co2_basis, co2_unit = co2_unit,
                    soil_mass_unit = soil_mass_unit, duration_unit = duration_unit,
                    carbon_conversion = if (co2_basis == "CO2") "12/44" else "none",
                    biomass_c_unit_if_used = "mg C kg-1"))
}

#' Calculate microbial biomass by fumigation-extraction
#'
#' Calculates the fumigation flush and divides it by an explicitly supplied
#' extraction coefficient. No universal kEC or kEN value is assumed.
#'
#' @param x Data frame containing fumigated and non-fumigated extracts.
#' @param id_col Sample identifier.
#' @param fumigated_col Fumigated extract concentration.
#' @param nonfumigated_col Non-fumigated extract concentration.
#' @param k Explicit extraction coefficient in (0, 1].
#' @param element Carbon or nitrogen.
#' @param concentration_unit Unit retained for the resulting biomass. If `NULL`,
#'   defaults to mg C kg-1 or mg N kg-1 according to `element`.
#' @param negative Handling of negative fumigation flushes.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_microbial_biomass <- function(x, id_col = NULL, fumigated_col, nonfumigated_col, k,
                                         element = c("C", "N"), concentration_unit = NULL,
                                         negative = c("error", "na", "keep")) {
  element <- match.arg(element); negative <- match.arg(negative)
  if (is.null(concentration_unit)) concentration_unit <- paste0("mg ", element, " kg-1")
  if (!is.numeric(k) || length(k) != 1L || !is.finite(k) || k <= 0 || k > 1) {
    stop("`k` must be one explicitly supplied extraction coefficient in (0, 1].", call. = FALSE)
  }
  if (!is.character(concentration_unit) || length(concentration_unit) != 1L || is.na(concentration_unit) || !nzchar(concentration_unit)) {
    stop("`concentration_unit` must be one non-empty unit label.", call. = FALSE)
  }
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  .sh_assert_columns(d, c(id_col, fumigated_col, nonfumigated_col), "microbial biomass columns")
  .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, id_col, "Microbial-biomass input must contain one fumigation pair per sample identifier.")
  fum <- .sh_as_numeric_safe(d[[fumigated_col]], fumigated_col)
  unf <- .sh_as_numeric_safe(d[[nonfumigated_col]], nonfumigated_col)
  if (any(!is.finite(fum) | !is.finite(unf), na.rm = TRUE)) stop("Fumigation-extraction concentrations must be finite.", call. = FALSE)
  flush <- fum - unf
  neg <- is.finite(flush) & flush < 0
  if (any(neg) && negative == "error") stop("Negative fumigation flush detected. Investigate analytical or sampling causes, or choose an explicit `negative` policy.", call. = FALSE)
  biomass <- flush / k
  status <- rep("ok", length(biomass))
  status[neg] <- "negative_flush_retained"
  if (negative == "na" && any(neg)) {
    biomass[neg] <- NA_real_
    status[neg] <- "negative_flush_set_na"
  }
  nm <- if (element == "C") "microbial_biomass_c" else "microbial_biomass_n"
  out <- data.frame(sample_id = as.character(d[[id_col]]), extraction_flush = flush,
                    microbial_biomass = biomass, indicator = nm, unit = concentration_unit,
                    status = status, stringsAsFactors = FALSE)
  .sh_bio_result(d, out, "microbial_biomass", unit = concentration_unit,
    metadata = list(id_col = id_col, element = element, extraction_coefficient = k,
                    negative_policy = negative, method = "fumigation_extraction",
                    coefficient_must_match_analytical_protocol = TRUE))
}

.sh_default_enzyme_map <- function() {
  data.frame(
    enzyme = c("beta_glucosidase", "nag", "phosphatase", "arylsulfatase"),
    process = c("carbon_acquisition", "nitrogen_acquisition", "phosphorus_acquisition", "sulfur_acquisition"),
    stringsAsFactors = FALSE
  )
}

#' Standardize soil extracellular enzyme activities
#'
#' Maps declared enzymes to nutrient-acquisition processes. Raw activities are
#' never summed across incompatible units or analytical methods.
#'
#' @param x Long-format enzyme activity data.
#' @param id_col Sample identifier.
#' @param enzyme_col Enzyme name column.
#' @param activity_col Numeric activity column.
#' @param unit_col Optional activity-unit column.
#' @param unit Scalar unit used when `unit_col` is absent.
#' @param method_col Optional analytical-method column.
#' @param method Optional scalar analytical-method label when `method_col` is absent.
#' @param mapping Optional data frame with columns `enzyme` and `process`.
#' @param aggregate_process Sum activities within process only when units and
#'   methods are compatible.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_enzymes <- function(x, id_col = NULL, enzyme_col = "enzyme", activity_col = "activity",
                               unit_col = NULL, unit = NULL, method_col = NULL, method = NULL, mapping = NULL,
                               aggregate_process = FALSE) {
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  .sh_assert_columns(d, c(id_col, enzyme_col, activity_col), "enzyme columns")
  .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, c(id_col, enzyme_col),
    "More than one activity was found for a sample-enzyme combination. Resolve technical replicates explicitly before enzyme profiling.")
  enzymes_raw <- as.character(d[[enzyme_col]])
  if (any(is.na(enzymes_raw) | !nzchar(trimws(enzymes_raw)))) stop("Enzyme names cannot be missing or empty.", call. = FALSE)
  act <- .sh_as_numeric_safe(d[[activity_col]], activity_col)
  if (any(act < 0 | !is.finite(act), na.rm = TRUE)) stop("Enzyme activities must be non-negative and finite.", call. = FALSE)
  if (!is.null(unit_col)) {
    .sh_assert_columns(d, unit_col, "enzyme unit column")
    units <- as.character(d[[unit_col]])
  } else {
    if (is.null(unit) || !is.character(unit) || length(unit) != 1L || is.na(unit) || !nzchar(unit)) {
      stop("Supply either `unit_col` or one explicit scalar `unit`.", call. = FALSE)
    }
    units <- rep(unit, nrow(d))
  }
  if (any(is.na(units) | !nzchar(trimws(units)))) stop("Enzyme activity units cannot be missing or empty.", call. = FALSE)
  methods <- rep(NA_character_, nrow(d))
  if (!is.null(method_col)) {
    .sh_assert_columns(d, method_col, "enzyme method column")
    methods <- as.character(d[[method_col]])
  } else if (!is.null(method)) {
    if (!is.character(method) || length(method) != 1L || is.na(method) || !nzchar(method)) stop("`method` must be NULL or one non-empty analytical-method label.", call. = FALSE)
    methods <- rep(method, nrow(d))
  }
  map <- if (is.null(mapping)) .sh_default_enzyme_map() else as.data.frame(mapping, stringsAsFactors = FALSE)
  .sh_assert_columns(map, c("enzyme", "process"), "enzyme mapping columns")
  if (anyDuplicated(as.character(map$enzyme))) stop("Each enzyme may map to only one process in `mapping`.", call. = FALSE)
  enzymes <- enzymes_raw
  process <- as.character(map$process[match(enzymes, as.character(map$enzyme))])
  process[is.na(process)] <- "unmapped"
  tab <- data.frame(sample_id = as.character(d[[id_col]]), enzyme = enzymes, process = process,
                    activity = act, unit = units, analytical_method = methods, stringsAsFactors = FALSE)
  estimates <- tab
  components <- list(enzyme_table = tab, mapping = map)
  if (isTRUE(aggregate_process)) {
    if (all(is.na(tab$analytical_method) | !nzchar(tab$analytical_method))) {
      stop("Declare `method_col` or scalar `method` before aggregating enzyme activities by process.", call. = FALSE)
    }
    mapped <- tab$process != "unmapped"
    z <- tab[mapped, , drop = FALSE]
    if (!nrow(z)) stop("No enzymes can be aggregated because none are mapped to a process.", call. = FALSE)
    grp <- interaction(z$sample_id, z$process, drop = TRUE, lex.order = TRUE)
    spl <- split(seq_len(nrow(z)), grp)
    process_rows <- lapply(spl, function(ii) {
      uz <- unique(z$unit[ii]); raw_m <- z$analytical_method[ii]
      if (length(uz) != 1L) stop("Cannot aggregate enzyme activities within a process when units differ.", call. = FALSE)
      if (any(is.na(raw_m) | !nzchar(raw_m))) stop("Cannot aggregate enzyme activities within a process when analytical-method provenance is missing.", call. = FALSE)
      mz <- unique(raw_m)
      if (length(mz) > 1L) stop("Cannot aggregate enzyme activities within a process when analytical methods differ.", call. = FALSE)
      data.frame(sample_id = z$sample_id[ii[1L]], process = z$process[ii[1L]],
                 activity = sum(z$activity[ii]), unit = uz,
                 analytical_method = if (length(mz)) mz else NA_character_, stringsAsFactors = FALSE)
    })
    estimates <- do.call(rbind, process_rows); rownames(estimates) <- NULL
    components$process_summary <- estimates
  }
  .sh_bio_result(d, estimates, "enzymes", unit = if (length(unique(units)) == 1L) unique(units) else "mixed",
    components = components,
    metadata = list(id_col = id_col, aggregate_process = isTRUE(aggregate_process),
                    unmapped_enzymes = unique(enzymes[process == "unmapped"]),
                    no_cross_unit_aggregation = TRUE, no_automatic_stoichiometric_inference = TRUE))
}

#' Summarize PLFA profiles using an explicit user-supplied marker map
#'
#' PLFA marker assignments are not hard-coded. Users must supply the marker to
#' microbial-group mapping that is defensible for their laboratory protocol and
#' scientific question.
#'
#' @param x Long-format PLFA abundance data.
#' @param id_col Sample identifier.
#' @param marker_col PLFA marker column.
#' @param abundance_col Marker abundance column.
#' @param marker_map Data frame with columns `marker` and `group`.
#' @param unit_col Optional abundance-unit column.
#' @param unit Scalar unit when `unit_col` is absent.
#' @param unmapped Error on or retain unmapped markers.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_plfa <- function(x, id_col = NULL, marker_col = "marker", abundance_col = "abundance",
                            marker_map, unit_col = NULL, unit = NULL,
                            unmapped = c("error", "keep")) {
  unmapped <- match.arg(unmapped)
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  .sh_assert_columns(d, c(id_col, marker_col, abundance_col), "PLFA columns")
  .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, c(id_col, marker_col),
    "PLFA input must contain one abundance per sample-marker combination. Resolve technical replicates explicitly upstream.")
  markers_raw <- as.character(d[[marker_col]])
  if (any(is.na(markers_raw) | !nzchar(trimws(markers_raw)))) stop("PLFA marker names cannot be missing or empty.", call. = FALSE)
  ab <- .sh_as_numeric_safe(d[[abundance_col]], abundance_col)
  if (any(ab < 0 | !is.finite(ab), na.rm = TRUE)) stop("PLFA abundances must be non-negative and finite.", call. = FALSE)
  map <- as.data.frame(marker_map, stringsAsFactors = FALSE)
  .sh_assert_columns(map, c("marker", "group"), "PLFA marker map")
  if (anyDuplicated(as.character(map$marker))) {
    stop("Each PLFA marker must have one explicit group assignment. The package does not double-count ambiguous markers.", call. = FALSE)
  }
  if (any(is.na(map$marker) | !nzchar(trimws(as.character(map$marker))) |
          is.na(map$group) | !nzchar(trimws(as.character(map$group))))) {
    stop("PLFA marker maps cannot contain missing or empty marker/group labels.", call. = FALSE)
  }
  markers <- markers_raw
  groups <- as.character(map$group[match(markers, as.character(map$marker))])
  missing_markers <- unique(markers[is.na(groups)])
  if (length(missing_markers) && unmapped == "error") {
    stop(sprintf("Unmapped PLFA marker(s): %s. Supply an explicit marker assignment or use `unmapped = \"keep\"`.", paste(missing_markers, collapse = ", ")), call. = FALSE)
  }
  groups[is.na(groups)] <- "unmapped"
  if (!is.null(unit_col)) {
    .sh_assert_columns(d, unit_col, "PLFA unit column"); units <- as.character(d[[unit_col]])
  } else {
    if (is.null(unit) || !is.character(unit) || length(unit) != 1L || is.na(unit) || !nzchar(unit)) stop("Supply either `unit_col` or one scalar PLFA `unit`.", call. = FALSE)
    units <- rep(unit, nrow(d))
  }
  if (length(unique(units)) != 1L) stop("PLFA group summaries require a common abundance unit. Harmonise units before calling `soilhealth_plfa()`.", call. = FALSE)
  tab <- data.frame(sample_id = as.character(d[[id_col]]), marker = markers, group = groups,
                    abundance = ab, unit = units, stringsAsFactors = FALSE)
  grp <- .sh_bio_group_sum(tab, c("sample_id", "group", "unit"), "abundance", "group_abundance")
  tot <- .sh_bio_group_sum(tab, c("sample_id", "unit"), "abundance", "total_plfa")
  grp <- merge(grp, tot, by = c("sample_id", "unit"), all.x = TRUE, sort = FALSE)
  grp$group_proportion <- ifelse(grp$total_plfa > 0, grp$group_abundance / grp$total_plfa, NA_real_)
  ratio <- rep(NA_real_, nrow(grp))
  for (sid in unique(grp$sample_id)) {
    ii <- grp$sample_id == sid
    labs <- tolower(grp$group[ii])
    b <- grp$group_abundance[ii][labs == "bacteria"]
    f <- grp$group_abundance[ii][labs == "fungi"]
    r <- if (length(b) == 1L && length(f) == 1L && is.finite(b) && b > 0) f / b else NA_real_
    ratio[ii] <- r
  }
  grp$fungal_bacterial_ratio <- ratio
  .sh_bio_result(d, grp, "plfa", unit = unique(units),
    components = list(marker_table = tab, marker_map = map),
    metadata = list(id_col = id_col, marker_map_source = "user_supplied",
                    no_builtin_biomarker_assignments = TRUE, unmapped_policy = unmapped,
                    unmapped_markers = missing_markers, diversity_from_plfa_not_computed = TRUE))
}

#' Calculate descriptive alpha-diversity metrics from processed abundances
#'
#' Computes observed richness, Shannon entropy, Gini-Simpson diversity, inverse
#' Simpson diversity, and Pielou evenness. It does not rarefy or infer unobserved
#' taxa.
#'
#' @param x Long-format processed abundance table.
#' @param id_col Sample identifier.
#' @param taxon_col Feature, taxon, OTU, or ASV column.
#' @param abundance_col Non-negative abundance column.
#' @param measures Diversity measures to retain.
#' @param log_base Logarithm base for Shannon and Pielou metrics.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_diversity <- function(x, id_col = NULL, taxon_col = "taxon", abundance_col = "abundance",
                                 measures = c("richness", "shannon", "simpson", "inverse_simpson", "pielou"),
                                 log_base = exp(1)) {
  allowed <- c("richness", "shannon", "simpson", "inverse_simpson", "pielou")
  measures <- unique(as.character(measures))
  if (!length(measures) || any(!measures %in% allowed)) stop("`measures` contains an unsupported alpha-diversity metric.", call. = FALSE)
  if (!is.numeric(log_base) || length(log_base) != 1L || !is.finite(log_base) || log_base <= 1) stop("`log_base` must be one finite value greater than 1.", call. = FALSE)
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  .sh_assert_columns(d, c(id_col, taxon_col, abundance_col), "diversity columns"); .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, c(id_col, taxon_col),
    "Diversity input must contain one abundance per sample-feature combination. Aggregate duplicate features explicitly upstream.")
  taxa_raw <- as.character(d[[taxon_col]])
  if (any(is.na(taxa_raw) | !nzchar(trimws(taxa_raw)))) stop("Feature or taxon names cannot be missing or empty.", call. = FALSE)
  ab <- .sh_as_numeric_safe(d[[abundance_col]], abundance_col)
  if (any(ab < 0 | !is.finite(ab), na.rm = TRUE)) stop("Abundances must be non-negative and finite.", call. = FALSE)
  dd <- data.frame(sample_id = as.character(d[[id_col]]), taxon = taxa_raw, abundance = ab, stringsAsFactors = FALSE)
  spl <- split(seq_len(nrow(dd)), dd$sample_id)
  rows <- lapply(spl, function(ii) {
    z <- dd$abundance[ii]; total <- sum(z)
    if (!is.finite(total) || total <= 0) stop("Every sample must have a positive total abundance.", call. = FALSE)
    p <- z[z > 0] / total
    richness <- length(p)
    shannon <- -sum(p * (log(p) / log(log_base)))
    concentration <- sum(p^2)
    simpson <- 1 - concentration
    inverse_simpson <- 1 / concentration
    pielou <- if (richness > 1L) shannon / (log(richness) / log(log_base)) else NA_real_
    data.frame(sample_id = dd$sample_id[ii[1L]], sampling_depth = total, observed_features = richness,
               richness = richness, shannon = shannon, simpson = simpson,
               inverse_simpson = inverse_simpson, pielou = pielou, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  keep <- unique(c("sample_id", "sampling_depth", "observed_features", measures))
  out <- out[keep]
  .sh_bio_result(d, out, "diversity", unit = "dimensionless",
    components = list(processed_abundance = dd),
    metadata = list(id_col = id_col, taxon_col = taxon_col, abundance_col = abundance_col,
                    log_base = log_base, rarefaction_performed = FALSE,
                    unobserved_taxa_corrected = FALSE,
                    interpretation = "descriptive_processed_abundance_only"))
}

.sh_bio_distance <- function(mat, method = c("bray_curtis", "jaccard")) {
  method <- match.arg(method)
  ids <- rownames(mat); out <- vector("list", choose(nrow(mat), 2L)); k <- 0L
  if (nrow(mat) < 2L) return(data.frame(sample_a = character(), sample_b = character(), distance = numeric(), stringsAsFactors = FALSE))
  for (i in seq_len(nrow(mat) - 1L)) for (j in (i + 1L):nrow(mat)) {
    k <- k + 1L; a <- mat[i, ]; b <- mat[j, ]
    if (method == "bray_curtis") {
      den <- sum(a + b); dist <- if (den > 0) sum(abs(a - b)) / den else NA_real_
    } else {
      pa <- a > 0; pb <- b > 0; un <- sum(pa | pb); dist <- if (un > 0) 1 - sum(pa & pb) / un else NA_real_
    }
    out[[k]] <- data.frame(sample_a = ids[i], sample_b = ids[j], distance = dist, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

#' Integrate a processed soil microbiome abundance table
#'
#' Produces descriptive alpha diversity and optional Bray-Curtis or Jaccard
#' dissimilarities from already processed abundances. Raw read processing,
#' denoising, taxonomic assignment, rarefaction, differential abundance, and
#' compositional inference are intentionally outside this function.
#'
#' @param x Long-format processed abundance table.
#' @param id_col Sample identifier.
#' @param taxon_col Feature/taxon column.
#' @param abundance_col Abundance column.
#' @param transform `relative` for total-sum scaling or `none`.
#' @param distance Optional pairwise descriptive dissimilarity.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_microbiome <- function(x, id_col = NULL, taxon_col = "taxon", abundance_col = "abundance",
                                  transform = c("relative", "none"),
                                  distance = c("bray_curtis", "jaccard", "none")) {
  transform <- match.arg(transform); distance <- match.arg(distance)
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  .sh_assert_columns(d, c(id_col, taxon_col, abundance_col), "microbiome columns"); .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, c(id_col, taxon_col),
    "Microbiome input must contain one processed abundance per sample-feature combination.")
  taxa_raw <- as.character(d[[taxon_col]])
  if (any(is.na(taxa_raw) | !nzchar(trimws(taxa_raw)))) stop("Processed microbiome feature names cannot be missing or empty.", call. = FALSE)
  ab <- .sh_as_numeric_safe(d[[abundance_col]], abundance_col)
  if (any(ab < 0 | !is.finite(ab), na.rm = TRUE)) stop("Processed microbiome abundances must be non-negative and finite.", call. = FALSE)
  ids <- unique(as.character(d[[id_col]])); taxa <- unique(taxa_raw)
  mat <- matrix(0, nrow = length(ids), ncol = length(taxa), dimnames = list(ids, taxa))
  mat[cbind(match(as.character(d[[id_col]]), ids), match(taxa_raw, taxa))] <- ab
  depth <- rowSums(mat)
  if (any(depth <= 0)) stop("Every microbiome sample must have positive total abundance.", call. = FALSE)
  alpha_obj <- soilhealth_diversity(data.frame(sample_id = rep(ids, each = length(taxa)),
                                               taxon = rep(taxa, times = length(ids)),
                                               abundance = as.vector(t(mat)), stringsAsFactors = FALSE),
                                      id_col = "sample_id", taxon_col = "taxon", abundance_col = "abundance")
  mat_used <- mat
  if (transform == "relative") mat_used <- mat / rowSums(mat)
  dis <- if (distance == "none") data.frame(sample_a = character(), sample_b = character(), distance = numeric(), stringsAsFactors = FALSE) else .sh_bio_distance(mat_used, distance)
  ratio <- max(depth) / min(depth)
  .sh_bio_result(d, alpha_obj@estimates, "microbiome", unit = if (transform == "relative") "relative_abundance" else "processed_abundance",
    components = list(community_matrix = mat_used, raw_sampling_depth = depth, dissimilarity = dis),
    metadata = list(id_col = id_col, transform = transform, distance = distance,
                    raw_sequence_processing = FALSE, rarefaction_performed = FALSE,
                    differential_abundance = FALSE, compositional_inference = FALSE,
                    sampling_depth_ratio = ratio,
                    unequal_depth_caution = is.finite(ratio) && ratio > 2))
}

.sh_biofunction_map <- function() {
  data.frame(
    indicator = c("respiration", "respiration", "microbial_biomass_c", "microbial_biomass_n",
                  "potentially_mineralizable_n", "ace_protein", "beta_glucosidase", "nag",
                  "phosphatase", "arylsulfatase", "plfa_total", "microbial_richness",
                  "shannon_diversity", "fungal_bacterial_ratio", "qco2"),
    biofunction = c("microbial_activity", "carbon_cycling", "microbial_biomass", "microbial_biomass",
                    "nitrogen_cycling", "nitrogen_supply", "carbon_acquisition", "nitrogen_acquisition",
                    "phosphorus_acquisition", "sulfur_acquisition", "community_biomass_proxy", "community_diversity",
                    "community_diversity", "community_structure", "microbial_efficiency"),
    weight = 1,
    stringsAsFactors = FALSE
  )
}

#' Aggregate already scored biological indicators into biological functions
#'
#' Aggregation occurs only on indicator scores in [0, 1]. Raw enzyme activity,
#' PLFA abundance, or sequence counts are never combined directly.
#'
#' @param x `SoilHealthScores` object or data frame containing indicator scores.
#' @param id_col Sample identifier.
#' @param indicator_col Indicator column.
#' @param score_col Score column.
#' @param mapping Optional data frame with `indicator`, `biofunction`, and
#'   optional `weight` columns.
#' @return A `SoilHealthBiology` object.
#' @export
soilhealth_biofunction <- function(x, id_col = NULL, indicator_col = "indicator", score_col = "score",
                                   mapping = NULL) {
  d <- .sh_bio_df(x); id_col <- .sh_bio_id_col(d, id_col)
  .sh_assert_columns(d, c(id_col, indicator_col, score_col), "biological function columns"); .sh_bio_assert_id(d, id_col)
  .sh_bio_assert_unique(d, c(id_col, indicator_col),
    "Biological-function aggregation requires one score per sample-indicator combination.")
  indicators_raw <- as.character(d[[indicator_col]])
  if (any(is.na(indicators_raw) | !nzchar(trimws(indicators_raw)))) stop("Biological indicator names cannot be missing or empty.", call. = FALSE)
  score <- .sh_as_numeric_safe(d[[score_col]], score_col)
  if (any(score < 0 | score > 1, na.rm = TRUE)) stop("Biological function aggregation requires scores in [0, 1].", call. = FALSE)
  map <- if (is.null(mapping)) .sh_biofunction_map() else as.data.frame(mapping, stringsAsFactors = FALSE)
  .sh_assert_columns(map, c("indicator", "biofunction"), "biological function mapping")
  if (any(is.na(map$indicator) | !nzchar(trimws(as.character(map$indicator))) | is.na(map$biofunction) | !nzchar(trimws(as.character(map$biofunction))))) {
    stop("Biological function mappings cannot contain missing or empty indicator/function labels.", call. = FALSE)
  }
  if (!"weight" %in% names(map)) map$weight <- 1
  map$weight <- .sh_as_numeric_safe(map$weight, "mapping$weight")
  if (any(!is.finite(map$weight) | map$weight <= 0)) stop("Biological function mapping weights must be positive and finite.", call. = FALSE)
  if (anyDuplicated(map[c("indicator", "biofunction")])) stop("Biological function mapping contains duplicated indicator-function pairs.", call. = FALSE)
  z <- data.frame(sample_id = as.character(d[[id_col]]), indicator = indicators_raw, score = score, stringsAsFactors = FALSE)
  z <- merge(z, map, by = "indicator", all = FALSE, sort = FALSE)
  if (!nrow(z)) stop("No scored indicators matched the biological-function mapping.", call. = FALSE)
  key <- interaction(z$sample_id, z$biofunction, drop = TRUE, lex.order = TRUE)
  spl <- split(seq_len(nrow(z)), key)
  rows <- lapply(spl, function(ii) {
    keep <- is.finite(z$score[ii]); w <- z$weight[ii][keep]; sc <- z$score[ii][keep]
    val <- if (length(sc)) sum(sc * w) / sum(w) else NA_real_
    expected <- sum(map$biofunction == z$biofunction[ii[1L]])
    data.frame(sample_id = z$sample_id[ii[1L]], biofunction = z$biofunction[ii[1L]],
               biofunction_score = val, n_indicators = length(sc), expected_indicators = expected,
               completeness = if (expected > 0) length(sc) / expected else NA_real_, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  .sh_bio_result(d, out, "biofunction", unit = "score_0_1",
    components = list(mapping = map, matched_scores = z),
    metadata = list(id_col = id_col, aggregation = "weighted_mean_of_pre_scored_indicators",
                    raw_measurements_not_aggregated = TRUE))
}
