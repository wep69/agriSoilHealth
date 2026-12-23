.sh_require_namespace <- function(package, feature) {
  if (!requireNamespace(package, quietly = TRUE)) {
    stop(sprintf("Package `%s` is required for %s. Install it before using this optional spatial feature.", package, feature), call. = FALSE)
  }
  invisible(TRUE)
}

.sh_spatial_source <- function(x) {
  if (.sh_is_data(x)) return(x@data)
  if (.sh_is_scores(x)) return(x@scores)
  if (.sh_is_functions(x)) return(x@scores)
  if (.sh_is_index(x)) return(x@index)
  if (is.data.frame(x)) return(x)
  stop("`x` must be a data frame, SoilHealthData, SoilHealthScores, SoilHealthFunctions, or SoilHealthIndex object.", call. = FALSE)
}

.sh_spatial_response_frame <- function(x, response, indicator = NULL) {
  d <- .sh_spatial_source(x)
  response <- .sh_scalar_name(response, "response", allow_null = FALSE)
  .sh_assert_columns(d, response, "spatial response")
  if (!is.null(indicator)) {
    indicator <- as.character(indicator)
    if (length(indicator) != 1L || is.na(indicator) || !nzchar(indicator)) stop("`indicator` must be NULL or one non-empty indicator name.", call. = FALSE)
    .sh_assert_columns(d, "indicator", "indicator filter")
    d <- d[!is.na(d$indicator) & as.character(d$indicator) == indicator, , drop = FALSE]
    if (!nrow(d)) stop("No rows match `indicator`.", call. = FALSE)
  }
  d[[response]] <- .sh_as_numeric_safe(d[[response]], response)
  d <- d[is.finite(d[[response]]), , drop = FALSE]
  if (!nrow(d)) stop("No finite response values remain for spatial analysis.", call. = FALSE)
  d
}

.sh_spatial_formula <- function(response, formula = NULL) {
  if (is.null(formula)) return(stats::as.formula(paste(.sh_bt(response), "~ 1")))
  if (inherits(formula, "formula")) return(formula)
  if (is.character(formula) && length(formula) == 1L && !is.na(formula) && nzchar(formula)) return(stats::as.formula(formula))
  stop("`formula` must be NULL, a formula, or one formula string.", call. = FALSE)
}

.sh_spatial_predictors <- function(formula, response) {
  vars <- all.vars(formula)
  setdiff(vars, response)
}

.sh_spatial_projected <- function(x, feature) {
  .sh_require_namespace("sf", feature)
  if (!inherits(x, "sf")) stop("Spatial data must be an sf object.", call. = FALSE)
  crs <- sf::st_crs(x)
  if (is.na(crs)) stop("A valid CRS is required for distance-based spatial analysis.", call. = FALSE)
  if (isTRUE(sf::st_is_longlat(x))) {
    stop(sprintf("%s requires a projected CRS with meaningful linear distance units. Transform longitude/latitude coordinates before this analysis.", feature), call. = FALSE)
  }
  invisible(TRUE)
}

.sh_spatial_crs_text <- function(x) {
  .sh_require_namespace("sf", "CRS metadata")
  z <- sf::st_crs(x)
  if (is.na(z)) return(NA_character_)
  if (!is.null(z$input) && nzchar(z$input)) return(as.character(z$input))
  if (!is.null(z$wkt) && nzchar(z$wkt)) return(as.character(z$wkt))
  NA_character_
}

.sh_empty_spatial_diagnostics <- function() data.frame(metric = character(), value = numeric(), stringsAsFactors = FALSE)

.sh_spatial_object <- function(data, predictions = NULL, variogram = NULL, model = NULL,
                               diagnostics = .sh_empty_spatial_diagnostics(), method,
                               response, coordinates, metadata = list()) {
  SoilHealthSpatial(
    data = data,
    predictions = predictions,
    variogram = variogram,
    model = model,
    diagnostics = diagnostics,
    method = as.character(method),
    response = as.character(response),
    coordinates = as.character(coordinates),
    crs = .sh_spatial_crs_text(data),
    metadata = utils::modifyList(.sh_default_metadata("spatial_analysis"), metadata)
  )
}

#' Create a spatial soil health object
#'
#' @param x A data frame or supported agriSoilHealth object.
#' @param response Numeric response column to analyse spatially.
#' @param coordinates Two coordinate column names.
#' @param crs CRS accepted by `sf::st_crs()`. A CRS is mandatory.
#' @param indicator Optional indicator filter for long-format data.
#' @param target_crs Optional projected CRS used to transform the resulting sf object.
#' @return A `SoilHealthSpatial` object containing point observations and CRS provenance.
#' @export
soilhealth_spatial <- function(x, response = "value", coordinates = c("longitude", "latitude"),
                               crs, indicator = NULL, target_crs = NULL) {
  .sh_require_namespace("sf", "spatial soil health data")
  if (!is.character(coordinates) || length(coordinates) != 2L || any(is.na(coordinates) | !nzchar(coordinates))) {
    stop("`coordinates` must contain exactly two non-empty coordinate column names.", call. = FALSE)
  }
  d <- .sh_spatial_response_frame(x, response = response, indicator = indicator)
  .sh_assert_columns(d, coordinates, "coordinate columns")
  for (nm in coordinates) d[[nm]] <- .sh_as_numeric_safe(d[[nm]], nm)
  good <- is.finite(d[[coordinates[1L]]]) & is.finite(d[[coordinates[2L]]])
  if (!all(good)) stop("Spatial coordinates must be finite and non-missing.", call. = FALSE)
  key <- paste(format(d[[coordinates[1L]]], digits = 17), format(d[[coordinates[2L]]], digits = 17), sep = "\r")
  if (anyDuplicated(key)) {
    stop("Spatial analysis requires one response observation per coordinate pair. Aggregate or separate duplicated locations upstream with a documented scientific rule.", call. = FALSE)
  }
  if (missing(crs) || is.null(crs)) stop("`crs` must be declared explicitly; coordinates without a CRS are not accepted.", call. = FALSE)
  pts <- sf::st_as_sf(d, coords = coordinates, crs = crs, remove = FALSE)
  if (is.na(sf::st_crs(pts))) stop("`crs` could not be resolved to a valid coordinate reference system.", call. = FALSE)
  source_crs <- .sh_spatial_crs_text(pts)
  if (!is.null(target_crs)) pts <- sf::st_transform(pts, crs = target_crs)
  .sh_spatial_object(
    data = pts, method = "points", response = response, coordinates = coordinates,
    metadata = list(indicator = indicator, source_crs = source_crs,
                    transformed = !is.null(target_crs), projected = !isTRUE(sf::st_is_longlat(pts)),
                    n_locations = nrow(pts))
  )
}

#' Diagnose global spatial autocorrelation
#'
#' Computes global Moran's I using a k-nearest-neighbour or distance-band
#' weights graph. This is a diagnostic for spatial dependence, not a causal test.
#'
#' @param x A `SoilHealthSpatial` point object.
#' @param method Neighbour definition: `knn` or `distance`.
#' @param k Number of neighbours for `knn`.
#' @param distance Maximum distance for `distance`.
#' @param style Spatial weights style passed to `spdep::nb2listw()`.
#' @return A `SoilHealthSpatial` object with Moran diagnostics.
#' @export
soilhealth_spatial_autocorrelation <- function(x, method = c("knn", "distance"), k = 4L,
                                               distance = NULL, style = "W") {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("spdep", "spatial autocorrelation diagnostics")
  .sh_spatial_projected(x@data, "Spatial autocorrelation")
  method <- match.arg(method)
  vals <- x@data[[x@response]]
  if (length(vals) < 4L) stop("At least four spatial observations are required.", call. = FALSE)
  if (!is.finite(stats::sd(vals)) || stats::sd(vals) <= sqrt(.Machine$double.eps)) stop("Spatial autocorrelation requires a non-constant response.", call. = FALSE)
  coords <- sf::st_coordinates(x@data)
  if (method == "knn") {
    k <- as.integer(k)
    if (length(k) != 1L || is.na(k) || k < 1L || k >= nrow(x@data)) stop("`k` must be between 1 and n_locations - 1.", call. = FALSE)
    nb <- spdep::knn2nb(spdep::knearneigh(coords, k = k))
    neighbour_spec <- paste0("knn:", k)
  } else {
    if (!is.numeric(distance) || length(distance) != 1L || !is.finite(distance) || distance <= 0) stop("`distance` must be one positive finite number.", call. = FALSE)
    nb <- spdep::dnearneigh(coords, d1 = 0, d2 = distance, row.names = seq_len(nrow(x@data)))
    neighbour_spec <- paste0("distance:", format(distance, scientific = FALSE))
  }
  if (any(spdep::card(nb) == 0L)) stop("The neighbour definition creates isolated observations. Increase connectivity or revise the sampling support.", call. = FALSE)
  lw <- spdep::nb2listw(nb, style = style, zero.policy = FALSE)
  mt <- spdep::moran.test(vals, lw, alternative = "two.sided", zero.policy = FALSE)
  est <- mt$estimate
  diag <- data.frame(
    metric = c("moran_i", "expected_i", "variance_i", "z_value", "p_value", "n_locations"),
    value = c(unname(est[[1L]]), unname(est[[2L]]), unname(est[[3L]]), unname(mt$statistic[[1L]]), mt$p.value, nrow(x@data)),
    stringsAsFactors = FALSE
  )
  .sh_spatial_object(x@data, predictions = x@predictions, variogram = x@variogram, model = x@model,
                     diagnostics = diag, method = "autocorrelation", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(neighbours = neighbour_spec, weights_style = style,
                                                                  interpretation = "global_dependence_diagnostic_not_causal")))
}

#' Estimate an empirical soil health variogram
#'
#' @param x A `SoilHealthSpatial` point object.
#' @param formula Optional trend formula. Defaults to `response ~ 1`.
#' @param cutoff Optional maximum lag distance.
#' @param width Optional lag-bin width.
#' @param cloud Return a variogram cloud instead of binned semivariances.
#' @param alpha Optional direction or directions in degrees for directional variograms.
#' @param tol_hor Optional horizontal angular tolerance in degrees.
#' @return A `SoilHealthSpatial` object containing the empirical variogram.
#' @export
soilhealth_variogram <- function(x, formula = NULL, cutoff = NULL, width = NULL, cloud = FALSE,
                                  alpha = NULL, tol_hor = NULL) {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("gstat", "empirical variograms")
  .sh_spatial_projected(x@data, "Variogram estimation")
  f <- .sh_spatial_formula(x@response, formula)
  if (!is.finite(stats::sd(x@data[[x@response]])) || stats::sd(x@data[[x@response]]) <= sqrt(.Machine$double.eps)) stop("Variogram estimation requires a non-constant response.", call. = FALSE)
  args <- list(object = f, locations = x@data, cloud = isTRUE(cloud))
  if (!is.null(cutoff)) {
    if (!is.numeric(cutoff) || length(cutoff) != 1L || !is.finite(cutoff) || cutoff <= 0) stop("`cutoff` must be one positive finite number.", call. = FALSE)
    args$cutoff <- cutoff
  }
  if (!is.null(width)) {
    if (!is.numeric(width) || length(width) != 1L || !is.finite(width) || width <= 0) stop("`width` must be one positive finite number.", call. = FALSE)
    args$width <- width
  }
  if (!is.null(alpha)) {
    if (!is.numeric(alpha) || !length(alpha) || any(!is.finite(alpha))) stop("`alpha` must be NULL or a finite numeric vector of directions in degrees.", call. = FALSE)
    args$alpha <- alpha
  }
  if (!is.null(tol_hor)) {
    if (is.null(alpha)) stop("`tol_hor` is meaningful only when `alpha` is supplied.", call. = FALSE)
    if (!is.numeric(tol_hor) || length(tol_hor) != 1L || !is.finite(tol_hor) || tol_hor <= 0 || tol_hor > 90) stop("`tol_hor` must be in (0, 90].", call. = FALSE)
    args$tol.hor <- tol_hor
  }
  vg <- do.call(gstat::variogram, args)
  if (!nrow(vg)) stop("The empirical variogram contains no lag bins. Review sampling distances and variogram settings.", call. = FALSE)
  diag <- data.frame(metric = c("n_lag_rows", "max_distance", "mean_semivariance"),
                     value = c(nrow(vg), max(vg$dist, na.rm = TRUE), mean(vg$gamma, na.rm = TRUE)),
                     stringsAsFactors = FALSE)
  .sh_spatial_object(x@data, predictions = x@predictions, variogram = vg, model = NULL,
                     diagnostics = diag, method = "variogram", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(formula = paste(deparse(f), collapse = " "), cutoff = cutoff,
                                                                  width = width, cloud = isTRUE(cloud), alpha = alpha,
                                                                  tol_hor = tol_hor)))
}

# Empirical starting values for variogram fitting. Pure logic over the
# binned empirical variogram (dist/gamma columns), testable without
# gstat. User-supplied values (non-NA) are always respected; missing
# ones are filled from the empirical variogram instead of being left
# as NA for gstat to guess: sill = largest binned semivariance,
# nugget = first-bin semivariance capped at half the sill (the first
# bin already contains spatial variation, and a decreasing empirical
# variogram must not swallow the whole sill), psill = sill - nugget,
# range = first distance reaching nugget + half the psill (the
# half-sill distance), falling back to a third of the largest lag.
# These are starting values only; they do not fix a variogram whose
# sill is not reached within the cutoff (for example under a trend),
# which is why non-convergence is captured and reported separately.
.sh_variogram_initial <- function(variogram, nugget = NA_real_,
                                  psill = NA_real_, range = NA_real_) {
  if (!is.data.frame(variogram) ||
      !all(c("dist", "gamma") %in% names(variogram))) {
    stop("`variogram` must be a data frame with `dist` and `gamma` columns.",
         call. = FALSE)
  }
  vg <- variogram[is.finite(variogram$dist) & is.finite(variogram$gamma) &
                    variogram$dist >= 0 & variogram$gamma >= 0, ,
                  drop = FALSE]
  if ("np" %in% names(vg)) vg <- vg[!is.finite(vg$np) | vg$np > 0, , drop = FALSE]
  if (!nrow(vg)) {
    stop("The empirical variogram has no finite non-negative lag bins to derive starting values from.",
         call. = FALSE)
  }
  vg <- vg[order(vg$dist), , drop = FALSE]
  sill <- max(vg$gamma)
  max_dist <- max(vg$dist)
  source <- c(nugget = "user", psill = "user", range = "user")
  if (is.na(nugget)) {
    nugget <- if (sill > 0) min(vg$gamma[1L], 0.5 * sill) else 0
    source[["nugget"]] <- "empirical_first_bin_capped_at_half_sill"
  }
  if (is.na(psill)) {
    psill <- sill - nugget
    if (!is.finite(psill) || psill <= 0) {
      psill <- max(0.05 * sill, .Machine$double.eps)
    }
    source[["psill"]] <- "empirical_sill_minus_nugget"
  }
  if (is.na(range)) {
    target <- nugget + 0.5 * psill
    reached <- which(vg$dist > 0 & vg$gamma >= target)
    range <- if (length(reached)) vg$dist[reached[1L]] else max_dist / 3
    if (!is.finite(range) || range <= 0) {
      positive <- vg$dist[vg$dist > 0]
      range <- if (length(positive)) min(positive) else 1
    }
    source[["range"]] <- "empirical_half_sill_distance"
  }
  list(nugget = as.numeric(nugget), psill = as.numeric(psill),
       range = as.numeric(range), sill = as.numeric(sill),
       max_distance = as.numeric(max_dist),
       initial_parameters = data.frame(
         parameter = c("nugget", "psill", "range"),
         value = c(as.numeric(nugget), as.numeric(psill),
                   as.numeric(range)),
         source = unname(source[c("nugget", "psill", "range")]),
         stringsAsFactors = FALSE))
}

# Run a variogram fit, capturing gstat's non-convergence warning so it
# can be re-emitted as a package warning with context and recorded as
# a status, instead of surfacing as a bare optimiser message. Only the
# "No convergence after N iterations" warning is muffled (and then
# re-emitted by the caller); every other warning propagates untouched.
# Pure logic: `fun` is any zero-argument function, so tests can mock
# the gstat warning without gstat installed.
.sh_capture_variogram_fit <- function(fun) {
  if (!is.function(fun)) stop("`fun` must be a function.", call. = FALSE)
  warnings_seen <- character()
  value <- withCallingHandlers(
    fun(),
    warning = function(w) {
      msg <- conditionMessage(w)
      warnings_seen <<- c(warnings_seen, msg)
      if (grepl("No convergence after [0-9]+ iterations", msg)) {
        invokeRestart("muffleWarning")
      }
    })
  converged <- !any(grepl("No convergence after [0-9]+ iterations",
                          warnings_seen))
  list(value = value, converged = converged,
       status = if (converged) "converged" else "no_convergence",
       warnings = warnings_seen)
}

#' Fit a geostatistical variogram model
#'
#' Initial `nugget`/`psill`/`range` values that are not supplied are
#' derived from the empirical variogram (first-bin semivariance capped
#' at half the sill, sill minus nugget, and the half-sill distance)
#' and recorded in `metadata$initial_parameters` with their source;
#' supplied values are always respected. If gstat reports
#' non-convergence, it is re-emitted as a package warning with context
#' and recorded in `metadata$variogram_fit_status`
#' (`"no_convergence"`), `metadata$variogram_fit_warnings` and the
#' `fit_converged` diagnostic; the fitted parameters are then not
#' reliable without further inspection (for example a sill not reached
#' within the cutoff, or an unmodelled trend).
#'
#' @param x A `SoilHealthSpatial` object containing an empirical variogram.
#' @param model Variogram family passed to `gstat::vgm()`.
#' @param nugget,psill,range Optional initial variogram parameters.
#' @param fit_method Integer fitting method passed to `gstat::fit.variogram()`.
#' @return A `SoilHealthSpatial` object containing the fitted variogram model.
#' @export
soilhealth_spatial_model <- function(x, model = c("Sph", "Exp", "Gau", "Mat"),
                                     nugget = NULL, psill = NULL, range = NULL, fit_method = 7L) {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("gstat", "variogram model fitting")
  if (is.null(x@variogram) || !nrow(x@variogram)) stop("Estimate an empirical variogram with soilhealth_variogram() before model fitting.", call. = FALSE)
  if (isTRUE(x@metadata$cloud)) stop("Fit a binned empirical variogram rather than a variogram cloud before soilhealth_spatial_model().", call. = FALSE)
  if ("dir.hor" %in% names(x@variogram) && length(unique(x@variogram$dir.hor)) > 1L) {
    stop("A multi-direction empirical variogram is a directional diagnostic. Fit an omnidirectional variogram or one declared direction rather than averaging directions silently.", call. = FALSE)
  }
  model <- match.arg(model)
  init_num <- function(z, nm) {
    if (is.null(z)) return(NA_real_)
    if (!is.numeric(z) || length(z) != 1L || !is.finite(z) || z < 0) stop(sprintf("`%s` must be NULL or one non-negative finite number.", nm), call. = FALSE)
    as.numeric(z)
  }
  nugget0 <- init_num(nugget, "nugget")
  psill0 <- init_num(psill, "psill")
  range0 <- init_num(range, "range")
  if (!is.na(range0) && range0 <= 0) stop("`range` must be positive when supplied.", call. = FALSE)
  fit_method <- as.integer(fit_method)
  if (length(fit_method) != 1L || is.na(fit_method) || fit_method < 0L) stop("`fit_method` must be one non-negative integer.", call. = FALSE)
  start <- .sh_variogram_initial(x@variogram, nugget = nugget0,
                                 psill = psill0, range = range0)
  initial <- gstat::vgm(psill = start$psill, model = model,
                        range = start$range, nugget = start$nugget)
  captured <- .sh_capture_variogram_fit(function() {
    gstat::fit.variogram(x@variogram, model = initial,
                         fit.method = fit_method)
  })
  fit <- captured$value
  if (!captured$converged) {
    warning(sprintf(
      paste0("Variogram model fitting did not converge (model = %s, ",
             "fit_method = %d; gstat reported: %s). The fitted ",
             "parameters may be unreliable -- a common cause is a ",
             "sill not reached within the cutoff or an unmodelled ",
             "trend. Inspect the empirical variogram, consider a ",
             "larger cutoff, a trend formula, another model or ",
             "fit_method, or supply nugget/psill/range starting ",
             "values. Status recorded in ",
             "metadata$variogram_fit_status = \"no_convergence\"."),
      model, fit_method,
      paste(captured$warnings[grepl(
        "No convergence after [0-9]+ iterations", captured$warnings)],
        collapse = "; ")),
      call. = FALSE)
  }
  singular <- isTRUE(attr(fit, "singular"))
  sse <- attr(fit, "SSErr")
  if (is.null(sse)) sse <- NA_real_
  diag <- data.frame(metric = c("fit_sse", "singular_fit", "fit_converged"),
                     value = c(as.numeric(sse), as.numeric(singular),
                               as.numeric(captured$converged)),
                     stringsAsFactors = FALSE)
  .sh_spatial_object(x@data, predictions = x@predictions, variogram = x@variogram, model = fit,
                     diagnostics = diag, method = "spatial_model", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(variogram_model = model, fit_method = fit_method,
                                                                  singular_fit = singular,
                                                                  variogram_fit_status = captured$status,
                                                                  variogram_fit_warnings = captured$warnings,
                                                                  initial_parameters = start$initial_parameters)))
}

#' Create a regular prediction grid
#'
#' @param x A `SoilHealthSpatial` object.
#' @param cellsize Positive grid cell size in CRS linear units.
#' @param buffer Optional non-negative buffer around the point bounding box.
#' @return An sf point grid with `.grid_id`.
#' @export
soilhealth_spatial_grid <- function(x, cellsize, buffer = 0) {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_spatial_projected(x@data, "Prediction-grid construction")
  if (!is.numeric(cellsize) || length(cellsize) != 1L || !is.finite(cellsize) || cellsize <= 0) stop("`cellsize` must be one positive finite number in CRS units.", call. = FALSE)
  if (!is.numeric(buffer) || length(buffer) != 1L || !is.finite(buffer) || buffer < 0) stop("`buffer` must be one non-negative finite number.", call. = FALSE)
  geom <- sf::st_geometry(x@data)
  box <- sf::st_bbox(geom)
  if (buffer > 0) {
    box[c("xmin", "ymin")] <- box[c("xmin", "ymin")] - buffer
    box[c("xmax", "ymax")] <- box[c("xmax", "ymax")] + buffer
  }
  grid <- sf::st_make_grid(sf::st_as_sfc(box), cellsize = cellsize, what = "centers", square = TRUE)
  if (!length(grid)) stop("No prediction-grid points were generated.", call. = FALSE)
  sf::st_sf(.grid_id = seq_along(grid), geometry = grid, crs = sf::st_crs(x@data))
}

#' Krige a soil health response
#'
#' @param x A `SoilHealthSpatial` object containing a fitted variogram model.
#' @param newdata Optional sf prediction locations. If omitted, `cellsize` is required.
#' @param cellsize Grid cell size used when `newdata` is omitted.
#' @param buffer Grid buffer in CRS units.
#' @param formula Optional kriging trend formula.
#' @param nmax Maximum number of neighbouring observations. `Inf` uses all observations.
#' @return A `SoilHealthSpatial` object with prediction and kriging-variance columns.
#' @export
soilhealth_krige <- function(x, newdata = NULL, cellsize = NULL, buffer = 0,
                             formula = NULL, nmax = Inf) {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("gstat", "kriging")
  .sh_spatial_projected(x@data, "Kriging")
  if (is.null(x@model)) stop("Fit a variogram model with soilhealth_spatial_model() before kriging.", call. = FALSE)
  f <- .sh_spatial_formula(x@response, formula)
  if (is.null(newdata)) {
    if (is.null(cellsize)) stop("Supply `newdata` or a positive `cellsize` for prediction-grid construction.", call. = FALSE)
    newdata <- soilhealth_spatial_grid(x, cellsize = cellsize, buffer = buffer)
  }
  if (!inherits(newdata, "sf")) stop("`newdata` must be an sf object.", call. = FALSE)
  same_crs <- !is.na(sf::st_crs(newdata)) && isTRUE(sf::st_crs(newdata) == sf::st_crs(x@data))
  if (!same_crs) stop("`newdata` must use the same CRS as the observed spatial data.", call. = FALSE)
  predictors <- .sh_spatial_predictors(f, x@response)
  missing_predictors <- setdiff(predictors, names(newdata))
  if (length(missing_predictors)) stop(sprintf("`newdata` lacks kriging predictor column(s): %s.", paste(missing_predictors, collapse = ", ")), call. = FALSE)
  if (!is.numeric(nmax) || length(nmax) != 1L || is.na(nmax) || nmax <= 0) stop("`nmax` must be one positive number or Inf.", call. = FALSE)
  pred <- gstat::krige(f, locations = x@data, newdata = newdata, model = x@model, nmax = nmax)
  names(pred)[names(pred) == "var1.pred"] <- "prediction"
  names(pred)[names(pred) == "var1.var"] <- "prediction_variance"
  if (!all(c("prediction", "prediction_variance") %in% names(pred))) stop("Kriging did not return the expected prediction and variance columns.", call. = FALSE)
  tol <- 100 * .Machine$double.eps
  if (any(pred$prediction_variance < -tol, na.rm = TRUE)) stop("Kriging returned materially negative prediction variance; inspect the spatial model and numerical stability.", call. = FALSE)
  pred$prediction_variance[pred$prediction_variance < 0 & pred$prediction_variance >= -tol] <- 0
  pred$prediction_se <- sqrt(pred$prediction_variance)
  diag <- data.frame(metric = c("n_observed", "n_predicted", "mean_prediction_variance"),
                     value = c(nrow(x@data), nrow(pred), mean(pred$prediction_variance, na.rm = TRUE)), stringsAsFactors = FALSE)
  .sh_spatial_object(x@data, predictions = pred, variogram = x@variogram, model = x@model,
                     diagnostics = diag, method = "krige", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(formula = paste(deparse(f), collapse = " "), nmax = nmax,
                                                                  uncertainty_output = "kriging_variance_and_standard_error")))
}

#' Cross-validate a geostatistical soil health model
#'
#' @param x A `SoilHealthSpatial` object containing a fitted variogram model.
#' @param folds Optional fold vector with one value per observed location. If
#'   omitted, leave-one-out cross-validation is used and explicitly labelled as
#'   non-spatially-blocked validation.
#' @param formula Optional kriging trend formula.
#' @param nmax Maximum number of neighbours used in prediction.
#' @return A `SoilHealthSpatial` object with cross-validation residuals and diagnostics.
#' @export
soilhealth_spatial_cv <- function(x, folds = NULL, formula = NULL, nmax = Inf) {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("gstat", "geostatistical cross-validation")
  .sh_spatial_projected(x@data, "Geostatistical cross-validation")
  if (is.null(x@model)) stop("Fit a variogram model before cross-validation.", call. = FALSE)
  f <- .sh_spatial_formula(x@response, formula)
  if (is.null(folds)) {
    nfold <- nrow(x@data)
    fold_label <- "leave_one_out_not_spatially_blocked"
  } else {
    if (length(folds) != nrow(x@data) || any(is.na(folds))) stop("`folds` must contain one non-missing fold label per observed location.", call. = FALSE)
    folds <- as.integer(as.factor(folds))
    if (length(unique(folds)) < 2L) stop("`folds` must define at least two validation folds.", call. = FALSE)
    nfold <- folds
    fold_label <- "user_supplied_folds"
  }
  cv <- gstat::krige.cv(f, locations = x@data, model = x@model, nfold = nfold, nmax = nmax)
  res <- as.numeric(cv$residual)
  obs <- as.numeric(cv$observed)
  pred <- as.numeric(cv$var1.pred)
  keep <- is.finite(res) & is.finite(obs) & is.finite(pred)
  if (!any(keep)) stop("Cross-validation returned no finite predictions.", call. = FALSE)
  rmse <- sqrt(mean(res[keep]^2)); mae <- mean(abs(res[keep])); me <- mean(res[keep])
  r2 <- if (sum(keep) >= 3L && stats::sd(obs[keep]) > 0 && stats::sd(pred[keep]) > 0) stats::cor(obs[keep], pred[keep])^2 else NA_real_
  z <- if ("zscore" %in% names(cv)) as.numeric(cv$zscore) else rep(NA_real_, nrow(cv))
  zk <- is.finite(z)
  mean_z <- if (any(zk)) mean(z[zk]) else NA_real_
  rms_z <- if (any(zk)) sqrt(mean(z[zk]^2)) else NA_real_
  coverage_95 <- if ("var1.var" %in% names(cv)) {
    se <- sqrt(pmax(as.numeric(cv$var1.var), 0)); ck <- keep & is.finite(se)
    if (any(ck)) mean(abs(res[ck]) <= 1.96 * se[ck]) else NA_real_
  } else NA_real_
  diag <- data.frame(metric = c("rmse", "mae", "mean_error", "prediction_r2", "mean_zscore",
                                "rms_zscore", "coverage_95", "n_validated"),
                     value = c(rmse, mae, me, r2, mean_z, rms_z, coverage_95, sum(keep)), stringsAsFactors = FALSE)
  .sh_spatial_object(x@data, predictions = cv, variogram = x@variogram, model = x@model,
                     diagnostics = diag, method = "cross_validation", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(folding = fold_label, nmax = nmax,
                                                                  caution = "leave_one_out_is_not_spatial_block_cross_validation_when_folds_are_omitted")))
}

#' Identify local spatial clusters and outliers
#'
#' Local Moran statistics are accompanied by multiple-testing-adjusted p-values
#' and high-high, low-low, high-low, or low-high labels. These labels are local
#' association diagnostics, not proof of a management effect.
#'
#' @param x A `SoilHealthSpatial` point object.
#' @param k Number of nearest neighbours.
#' @param style Spatial weights style.
#' @param alpha Significance level applied after p-value adjustment.
#' @param p_adjust Multiplicity adjustment method passed to `stats::p.adjust()`.
#' @return A `SoilHealthSpatial` object whose predictions contain local diagnostics.
#' @export
soilhealth_hotspots <- function(x, k = 4L, style = "W", alpha = 0.05, p_adjust = "BH") {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("spdep", "local spatial association diagnostics")
  .sh_spatial_projected(x@data, "Local spatial association")
  k <- as.integer(k)
  if (length(k) != 1L || is.na(k) || k < 1L || k >= nrow(x@data)) stop("`k` must be between 1 and n_locations - 1.", call. = FALSE)
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1) stop("`alpha` must be in (0, 1).", call. = FALSE)
  if (!p_adjust %in% stats::p.adjust.methods) stop("`p_adjust` must be a method supported by stats::p.adjust().", call. = FALSE)
  coords <- sf::st_coordinates(x@data)
  nb <- spdep::knn2nb(spdep::knearneigh(coords, k = k))
  lw <- spdep::nb2listw(nb, style = style, zero.policy = FALSE)
  vals <- as.numeric(x@data[[x@response]])
  lm <- spdep::localmoran(vals, lw, zero.policy = FALSE)
  p_col <- grep("^Pr", colnames(lm))
  if (!length(p_col)) stop("Local Moran output does not contain a p-value column.", call. = FALSE)
  p_raw <- as.numeric(lm[, p_col[1L]])
  p_adj <- stats::p.adjust(p_raw, method = p_adjust)
  lagv <- spdep::lag.listw(lw, vals, zero.policy = FALSE)
  centered <- vals - mean(vals)
  lag_centered <- lagv - mean(vals)
  cluster <- rep("not_significant", length(vals))
  sig <- is.finite(p_adj) & p_adj <= alpha
  cluster[sig & centered >= 0 & lag_centered >= 0] <- "high_high"
  cluster[sig & centered < 0 & lag_centered < 0] <- "low_low"
  cluster[sig & centered >= 0 & lag_centered < 0] <- "high_low"
  cluster[sig & centered < 0 & lag_centered >= 0] <- "low_high"
  out <- x@data
  out$local_moran_i <- as.numeric(lm[, 1L])
  z_col <- grep("^Z", colnames(lm))
  out$local_moran_z <- if (length(z_col)) as.numeric(lm[, z_col[1L]]) else NA_real_
  out$local_moran_p <- p_raw
  out$local_moran_p_adjusted <- p_adj
  out$spatial_lag <- lagv
  out$cluster <- cluster
  diag <- data.frame(metric = c("n_significant", "alpha", "k"), value = c(sum(sig), alpha, k), stringsAsFactors = FALSE)
  .sh_spatial_object(x@data, predictions = out, variogram = x@variogram, model = x@model,
                     diagnostics = diag, method = "hotspots", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(k = k, weights_style = style, alpha = alpha,
                                                                  p_adjust = p_adjust,
                                                                  interpretation = "local_association_diagnostic_not_causal")))
}

#' Convert kriging predictions to estimate and uncertainty rasters
#'
#' @param x A `SoilHealthSpatial` object returned by [soilhealth_krige()].
#' @return A `SoilHealthSpatial` object whose `predictions` property is a named
#'   list containing `estimate`, `variance`, and `standard_error` SpatRaster objects.
#' @export
soilhealth_map <- function(x) {
  if (!.sh_is_spatial(x)) stop("`x` must be a SoilHealthSpatial object.", call. = FALSE)
  .sh_require_namespace("terra", "raster soil health maps")
  .sh_require_namespace("sf", "raster soil health maps")
  pred <- x@predictions
  if (!inherits(pred, "sf") || !all(c("prediction", "prediction_variance", "prediction_se") %in% names(pred))) {
    stop("`soilhealth_map()` requires a SoilHealthSpatial object returned by soilhealth_krige().", call. = FALSE)
  }
  xy <- sf::st_coordinates(pred)
  d <- data.frame(x = xy[, 1L], y = xy[, 2L], estimate = pred$prediction,
                  variance = pred$prediction_variance, standard_error = pred$prediction_se)
  crs_wkt <- sf::st_crs(pred)$wkt
  make_raster <- function(cols) {
    tryCatch(terra::rast(d[cols], type = "xyz", crs = crs_wkt), error = function(e) {
      stop("Raster conversion requires predictions on a regular x-y grid. Use soilhealth_spatial_grid() before kriging or retain the sf predictions directly.", call. = FALSE)
    })
  }
  estimate <- make_raster(c("x", "y", "estimate"))
  variance <- make_raster(c("x", "y", "variance"))
  standard_error <- make_raster(c("x", "y", "standard_error"))
  rasters <- list(estimate = estimate, variance = variance, standard_error = standard_error)
  diag <- data.frame(metric = c("n_cells", "mean_prediction", "mean_standard_error"),
                     value = c(terra::ncell(estimate), mean(pred$prediction, na.rm = TRUE), mean(pred$prediction_se, na.rm = TRUE)),
                     stringsAsFactors = FALSE)
  .sh_spatial_object(x@data, predictions = rasters, variogram = x@variogram, model = x@model,
                     diagnostics = diag, method = "map", response = x@response,
                     coordinates = x@coordinates,
                     metadata = utils::modifyList(x@metadata, list(map_layers = c("estimate", "variance", "standard_error"),
                                                                  map_uncertainty_required = TRUE)))
}
