# agriSoilHealth 1.0.0 release summary

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release purpose

Version 1.0.0 is the first stable consolidation of the scientific
workflow developed from versions 0.1.0 through 0.9.0. It freezes the
current public API and teaching-data contracts and adds release
engineering, numerical smoke controls, integration tests,
reproducibility documentation, and a complete foundations-to-advanced
tutorial. It does not introduce a hidden new estimator or change the
package principle that an integrated soil-health index is optional.

## Consolidated scientific layers

1.  Typed soil-health data, experimental design, sampling hierarchy,
    units, depth, analytical methods, QC, and analysis planning.
2.  Context-aware reference populations, benchmarks, percentiles, and
    transparent indicator scoring.
3.  Redundancy diagnostics, PCA/factor/cluster MDS, selection stability,
    soil functions, multifunctionality, and optional integrated indices.
4.  Fixed, mixed, repeated-measures, split-plot, contrast, effect-size,
    diagnostic, and classical MANOVA workflows.
5.  Cluster-aware bootstrap, full-pipeline propagation, sensitivity
    scenarios, ranking stability, and probability of superiority.
6.  Temporal baseline, paired change, trajectories, trends, monitoring,
    and minimum detectable mean change.
7.  CRS-aware spatial diagnosis, variograms, geostatistical models,
    kriging, spatial validation, hotspots, and estimate/uncertainty
    maps.
8.  Respiration, microbial biomass, enzymes, user-mapped PLFA, processed
    microbiome summaries, diversity, and pre-scored biological
    functions.
9.  Integrated non-causal diagnosis, limiting components, provenance,
    reporting, dashboards, tidy extraction, and CSV/RDS export.

## Stable source surface

- Version: 1.0.0
- Public exports: 122
- Package R files: 24
- `test-*.R` files: 72
- Test helper R files: 5
- Progressive vignettes: 11
- Frozen teaching CSV datasets: 7
- Files covered by the final internal source manifest: 189
- Total files in the sealed source tree including the manifest: 190
- R minimum: 4.3.0

The exact API is frozen in `tests/testthat/test-api-stability-100.R`.
Historical version tests were retained as compatibility tests, while
`test-version-100.R` is the exact stable-version gate.

## New 1.0.0 release assets

- `vignettes/v10-foundations-to-advanced-tutorial.Rmd`
- `tests/testthat/test-version-100.R`
- `tests/testthat/test-api-stability-100.R`
- `tests/testthat/test-integration-100.R`
- `tests/testthat/test-dataset-freeze-100.R`
- `tools/preflight_release.R`
- `tools/numerical_smoke.R`
- `tools/verify_datasets.R`
- `tools/validate_static.py`
- `API_STABILITY.md`
- `REPRODUCIBILITY.md`
- `NUMERICAL_VALIDATION.md`
- `RELEASE_CHECKLIST.md`
- `LOCAL_VALIDATION.md`

## Frozen teaching data

Seven deterministic teaching datasets are distributed under
`inst/extdata/`. Exact file identity is controlled by
`DATASET_MANIFEST_SHA256.txt`. The 1.0.0 source also provides
`tools/verify_datasets.R`, which regenerates the seven datasets from
`data-raw/` in an isolated temporary directory and compares their
scientific content with the frozen release copies. Numeric regeneration
comparisons use a documented tolerance of `1e-6`; exact file bytes
remain governed by SHA-256.

## Static consolidation result

The final pre-manifest source passes:

``` text
STATIC VALIDATION PASSED
checks: 999 exports: 122 R files: 24 tests: 72 vignettes: 11
```

The validator includes API definition/documentation checks, repeated
usage coverage of exported functions, source delimiter and string-escape
checks, teaching-data structure and SHA checks, historical guardrails,
release tests, stable tutorial boundaries, and absence of provisional
markers.

## Executable validation status

The construction environment does not contain R/Rscript, and external
repository installation is blocked. Consequently, archives produced here
are deterministic source archives and are not represented as
`R CMD build` package tarballs.

The stable release becomes executable-validated only when
`LOCAL_VALIDATION.md` is completed on an immutable source snapshot. The
required sequence includes R parsing, data regeneration, full
`testthat`, known-answer numerical controls, optional-backend checks,
all eleven vignettes, report/export tests, `R CMD build`,
`R CMD check --as-cran` on that exact tarball, clean reinstall of the
checked tarball, repetition of numerical smoke tests, and final SHA-256
registration.

## Scientific boundaries retained

- No automatic universal integrated index.
- No universal soil-health classification thresholds.
- No causal interpretation of diagnostic attribution.
- No conversion of subsamples, repeated rows, pixels, or interpolated
  cells into experimental replication.
- No conflation of deterministic sensitivity scenarios with confidence
  intervals.
- No conflation of MDS stability with complete uncertainty propagation.
- No use of spatial interpolation as treatment-effect evidence.
- No treatment of MDC as a laboratory detection limit.
- No universal PLFA biomarker dictionary.
- No raw 16S/ITS bioinformatics in the package core.
- No direct aggregation of heterogeneous raw biological assays into a
  soil-health function score.

## Release recommendation

Treat the deterministic 1.0.0 source archives as the frozen candidate
source. Run the complete local protocol before scientific release,
institutional archiving, CRAN-like submission, or use as a validated
software artifact. Archive the `R CMD check` log,
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html), dependency
versions, final tarball, and final tarball SHA-256 together.
