# agriSoilHealth 0.2.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Scope completed

Version 0.2.0 implements the Context, Reference Systems, and Indicator
Scoring milestone on top of the frozen 0.1.0 scientific-data foundation.

## New S7 classes

### `SoilHealthReference`

Stores:

- empirical reference observations;
- context-stratified benchmark summary;
- reference type;
- stratum variables;
- reference context metadata;
- minimum eligible reference size and provenance.

### `SoilHealthScores`

Stores:

- row-aligned observed values and indicator scores;
- scoring method;
- scoring status;
- direction or explicit rule type;
- reference percentile and sample size when applicable;
- scoring-rule unit when applicable;
- reference object metadata;
- package provenance.

## New public API

### Context

- [`soilhealth_context()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_context.md)

### Reference construction and query

- [`soilhealth_reference()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md)
- [`soilhealth_reference_local()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md)
- [`soilhealth_reference_group()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md)
- [`soilhealth_benchmark()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md)
- [`soilhealth_percentile()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md)

Supported reference labels:

- local;
- group;
- paired external reference data;
- historical external reference data;
- user-supplied external reference data.

The paired label preserves provenance of an externally supplied paired
reference dataset. Paired inferential modelling is not implemented in
0.2.0.

### Indicator scoring

- [`soilhealth_score()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_reference()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_more()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_less()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_optimum()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_range()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_fuzzy()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
- [`soilhealth_score_custom()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)

## Scientific invariants

1.  Empirical references are comparison populations, not universal
    sufficiency thresholds.
2.  Reference distributions are not pooled across mixed units unless
    explicit compatible harmonisation is requested.
3.  Reference eligibility is retained in the benchmark table and
    requires `n >= min_n` for percentile scoring.
4.  Percentile scoring is automatic only for registry directions `more`
    and `less`.
5.  `optimum`, `range`, `context`, and `none` do not receive an
    automatic empirical score.
6.  Explicit scoring rules must operate in one declared or already
    harmonised unit.
7.  Rule-based scoring refuses mixed units unless a target unit is
    declared and a compatible registered conversion exists.
8.  Unregistered indicators can use custom rules only when unit handling
    is already scientifically resolved by the user.
9.  Scores remain indicator-level in 0.2.0.
10. No MDS selection, soil-function aggregation, integrated soil health
    index, treatment model, uncertainty propagation, temporal model, or
    spatial model is part of this release.

## Reference summary

For every indicator and declared context stratum, the reference object
stores:

- unit;
- `n`;
- mean;
- standard deviation;
- minimum;
- maximum;
- requested empirical quantiles;
- eligibility according to `min_n`.

## Percentile definition

The default tie rule is midrank:

``` text
percentile = [count(reference < x) + 0.5 * count(reference == x)] / n
```

Alternative upper and lower empirical-CDF conventions are available.

## Scoring definitions

### More is better

Linear scoring uses:

``` text
score = (x - low) / (high - low)
```

with optional clipping to `[0, 1]`.

### Less is better

``` text
score_less = 1 - score_more
```

### Optimum

Triangular and Gaussian decline around an explicit optimum are
available.

### Ideal range

The ideal interval receives score 1, with linear decline to zero at
explicit outer bounds.

### Fuzzy

A trapezoidal membership function with anchors `a < b <= c < d` is
available.

### Custom

A user function may return one numeric score per value. Non-finite
results are rejected and optional clipping is available.

## Testing additions

The 0.2.0 tests cover:

- context availability and required-context failure;
- local reference construction;
- group reference construction;
- paired, historical, and user reference provenance;
- minimum reference-size eligibility;
- mixed-unit reference rejection;
- empirical percentile bounds;
- automatic conversion to a harmonised reference unit;
- more-is-better and less-is-better scoring;
- refusal to infer pH optimum from the reference distribution;
- linear and logistic monotonic scoring;
- optimum, range, and fuzzy geometry;
- custom scoring length and bounds;
- rule-based scoring;
- explicit rule-unit conversion;
- refusal to mix units silently;
- score provenance.

## Validation status

Static source validation passes. R runtime validation remains mandatory
according to `LOCAL_VALIDATION.md` because this environment could not
install R.
