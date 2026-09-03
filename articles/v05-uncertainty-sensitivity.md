# Uncertainty, sensitivity, and ranking stability

## Why uncertainty is layered

A soil-health result can change because sampling units differ, the
reference population changes, indicator scoring rules change, a minimum
data set is unstable, feature weights change, or an inferential model is
refitted on a new sample. Version 0.5.0 keeps these sources identifiable
rather than combining all variability into an unexplained interval.

Bootstrap intervals represent repeated resampling of declared
independent units or complete blocks. In contrast, alternative
references and scoring rules are deterministic scenarios. Their ranges
should not be reported as confidence intervals.

## Cluster-aware bootstrap

``` r

d <- data.frame(
  sample_id = paste0("S", 1:18),
  treatment = rep(c("Control", "Cover", "Organic"), each = 6),
  soil_health_index = c(
    0.42, 0.45, 0.47, 0.44, 0.46, 0.43,
    0.59, 0.61, 0.63, 0.60, 0.62, 0.64,
    0.70, 0.72, 0.74, 0.71, 0.75, 0.73
  )
)

u <- soilhealth_bootstrap(
  d,
  value_col = "soil_health_index",
  unit_col = "sample_id",
  group = "treatment",
  B = 50,
  seed = 25
)
u@estimates
#>   treatment observed bootstrap_mean bootstrap_sd     lower     upper
#> 1   Control    0.445      0.4460289  0.007956098 0.4307500 0.4619375
#> 2     Cover    0.615      0.6141858  0.007027545 0.6026875 0.6282583
#> 3   Organic    0.725      0.7240144  0.006215056 0.7135476 0.7357750
#>   successful_bootstraps
#> 1                    50
#> 2                    50
#> 3                    50
```

The resampling unit is `sample_id`. The function never samples
individual long-format indicator rows as if they were independent
replicates.

## Complete-pipeline propagation

[`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
accepts a deterministic analysis function. The function may rebuild
references, rescore indicators, repeat MDS selection, aggregate
functions, recalculate indices, and refit experimental models. Every
bootstrap replicate reruns the entire declared workflow.

``` r

raw <- data.frame(
  sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6),
  value = c(10, 11, 12, 11, 13, 12, 15, 16, 15, 17, 16, 18)
)

pipe <- function(z) {
  c(
    overall_mean = mean(z$value),
    treatment_difference =
      mean(z$value[z$treatment == "Cover"]) -
      mean(z$value[z$treatment == "Control"])
  )
}

p <- soilhealth_propagate(
  raw,
  pipeline = pipe,
  unit_col = "sample_id",
  strata = "treatment",
  B = 50,
  seed = 26
)
p@estimates
#>               estimand  observed bootstrap_mean bootstrap_sd    lower     upper
#> 1         overall_mean 13.833333      13.815000    0.2893078 13.15833 14.314583
#> 2 treatment_difference  4.666667       4.763333    0.5754718  3.53750  5.795833
#>   successful_bootstraps
#> 1                    50
#> 2                    50
```

For a production workflow the same function can call the existing
[`soilhealth_reference()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md),
[`soilhealth_score()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md),
[`soilhealth_mds()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_mds.md),
[`soilhealth_functions()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_functions.md),
[`soilhealth_weights()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_index.md),
[`soilhealth_index()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_index.md),
and experimental-inference functions.

## Weight sensitivity

Weight perturbation asks whether an integrated conclusion depends
strongly on one specific feature-weight vector. The Dirichlet
concentration controls the size of perturbations around the baseline
weights. It is a sensitivity device, not automatically a calibrated
probability distribution for expert beliefs.

``` r

sc <- expand.grid(
  sample_id = paste0("S", 1:8),
  indicator = c("soc", "aggregate_stability", "respiration"),
  KEEP.OUT.ATTRS = FALSE,
  stringsAsFactors = FALSE
)
sc$value <- NA_real_
sc$unit <- "score"
base <- rep(seq(0.40, 0.80, length.out = 8), 3)
sc$score <- pmin(1, pmax(0, base + rep(c(0.00, 0.05, -0.03), each = 8)))
sc$score_status <- "ok"
scores <- SoilHealthScores(scores = sc, scoring = "rules", reference = list(), metadata = list())

ws <- soilhealth_weight_sensitivity(
  scores,
  method = "weighted_mean",
  B = 50,
  concentration = 50,
  seed = 27
)
head(ws@estimates)
#>   sample_id  observed sensitivity_mean sensitivity_sd scenario_lower
#> 1        S1 0.4066667        0.4066624    0.003955743      0.3990969
#> 2        S2 0.4638095        0.4638052    0.003955743      0.4562398
#> 3        S3 0.5209524        0.5209481    0.003955743      0.5133826
#> 4        S4 0.5780952        0.5780909    0.003955743      0.5705255
#> 5        S5 0.6352381        0.6352338    0.003955743      0.6276683
#> 6        S6 0.6923810        0.6923767    0.003955743      0.6848112
#>   scenario_upper scenario_range
#> 1      0.4139664        0.01835
#> 2      0.4711093        0.01835
#> 3      0.5282521        0.01835
#> 4      0.5853950        0.01835
#> 5      0.6425379        0.01835
#> 6      0.6996807        0.01835
```

## Reference and scoring-rule scenarios

Use
[`soilhealth_reference_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
to compare alternative empirical reference populations and
[`soilhealth_scoring_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
to compare scientifically defensible scoring-rule sets. The resulting
scenario spread is reported as a scenario range, not as a confidence
interval.

## Ranking stability and probability of superiority

``` r

rk <- soilhealth_rank_stability(
  d,
  group = "treatment",
  value_col = "soil_health_index",
  unit_col = "sample_id",
  B = 50,
  seed = 28
)
rk@estimates
#>     group observed_mean observed_rank bootstrap_mean bootstrap_sd mean_rank
#> 1 Control         0.445             3      0.4453000  0.006187637         3
#> 2   Cover         0.615             2      0.6143667  0.006316393         2
#> 3 Organic         0.725             1      0.7250333  0.006780407         1
#>   median_rank rank_lower rank_upper probability_best
#> 1           3          3          3                0
#> 2           2          2          2                0
#> 3           1          1          1                1

soilhealth_superiority(
  d,
  group = "treatment",
  value_col = "soil_health_index",
  unit_col = "sample_id",
  reference_group = "Control",
  B = 50,
  seed = 28
)
#>   group_a group_b observed_difference bootstrap_mean_difference     lower
#> 1   Cover Control                0.17                 0.1690667 0.1566667
#> 2 Organic Control                0.28                 0.2797333 0.2615000
#>       upper probability_a_better  B
#> 1 0.1816667                    1 50
#> 2 0.2959167                    1 50
```

In randomized complete-block experiments, provide `block` so complete
blocks are resampled and the treatment structure inside each block is
preserved. Probability of superiority supplements, rather than replaces,
treatment-effect estimates, confidence intervals, model diagnostics, and
agronomic relevance.
