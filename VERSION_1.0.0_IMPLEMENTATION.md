# agriSoilHealth 1.0.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Purpose

Version 1.0.0 is the consolidation release of the public scientific
workflow implemented from 0.1.0 through 0.9.0. It does not add a new
inferential method. Its purpose is to freeze the API, deterministic
teaching data, validation assets, documentation sequence, numerical
smoke tests, and release engineering needed for a reproducible first
stable release.

## Scientific layers frozen in 1.0.0

1.  Data semantics, design, sampling hierarchy, units, depth, methods,
    QC, and planning.
2.  Context, reference populations, benchmarks, percentiles, and
    transparent scoring.
3.  Indicator screening, redundancy, MDS, MDS stability, soil functions,
    multifunctionality, and optional integrated indices.
4.  Fixed, mixed, repeated-measures, split-plot, contrast, effect-size,
    diagnostic, and MANOVA workflows.
5.  Bootstrap, full-pipeline propagation, deterministic sensitivity
    scenarios, ranking stability, and probability of superiority.
6.  Temporal baselines, paired change, trajectories, trends, monitoring
    summaries, and minimum detectable mean change.
7.  CRS-aware spatial diagnostics, variograms, geostatistical models,
    kriging, spatial validation, hotspots, and estimate/uncertainty
    maps.
8.  Respiration, microbial biomass, enzymes, PLFA, descriptive
    diversity, processed microbiome tables, and pre-scored biological
    functions.
9.  Integrated but non-causal diagnosis, limiting components, diagnostic
    attribution, explanation, reporting, dashboard snapshots,
    provenance, and export.

## Stable API policy

The 1.0.0 NAMESPACE is treated as a frozen public surface.
`tests/testthat/test-api-stability-100.R` stores the complete expected
export set. Removing or renaming an exported symbol requires an explicit
deprecation cycle in a later release. Additions remain possible, but any
intentional API change must update the stability test, NEWS, and the
release specification together.

## Frozen deterministic data

The following files under `inst/extdata/` are deterministic teaching
data and are not experimental evidence:

- `soilhealth_demo.csv`
- `soilhealth_longitudinal_demo.csv`
- `soilhealth_spatial_demo.csv`
- `soilhealth_biology_demo.csv`
- `soilhealth_plfa_demo.csv`
- `soilhealth_plfa_marker_map.csv`
- `soilhealth_microbiome_demo.csv`

Their SHA-256 hashes are frozen in
`inst/extdata/DATASET_MANIFEST_SHA256.txt`. Any future change to a
teaching dataset is a deliberate data-version change and must update the
manifest, NEWS, and the corresponding tests and vignette.

## New 1.0.0 validation assets

- `vignettes/v10-foundations-to-advanced-tutorial.Rmd`: complete core
  workflow from data intake to diagnosis and export, with optional
  analytical branches documented separately.
- `tests/testthat/test-version-100.R`: exact stable release version
  gate.
- `tests/testthat/test-api-stability-100.R`: complete public API
  regression gate.
- `tests/testthat/test-integration-100.R`: core cross-layer integration
  checks.
- `tests/testthat/test-dataset-freeze-100.R`: deterministic
  teaching-data structure gate.
- `tools/preflight_release.R`: local source preflight, parsing, dataset,
  dependency, and manifest checks.
- `tools/numerical_smoke.R`: deterministic numerical smoke tests after
  package installation.
- `tools/validate_static.py`: static source validator updated to the
  1.0.0 release surface.
- `LOCAL_VALIDATION.md`: detailed local validation workflow for Windows
  and Debian/Linux.
- `RELEASE_CHECKLIST.md`: auditable go/no-go checklist.
- `NUMERICAL_VALIDATION.md`: expected numerical controls and tolerances.
- `API_STABILITY.md`: compatibility policy and public API freeze.
- `REPRODUCIBILITY.md`: data, seed, provenance, artifact, and manifest
  policy.

## 1.0.0 release gates

A stable release is considered validated only after all of the following
are satisfied on the same source state:

1.  Python static validator passes without failures.
2.  All R source, test, and vignette chunks intended for execution parse
    successfully.
3.  Dataset SHA-256 manifest matches exactly.
4.  Required package dependencies are available.
5.  The installed package reports version 1.0.0.
6.  The full testthat suite passes.
7.  Numerical smoke controls pass at documented tolerances.
8.  All eleven vignettes render successfully.
9.  Optional backends are tested when installed: `nlme`, `emmeans`,
    `sf`, `terra`, `gstat`, `spdep`, and `rmarkdown`.
10. Markdown and HTML reports are generated and inspected; DOCX/PDF are
    additionally checked when Pandoc/LaTeX are available.
11. `R CMD build` creates the release tarball.
12. `R CMD check --as-cran` is run on that exact tarball in a clean
    check directory.
13. The built tarball is installed into a clean temporary library and
    the numerical smoke test is rerun against that installed artifact.
14. Tarball SHA-256 is recorded and compared with the artifact submitted
    or archived.

## Explicit scientific boundaries retained in 1.0.0

- No universal soil-health index is created automatically.
- No universal diagnostic class thresholds are supplied.
- Diagnostic attribution is not causal attribution.
- Subsamples, depth rows, repeated observations, pixels, interpolated
  cells, and technical replicates do not create experimental
  replication.
- Sensitivity scenarios are not confidence intervals.
- MDS stability is not full uncertainty propagation.
- Spatial interpolation is not treatment-effect inference.
- MDC is a design-level minimum detectable mean change, not a laboratory
  detection limit.
- PLFA group assignments are user supplied.
- Raw sequence bioinformatics is outside package scope.
- Processed microbiome diversity summaries are descriptive and do not
  solve compositional inference.

## Release status terminology

Before executable R validation, archives created outside `R CMD build`
must be called deterministic source archives. Only the artifact produced
by `R CMD build` and checked with `R CMD check --as-cran` should be
called the validated package tarball.

## Frozen dataset regeneration gate

`tools/verify_datasets.R` regenerates all seven deterministic teaching
CSV files from the scripts in `data-raw/` inside an isolated temporary
directory and compares their scientific content with the frozen copies
in `inst/extdata/`, using exact categorical comparisons and a documented
numeric tolerance of `1e-6`. Exact file identity remains the
responsibility of the SHA-256 dataset manifest. A mismatch is a
release-blocking event until the generator, frozen data, and manifest
are reconciled deliberately.
