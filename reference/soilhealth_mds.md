# Screen, Diagnose Redundancy, and Select a Minimum Data Set

Provides explicit and reproducible workflows for screening indicators,
diagnosing redundancy, selecting a minimum data set, and examining
selection stability. PCA, common-factor analysis, and correlation
clustering are alternatives, not interchangeable claims about biological
importance.

## Usage

``` r
soilhealth_screen(x, value_col = NULL, max_missing = 0.2,
  min_sd = sqrt(.Machine$double.eps), min_unique = 3L, require_ok = TRUE)

soilhealth_redundancy(x, value_col = NULL, id_col = "sample_id",
  method = c("spearman", "pearson", "kendall"), threshold = 0.8,
  use = "pairwise.complete.obs", require_ok = TRUE,
  duplicate = c("error", "mean", "median"))

soilhealth_mds(x, method = c("pca", "factor", "cluster"), ...)

soilhealth_mds_pca(x, value_col = NULL, id_col = "sample_id",
  cumulative = 0.8, eigen_min = 1, loading_fraction = 0.9,
  corr_threshold = 0.8, na_action = c("complete", "median"),
  scale = TRUE, require_ok = TRUE,
  duplicate = c("error", "mean", "median"))

soilhealth_mds_factor(x, value_col = NULL, id_col = "sample_id",
  factors = NULL, loading_fraction = 0.9, corr_threshold = 0.8,
  rotation = c("varimax", "none"), na_action = c("complete", "median"),
  require_ok = TRUE, duplicate = c("error", "mean", "median"))

soilhealth_mds_cluster(x, value_col = NULL, id_col = "sample_id",
  corr_threshold = 0.8, method = c("spearman", "pearson"),
  require_ok = TRUE, duplicate = c("error", "mean", "median"))

soilhealth_mds_stability(x, B = 200L, method = c("pca", "factor", "cluster"),
  id_col = "sample_id", value_col = NULL, seed = 1L, ...)

soilhealth_mds_compare(...)
```

## Arguments

- x:

  Long soil health measurements or indicator scores.

- value_col:

  Numeric measurement or score column.

- max_missing:

  Maximum tolerated missing proportion.

- min_sd:

  Minimum standard deviation.

- min_unique:

  Minimum number of distinct observed values.

- require_ok:

  For scored objects, retain only successful scores.

- id_col:

  Identifier defining one sampling unit in the analysis matrix.

- method:

  Correlation method or MDS method, according to the function.

- threshold, corr_threshold:

  Absolute-correlation thresholds.

- use:

  Missing-value option for [`cor()`](https://rdrr.io/r/stats/cor.html).

- duplicate:

  Explicit handling of repeated identifier-indicator records.

- cumulative:

  Target cumulative PCA variance.

- factors:

  Number of common factors or NULL for a constrained eigenvalue-based
  default.

- rotation:

  Factor rotation, either varimax or none.

- eigen_min:

  Minimum PCA eigenvalue for component retention.

- loading_fraction:

  Fraction of the largest loading defining PCA candidates.

- na_action:

  Complete-case analysis or median imputation.

- scale:

  Standardise indicator columns before PCA.

- B:

  Number of bootstrap selections.

- seed:

  Reproducibility seed.

- ...:

  Additional arguments passed to the selected MDS method.

## Value

Screening returns a data frame. Redundancy analysis returns correlation
and flagged-pair diagnostics. MDS selectors return `SoilHealthMDS`
objects. Stability returns inclusion probabilities. Comparison returns
selections and pairwise Jaccard similarities.

## Details

The PCA selector retains leading components according to declared
eigenvalue and cumulative-variance rules, identifies high-loading
candidates, and resolves highly correlated candidates deterministically.
Bootstrap stability resamples sampling units and quantifies selection
frequency; it is not full uncertainty propagation for the final soil
health index.

## References

Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped with
the package.

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_functions](https://wep69.github.io/agriSoilHealth/reference/soilhealth_functions.md),
[soilhealth_index](https://wep69.github.io/agriSoilHealth/reference/soilhealth_index.md),
[soilhealth_uncertainty](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)

## Examples

``` r
d <- data.frame(
  sample_id = rep(paste0("S", 1:10), 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), each = 10),
  score = c(seq(0.2, 0.9, length.out = 10),
    seq(0.25, 0.85, length.out = 10),
    rev(seq(0.2, 0.8, length.out = 10)))
)
soilhealth_screen(d, value_col = "score")
#>             indicator  n n_missing missing_fraction n_unique        sd eligible
#> 1 aggregate_stability 10         0                0       10 0.2018434     TRUE
#> 2         respiration 10         0                0       10 0.2018434     TRUE
#> 3                 soc 10         0                0       10 0.2354839     TRUE
#>     reason
#> 1 eligible
#> 2 eligible
#> 3 eligible
soilhealth_redundancy(d, value_col = "score", threshold = 0.7)
#> $correlation
#>                     aggregate_stability respiration soc
#> aggregate_stability                   1          -1   1
#> respiration                          -1           1  -1
#> soc                                   1          -1   1
#> 
#> $pairs
#>            indicator1  indicator2 correlation abs_correlation
#> 1 aggregate_stability respiration          -1               1
#> 2 aggregate_stability         soc           1               1
#> 3         respiration         soc          -1               1
#> 
#> $threshold
#> [1] 0.7
#> 
#> $method
#> [1] "spearman"
#> 
#> $id_col
#> [1] "sample_id"
#> 
#> $value_col
#> [1] "score"
#> 
soilhealth_mds_pca(d, value_col = "score")
#> <agriSoilHealth::SoilHealthMDS>
#>  @ selected   : 'data.frame':    1 obs. of  2 variables:
#>  .. $ indicator : chr "aggregate_stability"
#>  .. $ importance: num 0.577
#>  @ candidates : 'data.frame':    3 obs. of  4 variables:
#>  .. $ indicator : chr  "aggregate_stability" "respiration" "soc"
#>  .. $ importance: num  0.577 0.577 0.577
#>  .. $ candidate : logi  TRUE TRUE TRUE
#>  .. $ selected  : logi  TRUE FALSE FALSE
#>  @ method     : chr "pca"
#>  @ stability  : 'data.frame':    0 obs. of  0 variables
#>  @ diagnostics: List of 10
#>  .. $ eigenvalues        : num [1:3] 3.00 1.55e-31 3.94e-33
#>  .. $ variance_explained : num [1:3] 1.00 5.18e-32 1.31e-33
#>  .. $ cumulative_variance: num [1:3] 1 1 1
#>  .. $ retained_components: int 1
#>  .. $ pc_candidates      :List of 1
#>  ..  ..$ PC1: chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ removed_redundancy :'data.frame':  2 obs. of  4 variables:
#>  ..  ..$ indicator      : chr [1:2] "respiration" "soc"
#>  ..  ..$ retained       : chr [1:2] "aggregate_stability" "aggregate_stability"
#>  ..  ..$ abs_correlation: num [1:2] 1 1
#>  ..  ..$ reason         : chr [1:2] "redundant_candidate" "redundant_candidate"
#>  .. $ correlation        : num [1:3, 1:3] 1 -1 1 -1 1 -1 1 -1 1
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ n_units            : int 10
#>  .. $ n_indicators       : int 3
#>  .. $ settings           :List of 9
#>  ..  ..$ cumulative      : num 0.8
#>  ..  ..$ eigen_min       : num 1
#>  ..  ..$ loading_fraction: num 0.9
#>  ..  ..$ corr_threshold  : num 0.8
#>  ..  ..$ na_action       : chr "complete"
#>  ..  ..$ scale           : logi TRUE
#>  ..  ..$ duplicate       : chr "error"
#>  ..  ..$ id_col          : chr "sample_id"
#>  ..  ..$ value_col       : chr "score"
#>  @ metadata   : List of 4
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:22:06 UTC"
#>  .. $ source            : chr "mds_pca"
#>  .. $ provenance_version: int 1
# Factor analysis requires a non-singular correlation matrix; the synthetic
# teaching data above are perfectly collinear, so we add a small jitter for
# the factor example while preserving the didactic structure.
set.seed(1)
d_factor <- transform(d, score = score + rnorm(nrow(d), sd = 0.02))
soilhealth_mds_factor(d_factor, value_col = "score", factors = 1)
#> <agriSoilHealth::SoilHealthMDS>
#>  @ selected   : 'data.frame':    1 obs. of  3 variables:
#>  .. $ indicator      : chr "respiration"
#>  .. $ communality    : num 0.995
#>  .. $ max_abs_loading: num 0.998
#>  @ candidates : 'data.frame':    3 obs. of  5 variables:
#>  .. $ indicator      : chr  "respiration" "soc" "aggregate_stability"
#>  .. $ communality    : num  0.995 0.995 0.978
#>  .. $ max_abs_loading: num  0.998 0.999 0.989
#>  .. $ candidate      : logi  TRUE TRUE TRUE
#>  .. $ selected       : logi  TRUE FALSE FALSE
#>  @ method     : chr "factor"
#>  @ stability  : 'data.frame':    0 obs. of  0 variables
#>  @ diagnostics: List of 10
#>  .. $ factors           : int 1
#>  .. $ rotation          : chr "varimax"
#>  .. $ loadings          : 'loadings' num [1:3, 1] 0.989 -0.998 0.999
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  ..  .. ..$ : chr "Factor1"
#>  .. $ uniquenesses      : Named num [1:3] 0.0218 0.005 0.005
#>  ..  ..- attr(*, "names")= chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ correlation       : num [1:3, 1:3] 1 -1 1 -1 1 -1 1 -1 1
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ factor_candidates :List of 1
#>  ..  ..$ Factor1: chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ removed_redundancy:'data.frame':   2 obs. of  4 variables:
#>  ..  ..$ indicator      : chr [1:2] "aggregate_stability" "soc"
#>  ..  ..$ retained       : chr [1:2] "respiration" "respiration"
#>  ..  ..$ abs_correlation: num [1:2] 1 1
#>  ..  ..$ reason         : chr [1:2] "redundant_factor_candidate" "redundant_factor_candidate"
#>  .. $ n_units           : int 10
#>  .. $ n_indicators      : int 3
#>  .. $ settings          :List of 6
#>  ..  ..$ loading_fraction: num 0.9
#>  ..  ..$ corr_threshold  : num 0.8
#>  ..  ..$ na_action       : chr "complete"
#>  ..  ..$ duplicate       : chr "error"
#>  ..  ..$ id_col          : chr "sample_id"
#>  ..  ..$ value_col       : chr "score"
#>  @ metadata   : List of 4
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:22:06 UTC"
#>  .. $ source            : chr "mds_factor"
#>  .. $ provenance_version: int 1
soilhealth_mds_cluster(d, value_col = "score", corr_threshold = 0.7)
#> <agriSoilHealth::SoilHealthMDS>
#>  @ selected   : 'data.frame':    1 obs. of  3 variables:
#>  .. $ indicator : chr "aggregate_stability"
#>  .. $ importance: num 1
#>  .. $ cluster   : int 1
#>  @ candidates : 'data.frame':    3 obs. of  3 variables:
#>  .. $ indicator: chr  "aggregate_stability" "respiration" "soc"
#>  .. $ cluster  : int  1 1 1
#>  .. $ selected : logi  TRUE FALSE FALSE
#>  @ method     : chr "cluster"
#>  @ stability  : 'data.frame':    0 obs. of  0 variables
#>  @ diagnostics: List of 7
#>  .. $ correlation       : num [1:3, 1:3] 1 -1 1 -1 1 -1 1 -1 1
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ hclust            :List of 7
#>  ..  ..$ merge      : int [1:2, 1:2] -1 -3 -2 1
#>  ..  ..$ height     : num [1:2] 2.22e-16 2.22e-16
#>  ..  ..$ order      : int [1:3] 3 1 2
#>  ..  ..$ labels     : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  ..  ..$ method     : chr "average"
#>  ..  ..$ call       : language stats::hclust(d = dist, method = "average")
#>  ..  ..$ dist.method: NULL
#>  ..  ..- attr(*, "class")= chr "hclust"
#>  .. $ cluster           : Named int [1:3] 1 1 1
#>  ..  ..- attr(*, "names")= chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ corr_threshold    : num 0.7
#>  .. $ correlation_method: chr "spearman"
#>  .. $ id_col            : chr "sample_id"
#>  .. $ value_col         : chr "score"
#>  @ metadata   : List of 4
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:22:06 UTC"
#>  .. $ source            : chr "mds_cluster"
#>  .. $ provenance_version: int 1
soilhealth_mds(d, method = "pca", value_col = "score")
#> <agriSoilHealth::SoilHealthMDS>
#>  @ selected   : 'data.frame':    1 obs. of  2 variables:
#>  .. $ indicator : chr "aggregate_stability"
#>  .. $ importance: num 0.577
#>  @ candidates : 'data.frame':    3 obs. of  4 variables:
#>  .. $ indicator : chr  "aggregate_stability" "respiration" "soc"
#>  .. $ importance: num  0.577 0.577 0.577
#>  .. $ candidate : logi  TRUE TRUE TRUE
#>  .. $ selected  : logi  TRUE FALSE FALSE
#>  @ method     : chr "pca"
#>  @ stability  : 'data.frame':    0 obs. of  0 variables
#>  @ diagnostics: List of 10
#>  .. $ eigenvalues        : num [1:3] 3.00 1.55e-31 3.94e-33
#>  .. $ variance_explained : num [1:3] 1.00 5.18e-32 1.31e-33
#>  .. $ cumulative_variance: num [1:3] 1 1 1
#>  .. $ retained_components: int 1
#>  .. $ pc_candidates      :List of 1
#>  ..  ..$ PC1: chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ removed_redundancy :'data.frame':  2 obs. of  4 variables:
#>  ..  ..$ indicator      : chr [1:2] "respiration" "soc"
#>  ..  ..$ retained       : chr [1:2] "aggregate_stability" "aggregate_stability"
#>  ..  ..$ abs_correlation: num [1:2] 1 1
#>  ..  ..$ reason         : chr [1:2] "redundant_candidate" "redundant_candidate"
#>  .. $ correlation        : num [1:3, 1:3] 1 -1 1 -1 1 -1 1 -1 1
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  ..  .. ..$ : chr [1:3] "aggregate_stability" "respiration" "soc"
#>  .. $ n_units            : int 10
#>  .. $ n_indicators       : int 3
#>  .. $ settings           :List of 9
#>  ..  ..$ cumulative      : num 0.8
#>  ..  ..$ eigen_min       : num 1
#>  ..  ..$ loading_fraction: num 0.9
#>  ..  ..$ corr_threshold  : num 0.8
#>  ..  ..$ na_action       : chr "complete"
#>  ..  ..$ scale           : logi TRUE
#>  ..  ..$ duplicate       : chr "error"
#>  ..  ..$ id_col          : chr "sample_id"
#>  ..  ..$ value_col       : chr "score"
#>  @ metadata   : List of 4
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:22:06 UTC"
#>  .. $ source            : chr "mds_pca"
#>  .. $ provenance_version: int 1
soilhealth_mds_stability(d, B = 20, method = "cluster", value_col = "score")
#>                               indicator selected_count successful_bootstraps
#> aggregate_stability aggregate_stability             20                    20
#> respiration                 respiration              0                    20
#> soc                                 soc              0                    20
#>                     inclusion_probability  B failures
#> aggregate_stability                     1 20        0
#> respiration                             0 20        0
#> soc                                     0 20        0
a <- soilhealth_mds_pca(d, value_col = "score")
b <- soilhealth_mds_cluster(d, value_col = "score")
soilhealth_mds_compare(pca = a, cluster = b)
#> $selections
#> $selections$pca
#> [1] "aggregate_stability"
#> 
#> $selections$cluster
#> [1] "aggregate_stability"
#> 
#> 
#> $pairwise
#>   method1 method2 n1 n2 intersection union jaccard
#> 1     pca cluster  1  1            1     1       1
#> 
```
