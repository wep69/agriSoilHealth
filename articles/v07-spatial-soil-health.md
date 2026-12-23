# Spatial Soil Health: Dependence, Variograms, Kriging, and Uncertainty

## Scope

Version 0.7.0 adds a spatial layer without making spatial system
libraries mandatory for the package core. The spatial workflow is
intended for georeferenced soil-health indicators, soil-function scores,
or integrated indices when the sampling support and coordinate reference
system are scientifically defensible.

The central sequence is:

1.  declare coordinates and CRS;
2.  preserve one response observation per location;
3.  diagnose global or local spatial association;
4.  estimate the empirical variogram;
5.  fit and inspect a variogram model;
6.  validate the geostatistical prediction model;
7.  krige to an explicit prediction grid;
8.  report uncertainty together with the prediction surface.

Kriging does not create experimental replication. A smooth map is not
evidence of a treatment effect.

## Simulated teaching data

The included spatial dataset is deterministic and explicitly simulated.
It contains 100 sampling locations on a regular 20 m grid in a projected
SIRGAS 2000 / UTM zone 25S coordinate system (EPSG:31985).

``` r

p <- system.file("extdata", "soilhealth_spatial_demo.csv",
                 package = "agriSoilHealth")
d <- utils::read.csv(p, stringsAsFactors = FALSE)
head(d)
#>   sample_id          site    x_m     y_m soil_health_index soc_score
#> 1     SP001 SIM_SPATIAL_A 200000 9230000          0.383281  0.300150
#> 2     SP002 SIM_SPATIAL_A 200020 9230000          0.408721  0.333717
#> 3     SP003 SIM_SPATIAL_A 200040 9230000          0.420929  0.359592
#> 4     SP004 SIM_SPATIAL_A 200060 9230000          0.427395  0.377085
#> 5     SP005 SIM_SPATIAL_A 200080 9230000          0.440013  0.393177
#> 6     SP006 SIM_SPATIAL_A 200100 9230000          0.466031  0.416085
#>   structure_score crs_epsg simulated
#> 1        0.428057    31985      TRUE
#> 2        0.439611    31985      TRUE
#> 3        0.447812    31985      TRUE
#> 4        0.460595    31985      TRUE
#> 5        0.483203    31985      TRUE
#> 6        0.513022    31985      TRUE
```

The file provides a simulated integrated soil-health index and two
simulated component scores. It is for software teaching and regression
testing only.

## CRS-aware point data

``` r

s <- soilhealth_spatial(
  d,
  response = "soil_health_index",
  coordinates = c("x_m", "y_m"),
  crs = 31985
)
s@metadata
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:14:28 UTC"
#> 
#> $source
#> [1] "spatial_analysis"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $source_crs
#> [1] "EPSG:31985"
#> 
#> $transformed
#> [1] FALSE
#> 
#> $projected
#> [1] TRUE
#> 
#> $n_locations
#> [1] 100
```

The package requires an explicit CRS. Longitude and latitude can be
stored, but distance-based functions reject geographic coordinates until
they are transformed to a projected CRS with meaningful linear units.

``` r

geo <- data.frame(
  longitude = c(-35.70, -35.69, -35.68, -35.67),
  latitude = c(-6.97, -6.96, -6.97, -6.96),
  value = c(0.42, 0.51, 0.49, 0.61)
)
g <- soilhealth_spatial(
  geo, response = "value",
  coordinates = c("longitude", "latitude"),
  crs = 4326, target_crs = 31985
)
g@crs
#> [1] "EPSG:31985"
```

## Global spatial autocorrelation

Global Moran’s I is a diagnostic for dependence under a declared
neighbour graph. It is not a causal test.

``` r

moran <- soilhealth_spatial_autocorrelation(s, method = "knn", k = 4)
moran@diagnostics
#>        metric         value
#> 1     moran_i  9.615673e-01
#> 2  expected_i -1.010101e-02
#> 3  variance_i  4.600795e-03
#> 4     z_value  1.432523e+01
#> 5     p_value  1.522208e-46
#> 6 n_locations  1.000000e+02
```

The neighbour definition is part of the result provenance because
different spatial weights can answer different questions.

## Empirical variogram

``` r

vg <- soilhealth_variogram(s)
head(vg@variogram)
#>    np     dist        gamma dir.hor dir.ver   id
#> 1 180 20.00000 0.0004768417       0       0 var1
#> 2 162 28.28427 0.0009900558       0       0 var1
#> 3 448 43.03516 0.0022285716       0       0 var1
#> 4 268 58.36109 0.0039645552       0       0 var1
#> 5 252 63.24555 0.0046835612       0       0 var1
#> 6 224 72.11103 0.0060427535       0       0 var1
```

Variogram bins should be interpreted in relation to the sampling
geometry. A fitted range that exceeds the spatial extent or a singular
fit should not be accepted merely because software returned
coefficients.

Where directional structure is scientifically plausible, inspect it
explicitly rather than allowing an isotropic model to hide it.

``` r

vg_dir <- soilhealth_variogram(s, alpha = c(0, 45, 90, 135), tol_hor = 22.5)
unique(vg_dir@variogram$dir.hor)
#> [1]   0  45  90 135
```

A multi-direction object is a diagnostic.
[`soilhealth_spatial_model()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
requires the analyst to return to an omnidirectional variogram or select
one defensible direction instead of silently averaging directions.

## Variogram model

``` r

vm <- soilhealth_spatial_model(vg, model = "Exp")
#> Warning: Variogram model fitting did not converge (model = Exp, fit_method = 7;
#> gstat reported: No convergence after 200 iterations: try different initial
#> values?). The fitted parameters may be unreliable -- a common cause is a sill
#> not reached within the cutoff or an unmodelled trend. Inspect the empirical
#> variogram, consider a larger cutoff, a trend formula, another model or
#> fit_method, or supply nugget/psill/range starting values. Status recorded in
#> metadata$variogram_fit_status = "no_convergence".
vm@model
#>   model        psill    range
#> 1   Nug 0.0004346009    0.000
#> 2   Exp 0.0879774978 1228.274
vm@diagnostics
#>          metric        value
#> 1       fit_sse 1.789398e-06
#> 2  singular_fit 0.000000e+00
#> 3 fit_converged 0.000000e+00
```

The current API supports spherical, exponential, Gaussian, and Matern
starting families through `gstat`. Model choice should consider
empirical shape, scientific scale, validation, and stability rather than
a single fit statistic.

## Prediction grid and kriging

``` r

grid <- soilhealth_spatial_grid(vm, cellsize = 20)
kr <- soilhealth_krige(vm, newdata = grid)
#> [using ordinary kriging]
head(kr@predictions[c("prediction", "prediction_variance", "prediction_se")])
#> Simple feature collection with 6 features and 3 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 200010 ymin: 9230010 xmax: 200110 ymax: 9230010
#> Projected CRS: SIRGAS 2000 / UTM zone 25S
#>   prediction prediction_variance prediction_se               geometry
#> 1  0.3970282         0.001344180    0.03666306 POINT (200010 9230010)
#> 2  0.4156817         0.001343760    0.03665733 POINT (200030 9230010)
#> 3  0.4252345         0.001343229    0.03665009 POINT (200050 9230010)
#> 4  0.4348402         0.001343162    0.03664917 POINT (200070 9230010)
#> 5  0.4546299         0.001343152    0.03664904 POINT (200090 9230010)
#> 6  0.4867123         0.001343162    0.03664917 POINT (200110 9230010)
```

The prediction variance is retained at every grid point. It should be
inspected with the estimate rather than hidden from the final product.

## Cross-validation

``` r

cv_loo <- soilhealth_spatial_cv(vm)
cv_loo@diagnostics
#>          metric         value
#> 1          rmse  5.332927e-03
#> 2           mae  4.176314e-03
#> 3    mean_error -1.487395e-04
#> 4 prediction_r2  9.977374e-01
#> 5   mean_zscore -1.740841e-03
#> 6    rms_zscore  1.277064e-01
#> 7   coverage_95  1.000000e+00
#> 8   n_validated  1.000000e+02
cv_loo@metadata$folding
#> [1] "leave_one_out_not_spatially_blocked"
```

Leave-one-out validation is explicitly labelled as not spatially
blocked. Where spatial transfer performance is important, users should
supply folds that reflect the intended spatial separation. The
diagnostic table includes prediction error, prediction R-squared,
standardized-residual summaries, and empirical 95% interval coverage
where kriging variances are available.

``` r

# Five deterministic example folds. In research applications these should be
# defined from the spatial validation design, not from row order.
folds <- rep(1:5, length.out = nrow(vm@data))
cv_fold <- soilhealth_spatial_cv(vm, folds = folds)
cv_fold@metadata$folding
#> [1] "user_supplied_folds"
```

## Local spatial association

``` r

hot <- soilhealth_hotspots(s, k = 4, alpha = 0.05, p_adjust = "BH")
table(hot@predictions$cluster)
#> 
#>       high_high         low_low not_significant 
#>              19              10              71
```

The high-high and low-low labels identify local association patterns
after multiplicity adjustment. They are not evidence that management
caused a local cluster.

## Estimate and uncertainty maps

``` r

map_obj <- soilhealth_map(kr)
names(map_obj@predictions)
#> [1] "estimate"       "variance"       "standard_error"
terra::global(map_obj@predictions$estimate, "mean", na.rm = TRUE)
#>               mean
#> estimate 0.5490731
terra::global(map_obj@predictions$standard_error, "mean", na.rm = TRUE)
#>                    mean
#> standard_error 0.036644
```

The mapping function returns three raster layers together: estimate,
variance, and standard error. This pairing is intentional and is part of
the scientific contract of the 0.7.0 spatial module.

## Working with component scores

Spatial analysis does not require an integrated index. The same support
can be analysed for a component score.

``` r

soc_space <- soilhealth_spatial(
  d, response = "soc_score",
  coordinates = c("x_m", "y_m"), crs = 31985
)
soc_space@response
#> [1] "soc_score"
```

This is generally preferable when the scientific question concerns a
specific soil function or indicator rather than an aggregate health
score.

## Interpretation checklist

Before publishing a spatial soil-health map, verify that:

- the CRS and units are explicit;
- coordinates correspond to the actual sampling support;
- duplicate coordinates have not been silently averaged;
- anisotropy or directional structure has been considered when
  scientifically plausible;
- the empirical variogram has adequate lag support;
- the fitted model is not accepted solely from software convergence;
- validation reflects the intended prediction task;
- estimate and uncertainty maps are reported together;
- interpolation is not presented as additional experimental replication;
- treatment inference is performed with an experimental model
  appropriate to the design.
