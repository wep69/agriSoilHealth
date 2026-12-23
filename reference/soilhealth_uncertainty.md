# Uncertainty propagation and sensitivity analysis for soil health

Tools for cluster-aware resampling, deterministic scenario analysis,
feature-weight sensitivity, rank stability, and complete-pipeline
bootstrap propagation. Resampling occurs at declared analysis-unit or
block levels rather than by individual long-format indicator rows.

## Usage

``` r
soilhealth_bootstrap(x, value_col = NULL, unit_col = NULL, group = NULL,
  strata = NULL, clone_cols = NULL, statistic = c("mean", "median"),
  B = 999L, conf = 0.95, seed = 1L, na_rm = TRUE,
  interval = c("studentized", "percentile", "bca"))

soilhealth_uncertainty(x, value_col = NULL, unit_col = NULL, group = NULL,
  strata = NULL, clone_cols = NULL, statistic = c("mean", "median"),
  B = 999L, conf = 0.95, seed = 1L, na_rm = TRUE,
  interval = c("studentized", "percentile", "bca"))

soilhealth_propagate(x, pipeline, unit_col, strata = NULL, clone_cols = NULL,
  B = 499L, conf = 0.95, seed = 1L, min_success = 0.80, ...)

soilhealth_sensitivity(x, parameter, values, evaluator, ...)

soilhealth_weight_sensitivity(x, method = c("weighted_mean", "geometric", "topsis"),
  weights = NULL, id_col = "sample_id", concentration = 50, B = 499L,
  conf = 0.95, seed = 1L, min_features = 2L)

soilhealth_reference_sensitivity(x, references, direction = NULL,
  ties = c("midrank", "upper", "lower"), id_col = "sample_id")

soilhealth_scoring_sensitivity(x, rulesets, id_col = "sample_id")

soilhealth_rank_stability(x, group, value_col = NULL, unit_col = NULL,
  block = NULL, higher_better = TRUE, B = 999L, conf = 0.95, seed = 1L)

soilhealth_superiority(x, group, value_col = NULL, unit_col = NULL,
  block = NULL, reference_group = NULL, higher_better = TRUE, B = 999L,
  conf = 0.95, seed = 1L, delta = 0,
  interval = c("studentized", "percentile"))
```

## Arguments

- x:

  A package soil-health object or compatible data frame. For
  `soilhealth_propagate()`, raw study data or a `SoilHealthData` object.

- value_col:

  Numeric response column. Inferred for score, function, and index
  objects.

- unit_col:

  Independent resampling or experimental unit identifier. It must be
  declared explicitly for bootstrap or ranking analyses.

- group:

  Grouping columns for bootstrap summaries, or one treatment/group
  column for ranking.

- strata:

  Optional unit-level resampling strata. If `NULL` and `group` is
  supplied to `soilhealth_bootstrap()`, unit-level grouping columns (for
  example treatment) are used as strata by default, preserving group
  sample sizes. A singleton stratum retains its only unit in every
  replicate and triggers a warning.

- clone_cols:

  Additional identifiers made unique when a sampled unit is drawn
  repeatedly.

- statistic:

  Bootstrap summary statistic.

- B:

  Number of bootstrap or perturbation replicates. Use at least 999 for
  reported intervals and probabilities; small `B` adds Monte Carlo
  error.

- conf:

  Interval confidence level. For weight sensitivity it defines a
  descriptive sensitivity-quantile interval and is not a sampling
  confidence interval.

- interval:

  Interval type. For `soilhealth_bootstrap()`: `studentized`
  (bootstrap-t, default for the mean), `percentile` (default for the
  median, with an explicit undercoverage warning), or `bca`; fallbacks
  are flagged in `interval_type`/`status`. Coverage is
  scenario-dependent and the studentized interval is not a guaranteed
  95% interval at small n: roughly 92–96% for a nominal 95% interval
  across Beta/Normal scenarios at n = 4–10 per group (94.6–96.0% in a
  2000-replicate prototype simulation, B = 999; 92.2% at n = 6 and 93.3%
  at n = 4 in an independent Beta(2,5) verification simulation, 500
  replicates, B = 499), with residual undercoverage at small group sizes
  under skewness; percentile coverage was 79.6–90.3% in the prototype
  simulation. Endpoints are truncated to \[0, 1\] when every observed
  unit value lies in that support, declared in
  `interval_truncated_to_support`/`status`. For
  `soilhealth_superiority()`: studentized (Welch) or percentile interval
  for the difference (truncated to \[-1, 1\] for scores). Bootstrap
  probabilities of exactly 0 or 1 report an upper-bound Monte Carlo
  standard error floor of 1/B, flagged in the companion `*_mc_se_type`
  column, instead of a silent zero.

- delta:

  Practical-difference threshold in response units for
  `soilhealth_superiority()` (default 0). `soilhealth_superiority()`
  also returns `n_units_a`/`n_units_b`: experimental units with finite
  values in each compared group, so figures and interpretation tables
  can state the sample size behind each comparison.

- seed:

  Reproducibility seed. The caller's random-number state is restored.

- na_rm:

  Whether missing responses are removed for summary statistics.

- pipeline:

  Deterministic function rerun on every resampled dataset. It returns a
  uniquely named numeric vector or an `estimand`/`estimate` data frame.

- min_success:

  Minimum acceptable fraction of successful pipeline runs.

- parameter:

  Name of a sensitivity parameter.

- values:

  Candidate deterministic scenario values.

- evaluator:

  Function receiving `x`, one scenario value, and optional additional
  arguments.

- method:

  Integrated-index method for weight sensitivity.

- weights:

  Optional baseline feature weights.

- id_col:

  Identifier used to align sample-level scenario results.

- concentration:

  Dirichlet concentration controlling the magnitude of weight
  perturbation.

- min_features:

  Minimum features used by the integrated index.

- references:

  Named list of at least two `SoilHealthReference` objects.

- direction:

  Optional direction override for empirical percentile scoring.

- ties:

  Empirical percentile convention.

- rulesets:

  Named list of at least two alternative scoring-rule sets.

- block:

  Optional block column for whole-block resampling.

- higher_better:

  Whether larger values represent a better soil-health outcome.

- reference_group:

  Optional group used as the common comparator in superiority
  calculations.

- ...:

  Additional fixed arguments passed to a user-supplied function.

## Value

Most functions return a `SoilHealthUncertainty` object containing
compact estimates, replicate or scenario-level results, method metadata,
and provenance. `soilhealth_superiority()` returns a data frame of
pairwise bootstrap differences and probabilities that group A is better
than group B, overall and by more than `delta`. Probabilities are
bootstrap frequencies, not posterior probabilities, and carry Monte
Carlo standard errors (`*_mc_se`) plus an explicit `probability_type`
label. `probability_best` from `soilhealth_rank_stability()` shares tie
credit so probabilities sum to one and also carries a Monte Carlo
standard error. Estimates include `n_units` and `status`; at least two
units with finite values per group are required, rows within a unit are
averaged before resampling, and `successful_bootstraps` counts only
finite replicates.

## Details

Bootstrap confidence intervals and deterministic scenario ranges answer
different questions. Reference and scoring sensitivity functions
therefore do not label their scenario ranges as confidence intervals.
Likewise, the Dirichlet distribution in weight sensitivity is a
controlled perturbation device unless its concentration has been
externally calibrated to substantive prior knowledge.

`soilhealth_propagate()` is the end-to-end mechanism. A pipeline may
rebuild reference populations, rescore observations, repeat MDS
selection, aggregate soil functions, recalculate weights or indices, and
refit experimental models. This preserves uncertainty introduced by the
complete declared workflow rather than treating intermediate outputs as
fixed.

## References

Efron, B. and Tibshirani, R. J. (1993). *An Introduction to the
Bootstrap*. Chapman and Hall.

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_bayesian](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md),
[soilhealth_interpretation](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md),
[soilhealth_inference](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)

## Examples

``` r
# Small bootstrap example; use larger B for substantive analysis.
d <- data.frame(
  sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6),
  soil_health_index = c(0.45,0.48,0.44,0.50,0.46,0.47,0.62,0.65,0.61,0.66,0.63,0.64)
)
u <- soilhealth_bootstrap(d, value_col = "soil_health_index",
  unit_col = "sample_id", group = "treatment", B = 20, seed = 10)
u@estimates
#>   treatment  observed bootstrap_mean bootstrap_sd n_units     lower     upper
#> 1   Control 0.4666667      0.4667500  0.005579699       6 0.4583333 0.4775417
#> 2     Cover 0.6350000      0.6345833  0.007490247       6 0.6215000 0.6450000
#>         interval_type interval_truncated_to_support successful_bootstraps  B
#> 1 percentile_fallback                         FALSE                    20 20
#> 2 percentile_fallback                         FALSE                    20 20
#>                                    status
#> 1 studentized_unavailable_percentile_used
#> 2 studentized_unavailable_percentile_used

# Deterministic one-at-a-time sensitivity.
s <- soilhealth_sensitivity(1, "multiplier", c(0.8, 1, 1.2),
  function(x, value) c(result = x * value))
s@draws
#>   estimand estimate scenario parameter_value
#> 1   result      0.8        1             0.8
#> 2   result      1.0        2               1
#> 3   result      1.2        3             1.2


# soilhealth_uncertainty() is the same machinery under a generic name.
soilhealth_uncertainty(d, value_col = "soil_health_index",
  unit_col = "sample_id", group = "treatment", B = 20, seed = 10)@estimates
#>   treatment  observed bootstrap_mean bootstrap_sd n_units     lower     upper
#> 1   Control 0.4666667      0.4667500  0.005579699       6 0.4583333 0.4775417
#> 2     Cover 0.6350000      0.6345833  0.007490247       6 0.6215000 0.6450000
#>         interval_type interval_truncated_to_support successful_bootstraps  B
#> 1 percentile_fallback                         FALSE                    20 20
#> 2 percentile_fallback                         FALSE                    20 20
#>                                    status
#> 1 studentized_unavailable_percentile_used
#> 2 studentized_unavailable_percentile_used

# Complete-pipeline propagation: the pipeline reruns on resampled units.
pipe <- function(z) c(diff =
  mean(z$soil_health_index[z$treatment == "Cover"]) -
  mean(z$soil_health_index[z$treatment == "Control"]))
soilhealth_propagate(d, pipe, unit_col = "sample_id",
  strata = "treatment", B = 20, seed = 10)@estimates
#>   estimand  observed bootstrap_mean bootstrap_sd lower     upper interval_type
#> 1     diff 0.1683333      0.1681667  0.007232561 0.155 0.1792083    percentile
#>   successful_bootstraps  B status
#> 1                    20 20     ok

# Weight, reference and scoring-rule sensitivity are scenario analyses,
# not sampling confidence intervals.
sc <- data.frame(sample_id = rep(paste0("S", 1:8), 2),
  indicator = rep(c("soc", "resp"), each = 8),
  score = c(seq(.4, .75, length.out = 8), seq(.7, .35, length.out = 8)))
head(soilhealth_weight_sensitivity(sc, B = 20, seed = 10)@estimates)
#>   sample_id observed sensitivity_mean sensitivity_sd scenario_lower
#> 1        S1     0.55        0.5497003   1.549248e-02      0.5219423
#> 2        S2     0.55        0.5498002   1.032832e-02      0.5312949
#> 3        S3     0.55        0.5499001   5.164161e-03      0.5406474
#> 4        S4     0.55        0.5500000   6.238915e-17      0.5500000
#> 5        S5     0.55        0.5500999   5.164161e-03      0.5416441
#> 6        S6     0.55        0.5501998   1.032832e-02      0.5332881
#>   scenario_upper scenario_range
#> 1      0.5750678   5.797244e-02
#> 2      0.5667119   3.864829e-02
#> 3      0.5583559   1.932415e-02
#> 4      0.5500000   1.110223e-16
#> 5      0.5593526   1.932415e-02
#> 6      0.5687051   3.864829e-02
long <- data.frame(sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6), indicator = "soc",
  value = c(10:15, 14:19), unit = "g kg-1")
r1 <- soilhealth_reference_group(long, group = "treatment",
  reference = "Control", strata = NULL, min_n = 3)
r2 <- soilhealth_reference_group(long, group = "treatment",
  reference = "Cover", strata = NULL, min_n = 3)
soilhealth_reference_sensitivity(long,
  list(control = r1, cover = r2))@estimates
#>    sample_id indicator n_scenarios scenario_mean scenario_sd scenario_min
#> 1         S1       soc           2    0.04166667  0.05892557   0.00000000
#> 2        S10       soc           2    0.79166667  0.29462783   0.58333333
#> 3        S11       soc           2    0.87500000  0.17677670   0.75000000
#> 4        S12       soc           2    0.95833333  0.05892557   0.91666667
#> 5         S2       soc           2    0.12500000  0.17677670   0.00000000
#> 6         S3       soc           2    0.20833333  0.29462783   0.00000000
#> 7         S4       soc           2    0.29166667  0.41247896   0.00000000
#> 8         S5       soc           2    0.41666667  0.47140452   0.08333333
#> 9         S6       soc           2    0.58333333  0.47140452   0.25000000
#> 10        S7       soc           2    0.41666667  0.47140452   0.08333333
#> 11        S8       soc           2    0.58333333  0.47140452   0.25000000
#> 12        S9       soc           2    0.70833333  0.41247896   0.41666667
#>    scenario_max scenario_range
#> 1    0.08333333     0.08333333
#> 2    1.00000000     0.41666667
#> 3    1.00000000     0.25000000
#> 4    1.00000000     0.08333333
#> 5    0.25000000     0.25000000
#> 6    0.41666667     0.41666667
#> 7    0.58333333     0.58333333
#> 8    0.75000000     0.66666667
#> 9    0.91666667     0.66666667
#> 10   0.75000000     0.66666667
#> 11   0.91666667     0.66666667
#> 12   1.00000000     0.58333333
rulesets <- list(
  conservative = list(soc = list(type = "more", low = 10, high = 20,
                                 unit = "g kg-1")),
  permissive = list(soc = list(type = "more", low = 8, high = 16,
                               unit = "g kg-1")))
soilhealth_scoring_sensitivity(long, rulesets)@estimates
#>    sample_id indicator n_scenarios scenario_mean scenario_sd scenario_min
#> 1         S1       soc           2        0.1250  0.17677670          0.0
#> 2        S10       soc           2        0.8500  0.21213203          0.7
#> 3        S11       soc           2        0.9000  0.14142136          0.8
#> 4        S12       soc           2        0.9500  0.07071068          0.9
#> 5         S2       soc           2        0.2375  0.19445436          0.1
#> 6         S3       soc           2        0.3500  0.21213203          0.2
#> 7         S4       soc           2        0.4625  0.22980970          0.3
#> 8         S5       soc           2        0.5750  0.24748737          0.4
#> 9         S6       soc           2        0.6875  0.26516504          0.5
#> 10        S7       soc           2        0.5750  0.24748737          0.4
#> 11        S8       soc           2        0.6875  0.26516504          0.5
#> 12        S9       soc           2        0.8000  0.28284271          0.6
#>    scenario_max scenario_range
#> 1         0.250          0.250
#> 2         1.000          0.300
#> 3         1.000          0.200
#> 4         1.000          0.100
#> 5         0.375          0.275
#> 6         0.500          0.300
#> 7         0.625          0.325
#> 8         0.750          0.350
#> 9         0.875          0.375
#> 10        0.750          0.350
#> 11        0.875          0.375
#> 12        1.000          0.400

# Ranking stability and superiority against a declared delta.
soilhealth_rank_stability(d, group = "treatment",
  value_col = "soil_health_index", unit_col = "sample_id",
  B = 20, seed = 10)@estimates
#>     group observed_mean observed_rank n_units observed_sd bootstrap_mean
#> 1 Control     0.4666667             2       6  0.02160247      0.4667500
#> 2   Cover     0.6350000             1       6  0.01870829      0.6345833
#>   bootstrap_sd mean_rank median_rank rank_lower rank_upper probability_best
#> 1  0.005579699         2           2          2          2                0
#> 2  0.007490247         1           1          1          1                1
#>   probability_best_mc_se probability_best_mc_se_type
#> 1                   0.05        upper_bound_1_over_B
#> 2                   0.05        upper_bound_1_over_B
#>                    probability_type status
#> 1 bootstrap_frequency_not_posterior     ok
#> 2 bootstrap_frequency_not_posterior     ok
soilhealth_superiority(d, group = "treatment",
  value_col = "soil_health_index", unit_col = "sample_id",
  B = 20, seed = 10, delta = 0.05)
#>   group_a group_b observed_difference bootstrap_mean_difference     lower
#> 1 Control   Cover          -0.1683333                -0.1678333 -0.180875
#>       upper       interval_type interval_truncated_to_support
#> 1 -0.147375 percentile_fallback                         FALSE
#>   probability_a_better probability_a_better_mc_se
#> 1                    0                       0.05
#>   probability_a_better_mc_se_type delta probability_a_better_by_delta
#> 1            upper_bound_1_over_B  0.05                             0
#>   probability_a_better_by_delta_mc_se probability_a_better_by_delta_mc_se_type
#> 1                                0.05                     upper_bound_1_over_B
#>                    probability_type  B n_units_a n_units_b
#> 1 bootstrap_frequency_not_posterior 20         6         6
```
