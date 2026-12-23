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
  B = 999,
  seed = 25
)
u@estimates
#>   treatment observed bootstrap_mean bootstrap_sd n_units     lower     upper
#> 1   Control    0.445      0.4445712  0.006735385       6 0.4258875 0.4663374
#> 2     Cover    0.615      0.6148198  0.006792058       6 0.5962330 0.6342470
#> 3   Organic    0.725      0.7252336  0.006860569       6 0.7036626 0.7463374
#>   interval_type interval_truncated_to_support successful_bootstraps   B status
#> 1   studentized                         FALSE                   999 999     ok
#> 2   studentized                         FALSE                   999 999     ok
#> 3   studentized                         FALSE                   999 999     ok
```

The resampling unit is `sample_id`. The function never samples
individual long-format indicator rows as if they were independent
replicates: rows within a unit are first averaged, so the estimand is a
mean over experimental units. Because `group = "treatment"` is declared
and `strata` is not, resampling is stratified by treatment by default,
preserving each treatment’s sample size in every replicate. The default
interval for a mean is the studentized (bootstrap-t) interval, which in
package simulations was closest to nominal coverage at small group
sizes; the percentile and BCa intervals remain available through
`interval`. Coverage is nevertheless scenario-dependent: across
Beta/Normal simulations at 4-10 units per group the studentized interval
covered roughly 92-96% at a nominal 95% level (94.6-96.0% in a
2000-replicate prototype simulation; 92.2% at n = 6 and 93.3% at n = 4
in an independent Beta(2,5) verification simulation), so it must not be
read as a guaranteed 95% interval, especially with few, skewed units.
Percentile intervals undercovered more strongly (about 80-90%), which is
why the median’s percentile interval warns explicitly. When every
observed unit value is a score in \[0, 1\], endpoints are truncated to
that support and the truncation is declared in
`interval_truncated_to_support`. Use `B = 999` or more for reported
intervals: small `B` (for example 50) adds substantial Monte Carlo error
to interval endpoints and probabilities, and a bootstrap probability of
exactly 0 or 1 reports an upper-bound Monte Carlo standard error floor
of `1/B` (flagged in `*_mc_se_type`) rather than a silent zero.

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
  B = 499,
  seed = 26
)
p@estimates
#>               estimand  observed bootstrap_mean bootstrap_sd  lower     upper
#> 1         overall_mean 13.833333      13.852705    0.2870046 13.250 14.416667
#> 2 treatment_difference  4.666667       4.676687    0.5484246  3.575  5.833333
#>   interval_type successful_bootstraps   B status
#> 1    percentile                   499 499     ok
#> 2    percentile                   499 499     ok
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
  B = 499,
  concentration = 50,
  seed = 27
)
head(ws@estimates)
#>   sample_id  observed sensitivity_mean sensitivity_sd scenario_lower
#> 1        S1 0.4066667        0.4067833    0.004416215      0.3991403
#> 2        S2 0.4638095        0.4639262    0.004416215      0.4562832
#> 3        S3 0.5209524        0.5210690    0.004416215      0.5134260
#> 4        S4 0.5780952        0.5782119    0.004416215      0.5705689
#> 5        S5 0.6352381        0.6353548    0.004416215      0.6277117
#> 6        S6 0.6923810        0.6924976    0.004416215      0.6848546
#>   scenario_upper scenario_range
#> 1      0.4156569     0.02632655
#> 2      0.4727997     0.02632655
#> 3      0.5299426     0.02632655
#> 4      0.5870854     0.02632655
#> 5      0.6442283     0.02632655
#> 6      0.7013711     0.02632655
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
  B = 999,
  seed = 28
)
rk@estimates
#>     group observed_mean observed_rank n_units observed_sd bootstrap_mean
#> 1 Control         0.445             3       6  0.01870829      0.4446663
#> 2   Cover         0.615             2       6  0.01870829      0.6149650
#> 3 Organic         0.725             1       6  0.01870829      0.7248665
#>   bootstrap_sd mean_rank median_rank rank_lower rank_upper probability_best
#> 1  0.006745930         3           3          3          3                0
#> 2  0.006919986         2           2          2          2                0
#> 3  0.006914964         1           1          1          1                1
#>   probability_best_mc_se probability_best_mc_se_type
#> 1            0.001001001        upper_bound_1_over_B
#> 2            0.001001001        upper_bound_1_over_B
#> 3            0.001001001        upper_bound_1_over_B
#>                    probability_type status
#> 1 bootstrap_frequency_not_posterior     ok
#> 2 bootstrap_frequency_not_posterior     ok
#> 3 bootstrap_frequency_not_posterior     ok

soilhealth_superiority(
  d,
  group = "treatment",
  value_col = "soil_health_index",
  unit_col = "sample_id",
  reference_group = "Control",
  B = 999,
  seed = 28
)
#>   group_a group_b observed_difference bootstrap_mean_difference     lower
#> 1   Cover Control                0.17                 0.1702986 0.1465353
#> 2 Organic Control                0.28                 0.2802002 0.2531589
#>       upper interval_type interval_truncated_to_support probability_a_better
#> 1 0.1931071   studentized                         FALSE                    1
#> 2 0.3020721   studentized                         FALSE                    1
#>   probability_a_better_mc_se probability_a_better_mc_se_type delta
#> 1                0.001001001            upper_bound_1_over_B     0
#> 2                0.001001001            upper_bound_1_over_B     0
#>   probability_a_better_by_delta probability_a_better_by_delta_mc_se
#> 1                             1                         0.001001001
#> 2                             1                         0.001001001
#>   probability_a_better_by_delta_mc_se_type                  probability_type
#> 1                     upper_bound_1_over_B bootstrap_frequency_not_posterior
#> 2                     upper_bound_1_over_B bootstrap_frequency_not_posterior
#>     B n_units_a n_units_b
#> 1 999         6         6
#> 2 999         6         6
```

In randomized complete-block experiments, provide `block` so complete
blocks are resampled and the treatment structure inside each block is
preserved. `probability_best` and `probability_a_better` are bootstrap
frequencies over resampled experimental units, not posterior
probabilities; they are reported with Monte Carlo standard errors
(`*_mc_se`). `delta` declares the practical difference that matters
agronomically, and `probability_a_better_by_delta` is the frequency of
beating the reference by more than that threshold. Probability of
superiority supplements, rather than replaces, treatment-effect
estimates, confidence intervals, model diagnostics, and agronomic
relevance.

## Reading uncertainty: group profile and superiority against delta

The bootstrap estimates in `u` can be drawn as a group profile. Here the
single component is the integrated index itself, declared explicitly in
a `component` column so the figure cannot be mistaken for an indicator
profile.

``` r

profile_est <- u@estimates
profile_est$component <- "soil_health_index"
soilhealth_plot_profile(
  profile_est,
  main = "Bootstrap index profile by treatment (teaching data)"
)
```

![](v05-uncertainty-sensitivity_files/figure-html/profile-bootstrap-1.png)

What to look at: with 6 units per treatment, the studentized bootstrap
intervals are Control 0.445 \[0.426, 0.466\], Cover 0.615 \[0.596,
0.634\], and Organic 0.725 \[0.704, 0.746\]. Component order is fixed as
supplied, groups differ by colour and symbol, and the subtitle names the
interval type. What not to conclude: non-overlapping intervals in this
figure are not a formal pairwise test, and the profile does not show
which indicator produced the index difference. Use the superiority
analysis below, or a design-based model, for the comparison itself.

Superiority should be read against a declared practical difference, not
only against zero. Declaring `delta = 0.05` index units as a teaching
threshold (again an analyst choice, not a package default) gives both a
figure and the standard interpretation table, each carrying the
bootstrap probability of exceeding `delta` and its Monte Carlo standard
error.

``` r

sup_delta <- soilhealth_superiority(
  d,
  group = "treatment",
  value_col = "soil_health_index",
  unit_col = "sample_id",
  reference_group = "Control",
  B = 999,
  seed = 28,
  delta = 0.05
)
sup_delta[, c("group_a", "group_b", "observed_difference", "lower", "upper",
              "delta", "probability_a_better_by_delta",
              "probability_a_better_by_delta_mc_se", "probability_type")]
#>   group_a group_b observed_difference     lower     upper delta
#> 1   Cover Control                0.17 0.1465353 0.1931071  0.05
#> 2 Organic Control                0.28 0.2531589 0.3020721  0.05
#>   probability_a_better_by_delta probability_a_better_by_delta_mc_se
#> 1                             1                         0.001001001
#> 2                             1                         0.001001001
#>                    probability_type
#> 1 bootstrap_frequency_not_posterior
#> 2 bootstrap_frequency_not_posterior
```

``` r

soilhealth_plot_superiority(
  sup_delta,
  main = "Bootstrap superiority vs Control (teaching data)",
  xlab = "Index difference A - Control (score units)"
)
```

![](v05-uncertainty-sensitivity_files/figure-html/superiority-plot-1.png)

``` r

interp_sup <- soilhealth_interpretation_table(sup_delta)
interp_sup[, c("label", "estimate", "lower", "upper", "delta",
               "probability", "probability_mc_se", "reading")]
#>               label estimate     lower     upper delta probability
#> 1   Cover - Control     0.17 0.1465353 0.1931071  0.05           1
#> 2 Organic - Control     0.28 0.2531589 0.3020721  0.05           1
#>   probability_mc_se       reading
#> 1       0.001001001 exceeds_delta
#> 2       0.001001001 exceeds_delta
```

What to look at: Cover - Control = 0.170 \[0.147, 0.193\] and Organic -
Control = 0.280 \[0.253, 0.302\]; both intervals lie entirely above
`delta = 0.05`, so both readings are `exceeds_delta`. The bootstrap
probability of exceeding 0.05 is 1.000 in both rows, with Monte Carlo SE
0.0010. That SE is the declared upper-bound floor `1/B` for a
probability of exactly 1 with `B = 999`, not a silent zero.

What not to conclude: 1.000 is a bootstrap frequency over resampled
experimental units
(`probability_type = "bootstrap_frequency_not_posterior"`), not a
posterior probability and not certainty about a future field. It says
that, in these 999 resamples of the 6 units per group, the difference
always exceeded 0.05; a larger `B` and, more importantly, more
experimental units could change it. The probability also does not
replace the estimate, the interval, or the declared `delta`: with a
larger practical threshold the same data could read as `inconclusive`.
