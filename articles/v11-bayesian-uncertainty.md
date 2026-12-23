# Bayesian uncertainty: Dirichlet core and optional brms model

## Two tiers, honestly labelled

The Bayesian layer has two tiers. **Tier 1** needs no new dependency: a
Dirichlet Bayesian bootstrap over experimental units, a Dirichlet prior
over aggregation weights, Beta/Dirichlet posteriors for proportions and
reference percentiles, and a Monte Carlo decomposition over declared
uncertainty sources. **Tier 2**
([`soilhealth_bayes()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md))
fits a brms/Stan regression when the Suggests package `brms` is
installed; it is never required.

Every posterior statement carries its prior and a `probability_type`
label, so a posterior probability is never silently mixed with the
bootstrap frequencies of
[`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md).

## Bayesian bootstrap: pd, ROPE and HDI

``` r

d <- data.frame(
  unit = paste0("u", 1:18),
  treatment = rep(c("Control", "Cover", "Organic"), each = 6),
  score = c(0.42, 0.45, 0.47, 0.44, 0.46, 0.43,
            0.59, 0.61, 0.63, 0.60, 0.62, 0.64,
            0.70, 0.72, 0.74, 0.71, 0.75, 0.73)
)
bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                 group = "treatment", delta = 0.05,
                                 reference_group = "Control",
                                 B = 9999, seed = 11)
bb@estimates[bb@estimates$kind == "difference",
             c("label", "posterior_median", "lower", "upper", "pd",
               "prob_gt_delta", "prob_rope", "n_units_a", "n_units_b")]
#>               label posterior_median     lower     upper pd prob_gt_delta
#> 4   Cover - Control        0.1699326 0.1463490 0.1933743  1             1
#> 5 Organic - Control        0.2802125 0.2561982 0.3032646  1             1
#>   prob_rope n_units_a n_units_b
#> 4         0         6         6
#> 5         0         6         6
```

What these numbers say, and what they do not:

- `pd` is the posterior probability that the difference is in the
  direction of its median. It is two-sided (`max(p, 1 - p)`), so a
  calibrated `pd > 0.95` occurs in 10% of null replicates (5% per tail),
  not 5%. It says nothing about practical size.
- `prob_gt_delta` is P(difference \> `delta`) and `prob_rope` is
  P(\|difference\| \<= `delta`). `delta` is the analyst’s declared
  practical threshold, not a package default with scientific meaning:
  choose it from agronomic relevance and report it.
- The interval is a highest-density interval (HDI) under a symmetric
  Dirichlet prior over unit weights with `alpha = 0.5` by default
  (Jeffreys prior, declared in the output; `alpha = 1` reproduces the
  canonical Rubin Bayesian bootstrap). It is not a confidence interval,
  and group-mean HDIs still under-cover at small n (see calibration
  below).
- None of this is causal by itself: causality comes from the design.

The same result feeds the Phase 2 interpretation machinery, labelled as
posterior:

``` r

dif <- bb@estimates[bb@estimates$kind == "difference", ]
soilhealth_interpretation_table(bb)[, c("label", "probability",
                                        "probability_type", "pd",
                                        "reading")]
#>               label probability                    probability_type pd
#> 1           Control          NA posterior_dirichlet_bayes_bootstrap NA
#> 2             Cover          NA posterior_dirichlet_bayes_bootstrap NA
#> 3           Organic          NA posterior_dirichlet_bayes_bootstrap NA
#> 4   Cover - Control           1 posterior_dirichlet_bayes_bootstrap  1
#> 5 Organic - Control           1 posterior_dirichlet_bayes_bootstrap  1
#>            reading
#> 1 not_a_difference
#> 2 not_a_difference
#> 3 not_a_difference
#> 4    exceeds_delta
#> 5    exceeds_delta
soilhealth_plot_forest(dif, delta = 0.05,
                       main = "Posterior differences vs Control (HDI)",
                       xlab = "Difference in score")
```

![](v11-bayesian-uncertainty_files/figure-html/bayes-forest-1.png)

## Calibration: declared, not promised

Simulated with known truth (2000 replicates, B = 999, vectorised replica
of the algorithm at alpha = 0.5, validated against the package
function):

| Scenario | Mean coverage | Difference coverage | pd \> 0.95 under null |
|----|----|----|----|
| Beta(2,5), n = 4/group | 80.1% | 88.0% | 15.9% |
| Beta(2,5), n = 6/group | 90.3% | 94.2% | 8.8% |
| Beta(2,5), n = 10/group | 94.2% | 96.8% | 5.8% |
| Normal(0.5, 0.15), n = 4/group | 83.3% | 88.6% | 15.8% |
| Normal(0.5, 0.15), n = 6/group | 90.7% | 93.4% | 10.3% |
| Normal(0.5, 0.15), n = 10/group | 95.6% | 97.0% | 6.3% |

These numbers are at the declared default `alpha = 0.5` (Jeffreys). At
`alpha = 1` (canonical Rubin) the same simulation covered the Beta(2,5)
group mean in only 72.6/81.3/87.1% at n = 4/6/10, because the
Dirichlet(1) posterior sd is only 84.5% of the sampling sd of the mean
at n = 6. Even at alpha = 0.5 the residuals are real: group means
under-cover at small n, n = 4 is poor for every estimand, and
differences over-cover at n = 10 (pd then fires less often than the
calibrated two-sided 10%). With `delta = 0.05` and Beta(2,5) at n =
6/group, mean P(ROPE) was 0.29 under the null and 0.22 when the true
difference was 0.10. So: use this layer for probability interpretation
against a declared `delta`, and use the studentized bootstrap of
[`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
(about 92-96% for nominal 95% in the same scenarios) when a calibrated
interval is the claim. Reporting both, labelled, is the honest
combination.

## Weights with a concentration guide

``` r

sc <- data.frame(
  sample_id = rep(paste0("s", 1:8), 3),
  indicator = rep(c("soc", "ph", "agg"), each = 8),
  score = c(seq(0.3, 0.8, length.out = 8),
            seq(0.8, 0.4, length.out = 8),
            rep(c(0.5, 0.6), 4)),
  treatment = rep(rep(c("A", "B"), each = 4), 3)
)
bw <- soilhealth_bayes_weights(sc, concentration = c(10, 50), B = 4999,
                               seed = 2)
bw@metadata$concentration_guide
#>   concentration approx_weight_sd_equal_weights                     reading
#> 1            10                     0.14213381 diffuse: weights move a lot
#> 2            50                     0.06600984 moderate weight uncertainty
head(bw@estimates[, c("sample_id", "concentration", "posterior_median",
                      "lower", "upper", "rank_median", "rank_lower",
                      "rank_upper")], 8)
#>   sample_id concentration posterior_median     lower     upper rank_median
#> 1        s1            10        0.5302977 0.4220339 0.6591812           8
#> 2        s2            10        0.5724466 0.4822261 0.6579952           4
#> 3        s3            10        0.5403408 0.4865130 0.6034363           7
#> 4        s4            10        0.5816040 0.5526009 0.6079793           3
#> 5        s5            10        0.5530225 0.5300290 0.5729954           6
#> 6        s6            10        0.5913435 0.5545197 0.6222760           2
#> 7        s7            10        0.5597094 0.4953332 0.6301794           5
#> 8        s8            10        0.6002496 0.5019465 0.6903785           1
#>   rank_lower rank_upper
#> 1          1          8
#> 2          1          7
#> 3          3          7
#> 4          2          5
#> 5          4          7
#> 6          2          6
#> 7          2          8
#> 8          1          8
```

Concentration 5-10 is a diffuse weight prior, 20-50 moderate, 100-200
mild. Reporting at least two concentrations makes prior sensitivity
visible; a single uncalibrated constant would hide it. The rank interval
shows whether unit ordering survives weight disagreement.

## Uncertainty by source

``` r

us <- soilhealth_uncertainty_sources(sc, group_col = "treatment",
                                     B = 4999, seed = 4)
us@estimates[, c("estimand", "source", "sd",
                 "share_of_single_source_variance")]
#>   estimand               source          sd share_of_single_source_variance
#> 1    B - A          measurement 0.008248665                     0.028991380
#> 2    B - A            reference 0.033861839                     0.488565322
#> 3    B - A              scoring 0.001803111                     0.001385309
#> 4    B - A              weights 0.029562385                     0.372374984
#> 5    B - A                units 0.015970924                     0.108683005
#> 6    B - A interaction_residual          NA                              NA
#> 7    B - A          all_sources 0.059456235                              NA
us@metadata$rank_interval
#>   sample_id rank_median rank_lower rank_upper posterior_mean     lower
#> 1        s1           6          1          8      0.5307365 0.4158454
#> 2        s2           4          1          8      0.5664492 0.4499636
#> 3        s3           6          1          8      0.5396984 0.4317843
#> 4        s4           4          1          8      0.5772946 0.4724048
#> 5        s5           5          1          8      0.5480154 0.4420553
#> 6        s6           3          1          8      0.5848648 0.4817043
#> 7        s7           5          1          8      0.5581389 0.4515769
#> 8        s8           3          1          8      0.5952395 0.4847854
#>       upper status
#> 1 0.6359335     ok
#> 2 0.6647464     ok
#> 3 0.6423292     ok
#> 4 0.6818601     ok
#> 5 0.6518026     ok
#> 6 0.6886420     ok
#> 7 0.6682496     ok
#> 8 0.7014935     ok
```

Each source declares its assumption (independent measurement error;
finite reference population; shared scoring-curve shift; Dirichlet
weights; Dirichlet unit weights), can be switched off, and the
interaction residual shows non-additivity instead of hiding it. If two
declared sources describe the same physical error, switch one off: the
decomposition cannot know they are the same error.

## Proportions and reference percentiles

``` r

soilhealth_bayes_proportion(7, 10)
#>   success  n observed prior_alpha prior_beta posterior_alpha posterior_beta
#> 1       7 10      0.7           1          1               8              4
#>   posterior_mean posterior_median posterior_sd     lower     upper
#> 1      0.6666667        0.6761955    0.1307441 0.4120584 0.9066386
#>        interval_type cred probability_type
#> 1 posterior_hdi_beta 0.95   posterior_beta
```

[`soilhealth_bayes_percentile()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
does the same for a reference percentile: reference observations
below/equal/above the study value get a Dirichlet prior, so a small
reference population yields a wide HDI instead of a falsely exact
percentile.

## Tier 2: brms model (optional)

With `brms` installed,
[`soilhealth_bayes()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
fits a beta regression (scores in (0, 1); exact 0/1 squeezed and
counted) at two prior scales by default, and returns coefficient HDIs,
pd/ROPE summaries and mandatory diagnostics (R-hat, ESS, divergences).
Bayes factors are not computed by default. This chunk is not evaluated
here because `brms` is an optional Suggests dependency:

``` r

fit <- soilhealth_bayes(score ~ treatment, data = d,
                        prior_scale = c(1, 2.5), delta = 0.05)
fit@estimates
fit@metadata$diagnostics
```
