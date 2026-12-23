# agriSoilHealth 0.3.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and validation claims below
> are not the current state of the package (135 exports, 12 vignettes,
> development version in `DESCRIPTION`); see `RELEASE_STATUS.md` for the
> executed current numbers. Kept for provenance; excluded from the
> built tarball.


## Scope

Version 0.3.0 implements the synthesis layer planned after context-aware scoring. It intentionally stops before inferential treatment modelling.

## New S7 classes

### `SoilHealthMDS`

Stores selected indicators, full candidates, selection method, optional stability table, diagnostics, and provenance.

### `SoilHealthFunctions`

Stores function scores, complete indicator-to-function mapping, aggregation method, and provenance.

### `SoilHealthIndex`

Stores optional integrated scores, method, feature weights, completeness, and provenance.

## New MDS API

- `soilhealth_screen()`
- `soilhealth_redundancy()`
- `soilhealth_mds()`
- `soilhealth_mds_pca()`
- `soilhealth_mds_factor()`
- `soilhealth_mds_cluster()`
- `soilhealth_mds_stability()`
- `soilhealth_mds_compare()`

### PCA MDS algorithm

1. Build one unit-by-indicator matrix.
2. Reject duplicate unit-indicator records unless explicit aggregation was requested.
3. Remove constant indicators from the internal PCA matrix.
4. Handle missing values by complete cases or declared median imputation.
5. Standardise indicators by default.
6. Retain components with eigenvalue at least `eigen_min` and extend through leading components until `cumulative` variance is met.
7. Within each retained component, nominate variables whose absolute loading is at least `loading_fraction` of that component's largest absolute loading.
8. Resolve highly correlated nominated indicators at `corr_threshold` using retained-component loading importance with deterministic alphabetical tie breaking.
9. Store eigenvalues, explained variance, retained components, candidates, removed redundant variables, correlations, and settings.

### Common-factor MDS

1. Build the same unit-by-indicator matrix and apply declared missing-value handling.
2. Require an identifiable common-factor model.
3. Use a user-declared factor count or a constrained eigenvalue-above-one default.
4. Fit `stats::factanal()` with declared rotation.
5. Nominate high-loading indicators within each factor.
6. Resolve redundant nominees using communality with deterministic tie breaking.
7. Store loadings, uniquenesses, factor candidates, correlations, and all settings.

### Correlation-cluster MDS

1. Build the unit-by-indicator matrix.
2. Calculate declared Pearson or Spearman correlation.
3. Convert to distance `1 - |r|`.
4. Apply average-linkage hierarchical clustering.
5. Cut the tree at `1 - corr_threshold`.
6. Select one representative per cluster using highest mean absolute within-cluster correlation and deterministic alphabetical tie breaking.

### Bootstrap stability

Sampling units are resampled with replacement. Inclusion probability is the proportion of successful MDS fits containing an indicator. The function preserves and restores the caller's random-number state.

## New soil-function API

- `soilhealth_function()`
- `soilhealth_function_score()`
- `soilhealth_functions()`
- `soilhealth_function_profile()`
- `soilhealth_multifunction()`

The package registry supplies the default many-to-many mapping. Custom mappings can provide positive weights. MDS objects can restrict eligible indicators before function aggregation.

Supported function aggregation:

- weighted arithmetic mean;
- weighted geometric mean;
- limiting/minimum score.

Threshold-based multifunctionality reports both mean function score and the proportion of available functions meeting a declared threshold.

## New integrated-index API

- `soilhealth_weights()`
- `soilhealth_index()`
- `soilhealth_index_linear()`
- `soilhealth_index_pca()`
- `soilhealth_index_entropy()`
- `soilhealth_index_fuzzy()`
- `soilhealth_index_topsis()`
- `soilhealth_index_custom()`
- `soilhealth_index_compare()`

### Weights

- Equal weights: neutral default.
- PCA-derived weights: absolute loading importance across leading components, weighted by explained variance.
- Entropy weights: relative information dispersion across units.

PCA and entropy weights are descriptive and are not interpreted as causal or agronomic importance weights.

### Aggregation

- Weighted arithmetic mean.
- Weighted geometric mean.
- Limiting/minimum feature score.
- TOPSIS relative closeness.
- Custom bounded function.

`soilhealth_index_fuzzy()` aggregates already computed fuzzy membership scores; it does not infer fuzzy membership functions.

## Guardrails

- Integrated inputs must already be scaled to `[0, 1]`.
- One score per unit-feature combination is required.
- Index completeness is recorded per unit.
- TOPSIS requires complete feature profiles.
- Data-driven weights are separated from agronomic interpretation.
- MDS and index summaries do not generate treatment p-values in 0.3.0.
- Full uncertainty propagation remains 0.5.0.

## Documentation and tests

Version 0.3.0 adds a fourth progressive vignette and four dedicated test files covering MDS, soil functions, integrated indices, and scope boundaries.
