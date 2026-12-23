# Optional Integrated Soil Health Indices

Calculates optional integrated summaries from already scaled indicator
or soil-function scores. The package preserves disaggregated results and
does not present an integrated index as a substitute for the underlying
soil functions.

## Usage

``` r
soilhealth_weights(x, method = c("equal", "entropy", "pca"),
  id_col = "sample_id", cumulative = 0.8, impute = c("median", "none"))

soilhealth_index(x,
  method = c("weighted_mean", "geometric", "minimum", "topsis"),
  weights = NULL, id_col = "sample_id", min_features = 2L)

soilhealth_index_linear(x, weights = NULL, id_col = "sample_id",
  min_features = 2L)

soilhealth_index_pca(x, id_col = "sample_id", min_features = 2L,
  cumulative = 0.8)

soilhealth_index_entropy(x, id_col = "sample_id", min_features = 2L)

soilhealth_index_fuzzy(x, weights = NULL, id_col = "sample_id",
  min_features = 2L)

soilhealth_index_topsis(x, weights = NULL, id_col = "sample_id",
  min_features = 2L)

soilhealth_index_custom(x, fun, id_col = "sample_id", min_features = 2L, ...)

soilhealth_index_compare(..., id_col = "sample_id")
```

## Arguments

- x:

  Indicator scores or soil-function scores.

- method:

  Weighting or aggregation method, according to the function.

- id_col:

  Sampling-unit identifier.

- cumulative:

  Cumulative variance used for PCA-derived weights.

- impute:

  Missing-value strategy for data-driven weights.

- weights:

  Optional named or tabular feature weights.

- min_features:

  Minimum available features required for aggregation.

- fun:

  Custom function returning one bounded score.

- ...:

  Additional arguments passed to a custom function or index comparison
  inputs.

## Value

Weighting returns a data frame. Index calculators return a
`SoilHealthIndex` object. Comparison returns aligned values and pairwise
agreement summaries.

## Details

Weights for unknown features are an error. A unit whose available
features have zero total weight receives an `NA` index with
`index_status = "zero_available_weight"` and a warning, never a silent
`NaN`.

PCA and entropy weights are descriptive data-driven weights. They do not
encode agronomic importance. `soilhealth_index_fuzzy()` aggregates
membership scores that were already created by a declared fuzzy scoring
rule. TOPSIS is a relative synthesis over the observed alternatives and
should be interpreted as such.

## References

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_functions](https://wep69.github.io/agriSoilHealth/reference/soilhealth_functions.md),
[soilhealth_uncertainty](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md),
[soilhealth_bayesian](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)

## Examples

``` r
d <- data.frame(sample_id = rep(paste0("S", 1:6), each = 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), 6),
  score = c(rbind(seq(0.2, 0.8, length.out = 6),
    seq(0.3, 0.9, length.out = 6), seq(0.4, 0.85, length.out = 6))))
soilhealth_weights(d, method = "equal")
#>               feature    weight method     level
#> 1 aggregate_stability 0.3333333  equal indicator
#> 2         respiration 0.3333333  equal indicator
#> 3                 soc 0.3333333  equal indicator
soilhealth_weights(d, method = "entropy")
#>               feature    weight  method     level
#> 1 aggregate_stability 0.3360593 entropy indicator
#> 2         respiration 0.1710369 entropy indicator
#> 3                 soc 0.4929038 entropy indicator
soilhealth_index(d)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0.3 0.41 0.52 0.63 0.74 0.85
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "weighted_mean"
#>  @ weights : 'data.frame':   3 obs. of  2 variables:
#>  .. $ feature: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ weight : num  0.333 0.333 0.333
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
soilhealth_index_linear(d)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0.3 0.41 0.52 0.63 0.74 0.85
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "weighted_mean"
#>  @ weights : 'data.frame':   3 obs. of  2 variables:
#>  .. $ feature: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ weight : num  0.333 0.333 0.333
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
soilhealth_index_pca(d)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0.3 0.41 0.52 0.63 0.74 0.85
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "weighted_mean"
#>  @ weights : 'data.frame':   3 obs. of  2 variables:
#>  .. $ feature: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ weight : num  0.333 0.333 0.333
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
soilhealth_index_entropy(d)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0.268 0.383 0.498 0.612 0.727 ...
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "weighted_mean"
#>  @ weights : 'data.frame':   3 obs. of  2 variables:
#>  .. $ feature: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ weight : num  0.336 0.171 0.493
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
soilhealth_index_fuzzy(d)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0.3 0.41 0.52 0.63 0.74 0.85
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "fuzzy_membership_mean"
#>  @ weights : 'data.frame':   3 obs. of  2 variables:
#>  .. $ feature: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ weight : num  0.333 0.333 0.333
#>  @ metadata: List of 8
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
#>  .. $ synthesis         : chr "fuzzy_membership_mean"
soilhealth_index_topsis(d)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0 0.2 0.4 0.6 0.8 1
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "topsis"
#>  @ weights : 'data.frame':   3 obs. of  2 variables:
#>  .. $ feature: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ weight : num  0.333 0.333 0.333
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
soilhealth_index_custom(d, mean)
#> <agriSoilHealth::SoilHealthIndex>
#>  @ index   : 'data.frame':   6 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ soil_health_index: num  0.3 0.41 0.52 0.63 0.74 0.85
#>  .. $ n_features       : num  3 3 3 3 3 3
#>  .. $ completeness     : num  1 1 1 1 1 1
#>  .. $ index_status     : chr  "ok" "ok" "ok" "ok" ...
#>  @ method  : chr "custom"
#>  @ weights : 'data.frame':   0 obs. of  0 variables
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "integrated_index"
#>  .. $ provenance_version: int 1
#>  .. $ level             : chr "indicator"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_features      : int 2
a <- soilhealth_index_linear(d)
b <- soilhealth_index_entropy(d)
soilhealth_index_compare(linear = a, entropy = b)
#> $values
#>   id linear   entropy
#> 1 S1   0.30 0.2678133
#> 2 S2   0.41 0.3826822
#> 3 S3   0.52 0.4975511
#> 4 S4   0.63 0.6124200
#> 5 S5   0.74 0.7272889
#> 6 S6   0.85 0.8421578
#> 
#> $pairwise
#>   index1  index2 n pearson spearman mean_abs_rank_difference
#> 1 linear entropy 6       1        1                        0
#> 
```
