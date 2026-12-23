.sh_require_optional <- function(package, why) {
  if (!requireNamespace(package, quietly = TRUE)) {
    stop(sprintf("Package `%s` is required %s. Install it before using this analysis.", package, why), call. = FALSE)
  }
  invisible(TRUE)
}

.sh_bt <- function(x) paste0("`", gsub("`", "", as.character(x), fixed = TRUE), "`")

.sh_one_sided_rhs <- function(fixed) {
  if (inherits(fixed, "formula")) {
    ch <- as.character(fixed)
    if (length(ch) == 2L) return(ch[2L])
    if (length(ch) == 3L) return(ch[3L])
  }
  if (is.character(fixed) && length(fixed) == 1L && !is.na(fixed) && nzchar(fixed)) {
    return(sub("^\\s*~\\s*", "", fixed))
  }
  stop("`fixed` must be a one-sided formula, a two-sided formula, or one formula-like character string.", call. = FALSE)
}

.sh_model_source <- function(x, response = NULL, indicator = NULL, function_name = NULL,
                             require_ok = TRUE) {
  kind <- "data"
  if (.sh_is_scores(x)) {
    d <- x@scores
    kind <- "scores"
    if (is.null(response)) response <- "score"
    if (isTRUE(require_ok) && "score_status" %in% names(d)) {
      d <- d[!is.na(d$score_status) & d$score_status == "ok", , drop = FALSE]
    }
  } else if (.sh_is_functions(x)) {
    d <- x@scores
    kind <- "functions"
    if (is.null(response)) response <- "function_score"
  } else if (.sh_is_index(x)) {
    d <- x@index
    kind <- "index"
    if (is.null(response)) response <- "soil_health_index"
  } else {
    d <- .sh_df(x)
    if (is.null(response)) response <- "value"
  }
  if (!is.character(response) || length(response) != 1L || is.na(response) || !nzchar(response)) {
    stop("`response` must identify one numeric response column.", call. = FALSE)
  }
  .sh_assert_columns(d, response, "model response")
  if (!is.numeric(d[[response]])) stop(sprintf("Model response `%s` must be numeric.", response), call. = FALSE)

  if ("indicator" %in% names(d)) {
    avail <- sort(unique(as.character(d$indicator[!is.na(d$indicator)])))
    if (!is.null(indicator)) {
      if (!is.character(indicator) || length(indicator) != 1L || is.na(indicator) || !nzchar(indicator)) stop("`indicator` must contain one indicator name.", call. = FALSE)
      d <- d[!is.na(d$indicator) & as.character(d$indicator) == indicator, , drop = FALSE]
      if (!nrow(d)) stop(sprintf("Indicator `%s` was not found in the model input.", indicator), call. = FALSE)
    } else if (response %in% c("value", "score") && length(avail) > 1L) {
      stop("More than one indicator is present. Select one with `indicator` before fitting an inferential model.", call. = FALSE)
    }
  } else if (!is.null(indicator)) {
    stop("`indicator` was supplied but the input has no indicator column.", call. = FALSE)
  }

  if ("function_name" %in% names(d)) {
    avail <- sort(unique(as.character(d$function_name[!is.na(d$function_name)])))
    if (!is.null(function_name)) {
      if (!is.character(function_name) || length(function_name) != 1L || is.na(function_name) || !nzchar(function_name)) stop("`function_name` must contain one soil-function name.", call. = FALSE)
      d <- d[!is.na(d$function_name) & as.character(d$function_name) == function_name, , drop = FALSE]
      if (!nrow(d)) stop(sprintf("Soil function `%s` was not found in the model input.", function_name), call. = FALSE)
    } else if (identical(response, "function_score") && length(avail) > 1L) {
      stop("More than one soil function is present. Select one with `function_name` before fitting an inferential model.", call. = FALSE)
    }
  } else if (!is.null(function_name)) {
    stop("`function_name` was supplied but the input has no function_name column.", call. = FALSE)
  }

  if (!nrow(d)) stop("No observations remain after model-input filtering.", call. = FALSE)
  list(data = d, response = response, kind = kind)
}

.sh_design_from_data <- function(d, design = NULL, sample_unit = NULL) {
  if (!is.null(design)) {
    if (!.sh_is_design(design)) stop("`design` must be a SoilHealthDesign object.", call. = FALSE)
    return(design)
  }
  if (is.null(sample_unit)) sample_unit <- if ("plot" %in% names(d)) "plot" else if ("sample_id" %in% names(d)) "sample_id" else names(d)[1L]
  z <- .sh_infer_design(d)
  if (!identical(z@sample_unit, sample_unit)) {
    z <- soilhealth_design(d,
      treatment = if (length(z@treatment)) z@treatment else NULL,
      block = if (length(z@block)) z@block else NULL,
      plot = if (length(z@plot)) z@plot else NULL,
      replicate = if (length(z@replicate)) z@replicate else NULL,
      time = if (length(z@time)) z@time else NULL,
      site = if (length(z@site)) z@site else NULL,
      sample_unit = sample_unit,
      coordinates = if (length(z@coordinates)) z@coordinates else NULL,
      repeated = z@repeated
    )
  }
  z
}


.sh_has_information <- function(d, nm) {
  if (is.null(d) || !length(nm) || !(nm %in% names(d))) return(length(nm) > 0L)
  z <- d[[nm]]
  length(unique(z[!is.na(z)])) >= 2L
}

.sh_model_formula <- function(response, fixed = NULL, design = NULL, interaction_time = TRUE,
                              include_block = TRUE, include_site = FALSE, data = NULL) {
  if (!is.null(fixed)) {
    rhs <- .sh_one_sided_rhs(fixed)
    return(stats::as.formula(paste(.sh_bt(response), "~", rhs), env = parent.frame()))
  }
  if (is.null(design) || !.sh_is_design(design)) stop("An explicit `fixed` formula or a SoilHealthDesign object is required.", call. = FALSE)
  terms <- character()
  trt <- if (.sh_has_information(data, design@treatment)) design@treatment else character()
  tm <- if (.sh_has_information(data, design@time)) design@time else character()
  bl <- if (.sh_has_information(data, design@block)) design@block else character()
  st <- if (.sh_has_information(data, design@site)) design@site else character()
  if (length(trt) && length(tm) && isTRUE(interaction_time)) terms <- c(terms, paste(.sh_bt(trt), "*", .sh_bt(tm)))
  else terms <- c(terms, if (length(trt)) .sh_bt(trt), if (length(tm)) .sh_bt(tm))
  if (isTRUE(include_block) && length(bl)) terms <- c(terms, .sh_bt(bl))
  if (isTRUE(include_site) && length(st)) terms <- c(terms, .sh_bt(st))
  terms <- unique(terms[nzchar(terms)])
  if (!length(terms)) terms <- "1"
  stats::as.formula(paste(.sh_bt(response), "~", paste(terms, collapse = " + ")), env = parent.frame())
}

.sh_prepare_factors <- function(d, columns, exclude = character()) {
  cols <- unique(columns[columns %in% names(d) & !columns %in% exclude])
  for (nm in cols) {
    if (is.character(d[[nm]]) || is.logical(d[[nm]])) d[[nm]] <- as.factor(d[[nm]])
  }
  d
}

.sh_assert_model_unit <- function(d, unit_col, time_col = NULL, allow_repeated = FALSE) {
  if (is.null(unit_col) || !length(unit_col)) return(invisible(TRUE))
  .sh_assert_columns(d, unit_col, "analysis-unit column")
  u <- as.character(d[[unit_col]])
  if (any(is.na(u) | !nzchar(u))) stop("Analysis-unit identifiers cannot be missing or empty.", call. = FALSE)
  if (!is.null(time_col) && length(time_col)) {
    .sh_assert_columns(d, time_col, "time column")
    key <- paste(u, as.character(d[[time_col]]), sep = "\r")
    if (anyDuplicated(key)) stop("More than one response was found for an analysis-unit by time combination. Resolve subsamples or technical replicates before inference.", call. = FALSE)
    if (!isTRUE(allow_repeated) && anyDuplicated(u)) stop("Repeated observations of the analysis unit are present. Use soilhealth_repeated() or an explicitly justified mixed model rather than treating times as independent replicates.", call. = FALSE)
  } else if (anyDuplicated(u)) {
    stop("More than one response was found for an analysis unit. Resolve subsamples, depth layers, or repeated observations before inference.", call. = FALSE)
  }
  invisible(TRUE)
}

.sh_df_anova <- function(x) {
  out <- as.data.frame(x)
  out$term <- rownames(out)
  rownames(out) <- NULL
  out <- out[c("term", setdiff(names(out), "term"))]
  out
}

.sh_model_metadata <- function(source, design = NULL, extra = list()) {
  dsum <- if (is.null(design)) list() else list(
    treatment = design@treatment, block = design@block, plot = design@plot,
    time = design@time, site = design@site, sample_unit = design@sample_unit,
    repeated = design@repeated
  )
  utils::modifyList(.sh_default_metadata(source), c(list(design = dsum), extra))
}

#' Fit a design-aware fixed-effect soil health model
#'
#' Fits one Gaussian linear model to one indicator, indicator score, soil-function
#' score, or integrated index. When `fixed` is omitted, treatment and block terms
#' are obtained conservatively from `design`. Repeated observations are rejected
#' so that time points are not silently treated as independent replicates.
#'
#' @param x Soil health data, scores, functions, index, or a data frame.
#' @param design Optional `SoilHealthDesign` object.
#' @param response Numeric response column. Defaults according to `x`.
#' @param indicator Optional single indicator to analyse.
#' @param function_name Optional single soil function to analyse.
#' @param fixed Optional one-sided or two-sided fixed-effect formula.
#' @param sample_unit Optional analysis-unit column. Defaults to `design@sample_unit`.
#' @param interaction_time Include treatment-by-time interaction in an automatic formula.
#' @param include_block Include declared block as a fixed effect in the automatic formula.
#' @param include_site Include declared site as a fixed effect in the automatic formula.
#' @param require_ok For `SoilHealthScores`, retain only successful scores.
#' @param na_action Missing-value action passed to [stats::lm()].
#' @param ... Additional arguments passed to [stats::lm()].
#' @return A `SoilHealthModel` object.
#' @export
soilhealth_model <- function(x, design = NULL, response = NULL, indicator = NULL,
                             function_name = NULL, fixed = NULL, sample_unit = NULL,
                             interaction_time = TRUE, include_block = TRUE,
                             include_site = FALSE, require_ok = TRUE,
                             na_action = stats::na.exclude, ...) {
  src <- .sh_model_source(x, response, indicator, function_name, require_ok = require_ok)
  d <- src$data
  design <- .sh_design_from_data(d, design = design, sample_unit = sample_unit)
  unit_col <- if (is.null(sample_unit)) design@sample_unit else sample_unit
  tm <- if (length(design@time)) design@time else NULL
  .sh_assert_model_unit(d, unit_col, time_col = tm, allow_repeated = FALSE)
  fm <- .sh_model_formula(src$response, fixed = fixed, design = design,
                          interaction_time = interaction_time, include_block = include_block,
                          include_site = include_site, data = d)
  vars <- all.vars(fm)
  .sh_assert_columns(d, vars, "model-formula columns")
  factor_cols <- c(design@treatment, design@block, design@site)
  d <- .sh_prepare_factors(d, factor_cols, exclude = design@time)
  fit <- stats::lm(fm, data = d, na.action = na_action, ...)
  av <- .sh_df_anova(stats::anova(fit))
  SoilHealthModel(
    fit = fit, analysis_data = d, response = src$response, engine = "lm",
    formula = paste(deparse(fm), collapse = " "), random = character(),
    correlation = "none", anova = av,
    metadata = .sh_model_metadata("fixed_effect_model", design, list(input_kind = src$kind, analysis_unit = unit_col))
  )
}

#' Fit a Gaussian mixed model for soil health outcomes
#'
#' Uses `nlme::lme()` so random effects are explicit and auditably separate from
#' fixed treatment effects. This function does not invent a random structure;
#' `random` must be supplied unless a declared block can be used as a random
#' intercept for cross-sectional data. Repeated observations never receive a
#' block-only default random structure.
#'
#' @inheritParams soilhealth_model
#' @param random Random-effects formula accepted by `nlme::lme()`. If omitted,
#'   a random intercept for the declared block is used when available.
#' @param method `REML` or `ML`.
#' @param correlation Optional `nlme` correlation-structure object.
#' @param weights Optional `nlme` variance-function object.
#' @param ... Additional arguments passed to `nlme::lme()`.
#' @return A `SoilHealthModel` object.
#' @export
soilhealth_mixed <- function(x, design = NULL, response = NULL, indicator = NULL,
                             function_name = NULL, fixed = NULL, random = NULL,
                             sample_unit = NULL, method = c("REML", "ML"),
                             correlation = NULL, weights = NULL, require_ok = TRUE, ...) {
  .sh_require_optional("nlme", "for Gaussian mixed models")
  method <- match.arg(method)
  src <- .sh_model_source(x, response, indicator, function_name, require_ok = require_ok)
  d <- src$data
  design <- .sh_design_from_data(d, design = design, sample_unit = sample_unit)
  unit_col <- if (is.null(sample_unit)) design@sample_unit else sample_unit
  tm <- if (length(design@time)) design@time else NULL
  .sh_assert_model_unit(d, unit_col, time_col = tm, allow_repeated = isTRUE(design@repeated))
  repeated_units <- length(unit_col) && anyDuplicated(as.character(d[[unit_col]])) > 0L
  if (isTRUE(design@repeated) && repeated_units && is.null(random)) {
    stop("Repeated observations require an explicit mixed-model random structure or soilhealth_repeated(); a block-only default is not sufficient.", call. = FALSE)
  }
  fm <- .sh_model_formula(src$response, fixed = fixed, design = design,
                          interaction_time = TRUE, include_block = FALSE, include_site = FALSE, data = d)
  if (is.null(random)) {
    if (!length(design@block)) stop("`random` is required when the design has no declared block.", call. = FALSE)
    random <- stats::as.formula(paste("~ 1 |", .sh_bt(design@block)), env = parent.frame())
  }
  if (!inherits(random, "formula")) stop("`random` must be a formula accepted by nlme::lme().", call. = FALSE)
  needed <- unique(c(all.vars(fm), all.vars(random)))
  .sh_assert_columns(d, needed, "mixed-model columns")
  factor_cols <- c(design@treatment, design@block, design@site)
  d <- .sh_prepare_factors(d, factor_cols, exclude = design@time)
  fit <- nlme::lme(fixed = fm, random = random, data = d, method = method,
                   correlation = correlation, weights = weights, na.action = stats::na.exclude, ...)
  av <- .sh_df_anova(stats::anova(fit))
  SoilHealthModel(
    fit = fit, analysis_data = d, response = src$response, engine = "nlme",
    formula = paste(deparse(fm), collapse = " "), random = paste(deparse(random), collapse = " "),
    correlation = if (is.null(correlation)) "none" else class(correlation)[1L], anova = av,
    metadata = .sh_model_metadata("mixed_model", design, list(input_kind = src$kind, method = method, analysis_unit = unit_col, residual_correlation = if (is.null(correlation)) "independent_conditional_on_random_effects" else class(correlation)[1L]))
  )
}

.sh_time_index <- function(x) {
  if (is.numeric(x)) return(as.numeric(x))
  if (inherits(x, "Date")) return(as.numeric(x))
  if (inherits(x, "POSIXt")) return(as.numeric(x))
  ux <- unique(as.character(x))
  suppress <- suppressWarnings(as.numeric(ux))
  if (all(is.finite(suppress))) return(match(as.character(x), ux[order(suppress)]))
  match(as.character(x), ux)
}

#' Fit a repeated-measures soil health model
#'
#' Fits a Gaussian longitudinal model with a subject random intercept and an
#' explicit within-subject correlation structure. `ar1` requires ordered time;
#' `compound_symmetry` assumes a common within-subject correlation.
#'
#' @inheritParams soilhealth_model
#' @param subject Column identifying the repeatedly measured experimental unit.
#' @param time Column identifying measurement occasion.
#' @param correlation `ar1`, `compound_symmetry`, or `independent`.
#' @param method `REML` or `ML`.
#' @param time_as_factor Treat time as a categorical fixed effect while retaining
#'   an ordered numeric index for the correlation structure.
#' @param ... Additional arguments passed to `nlme::lme()`.
#' @return A `SoilHealthModel` object.
#' @export
soilhealth_repeated <- function(x, design = NULL, response = NULL, indicator = NULL,
                                function_name = NULL, fixed = NULL, subject = NULL,
                                time = NULL, correlation = c("ar1", "compound_symmetry", "independent"),
                                method = c("REML", "ML"), time_as_factor = TRUE,
                                require_ok = TRUE, ...) {
  .sh_require_optional("nlme", "for repeated-measures models")
  correlation <- match.arg(correlation); method <- match.arg(method)
  src <- .sh_model_source(x, response, indicator, function_name, require_ok = require_ok)
  d <- src$data
  design <- .sh_design_from_data(d, design = design)
  if (is.null(subject)) subject <- if (length(design@plot)) design@plot else design@sample_unit
  if (is.null(time)) time <- if (length(design@time)) design@time else NULL
  if (is.null(subject) || !length(subject) || is.null(time) || !length(time)) stop("Repeated-measures analysis requires explicit `subject` and `time` columns.", call. = FALSE)
  .sh_assert_columns(d, c(subject, time), "repeated-measures columns")
  .sh_assert_model_unit(d, subject, time_col = time, allow_repeated = TRUE)
  tab <- table(as.character(d[[subject]]))
  if (!any(tab > 1L)) stop("No subject has repeated observations across time.", call. = FALSE)
  d$.sh_time_numeric <- .sh_time_index(d[[time]])
  if (isTRUE(time_as_factor)) d[[time]] <- as.factor(d[[time]])
  if (is.null(fixed)) {
    trt <- if (.sh_has_information(d, design@treatment)) design@treatment else character()
    st <- if (.sh_has_information(d, design@site)) design@site else character()
    terms <- if (length(trt)) paste(.sh_bt(trt), "*", .sh_bt(time)) else .sh_bt(time)
    if (length(st)) terms <- paste(terms, "+", .sh_bt(st))
    fm <- stats::as.formula(paste(.sh_bt(src$response), "~", terms), env = parent.frame())
  } else fm <- .sh_model_formula(src$response, fixed = fixed, design = design, include_block = FALSE, data = d)
  random <- stats::as.formula(paste("~ 1 |", .sh_bt(subject)), env = parent.frame())
  cor_obj <- NULL
  if (correlation == "ar1") cor_obj <- nlme::corAR1(form = stats::as.formula(paste("~ .sh_time_numeric |", .sh_bt(subject))))
  if (correlation == "compound_symmetry") cor_obj <- nlme::corCompSymm(form = stats::as.formula(paste("~ 1 |", .sh_bt(subject))))
  needed <- unique(c(all.vars(fm), subject, time))
  .sh_assert_columns(d, needed, "repeated-model formula columns")
  d <- .sh_prepare_factors(d, c(design@treatment, design@block, design@site, subject), exclude = if (!time_as_factor) time else character())
  fit <- nlme::lme(fixed = fm, random = random, correlation = cor_obj, data = d,
                   method = method, na.action = stats::na.exclude, ...)
  av <- .sh_df_anova(stats::anova(fit))
  SoilHealthModel(
    fit = fit, analysis_data = d, response = src$response, engine = "repeated",
    formula = paste(deparse(fm), collapse = " "), random = paste(deparse(random), collapse = " "),
    correlation = correlation, anova = av,
    metadata = .sh_model_metadata("repeated_model", design,
      list(input_kind = src$kind, subject = subject, time = time, time_as_factor = time_as_factor, method = method))
  )
}

#' Fit a split-plot soil health model
#'
#' Uses a whole-plot random intercept nested in block. The function verifies that
#' a whole plot receives only one whole-plot treatment and that each subplot row
#' is unique for the analysed response.
#'
#' @inheritParams soilhealth_model
#' @param block Block column.
#' @param whole_plot Whole-plot identifier nested within block.
#' @param whole_treatment Whole-plot treatment factor.
#' @param subplot Subplot identifier.
#' @param subplot_treatment Subplot treatment factor.
#' @param method `REML` or `ML`.
#' @param ... Additional arguments passed to `nlme::lme()`.
#' @return A `SoilHealthModel` object.
#' @export
soilhealth_splitplot <- function(x, response = NULL, indicator = NULL, function_name = NULL,
                                 block, whole_plot, whole_treatment, subplot, subplot_treatment,
                                 fixed = NULL, method = c("REML", "ML"), require_ok = TRUE, ...) {
  .sh_require_optional("nlme", "for split-plot models")
  method <- match.arg(method)
  src <- .sh_model_source(x, response, indicator, function_name, require_ok = require_ok)
  d <- src$data
  cols <- c(block, whole_plot, whole_treatment, subplot, subplot_treatment)
  if (any(vapply(cols, function(z) !is.character(z) || length(z) != 1L || is.na(z) || !nzchar(z), logical(1)))) stop("Split-plot column arguments must each contain one column name.", call. = FALSE)
  .sh_assert_columns(d, cols, "split-plot columns")
  key_subplot <- paste(as.character(d[[block]]), as.character(d[[whole_plot]]), as.character(d[[subplot]]), sep = "\r")
  if (anyDuplicated(key_subplot)) stop("More than one analysed response occurs in a subplot. Resolve repeated, depth, or subsample rows before split-plot inference.", call. = FALSE)
  key_wp <- paste(as.character(d[[block]]), as.character(d[[whole_plot]]), sep = "\r")
  trt_per_wp <- tapply(as.character(d[[whole_treatment]]), key_wp, function(z) length(unique(z[!is.na(z)])))
  if (any(trt_per_wp != 1L)) stop("Each whole plot must receive exactly one whole-plot treatment.", call. = FALSE)
  if (is.null(fixed)) {
    fixed <- stats::as.formula(paste("~", .sh_bt(whole_treatment), "*", .sh_bt(subplot_treatment)))
  }
  fm <- .sh_model_formula(src$response, fixed = fixed, design = NULL, data = d)
  random <- stats::as.formula(paste("~ 1 |", .sh_bt(block), "/", .sh_bt(whole_plot)), env = parent.frame())
  d <- .sh_prepare_factors(d, cols)
  fit <- nlme::lme(fixed = fm, random = random, data = d, method = method,
                   na.action = stats::na.exclude, ...)
  av <- .sh_df_anova(stats::anova(fit))
  SoilHealthModel(
    fit = fit, analysis_data = d, response = src$response, engine = "splitplot",
    formula = paste(deparse(fm), collapse = " "), random = paste(deparse(random), collapse = " "),
    correlation = "nested_whole_plot", anova = av,
    metadata = .sh_model_metadata("splitplot_model", NULL,
      list(input_kind = src$kind, block = block, whole_plot = whole_plot,
           whole_treatment = whole_treatment, subplot = subplot,
           subplot_treatment = subplot_treatment, method = method))
  )
}

#' Obtain inferential tests from a soil health model
#'
#' Sequential tests follow model term order. Marginal tests evaluate a term
#' conditionally on the remaining model using engine-specific methods and should
#' be interpreted cautiously when interactions are present. For MANOVA, Pillai's
#' trace is the default because of its comparatively stable behaviour.
#'
#' @param model A `SoilHealthModel` object.
#' @param type `sequential` or `marginal` for univariate models.
#' @param test MANOVA test statistic.
#' @return A data frame of inferential tests.
#' @export
soilhealth_anova <- function(model, type = c("sequential", "marginal"),
                             test = c("Pillai", "Wilks", "Hotelling-Lawley", "Roy")) {
  if (!.sh_is_model(model)) stop("`model` must be a SoilHealthModel object.", call. = FALSE)
  type <- match.arg(type); test <- match.arg(test)
  fit <- model@fit
  if (identical(model@engine, "manova")) {
    sm <- summary(fit, test = test)
    out <- as.data.frame(sm$stats)
    out$term <- rownames(out); rownames(out) <- NULL
    out <- out[c("term", setdiff(names(out), "term"))]
    attr(out, "test") <- test
    return(out)
  }
  if (identical(model@engine, "lm")) {
    if (type == "sequential") return(.sh_df_anova(stats::anova(fit)))
    return(.sh_df_anova(stats::drop1(fit, test = "F")))
  }
  if (inherits(fit, "lme")) return(.sh_df_anova(stats::anova(fit, type = type)))
  stop("Unsupported fitted-model engine.", call. = FALSE)
}


# Interaction terms (for example treatment-by-time) whose evidence must not be
# lost when marginal means are reported: marginal comparisons average over the
# interacting factor and can hide opposite effects at different times.
.sh_interaction_note <- function(model, alpha = 0.05) {
  av <- model@anova
  if (!is.data.frame(av) || !nrow(av) || !"term" %in% names(av)) return(NA_character_)
  pcol <- intersect(c("p_value", "Pr(>F)", "p-value", "Pr(>Chi)"), names(av))
  if (!length(pcol)) return(NA_character_)
  terms <- as.character(av$term)
  is_int <- grepl(":", terms, fixed = TRUE)
  if (!any(is_int)) return(NA_character_)
  pv <- suppressWarnings(as.numeric(av[[pcol[1L]]]))
  sig <- is_int & is.finite(pv) & pv < alpha
  if (!any(sig)) return(NA_character_)
  sprintf("Interaction term(s) %s have p < %.2f in the model ANOVA; marginal means average over the interacting factor. Report conditional (by-time) comparisons alongside marginal ones.",
          paste(sprintf("%s (p = %.3g)", terms[sig], pv[sig]), collapse = ", "), alpha)
}

.sh_emmeans <- function(model, specs, by = NULL, data = NULL, ...) {
  if (is.null(data)) data <- model@analysis_data
  emmeans::emmeans(model@fit, specs = specs, by = by, data = data, ...)
}


# Experimental-unit counts per level of a single specs factor, from the
# analysis data stored in the model. The unit column is the repeated-
# measures subject when declared, otherwise a conventional unit column
# present in the data; without one, counts stay NA rather than counting
# rows (repeated rows are not units).
.sh_unit_counts <- function(model, specs, by = NULL, data = NULL) {
  if (!is.character(specs) || length(specs) != 1L) return(NULL)
  if (is.null(data)) data <- model@analysis_data
  if (!is.data.frame(data) || !specs %in% names(data)) return(NULL)
  unit_candidates <- c(model@metadata$subject, model@metadata$sample_unit,
                       "plot", "unit_id", "unit", "sample_id")
  unit_col <- intersect(unit_candidates, names(data))
  if (!length(unit_col)) return(NULL)
  unit_col <- unit_col[1L]
  by_col <- if (is.character(by) && length(by) == 1L && by %in% names(data)) by else NULL
  keys <- if (is.null(by_col)) {
    as.character(data[[specs]])
  } else {
    paste(as.character(data[[by_col]]), as.character(data[[specs]]), sep = "\r")
  }
  counts <- tapply(as.character(data[[unit_col]]), keys,
                   function(z) length(unique(z[!is.na(z) & nzchar(z)])))
  list(specs = specs, by = by_col, unit_col = unit_col, counts = counts)
}

.sh_count_for <- function(info, level, by_level = NULL) {
  if (is.null(info)) return(NA_integer_)
  key <- if (is.null(info$by)) {
    as.character(level)
  } else {
    paste(as.character(by_level), as.character(level), sep = "\r")
  }
  if (!key %in% names(info$counts)) return(NA_integer_)
  as.integer(info$counts[[key]])
}

# Attach n_units (means) or n_units_a/n_units_b (pairwise contrasts whose
# labels are "<level> - <level>" for known levels) when counts are known.
.sh_attach_n <- function(out, model, specs, by = NULL, data = NULL) {
  info <- .sh_unit_counts(model, specs, by = by, data = data)
  if (is.null(info) || !nrow(out)) return(out)
  by_level <- if (!is.null(info$by) && info$by %in% names(out)) {
    as.character(out[[info$by]])
  } else {
    rep(NA_character_, nrow(out))
  }
  if (info$specs %in% names(out)) {
    out$n_units <- vapply(seq_len(nrow(out)), function(i) {
      .sh_count_for(info, out[[info$specs]][i], by_level[i])
    }, integer(1))
    return(out)
  }
  if ("contrast" %in% names(out)) {
    levels_known <- unique(sub(".*\r", "", names(info$counts)))
    parse_pair <- function(label) {
      for (a in levels_known) {
        prefix <- paste0(a, " - ")
        if (startsWith(label, prefix)) {
          b <- substring(label, nchar(prefix) + 1L)
          if (b %in% levels_known) return(c(a, b))
        }
      }
      c(NA_character_, NA_character_)
    }
    pairs <- t(vapply(as.character(out$contrast), parse_pair, character(2)))
    out$n_units_a <- vapply(seq_len(nrow(out)), function(i) {
      .sh_count_for(info, pairs[i, 1L], by_level[i])
    }, integer(1))
    out$n_units_b <- vapply(seq_len(nrow(out)), function(i) {
      .sh_count_for(info, pairs[i, 2L], by_level[i])
    }, integer(1))
  }
  out
}

#' Estimated marginal means and treatment comparisons
#'
#' @param model A `SoilHealthModel` object.
#' @param specs Factors or formula passed to `emmeans::emmeans()`.
#' @param by Optional conditioning factors.
#' @param pairwise Return pairwise contrasts in addition to marginal means.
#' @param adjust Multiplicity adjustment passed to `emmeans`.
#' @param data Data used to reconstruct the model reference grid. Defaults to
#'   the analysis data stored in the model object, which is required for
#'   repeated-measures (`nlme`) fits whose data cannot be recovered from the
#'   fitted object alone.
#' @param ... Additional arguments passed to `emmeans::emmeans()`.
#' @return A list containing estimated marginal means and, when requested,
#'   pairwise contrasts. When a model interaction term is significant, an
#'   `interaction_note` column and metadata entry flag that marginal means
#'   average over the interacting factor. For a single `specs` factor, the
#'   means carry `n_units` and pairwise contrasts carry
#'   `n_units_a`/`n_units_b`: distinct experimental units per level in the
#'   analysis data (the repeated-measures subject when declared).
#' @export
soilhealth_compare <- function(model, specs, by = NULL, pairwise = TRUE,
                               adjust = "tukey", data = NULL, ...) {
  if (!.sh_is_model(model)) stop("`model` must be a SoilHealthModel object.", call. = FALSE)
  if (identical(model@engine, "manova")) stop("Estimated marginal means are not implemented for the MANOVA wrapper.", call. = FALSE)
  .sh_require_optional("emmeans", "for estimated marginal means and model-based comparisons")
  emm <- .sh_emmeans(model, specs = specs, by = by, data = data, ...)
  means <- as.data.frame(emm)
  contrasts <- data.frame()
  if (isTRUE(pairwise)) contrasts <- as.data.frame(emmeans::contrast(emm, method = "pairwise", adjust = adjust))
  note <- .sh_interaction_note(model)
  means$interaction_note <- note
  means <- .sh_attach_n(means, model, specs, by = by, data = data)
  if (nrow(contrasts)) {
    contrasts$interaction_note <- note
    contrasts <- .sh_attach_n(contrasts, model, specs, by = by, data = data)
  }
  list(emmeans = means, contrasts = contrasts, adjust = adjust, interaction_note = note,
       metadata = utils::modifyList(.sh_default_metadata("estimated_marginal_means"),
                                    list(interaction_note = note)))
}

#' Planned contrasts for soil health models
#'
#' @param model A `SoilHealthModel` object.
#' @param specs Factors or formula defining estimated marginal means.
#' @param method Contrast method accepted by `emmeans::contrast()`, including a
#'   named list of user-specified coefficients.
#' @param by Optional conditioning factors.
#' @param adjust Multiplicity adjustment.
#' @param data Data for the reference grid; defaults to the stored analysis data.
#' @param ... Additional arguments passed to `emmeans::contrast()`.
#' @return A data frame of contrasts with estimates, uncertainty, tests, and an
#'   `interaction_note` column when a model interaction is significant.
#' @export
soilhealth_contrast <- function(model, specs, method, by = NULL, adjust = "none", data = NULL, ...) {
  if (!.sh_is_model(model)) stop("`model` must be a SoilHealthModel object.", call. = FALSE)
  if (identical(model@engine, "manova")) stop("Planned univariate contrasts are not implemented for the MANOVA wrapper.", call. = FALSE)
  .sh_require_optional("emmeans", "for planned contrasts")
  emm <- .sh_emmeans(model, specs = specs, by = by, data = data)
  out <- as.data.frame(emmeans::contrast(emm, method = method, adjust = adjust, ...))
  out$interaction_note <- .sh_interaction_note(model)
  .sh_attach_n(out, model, specs, by = by, data = data)
}

.sh_model_sigma <- function(fit) {
  if (inherits(fit, "lm")) return(summary(fit)$sigma)
  if (inherits(fit, "lme") && !is.null(fit$sigma)) return(as.numeric(fit$sigma))
  NA_real_
}

.sh_model_edf <- function(fit) {
  if (inherits(fit, "lm")) return(stats::df.residual(fit))
  if (inherits(fit, "lme") && !is.null(fit$fixDF$X)) {
    z <- as.numeric(fit$fixDF$X); z <- z[is.finite(z) & z > 0]
    if (length(z)) return(min(z))
  }
  NA_real_
}

#' Standardized model-based soil health effects
#'
#' Computes standardized contrasts from estimated marginal means. The residual
#' standard deviation and effective degrees of freedom are stored in the output
#' so the standardization is explicit rather than hidden.
#'
#' @param model A `SoilHealthModel` object.
#' @param specs Factors defining the marginal means.
#' @param method Contrast method passed to `emmeans::eff_size()`.
#' @param sigma Optional residual scale. Defaults to the model residual scale.
#' @param edf Optional effective residual degrees of freedom.
#' @param by Optional conditioning factors.
#' @param data Data for the reference grid; defaults to the stored analysis data.
#' @param ... Additional arguments passed to `emmeans::eff_size()`.
#' @return A data frame of standardized effects, with an `interaction_note`
#'   column when a model interaction is significant.
#' @export
soilhealth_effect <- function(model, specs, method = "pairwise", sigma = NULL,
                              edf = NULL, by = NULL, data = NULL, ...) {
  if (!.sh_is_model(model)) stop("`model` must be a SoilHealthModel object.", call. = FALSE)
  if (identical(model@engine, "manova")) stop("Standardized univariate effects are not implemented for the MANOVA wrapper.", call. = FALSE)
  .sh_require_optional("emmeans", "for standardized marginal-mean effects")
  if (is.null(sigma)) sigma <- .sh_model_sigma(model@fit)
  if (is.null(edf)) edf <- .sh_model_edf(model@fit)
  if (!is.numeric(sigma) || length(sigma) != 1L || !is.finite(sigma) || sigma <= 0) stop("A positive finite residual `sigma` is required for standardized effects.", call. = FALSE)
  if (!is.numeric(edf) || length(edf) != 1L || !is.finite(edf) || edf <= 0) stop("A positive finite `edf` is required for standardized effects.", call. = FALSE)
  emm <- .sh_emmeans(model, specs = specs, by = by, data = data)
  out <- as.data.frame(emmeans::eff_size(emm, sigma = sigma, edf = edf, method = method, ...))
  out$sigma_standardization <- sigma
  out$edf_standardization <- edf
  out$interaction_note <- .sh_interaction_note(model)
  .sh_attach_n(out, model, specs, by = by, data = data)
}

#' Descriptive diagnostics for soil health models
#'
#' Diagnostics are returned without automatic pass/fail labels. They are meant
#' to support inspection of residual behaviour, leverage, and influential
#' observations rather than replace graphical and design-aware diagnosis.
#'
#' @param model A `SoilHealthModel` object.
#' @return A list with scalar diagnostic summaries, observation-level residual
#'   diagnostics, and interpretation notes.
#' @export
soilhealth_model_diagnostics <- function(model) {
  if (!.sh_is_model(model)) stop("`model` must be a SoilHealthModel object.", call. = FALSE)
  if (identical(model@engine, "manova")) stop("Use response-specific residual diagnostics after MANOVA; a single scalar residual diagnostic is not scientifically meaningful.", call. = FALSE)
  fit <- model@fit
  if (inherits(fit, "lm")) {
    fitted <- stats::fitted(fit); resid <- stats::residuals(fit)
    std <- stats::rstandard(fit); lev <- stats::hatvalues(fit); cook <- stats::cooks.distance(fit)
  } else if (inherits(fit, "lme")) {
    fitted <- stats::fitted(fit); resid <- stats::residuals(fit, type = "response")
    std <- stats::residuals(fit, type = "normalized")
    lev <- rep(NA_real_, length(std)); cook <- rep(NA_real_, length(std))
  } else stop("Unsupported fitted-model engine.", call. = FALSE)
  metrics <- data.frame(
    n = length(resid),
    residual_mean = mean(resid, na.rm = TRUE),
    residual_sd = stats::sd(resid, na.rm = TRUE),
    rmse = sqrt(mean(resid^2, na.rm = TRUE)),
    max_abs_standardized_residual = max(abs(std), na.rm = TRUE),
    max_leverage = if (all(is.na(lev))) NA_real_ else max(lev, na.rm = TRUE),
    max_cooks_distance = if (all(is.na(cook))) NA_real_ else max(cook, na.rm = TRUE),
    stringsAsFactors = FALSE
  )
  obs <- data.frame(fitted = as.numeric(fitted), residual = as.numeric(resid),
                    standardized_residual = as.numeric(std), leverage = as.numeric(lev),
                    cooks_distance = as.numeric(cook), stringsAsFactors = FALSE)
  list(metrics = metrics, observations = obs,
       notes = c("No automatic assumption decision is made from these summaries.",
                 "Inspect residual patterns together with the experimental design and the scientific scale of the response."))
}

.sh_multivariate_data <- function(x, indicators = NULL, value_col = NULL, id_col = "sample_id",
                                  duplicate = c("error", "mean", "median"), require_ok = TRUE) {
  duplicate <- match.arg(duplicate)
  if (.sh_is_scores(x)) {
    d <- x@scores
    if (is.null(value_col)) value_col <- "score"
    if (isTRUE(require_ok) && "score_status" %in% names(d)) d <- d[!is.na(d$score_status) & d$score_status == "ok", , drop = FALSE]
  } else {
    d <- .sh_df(x)
    if (is.null(value_col)) value_col <- "value"
  }
  .sh_assert_columns(d, c(id_col, "indicator", value_col), "multivariate input columns")
  if (!is.numeric(d[[value_col]])) stop("Multivariate response values must be numeric.", call. = FALSE)
  if (!is.null(indicators)) d <- d[as.character(d$indicator) %in% indicators, , drop = FALSE]
  inds <- sort(unique(as.character(d$indicator[!is.na(d$indicator)])))
  if (length(inds) < 2L) stop("At least two indicators are required for multivariate analysis.", call. = FALSE)
  w <- .sh_wide_matrix(d, value_col = value_col, id_col = id_col, require_ok = FALSE, duplicate = duplicate)
  wide <- data.frame(.sh_id = w$ids, w$matrix, check.names = FALSE, stringsAsFactors = FALSE)
  names(wide)[1L] <- id_col
  meta_candidates <- setdiff(names(d), c("indicator", value_col, "value", "score", "score_status", "score_rule", "score_reference"))
  meta_candidates <- setdiff(meta_candidates, id_col)
  for (nm in meta_candidates) {
    vals <- lapply(wide[[id_col]], function(id) unique(d[[nm]][as.character(d[[id_col]]) == id & !is.na(d[[nm]])]))
    if (all(vapply(vals, length, integer(1)) <= 1L)) {
      if (is.numeric(d[[nm]])) {
        wide[[nm]] <- vapply(vals, function(z) if (length(z)) as.numeric(z[1L]) else NA_real_, numeric(1))
      } else if (is.logical(d[[nm]])) {
        wide[[nm]] <- vapply(vals, function(z) if (length(z)) as.logical(z[1L]) else NA, logical(1))
      } else {
        wide[[nm]] <- vapply(vals, function(z) if (length(z)) as.character(z[1L]) else NA_character_, character(1))
      }
    }
  }
  list(data = wide, indicators = colnames(w$matrix), value_col = value_col)
}

#' Classical multivariate soil health inference
#'
#' Fits a classical MANOVA to multiple indicator responses measured on the same
#' analysis units. This wrapper is intentionally limited to fixed-effect MANOVA;
#' it does not pretend that MANOVA solves repeated-measures, nested, or spatial
#' dependence. Those structures require appropriate model-specific workflows.
#'
#' @param x Soil health data, scores, or a long data frame.
#' @param indicators Optional indicators to include.
#' @param value_col Numeric response column.
#' @param id_col Identifier defining one multivariate observation.
#' @param fixed One-sided or two-sided fixed-effect formula for predictors.
#' @param duplicate Handling of duplicate identifier-indicator combinations.
#' @param require_ok For scored data, retain only successful scores.
#' @param ... Additional arguments passed to [stats::manova()].
#' @return A `SoilHealthModel` object with engine `manova`.
#' @export
soilhealth_multivariate <- function(x, indicators = NULL, value_col = NULL,
                                    id_col = "sample_id", fixed,
                                    duplicate = c("error", "mean", "median"),
                                    require_ok = TRUE, ...) {
  mv <- .sh_multivariate_data(x, indicators = indicators, value_col = value_col,
                              id_col = id_col, duplicate = match.arg(duplicate),
                              require_ok = require_ok)
  d <- mv$data
  rhs <- .sh_one_sided_rhs(fixed)
  pred <- all.vars(stats::as.formula(paste("~", rhs)))
  .sh_assert_columns(d, pred, "MANOVA predictor columns")
  d <- .sh_prepare_factors(d, pred)
  lhs <- paste0("cbind(", paste(vapply(mv$indicators, .sh_bt, character(1)), collapse = ", "), ")")
  fm <- stats::as.formula(paste(lhs, "~", rhs), env = parent.frame())
  keep <- stats::complete.cases(d[c(mv$indicators, pred)])
  if (sum(keep) <= length(pred) + 2L) stop("Too few complete multivariate observations are available for the requested MANOVA.", call. = FALSE)
  dfit <- d[keep, , drop = FALSE]
  fit <- stats::manova(fm, data = dfit, ...)
  sm <- summary(fit, test = "Pillai")
  av <- as.data.frame(sm$stats); av$term <- rownames(av); rownames(av) <- NULL
  av <- av[c("term", setdiff(names(av), "term"))]
  SoilHealthModel(
    fit = fit, analysis_data = dfit, response = mv$indicators, engine = "manova",
    formula = paste(deparse(fm), collapse = " "), random = character(),
    correlation = "none", anova = av,
    metadata = .sh_model_metadata("manova", NULL,
      list(id_col = id_col, value_col = mv$value_col, test = "Pillai",
           limitation = "fixed_effect_manova_only"))
  )
}
