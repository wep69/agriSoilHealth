# agriSoilHealth 0.7.0 release summary

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

Version 0.7.0 adds the spatial soil-health layer to the data, scoring,
synthesis, inference, uncertainty, and temporal-monitoring architecture
established in versions 0.1.0 through 0.6.0.

## New spatial layer

The release adds `SoilHealthSpatial` and nine spatial functions
covering:

- CRS-aware point creation;
- global spatial autocorrelation;
- empirical omnidirectional or directional variograms;
- fitted variogram models;
- regular prediction grids;
- ordinary or regression kriging;
- geostatistical cross-validation;
- local spatial-association diagnostics;
- paired estimate and uncertainty raster products.

A deterministic 100-location simulated teaching dataset and an eighth
progressive vignette document the complete workflow. The compiled
spatial stack remains optional through `Suggests`.

## Scientific guardrails

Important protections include mandatory CRS declaration,
projected-coordinate requirements for distance methods, rejection of
duplicated coordinate support, and explicit separation between
interpolation and experimental treatment inference.

Directional variograms are supported for anisotropy diagnostics. A
multi-direction empirical variogram cannot be passed directly to
[`soilhealth_spatial_model()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md),
preventing silent averaging across directions. Regression kriging
verifies that all trend covariates are available at prediction
locations.

Kriging always retains prediction variance and standard error.
Materially negative prediction variances are rejected.
[`soilhealth_map()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
returns estimate, variance, and standard-error rasters together and
requires regular prediction support.

Cross-validation explicitly distinguishes leave-one-out validation from
user-supplied folds. Diagnostics include RMSE, MAE, mean error,
prediction R-squared, mean and RMS standardized residuals, empirical 95%
coverage, and the number of validated locations. LOOCV is never labelled
spatially blocked.

Local Moran p-values are multiplicity adjusted before cluster labels are
assigned, and those labels remain diagnostic rather than causal.

## Backward compatibility

Legacy version tests were corrected so compatibility tests for earlier
APIs no longer require obsolete package-version strings. Only the 0.7.0
release test pins the current package version.

## Static source validation

The final pre-manifest source snapshot passes:

- **434 static checks**;
- **100 exported symbols**;
- **21 R source files**;
- **43 testthat test files**;
- **8 progressive vignettes**.

The package source is sealed with an internal SHA-256 manifest covering
**130 source files**; the complete tree contains **131 files** including
that manifest. Both TAR.GZ and ZIP archives are independently extracted
and revalidated before distribution.

## Remaining executable release gate

R and Rscript are unavailable in the current execution environment and
external package-network access is blocked. Therefore the distributed
`.tar.gz` is a deterministic source archive, not a tarball produced by
`R CMD build`.

The mandatory local gate is documented in `LOCAL_VALIDATION.md`: R
parsing, roxygen regeneration, the complete testthat suite with spatial
dependencies, eight vignette renders, clean installation, `R CMD build`,
and `R CMD check --as-cran` on the exact built tarball.
