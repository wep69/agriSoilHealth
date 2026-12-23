# agriSoilHealth 0.7.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release objective

Version 0.7.0 implements the spatial soil-health layer planned after
temporal monitoring. It supports georeferenced indicator values,
soil-function scores, and integrated soil-health indices without making
the compiled spatial R stack mandatory for users who only need the core
package.

## New S7 class

### `SoilHealthSpatial`

Properties:

- `data`: sf observations;
- `predictions`: sf prediction or diagnostic layer, or a named raster
  list;
- `variogram`: empirical gstat variogram or `NULL`;
- `model`: fitted variogram model or `NULL`;
- `diagnostics`: compact numeric diagnostics;
- `method`: spatial stage identifier;
- `response`: response column;
- `coordinates`: original coordinate columns;
- `crs`: retained CRS description;
- `metadata`: provenance and method settings.

## Exported functions

### `soilhealth_spatial()`

Creates CRS-aware point data. It requires exactly two coordinate columns
and an explicit CRS. Duplicate coordinate pairs are rejected because
automatic averaging would alter sampling support. Long-format indicator
data can be filtered with `indicator`. Optional `target_crs` allows
explicit reprojection.

### `soilhealth_spatial_autocorrelation()`

Computes global Moran’s I using k-nearest-neighbour or distance-band
weights. The neighbour definition and weights style are retained in
provenance.

### `soilhealth_variogram()`

Computes an empirical variogram through optional `gstat`, with explicit
formula, cutoff, width, cloud settings, and optional directional
arguments `alpha` and `tol_hor`. Multi-direction outputs are retained as
diagnostics and are not silently averaged before model fitting.

### `soilhealth_spatial_model()`

Fits spherical, exponential, Gaussian, or Matern variogram models.
Initial nugget, partial sill, and range can be supplied. Singular-fit
state and fit SSE are retained.

### `soilhealth_spatial_grid()`

Creates a regular sf point grid with a declared cell size in projected
CRS units.

### `soilhealth_krige()`

Performs kriging using a fitted variogram model and an explicit formula.
Predictions always retain `prediction`, `prediction_variance`, and
`prediction_se`. Regression-kriging formulas require their covariates to
be present in `newdata`; materially negative prediction variances are
rejected.

### `soilhealth_spatial_cv()`

Performs geostatistical cross-validation. Leave-one-out validation is
explicitly labelled `leave_one_out_not_spatially_blocked`. User-supplied
fold labels can represent a defensible spatial validation design.
Diagnostics include RMSE, MAE, mean error, prediction R-squared,
standardized residual summaries, empirical 95% coverage, and the number
of finite validated locations.

### `soilhealth_hotspots()`

Computes local Moran diagnostics, adjusts local p-values for
multiplicity, and classifies significant high-high, low-low, high-low,
and low-high association patterns. Labels are explicitly non-causal.

### `soilhealth_map()`

Converts regular-grid kriging predictions into three `terra` rasters:
estimate, variance, and standard error. Uncertainty cannot be omitted by
this function. Raster conversion requires a regular prediction grid and
fails explicitly on irregular support.

## Scientific guardrails

1.  CRS is mandatory.
2.  Distance-based methods reject longitude/latitude CRS until
    projected.
3.  Duplicate locations are not silently averaged.
4.  Interpolation does not create experimental replication.
5.  Global and local autocorrelation statistics are diagnostics, not
    causal treatment tests.
6.  Local p-values are multiplicity adjusted.
7.  LOOCV is not labelled spatially blocked.
8.  Kriging estimate and uncertainty are retained together.
9.  Optional spatial packages remain in `Suggests`.
10. Multi-direction variograms are diagnostic until one direction or an
    omnidirectional structure is selected explicitly.
11. Regression kriging requires prediction covariates at every
    prediction location.
12. Raster conversion requires regular spatial support.
13. Advanced biological integration remains outside 0.7.0.

## Optional dependency baseline checked 2026-08-29

- sf 1.1-2
- terra 1.9-46
- gstat 2.1-6
- spdep 1.4-2

## Teaching data

`soilhealth_spatial_demo.csv` is deterministic, simulated, and contains
100 locations on a 20 m grid in EPSG:31985. It contains an integrated
soil-health score and two component scores. It is not experimental
evidence.
