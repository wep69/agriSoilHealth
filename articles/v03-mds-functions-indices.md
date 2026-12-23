# Minimum Data Sets, Soil Functions, and Integrated Indices

Version 0.3.0 adds the synthesis layer after data semantics, contextual
reference construction, and indicator scoring. The workflow deliberately
keeps three distinct objects: the selected indicator set, the
soil-function profile, and any optional integrated index.

## Prepare contextual scores

``` r

p <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
raw <- utils::read.csv(p, stringsAsFactors = FALSE)
x <- soilhealth_data(raw)
xh <- soilhealth_harmonize(x)
ref <- soilhealth_reference_group(
  xh,
  group = "treatment",
  reference = "Conventional"
)
scores <- soilhealth_score(xh, reference = ref)
```

The simulated demonstration has six indicators. Empirical reference
scoring remains automatic only for indicators registered as monotonic
`more` or `less`. pH and electrical conductivity therefore illustrate
the rule that an empirical distribution cannot manufacture an agronomic
optimum or acceptable range.

``` r

table(scores@scores$indicator, scores@scores$score_status)
#>                          
#>                           direction_requires_explicit_rule ok
#>   aggregate_stability                                    0 24
#>   bulk_density                                           0 24
#>   electrical_conductivity                               24  0
#>   ph                                                    24  0
#>   respiration                                            0 24
#>   soc                                                    0 24
```

## Screen indicators and diagnose redundancy

``` r

soilhealth_screen(scores)
#>             indicator  n n_missing missing_fraction n_unique       sd eligible
#> 1 aggregate_stability 24         0                0        9 0.294115     TRUE
#> 2        bulk_density 24         0                0        9 0.294115     TRUE
#> 3         respiration 24         0                0        9 0.294115     TRUE
#> 4                 soc 24         0                0        9 0.294115     TRUE
#>     reason
#> 1 eligible
#> 2 eligible
#> 3 eligible
#> 4 eligible
red <- soilhealth_redundancy(scores, threshold = 0.80)
red$pairs
#>            indicator1   indicator2 correlation abs_correlation
#> 2 aggregate_stability  respiration   0.9975309       0.9975309
#> 6         respiration          soc   0.9950617       0.9950617
#> 4 aggregate_stability          soc   0.9938272       0.9938272
#> 1 aggregate_stability bulk_density   0.9407407       0.9407407
#> 5        bulk_density          soc   0.9358025       0.9358025
#> 3        bulk_density  respiration   0.9271605       0.9271605
```

Screening is descriptive. The original score object is not modified.

## Minimum data set by PCA

``` r

mds_pca <- soilhealth_mds_pca(
  scores,
  cumulative = 0.80,
  eigen_min = 1,
  loading_fraction = 0.90,
  corr_threshold = 0.80
)
mds_pca@selected
#>             indicator importance
#> 1 aggregate_stability  0.4521298
mds_pca@diagnostics$retained_components
#> [1] 1
```

The PCA algorithm first declares which components are retained, then
identifies high-loading candidates, and only then resolves high
correlation among candidates. Selection is therefore reproducible from
the stored settings and diagnostics.

## Alternative factor and correlation-cluster MDS

``` r

mds_factor <- soilhealth_mds_factor(scores, factors = 1, corr_threshold = 0.80)
mds_cluster <- soilhealth_mds_cluster(scores, corr_threshold = 0.80)
mds_factor@selected
#>               indicator communality max_abs_loading
#> respiration respiration   0.9877313       0.9938467
mds_cluster@selected
#>             indicator importance cluster
#> 1 aggregate_stability  0.9773663       1
soilhealth_mds_compare(pca = mds_pca, factor = mds_factor, cluster = mds_cluster)$pairwise
#>   method1 method2 n1 n2 intersection union jaccard
#> 1     pca  factor  1  1            0     2       0
#> 2     pca cluster  1  1            1     1       1
#> 3  factor cluster  1  1            0     2       0
```

Common-factor analysis and correlation clustering provide independent
descriptive selection strategies. Agreement between methods is reported
rather than assumed, and factor loadings or cluster structure remain
available in diagnostics.

## Selection stability

``` r

stability <- soilhealth_mds_stability(
  scores,
  B = 20,
  method = "cluster",
  seed = 290826,
  corr_threshold = 0.80
)
stability
#>                               indicator selected_count successful_bootstraps
#> aggregate_stability aggregate_stability             18                    20
#> bulk_density               bulk_density              2                    20
#> respiration                 respiration              1                    20
#> soc                                 soc              1                    20
#>                     inclusion_probability  B failures
#> aggregate_stability                  0.90 20        0
#> bulk_density                         0.10 20        0
#> respiration                          0.05 20        0
#> soc                                  0.05 20        0
```

The bootstrap resamples sampling units and estimates indicator inclusion
probability. This addresses MDS selection stability only. Full
propagation of sampling, reference, scoring, weighting, and model
uncertainty is reserved for a later package milestone.

## Soil-function scores

``` r

fun <- soilhealth_functions(scores, mds = mds_pca)
head(fun@scores)
#>        sample_id    function_name function_score n_indicators
#> 5   B1-CONV-2025   soil_structure         0.0625            1
#> 6   B1-CONV-2025 water_regulation         0.0625            1
#> 7   B1-CONV-2026   soil_structure         0.3125            1
#> 8   B1-CONV-2026 water_regulation         0.3125            1
#> 9  B1-COVER-2025   soil_structure         1.0000            1
#> 10 B1-COVER-2025 water_regulation         1.0000            1
#>             indicators       site       field     plot block    treatment
#> 5  aggregate_stability SIM_SITE_A SIM_FIELD_1  B1-CONV    B1 Conventional
#> 6  aggregate_stability SIM_SITE_A SIM_FIELD_1  B1-CONV    B1 Conventional
#> 7  aggregate_stability SIM_SITE_A SIM_FIELD_1  B1-CONV    B1 Conventional
#> 8  aggregate_stability SIM_SITE_A SIM_FIELD_1  B1-CONV    B1 Conventional
#> 9  aggregate_stability SIM_SITE_A SIM_FIELD_1 B1-COVER    B1    CoverCrop
#> 10 aggregate_stability SIM_SITE_A SIM_FIELD_1 B1-COVER    B1    CoverCrop
#>    replicate time              soil_class   texture  crop       system
#> 5          1 2025 simulated_tropical_soil clay_loam maize Conventional
#> 6          1 2025 simulated_tropical_soil clay_loam maize Conventional
#> 7          1 2026 simulated_tropical_soil clay_loam maize Conventional
#> 8          1 2026 simulated_tropical_soil clay_loam maize Conventional
#> 9          1 2025 simulated_tropical_soil clay_loam maize    CoverCrop
#> 10         1 2025 simulated_tropical_soil clay_loam maize    CoverCrop
#>    depth_top depth_bottom depth_unit
#> 5          0           10         cm
#> 6          0           10         cm
#> 7          0           10         cm
#> 8          0           10         cm
#> 9          0           10         cm
#> 10         0           10         cm
soilhealth_function_profile(fun)
#>      function_name  n      mean       sd median    min max
#> 1   soil_structure 24 0.8333333 0.294115      1 0.0625   1
#> 2 water_regulation 24 0.8333333 0.294115      1 0.0625   1
```

The registry permits one indicator to contribute to more than one
function. This many-to-many mapping is retained explicitly and is not
interpreted as statistical independence among functions.

``` r

soilhealth_multifunction(fun, threshold = 0.70)
#>        sample_id n_functions mean_function_score multifunction_fraction
#> 1   B1-COMP-2025           2              1.0000                      1
#> 2   B1-COMP-2026           2              1.0000                      1
#> 3   B1-CONV-2025           2              0.0625                      0
#> 4   B1-CONV-2026           2              0.3125                      0
#> 5  B1-COVER-2025           2              1.0000                      1
#> 6  B1-COVER-2026           2              1.0000                      1
#> 7   B2-COMP-2025           2              1.0000                      1
#> 8   B2-COMP-2026           2              1.0000                      1
#> 9   B2-CONV-2025           2              0.1875                      0
#> 10  B2-CONV-2026           2              0.4375                      0
#> 11 B2-COVER-2025           2              1.0000                      1
#> 12 B2-COVER-2026           2              1.0000                      1
#> 13  B3-COMP-2025           2              1.0000                      1
#> 14  B3-COMP-2026           2              1.0000                      1
#> 15  B3-CONV-2025           2              0.5625                      0
#> 16  B3-CONV-2026           2              0.6875                      0
#> 17 B3-COVER-2025           2              1.0000                      1
#> 18 B3-COVER-2026           2              1.0000                      1
#> 19  B4-COMP-2025           2              1.0000                      1
#> 20  B4-COMP-2026           2              1.0000                      1
#> 21  B4-CONV-2025           2              0.8125                      1
#> 22  B4-CONV-2026           2              0.9375                      1
#> 23 B4-COVER-2025           2              1.0000                      1
#> 24 B4-COVER-2026           2              1.0000                      1
#>    threshold
#> 1        0.7
#> 2        0.7
#> 3        0.7
#> 4        0.7
#> 5        0.7
#> 6        0.7
#> 7        0.7
#> 8        0.7
#> 9        0.7
#> 10       0.7
#> 11       0.7
#> 12       0.7
#> 13       0.7
#> 14       0.7
#> 15       0.7
#> 16       0.7
#> 17       0.7
#> 18       0.7
#> 19       0.7
#> 20       0.7
#> 21       0.7
#> 22       0.7
#> 23       0.7
#> 24       0.7
```

Threshold-based multifunctionality is a complementary descriptive
summary. It does not replace the function profile.

## Optional integrated indices

Equal-weight linear synthesis can be calculated directly from the
successful indicator scores.

``` r

idx_equal <- soilhealth_index_linear(scores)
head(idx_equal@index)
#>       sample_id soil_health_index n_features completeness       site
#> 1  B1-CONV-2025           0.25000          4            1 SIM_SITE_A
#> 2  B1-CONV-2026           0.46875          4            1 SIM_SITE_A
#> 3 B1-COVER-2025           1.00000          4            1 SIM_SITE_A
#> 4 B1-COVER-2026           1.00000          4            1 SIM_SITE_A
#> 5  B1-COMP-2025           1.00000          4            1 SIM_SITE_A
#> 6  B1-COMP-2026           1.00000          4            1 SIM_SITE_A
#>         field     plot block    treatment replicate time
#> 1 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2025
#> 2 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2026
#> 3 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2025
#> 4 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2026
#> 5 SIM_FIELD_1  B1-COMP    B1      Compost         1 2025
#> 6 SIM_FIELD_1  B1-COMP    B1      Compost         1 2026
#>                soil_class   texture  crop       system depth_top depth_bottom
#> 1 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 2 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 3 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 4 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 5 simulated_tropical_soil clay_loam maize      Compost         0           10
#> 6 simulated_tropical_soil clay_loam maize      Compost         0           10
#>   depth_unit index_status
#> 1         cm           ok
#> 2         cm           ok
#> 3         cm           ok
#> 4         cm           ok
#> 5         cm           ok
#> 6         cm           ok
```

Data-driven weighting methods are also available, but their
interpretation is deliberately restricted. PCA-derived weights describe
multivariate loading structure, and entropy weights describe
between-unit information dispersion. Neither represents agronomic
importance.

``` r

idx_pca <- soilhealth_index_pca(scores)
idx_entropy <- soilhealth_index_entropy(scores)
soilhealth_index_compare(
  equal = idx_equal,
  pca = idx_pca,
  entropy = idx_entropy
)$pairwise
#>   index1  index2  n  pearson  spearman mean_abs_rank_difference
#> 1  equal     pca 24 0.998773 0.9978389                    0.125
#> 2  equal entropy 24 1.000000 1.0000000                    0.000
#> 3    pca entropy 24 0.998773 0.9978389                    0.125
```

TOPSIS is available as a relative synthesis over the observed
alternatives.

``` r

idx_topsis <- soilhealth_index_topsis(scores)
head(idx_topsis@index)
#>       sample_id soil_health_index n_features completeness       site
#> 1  B1-CONV-2025         0.3145199          4            1 SIM_SITE_A
#> 2  B1-CONV-2026         0.4514702          4            1 SIM_SITE_A
#> 3 B1-COVER-2025         1.0000000          4            1 SIM_SITE_A
#> 4 B1-COVER-2026         1.0000000          4            1 SIM_SITE_A
#> 5  B1-COMP-2025         1.0000000          4            1 SIM_SITE_A
#> 6  B1-COMP-2026         1.0000000          4            1 SIM_SITE_A
#>         field     plot block    treatment replicate time
#> 1 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2025
#> 2 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2026
#> 3 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2025
#> 4 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2026
#> 5 SIM_FIELD_1  B1-COMP    B1      Compost         1 2025
#> 6 SIM_FIELD_1  B1-COMP    B1      Compost         1 2026
#>                soil_class   texture  crop       system depth_top depth_bottom
#> 1 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 2 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 3 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 4 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 5 simulated_tropical_soil clay_loam maize      Compost         0           10
#> 6 simulated_tropical_soil clay_loam maize      Compost         0           10
#>   depth_unit index_status
#> 1         cm           ok
#> 2         cm           ok
#> 3         cm           ok
#> 4         cm           ok
#> 5         cm           ok
#> 6         cm           ok
```

## Function-level synthesis

An overall summary can also be computed from soil-function scores rather
than directly from indicators.

``` r

idx_functions <- soilhealth_index_linear(fun)
head(idx_functions@index)
#>       sample_id soil_health_index n_features completeness       site
#> 1  B1-CONV-2025            0.0625          2            1 SIM_SITE_A
#> 2  B1-CONV-2026            0.3125          2            1 SIM_SITE_A
#> 3 B1-COVER-2025            1.0000          2            1 SIM_SITE_A
#> 4 B1-COVER-2026            1.0000          2            1 SIM_SITE_A
#> 5  B1-COMP-2025            1.0000          2            1 SIM_SITE_A
#> 6  B1-COMP-2026            1.0000          2            1 SIM_SITE_A
#>         field     plot block    treatment replicate time
#> 1 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2025
#> 2 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2026
#> 3 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2025
#> 4 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2026
#> 5 SIM_FIELD_1  B1-COMP    B1      Compost         1 2025
#> 6 SIM_FIELD_1  B1-COMP    B1      Compost         1 2026
#>                soil_class   texture  crop       system depth_top depth_bottom
#> 1 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 2 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 3 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 4 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 5 simulated_tropical_soil clay_loam maize      Compost         0           10
#> 6 simulated_tropical_soil clay_loam maize      Compost         0           10
#>   depth_unit index_status
#> 1         cm           ok
#> 2         cm           ok
#> 3         cm           ok
#> 4         cm           ok
#> 5         cm           ok
#> 6         cm           ok
```

For scientific reporting, the recommended order is indicator scores, MDS
and its stability, soil-function profiles, and only then any integrated
index. Version 0.4.0 adds experimental inference in a separate layer so
synthesis choices remain distinct from treatment-effect modelling.
