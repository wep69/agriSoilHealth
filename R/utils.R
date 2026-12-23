.sh_empty_audit <- function() {
  data.frame(
    severity = character(),
    code = character(),
    row = integer(),
    indicator = character(),
    message = character(),
    stringsAsFactors = FALSE
  )
}

.sh_issue <- function(severity, code, message, row = NA_integer_, indicator = NA_character_) {
  data.frame(
    severity = as.character(severity),
    code = as.character(code),
    row = as.integer(row),
    indicator = as.character(indicator),
    message = as.character(message),
    stringsAsFactors = FALSE
  )
}

.sh_bind_issues <- function(...) {
  x <- list(...)
  x <- x[vapply(x, nrow, integer(1)) > 0L]
  if (!length(x)) return(.sh_empty_audit())
  out <- do.call(rbind, x)
  rownames(out) <- NULL
  out
}

.sh_is_data <- function(x) S7::S7_inherits(x, SoilHealthData)
.sh_is_design <- function(x) S7::S7_inherits(x, SoilHealthDesign)
.sh_is_indicator <- function(x) S7::S7_inherits(x, SoilHealthIndicator)
.sh_is_plan <- function(x) S7::S7_inherits(x, SoilHealthPlan)
.sh_is_reference <- function(x) S7::S7_inherits(x, SoilHealthReference)
.sh_is_scores <- function(x) S7::S7_inherits(x, SoilHealthScores)
.sh_is_mds <- function(x) S7::S7_inherits(x, SoilHealthMDS)
.sh_is_functions <- function(x) S7::S7_inherits(x, SoilHealthFunctions)
.sh_is_index <- function(x) S7::S7_inherits(x, SoilHealthIndex)
.sh_is_model <- function(x) S7::S7_inherits(x, SoilHealthModel)
.sh_is_uncertainty <- function(x) S7::S7_inherits(x, SoilHealthUncertainty)
.sh_is_monitoring <- function(x) S7::S7_inherits(x, SoilHealthMonitoring)
.sh_is_spatial <- function(x) S7::S7_inherits(x, SoilHealthSpatial)
.sh_is_biology <- function(x) S7::S7_inherits(x, SoilHealthBiology)
.sh_is_diagnosis <- function(x) S7::S7_inherits(x, SoilHealthDiagnosis)
.sh_is_report <- function(x) S7::S7_inherits(x, SoilHealthReport)

.sh_package_version <- "1.2.0"

# Collision-safe grouping key: integer codes per column, so labels containing
# "." (or any separator) can never merge distinct groups the way
# interaction() labels can. Codes follow order of first appearance WITHIN
# `d`, so this key is only valid for partitioning one data frame: the same
# group receives different codes in frames where groups first appear in a
# different order. Never match keys from two frames with it; use
# .sh_value_key() for any cross-frame matching.
.sh_safe_key <- function(d, cols) {
  cols <- unique(as.character(cols))
  if (!length(cols)) return(rep("all", nrow(d)))
  codes <- lapply(cols, function(nm) {
    v <- as.character(d[[nm]])
    match(v, unique(v))
  })
  do.call(paste, c(codes, list(sep = "-")))
}

# Value-based grouping key for matching groups ACROSS data frames (observed
# vs bootstrap draws vs guard/jackknife/support tables), where the order in
# which groups first appear can differ -- for example when explicit strata
# cross the summary groups, resampled frames start with whichever group was
# drawn first. Each value is length-prefixed, so labels containing any
# separator can never merge distinct groups, and NA is distinct from "NA".
.sh_value_key <- function(d, cols) {
  cols <- unique(as.character(cols))
  if (!length(cols)) return(rep("all", nrow(d)))
  parts <- lapply(cols, function(nm) {
    v <- as.character(d[[nm]])
    ifelse(is.na(v), "-1:", paste0(nchar(v, type = "bytes"), ":", v))
  })
  do.call(paste, c(parts, list(sep = "\r")))
}

.sh_split_rows <- function(d, cols) {
  split(seq_len(nrow(d)), .sh_safe_key(d, cols))
}

# sample() on a length-1 numeric vector samples from 1:x; never use it for
# resampling indices. A singleton stratum always resamples itself.
.sh_sample_indices <- function(g) {
  if (length(g) == 1L) return(g)
  g[sample.int(length(g), length(g), replace = TRUE)]
}

.sh_df <- function(x) {
  if (.sh_is_data(x)) return(x@data)
  if (is.data.frame(x)) return(x)
  stop("`x` must be a data.frame or SoilHealthData object.", call. = FALSE)
}

.sh_scalar_name <- function(x, arg, allow_null = TRUE) {
  if (is.null(x) && allow_null) return(character())
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(x)) {
    stop(sprintf("`%s` must be NULL or one non-empty column name.", arg), call. = FALSE)
  }
  x
}

.sh_assert_columns <- function(data, columns, arg = "columns") {
  columns <- columns[nzchar(columns)]
  miss <- setdiff(columns, names(data))
  if (length(miss)) {
    stop(sprintf("Unknown %s: %s.", arg, paste(miss, collapse = ", ")), call. = FALSE)
  }
  invisible(TRUE)
}

.sh_normalize_unit <- function(x) {
  x <- trimws(as.character(x))
  x <- gsub("\u2212", "-", x, fixed = TRUE)
  x <- gsub("\u2013", "-", x, fixed = TRUE)
  x <- gsub("\u00B3", "3", x, fixed = TRUE)
  x <- gsub("\u00B2", "2", x, fixed = TRUE)
  x <- gsub("\u207B", "-", x, fixed = TRUE)
  aliases <- c(
    "g/kg" = "g kg-1",
    "mg/kg" = "mg kg-1",
    "kg/kg" = "kg kg-1",
    "Mg/m3" = "Mg m-3",
    "kg/m3" = "kg m-3",
    "g/cm3" = "g cm-3",
    "dS/m" = "dS m-1",
    "mS/cm" = "mS cm-1",
    "mm/h" = "mm h-1",
    "cm/h" = "cm h-1",
    "molc/kg" = "molc kg-1",
    "cmolc/kg" = "cmolc kg-1",
    "mmolc/kg" = "mmolc kg-1"
  )
  hit <- match(x, names(aliases), nomatch = 0L)
  x[hit > 0L] <- unname(aliases[hit[hit > 0L]])
  x
}


.sh_as_numeric_safe <- function(x, arg = "value") {
  if (is.numeric(x)) return(x)
  raw <- if (is.factor(x)) as.character(x) else x
  converted <- suppressWarnings(as.numeric(raw))
  bad <- is.na(converted) & !is.na(raw) & nzchar(trimws(as.character(raw)))
  if (any(bad)) {
    stop(sprintf("`%s` contains non-numeric values that cannot be converted safely.", arg), call. = FALSE)
  }
  converted
}

.sh_normalize_depth_unit <- function(x) {
  x <- .sh_normalize_unit(x)
  allowed <- c("m", "cm", "mm")
  bad <- !is.na(x) & nzchar(x) & !x %in% allowed
  if (any(bad)) {
    stop("`depth_unit` must use a supported length unit: m, cm, or mm.", call. = FALSE)
  }
  x
}


.sh_clip01 <- function(x) pmin(1, pmax(0, x))

.sh_validate_strata <- function(d, strata) {
  if (is.null(strata)) return(character())
  strata <- unique(as.character(strata))
  if (any(is.na(strata) | !nzchar(strata))) stop("`strata` must contain non-empty column names.", call. = FALSE)
  .sh_assert_columns(d, strata, "reference strata")
  strata
}

.sh_equal_context <- function(x, value) {
  if (length(value) != 1L) stop("Context values must be scalar.", call. = FALSE)
  if (is.na(value)) return(is.na(x))
  !is.na(x) & as.character(x) == as.character(value)
}

.sh_reference_row_match <- function(d, row, strata) {
  keep <- !is.na(d$indicator) & as.character(d$indicator) == as.character(row$indicator)
  for (z in strata) keep <- keep & .sh_equal_context(d[[z]], row[[z]])
  keep
}

.sh_rule_type <- function(rule) {
  if (!is.list(rule) || is.null(rule$type) || length(rule$type) != 1L) {
    stop("Each scoring rule must be a list with one `type`.", call. = FALSE)
  }
  type <- as.character(rule$type)
  allowed <- c("more", "less", "optimum", "range", "fuzzy", "custom")
  if (is.na(type) || !nzchar(type) || !type %in% allowed) {
    stop(paste0("Unsupported scoring rule type: ", type, "."), call. = FALSE)
  }
  type
}

.sh_default_metadata <- function(source = "user") {
  list(
    package_version = .sh_package_version,
    created = format(Sys.time(), tz = "UTC", usetz = TRUE),
    source = source,
    provenance_version = 1L
  )
}

.sh_registry_df <- function() {
  data.frame(
    name = c(
      "bulk_density", "total_porosity", "aggregate_stability", "infiltration_rate", "penetration_resistance",
      "ph", "electrical_conductivity", "cec", "base_saturation", "al_saturation",
      "soc", "som", "poc", "poxc",
      "respiration", "microbial_biomass_c", "potentially_mineralizable_n", "ace_protein",
      "beta_glucosidase", "phosphatase", "fungal_bacterial_ratio",
      "clay", "silt", "sand",
      "microbial_biomass_n", "qco2", "nag", "arylsulfatase",
      "plfa_total", "bacterial_plfa", "fungal_plfa", "microbial_richness",
      "shannon_diversity", "pielou_evenness"
    ),
    domain = c(
      rep("physical", 5), rep("chemical", 5), rep("carbon", 4), rep("biological", 4),
      rep("microbiological", 3), rep("inherent", 3),
      "biological", "microbiological", "microbiological", "microbiological",
      rep("microbiological", 6)
    ),
    preferred_unit = c(
      "Mg m-3", "%", "%", "mm h-1", "MPa",
      "pH", "dS m-1", "cmolc kg-1", "%", "%",
      "g kg-1", "g kg-1", "g kg-1", "mg kg-1",
      "mg CO2-C kg-1 d-1", "mg kg-1", "mg kg-1", "mg g-1",
      "umol pNP g-1 h-1", "umol pNP g-1 h-1", "ratio",
      "%", "%", "%",
      "mg kg-1", "mg CO2-C mg-1 microbial-C d-1", "umol pNP g-1 h-1", "umol pNP g-1 h-1",
      "nmol g-1", "nmol g-1", "nmol g-1", "count", "index", "index"
    ),
    unit_dimension = c(
      "bulk_density", "proportion_percent", "proportion_percent", "infiltration_rate", "pressure",
      "ph_index", "electrical_conductivity", "exchange_charge_mass", "proportion_percent", "proportion_percent",
      "mass_fraction", "mass_fraction", "mass_fraction", "mass_fraction",
      "respiration_specific", "mass_fraction", "mass_fraction", "mass_fraction",
      "enzyme_activity_pnp", "enzyme_activity_pnp", "ratio",
      "proportion_percent", "proportion_percent", "proportion_percent",
      "mass_fraction", "custom", "enzyme_activity_pnp", "enzyme_activity_pnp",
      "custom", "custom", "custom", "custom", "custom", "custom"
    ),
    direction = c(
      "less", "more", "more", "more", "less",
      "optimum", "range", "context", "context", "less",
      "more", "more", "more", "more",
      "more", "more", "more", "more",
      "more", "more", "context",
      "none", "none", "none",
      "more", "context", "more", "more",
      "context", "context", "context", "context", "context", "context"
    ),
    functions = I(list(
      c("rooting", "water_regulation"), c("rooting", "water_regulation"), c("soil_structure", "water_regulation"), c("water_regulation"), c("rooting"),
      c("buffering", "nutrient_cycling"), c("buffering", "rooting"), c("nutrient_cycling"), c("nutrient_cycling"), c("rooting", "nutrient_cycling"),
      c("carbon_cycling", "soil_structure", "water_regulation"), c("carbon_cycling", "soil_structure"), c("carbon_cycling"), c("carbon_cycling", "biological_activity"),
      c("biological_activity", "carbon_cycling"), c("biological_activity"), c("nutrient_cycling", "biological_activity"), c("biological_activity"),
      c("biological_activity", "carbon_cycling"), c("biological_activity", "nutrient_cycling"), c("biological_activity"),
      c("context"), c("context"), c("context"),
      c("biological_activity", "nutrient_cycling"), c("biological_activity"), c("biological_activity", "nutrient_cycling"), c("biological_activity", "nutrient_cycling"),
      c("biological_activity"), c("biological_activity"), c("biological_activity"), c("biological_activity"), c("biological_activity"), c("biological_activity")
    )),
    context = I(list(
      c("texture", "depth"), c("texture", "depth"), c("texture", "depth"), c("texture", "depth"), c("texture", "water_content", "depth"),
      c("soil_class", "crop"), c("soil_class", "crop"), c("texture", "soil_class"), c("soil_class"), c("soil_class"),
      c("texture", "soil_class", "depth", "climate"), c("texture", "soil_class", "depth"), c("texture", "depth"), c("texture", "method"),
      c("temperature", "moisture", "method"), c("method"), c("method"), c("method"),
      c("method"), c("method"), c("method"),
      character(), character(), character(),
      c("method"), c("temperature", "moisture", "method"), c("method"), c("method"),
      c("method"), c("method"), c("method"), c("sequencing_depth", "method"), c("sequencing_depth", "method"), c("sequencing_depth", "method")
    )),
    description = c(
      "Dry bulk density of soil.", "Total pore volume expressed as a percentage.", "Fraction or percentage of stable soil aggregates.", "Water infiltration rate.", "Mechanical resistance to penetration.",
      "Soil pH measured by a declared analytical method.", "Electrical conductivity measured by a declared analytical method.", "Cation exchange capacity.", "Base saturation.", "Aluminium saturation.",
      "Soil organic carbon concentration.", "Soil organic matter concentration.", "Particulate organic carbon concentration.", "Permanganate oxidizable carbon concentration.",
      "Soil respiration measured by a declared method.", "Microbial biomass carbon.", "Potentially mineralizable nitrogen.", "ACE-extractable soil protein.",
      "Beta-glucosidase activity.", "Phosphatase activity.", "Fungal to bacterial ratio.",
      "Clay fraction.", "Silt fraction.", "Sand fraction.",
      "Microbial biomass nitrogen.", "Metabolic quotient calculated from respiration relative to microbial biomass carbon.", "N-acetyl-beta-D-glucosaminidase activity.", "Arylsulfatase activity.",
      "Total phospholipid fatty acid abundance based on an explicit marker protocol.", "Bacterial-group PLFA abundance based on an explicit marker map.", "Fungal-group PLFA abundance based on an explicit marker map.", "Observed microbial feature richness from a processed abundance table.",
      "Shannon diversity from a processed abundance table.", "Pielou evenness from a processed abundance table."
    ),
    aliases = I(lapply(c(
      "bd", "porosity", "was", "infiltration", "pr",
      "pH", "ec", "cation_exchange_capacity", "bs", "al_sat",
      "soil_organic_carbon", "soil_organic_matter", "particulate_organic_carbon", "permanganate_oxidizable_carbon",
      "soil_respiration", "mbc", "pmn", "soil_protein",
      "bg", "phos", "fb_ratio", "clay_pct", "silt_pct", "sand_pct",
      "mbn", "metabolic_quotient", "n_acetyl_glucosaminidase", "arylsulfatase_activity",
      "total_plfa", "bacteria_plfa", "fungi_plfa", "observed_richness", "shannon", "pielou"
    ), function(z) z)),
    stringsAsFactors = FALSE
  )
}

.sh_registry_with_user <- function() {
  base <- .sh_registry_df()
  if (is.null(.sh_env$user_registry) || !nrow(.sh_env$user_registry)) return(base)
  keep <- !base$name %in% .sh_env$user_registry$name
  out <- rbind(base[keep, , drop = FALSE], .sh_env$user_registry)
  rownames(out) <- NULL
  out
}

.sh_match_indicator <- function(name, registry = .sh_registry_with_user()) {
  name <- as.character(name)
  out <- rep(NA_character_, length(name))
  for (i in seq_along(name)) {
    direct <- match(name[i], registry$name, nomatch = 0L)
    if (direct > 0L) {
      out[i] <- registry$name[direct]
      next
    }
    hits <- which(vapply(registry$aliases, function(a) name[i] %in% a, logical(1)))
    if (length(hits) == 1L) out[i] <- registry$name[hits]
  }
  out
}
