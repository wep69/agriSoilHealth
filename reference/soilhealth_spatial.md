# Spatial Soil Health Diagnostics, Geostatistics, and Mapping

Creates CRS-aware soil-health point objects, evaluates spatial
dependence, estimates and fits variograms, performs kriging and
geostatistical validation, identifies local spatial association
patterns, and converts regular-grid predictions into paired estimate and
uncertainty rasters.

## Usage

``` r
soilhealth_spatial(x, response = "value",
  coordinates = c("longitude", "latitude"), crs, indicator = NULL,
  target_crs = NULL)

soilhealth_spatial_autocorrelation(x, method = c("knn", "distance"),
  k = 4L, distance = NULL, style = "W")

soilhealth_variogram(x, formula = NULL, cutoff = NULL, width = NULL,
  cloud = FALSE, alpha = NULL, tol_hor = NULL)

soilhealth_spatial_model(x, model = c("Sph", "Exp", "Gau", "Mat"),
  nugget = NULL, psill = NULL, range = NULL, fit_method = 7L)

soilhealth_spatial_grid(x, cellsize, buffer = 0)

soilhealth_krige(x, newdata = NULL, cellsize = NULL, buffer = 0,
  formula = NULL, nmax = Inf)

soilhealth_spatial_cv(x, folds = NULL, formula = NULL, nmax = Inf)

soilhealth_hotspots(x, k = 4L, style = "W", alpha = 0.05,
  p_adjust = "BH")

soilhealth_map(x)
```

## Arguments

- x:

  A supported agriSoilHealth object or, for `soilhealth_spatial()`, a
  data frame. Spatial downstream functions require a `SoilHealthSpatial`
  object.

- response:

  Numeric response column to analyse.

- coordinates:

  Two coordinate column names.

- crs:

  Coordinate reference system accepted by
  [`sf::st_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html).
  It must be declared explicitly.

- indicator:

  Optional single indicator filter for long-format observations.

- target_crs:

  Optional target CRS used to transform the created sf object.

- method:

  Neighbour definition for global autocorrelation.

- k:

  Number of nearest neighbours.

- distance:

  Maximum distance for distance-band neighbours, in CRS units.

- style:

  Spatial weights style passed to
  [`spdep::nb2listw()`](https://r-spatial.github.io/spdep/reference/nb2listw.html).

- formula:

  Optional spatial trend formula. The default is the declared response
  against an intercept.

- cutoff:

  Optional maximum variogram lag distance.

- width:

  Optional variogram bin width.

- cloud:

  Logical; request a variogram cloud.

- alpha:

  For `soilhealth_variogram()`, optional direction or directions in
  degrees for directional variograms. For `soilhealth_hotspots()`,
  local-association significance level after multiplicity adjustment.

- tol_hor:

  Optional horizontal angular tolerance in degrees.

- model:

  Variogram model family.

- nugget,psill,range:

  Optional initial variogram parameters.

- fit_method:

  Variogram fitting method passed to
  [`gstat::fit.variogram()`](https://r-spatial.github.io/gstat/reference/fit.variogram.html).

- cellsize:

  Prediction-grid cell size in projected CRS units.

- buffer:

  Non-negative grid buffer in CRS units.

- newdata:

  Optional sf prediction locations.

- nmax:

  Maximum number of neighbouring observations used for kriging.

- folds:

  Optional user-supplied cross-validation fold labels. If omitted,
  leave-one-out validation is used and labelled as not spatially
  blocked.

- p_adjust:

  Method passed to
  [`stats::p.adjust()`](https://rdrr.io/r/stats/p.adjust.html).

## Details

Distance-based functions require a projected CRS. Longitude/latitude
data can be stored by `soilhealth_spatial()`, but variograms,
neighbour-based statistics, kriging, and local spatial association are
rejected until the data are transformed to a projected CRS with
defensible linear units.

Kriging returns prediction, prediction variance, and prediction standard
error. `soilhealth_map()` preserves this pairing by returning estimate,
variance, and standard-error rasters together. Spatial interpolation is
not a substitute for experimental replication or treatment-effect
inference.

Local Moran labels are association diagnostics.
Multiple-testing-adjusted p-values are retained, and cluster labels must
not be interpreted as causal management effects without a defensible
design.

## Value

Most functions return a `SoilHealthSpatial` object.
`soilhealth_spatial_grid()` returns an sf point grid. The `predictions`
property can contain sf prediction objects or, after `soilhealth_map()`,
a named list of SpatRaster objects.

## References

Moran, P. A. P. (1950). Notes on continuous stochastic phenomena.
*Biometrika*, 37(1/2), 17–23.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_data](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md),
[soilhealth_monitoring](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)

## Examples

``` r
# \donttest{
if (requireNamespace("sf", quietly = TRUE)) {
  p <- system.file("extdata", "soilhealth_spatial_demo.csv",
                   package = "agriSoilHealth")
  d <- utils::read.csv(p)
  s <- soilhealth_spatial(d, response = "soil_health_index",
                          coordinates = c("x_m", "y_m"), crs = 31985)
  s@metadata$n_locations

  # A second response can be analysed without changing the coordinate support.
  soc <- soilhealth_spatial(d, response = "soc_score",
                            coordinates = c("x_m", "y_m"), crs = 31985)
  soc@response

  # Geographic coordinates are accepted for storage but should be transformed
  # before distance-based methods.
  geo <- data.frame(lon = c(-35.70, -35.69, -35.68),
                    lat = c(-6.97, -6.96, -6.95), value = c(0.4, 0.5, 0.6))
  g <- soilhealth_spatial(geo, response = "value",
                          coordinates = c("lon", "lat"), crs = 4326,
                          target_crs = 31985)
  g@metadata$transformed
}
#> [1] TRUE

if (all(vapply(c("sf", "gstat"), requireNamespace,
               logical(1), quietly = TRUE))) {
  p <- system.file("extdata", "soilhealth_spatial_demo.csv",
                   package = "agriSoilHealth")
  d <- utils::read.csv(p)
  s <- soilhealth_spatial(d, response = "soil_health_index",
                          coordinates = c("x_m", "y_m"), crs = 31985)
  v <- soilhealth_variogram(s)
  m <- soilhealth_spatial_model(v, model = "Exp")
  k <- soilhealth_krige(m, cellsize = 20)
  k@diagnostics

  cv <- soilhealth_spatial_cv(m)
  cv@diagnostics

  folds <- rep(1:5, length.out = nrow(m@data))
  cv_block <- soilhealth_spatial_cv(m, folds = folds)
  cv_block@metadata$folding
}
#> Warning: Variogram model fitting did not converge (model = Exp, fit_method = 7; gstat reported: No convergence after 200 iterations: try different initial values?). The fitted parameters may be unreliable -- a common cause is a sill not reached within the cutoff or an unmodelled trend. Inspect the empirical variogram, consider a larger cutoff, a trend formula, another model or fit_method, or supply nugget/psill/range starting values. Status recorded in metadata$variogram_fit_status = "no_convergence".
#> [using ordinary kriging]
#> [1] "user_supplied_folds"

if (all(vapply(c("sf", "spdep"), requireNamespace,
               logical(1), quietly = TRUE))) {
  p <- system.file("extdata", "soilhealth_spatial_demo.csv",
                   package = "agriSoilHealth")
  d <- utils::read.csv(p)
  s <- soilhealth_spatial(d, response = "soil_health_index",
                          coordinates = c("x_m", "y_m"), crs = 31985)
  moran <- soilhealth_spatial_autocorrelation(s, k = 4)
  moran@diagnostics

  hot <- soilhealth_hotspots(s, k = 4)
  table(hot@predictions$cluster)

  hot_bh <- soilhealth_hotspots(s, k = 6, p_adjust = "BH")
  hot_bh@metadata$p_adjust
}
#> [1] "BH"

if (all(vapply(c("sf", "gstat", "terra"), requireNamespace,
               logical(1), quietly = TRUE))) {
  p <- system.file("extdata", "soilhealth_spatial_demo.csv",
                   package = "agriSoilHealth")
  d <- utils::read.csv(p)
  s <- soilhealth_spatial(d, response = "soil_health_index",
                          coordinates = c("x_m", "y_m"), crs = 31985)
  m <- soilhealth_spatial_model(soilhealth_variogram(s), model = "Exp")
  k <- soilhealth_krige(m, cellsize = 20)
  maps <- soilhealth_map(k)
  names(maps@predictions)

  terra::ncell(maps@predictions$estimate)

  terra::global(maps@predictions$standard_error, "mean", na.rm = TRUE)
}
#> Warning: Variogram model fitting did not converge (model = Exp, fit_method = 7; gstat reported: No convergence after 200 iterations: try different initial values?). The fitted parameters may be unreliable -- a common cause is a sill not reached within the cutoff or an unmodelled trend. Inspect the empirical variogram, consider a larger cutoff, a trend formula, another model or fit_method, or supply nugget/psill/range starting values. Status recorded in metadata$variogram_fit_status = "no_convergence".
#> [using ordinary kriging]
#>                    mean
#> standard_error 0.036644
# }
```
