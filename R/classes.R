#' Typed soil health data
#'
#' S7 class used by [soilhealth_data()]. Users will normally construct objects
#' with `soilhealth_data()` rather than call this constructor directly.
#' @export
SoilHealthData <- S7::new_class(
  "SoilHealthData",
  properties = list(
    data = S7::class_data.frame,
    schema = S7::class_data.frame,
    metadata = S7::class_list,
    audit = S7::class_data.frame
  ),
  validator = function(self) {
    problems <- character()
    required <- c("sample_id", "indicator", "value", "unit")
    missing <- setdiff(required, names(self@data))
    if (length(missing)) {
      problems <- c(problems, paste0("@data is missing required column(s): ", paste(missing, collapse = ", ")))
    }
    if (nrow(self@data) && !is.numeric(self@data$value)) {
      problems <- c(problems, "@data$value must be numeric")
    }
    if (length(problems)) problems else NULL
  }
)

#' Soil health experimental design
#'
#' S7 class used by [soilhealth_design()].
#' @export
SoilHealthDesign <- S7::new_class(
  "SoilHealthDesign",
  properties = list(
    treatment = S7::class_character,
    block = S7::class_character,
    plot = S7::class_character,
    replicate = S7::class_character,
    time = S7::class_character,
    site = S7::class_character,
    sample_unit = S7::class_character,
    coordinates = S7::class_character,
    repeated = S7::class_logical,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    scalar_or_empty <- c("treatment", "block", "plot", "replicate", "time", "site", "sample_unit")
    for (nm in scalar_or_empty) {
      if (length(S7::prop(self, nm)) > 1L) p <- c(p, paste0("@", nm, " must have length 0 or 1"))
    }
    if (!length(self@sample_unit)) p <- c(p, "@sample_unit must identify the observational or experimental unit")
    if (length(self@coordinates) && length(self@coordinates) != 2L) p <- c(p, "@coordinates must contain exactly two column names")
    if (length(self@repeated) != 1L || is.na(self@repeated)) p <- c(p, "@repeated must be TRUE or FALSE")
    if (length(p)) p else NULL
  }
)

#' Soil health indicator definition
#'
#' S7 class created by [soilhealth_indicator()].
#' @export
SoilHealthIndicator <- S7::new_class(
  "SoilHealthIndicator",
  properties = list(
    name = S7::class_character,
    domain = S7::class_character,
    functions = S7::class_character,
    unit = S7::class_character,
    unit_dimension = S7::class_character,
    direction = S7::class_character,
    context = S7::class_character,
    description = S7::class_character,
    aliases = S7::class_character
  ),
  validator = function(self) {
    p <- character()
    for (nm in c("name", "domain", "unit", "unit_dimension", "direction", "description")) {
      if (length(S7::prop(self, nm)) != 1L) p <- c(p, paste0("@", nm, " must have length 1"))
    }
    allowed_domain <- c("physical", "chemical", "carbon", "biological", "microbiological", "inherent")
    if (length(self@domain) == 1L && !self@domain %in% allowed_domain) p <- c(p, "@domain is not recognised")
    allowed_direction <- c("more", "less", "optimum", "range", "context", "none")
    if (length(self@direction) == 1L && !self@direction %in% allowed_direction) p <- c(p, "@direction is not recognised")
    if (length(p)) p else NULL
  }
)

#' Soil health analysis plan
#'
#' S7 class returned by [soilhealth_plan()].
#' @export
SoilHealthPlan <- S7::new_class(
  "SoilHealthPlan",
  properties = list(
    data_summary = S7::class_list,
    design_summary = S7::class_list,
    recommendations = S7::class_character,
    warnings = S7::class_character,
    metadata = S7::class_list
  )
)


#' Context-aware soil health reference population
#'
#' S7 class created by [soilhealth_reference()].
#' @export
SoilHealthReference <- S7::new_class(
  "SoilHealthReference",
  properties = list(
    data = S7::class_data.frame,
    summary = S7::class_data.frame,
    type = S7::class_character,
    strata = S7::class_character,
    context = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (length(self@type) != 1L || !self@type %in% c("local", "group", "paired", "historical", "user")) {
      p <- c(p, "@type must be one supported reference type")
    }
    need <- c("indicator", "value", "unit")
    if (length(setdiff(need, names(self@data)))) p <- c(p, "@data lacks required reference columns")
    if (length(setdiff(c("indicator", "n", "unit", "eligible"), names(self@summary)))) p <- c(p, "@summary lacks required benchmark columns")
    if (length(p)) p else NULL
  }
)

#' Soil health indicator scores with provenance
#'
#' S7 class created by [soilhealth_score()].
#' @export
SoilHealthScores <- S7::new_class(
  "SoilHealthScores",
  properties = list(
    scores = S7::class_data.frame,
    scoring = S7::class_character,
    reference = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    need <- c("indicator", "value", "unit", "score", "score_status")
    if (length(setdiff(need, names(self@scores)))) p <- c(p, "@scores lacks required score columns")
    if (length(self@scoring) != 1L) p <- c(p, "@scoring must have length 1")
    if (length(p)) p else NULL
  }
)

#' Minimum data set selected from soil health indicators
#'
#' S7 class returned by [soilhealth_mds()].
#' @export
SoilHealthMDS <- S7::new_class(
  "SoilHealthMDS",
  properties = list(
    selected = S7::class_data.frame,
    candidates = S7::class_data.frame,
    method = S7::class_character,
    stability = S7::class_data.frame,
    diagnostics = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (length(self@method) != 1L || !self@method %in% c("pca", "factor", "cluster")) p <- c(p, "@method must be pca, factor, or cluster")
    if (!"indicator" %in% names(self@selected)) p <- c(p, "@selected must contain indicator")
    if (!"indicator" %in% names(self@candidates)) p <- c(p, "@candidates must contain indicator")
    if (length(p)) p else NULL
  }
)

#' Soil-function scores
#'
#' S7 class returned by [soilhealth_functions()].
#' @export
SoilHealthFunctions <- S7::new_class(
  "SoilHealthFunctions",
  properties = list(
    scores = S7::class_data.frame,
    mapping = S7::class_data.frame,
    method = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (length(self@method) != 1L || !self@method %in% c("weighted_mean", "geometric", "minimum")) p <- c(p, "@method is not recognised")
    if (length(setdiff(c("function_name", "function_score"), names(self@scores)))) p <- c(p, "@scores lacks function_name/function_score")
    if ("function_score" %in% names(self@scores) && any(self@scores$function_score < 0 | self@scores$function_score > 1, na.rm = TRUE)) p <- c(p, "function_score must be in [0, 1]")
    if (length(setdiff(c("function_name", "indicator", "weight"), names(self@mapping)))) p <- c(p, "@mapping lacks function_name/indicator/weight")
    if (length(p)) p else NULL
  }
)

#' Integrated soil health index
#'
#' S7 class returned by [soilhealth_index()].
#' @export
SoilHealthIndex <- S7::new_class(
  "SoilHealthIndex",
  properties = list(
    index = S7::class_data.frame,
    method = S7::class_character,
    weights = S7::class_data.frame,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (length(self@method) != 1L || is.na(self@method) || !nzchar(self@method)) p <- c(p, "@method must contain one method name")
    if (length(setdiff(c("soil_health_index", "n_features", "completeness"), names(self@index)))) p <- c(p, "@index lacks required index columns")
    z <- self@index$soil_health_index
    if (length(z) && any(z < 0 | z > 1, na.rm = TRUE)) p <- c(p, "soil_health_index must be in [0, 1]")
    if (length(p)) p else NULL
  }
)

#' Soil health inferential model
#'
#' S7 class returned by the experimental-inference functions introduced in
#' version 0.4.0. The fitted model object is retained together with the exact
#' analysis data, model formula, engine, and provenance needed for auditing.
#' @export
SoilHealthModel <- S7::new_class(
  "SoilHealthModel",
  properties = list(
    fit = S7::class_any,
    analysis_data = S7::class_data.frame,
    response = S7::class_character,
    engine = S7::class_character,
    formula = S7::class_character,
    random = S7::class_character,
    correlation = S7::class_character,
    anova = S7::class_data.frame,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (!length(self@response)) p <- c(p, "@response must contain at least one response name")
    if (length(self@engine) != 1L || !self@engine %in% c("lm", "nlme", "repeated", "splitplot", "manova")) {
      p <- c(p, "@engine is not recognised")
    }
    if (length(self@formula) != 1L || is.na(self@formula) || !nzchar(self@formula)) p <- c(p, "@formula must contain one model formula")
    if (length(self@correlation) != 1L) p <- c(p, "@correlation must have length 1")
    if (length(p)) p else NULL
  }
)

#' Soil health uncertainty and sensitivity result
#'
#' S7 class introduced in version 0.5.0. It retains a compact estimate table,
#' replicate or scenario-level draws, the uncertainty method, source layer, and
#' provenance. Scenario analyses are explicitly distinguished from stochastic
#' confidence distributions in metadata.
#' @export
SoilHealthUncertainty <- S7::new_class(
  "SoilHealthUncertainty",
  properties = list(
    estimates = S7::class_data.frame,
    draws = S7::class_data.frame,
    method = S7::class_character,
    source = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (length(self@method) != 1L || is.na(self@method) || !nzchar(self@method)) p <- c(p, "@method must contain one method name")
    if (length(self@source) != 1L || is.na(self@source) || !nzchar(self@source)) p <- c(p, "@source must contain one source layer")
    if (!nrow(self@estimates)) p <- c(p, "@estimates must contain at least one result")
    if (length(p)) p else NULL
  }
)


#' Soil health temporal monitoring result
#'
#' S7 class introduced in version 0.6.0. It retains the monitoring
#' observations, compact estimates, paired baseline/change tables, an optional
#' fitted trend model, and temporal provenance. Detectable-change results are
#' explicitly group-level unless otherwise stated by the producing function.
#' @export
SoilHealthMonitoring <- S7::new_class(
  "SoilHealthMonitoring",
  properties = list(
    observations = S7::class_data.frame,
    estimates = S7::class_data.frame,
    baseline = S7::class_data.frame,
    changes = S7::class_data.frame,
    fit = S7::class_any,
    method = S7::class_character,
    response = S7::class_character,
    unit = S7::class_character,
    time = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    allowed <- c("baseline", "change", "trajectory", "trend", "mdc", "change_classification", "monitor")
    if (length(self@method) != 1L || !self@method %in% allowed) p <- c(p, "@method is not a supported monitoring method")
    for (nm in c("response", "unit", "time")) {
      z <- S7::prop(self, nm)
      if (length(z) != 1L || is.na(z) || !nzchar(z)) p <- c(p, paste0("@", nm, " must contain one column name"))
    }
    if (!nrow(self@estimates)) p <- c(p, "@estimates must contain at least one monitoring result")
    if (length(p)) p else NULL
  }
)

#' Spatial soil health analysis result
#'
#' S7 class introduced in version 0.7.0. It retains sf observations, optional
#' prediction products, empirical and fitted variograms, diagnostics, CRS
#' provenance, and the response analysed. Spatial estimates are kept together
#' with uncertainty products whenever prediction is performed.
#' @export
SoilHealthSpatial <- S7::new_class(
  "SoilHealthSpatial",
  properties = list(
    data = S7::class_any,
    predictions = S7::class_any,
    variogram = S7::class_any,
    model = S7::class_any,
    diagnostics = S7::class_data.frame,
    method = S7::class_character,
    response = S7::class_character,
    coordinates = S7::class_character,
    crs = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    allowed <- c("points", "autocorrelation", "variogram", "spatial_model", "krige", "cross_validation", "hotspots", "map")
    if (!inherits(self@data, "sf")) p <- c(p, "@data must inherit from sf")
    if (length(self@method) != 1L || !self@method %in% allowed) p <- c(p, "@method is not a supported spatial method")
    if (length(self@response) != 1L || is.na(self@response) || !nzchar(self@response)) p <- c(p, "@response must contain one response column")
    if (length(self@coordinates) != 2L || any(is.na(self@coordinates) | !nzchar(self@coordinates))) p <- c(p, "@coordinates must contain two coordinate column names")
    if (length(self@crs) != 1L || is.na(self@crs) || !nzchar(self@crs)) p <- c(p, "@crs must retain a valid CRS description")
    if (length(p)) p else NULL
  }
)

#' Biological and microbiological soil health result
#'
#' S7 class introduced in version 0.8.0. It retains original input data,
#' derived estimates, method-specific components, units, and provenance. Raw
#' sequence processing is deliberately outside the class contract.
#' @export
SoilHealthBiology <- S7::new_class(
  "SoilHealthBiology",
  properties = list(
    data = S7::class_data.frame,
    estimates = S7::class_data.frame,
    components = S7::class_list,
    method = S7::class_character,
    unit = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    allowed <- c("biology", "respiration", "microbial_biomass", "enzymes", "plfa", "diversity", "microbiome", "biofunction")
    if (length(self@method) != 1L || !self@method %in% allowed) p <- c(p, "@method is not a supported biological method")
    if (length(self@unit) != 1L || is.na(self@unit) || !nzchar(self@unit)) p <- c(p, "@unit must contain one unit or unit-family label")
    if (!nrow(self@estimates)) p <- c(p, "@estimates must contain at least one biological result")
    if (length(p)) p else NULL
  }
)


#' Integrated soil-health diagnosis
#'
#' S7 class introduced in version 0.9.0. It retains the full component profile,
#' transparent diagnostic attributions, limiting components, optional aligned
#' uncertainty, and an overall condition only when an explicit integrated index
#' was supplied to the diagnosing function.
#' @export
SoilHealthDiagnosis <- S7::new_class(
  "SoilHealthDiagnosis",
  properties = list(
    diagnosis = S7::class_data.frame,
    components = S7::class_data.frame,
    drivers = S7::class_data.frame,
    limitations = S7::class_data.frame,
    uncertainty = S7::class_data.frame,
    level = S7::class_character,
    method = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    if (!nrow(self@diagnosis)) p <- c(p, "@diagnosis must contain at least one result")
    if (length(setdiff(c("component", "score"), names(self@components)))) p <- c(p, "@components lacks component/score columns")
    if (length(setdiff(c("component", "attained_contribution", "limiting_pressure"), names(self@drivers)))) p <- c(p, "@drivers lacks diagnostic attribution columns")
    if (length(self@level) != 1L || is.na(self@level) || !nzchar(self@level)) p <- c(p, "@level must contain one component level")
    if (length(self@method) != 1L || !self@method %in% c("profile_diagnosis", "profile_plus_explicit_index")) p <- c(p, "@method is not a supported diagnostic method")
    if ("overall_score" %in% names(self@diagnosis) && any(self@diagnosis$overall_score < 0 | self@diagnosis$overall_score > 1, na.rm = TRUE)) p <- c(p, "overall_score must be in [0, 1]")
    if (length(p)) p else NULL
  }
)

#' Soil-health report or export artifact
#'
#' S7 class introduced in version 0.9.0. It records the tables, sections, files,
#' output format, and provenance of generated reports, static dashboards, and
#' interoperability exports.
#' @export
SoilHealthReport <- S7::new_class(
  "SoilHealthReport",
  properties = list(
    sections = S7::class_list,
    tables = S7::class_list,
    files = S7::class_data.frame,
    format = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    p <- character()
    allowed <- c("markdown", "html", "docx", "pdf", "dashboard", "export_bundle")
    if (length(self@format) != 1L || !self@format %in% allowed) p <- c(p, "@format is not a supported report/export format")
    if (!nrow(self@files) || length(setdiff(c("path", "format", "exists"), names(self@files)))) p <- c(p, "@files must record path, format, and exists")
    if (length(p)) p else NULL
  }
)
