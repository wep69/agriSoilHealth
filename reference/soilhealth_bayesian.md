# Bayesian layer: Dirichlet core and optional brms model

Phase 3 Bayesian layer in two tiers. Tier 1 needs no new dependency:
Dirichlet Bayesian bootstrap over experimental units, Dirichlet prior
over aggregation weights with a concentration guide, Beta/Dirichlet
posteriors for proportions and reference percentiles, and a Monte Carlo
decomposition over declared uncertainty sources. Posterior statements
are labelled as posterior under the stated prior and are never mixed
silently with bootstrap frequencies. Tier 2, `soilhealth_bayes()`, fits
a brms/Stan model when the Suggests package brms (GPL \>= 2, never an
Import of this MIT package) is installed; without it an instructive
error is raised.

## Usage

``` r
soilhealth_hdi(x, cred = 0.95)

soilhealth_bayes_bootstrap(x, value_col = NULL, unit_col = NULL,
  group = NULL, delta = 0, B = 9999L, cred = 0.95, seed = 1L,
  na_rm = TRUE, reference_group = NULL, alpha = 0.5)

soilhealth_bayes_weights(x, weights = NULL, id_col = "sample_id",
  concentration = c(10, 50), B = 4999L, cred = 0.95, seed = 1L,
  min_features = 2L)

soilhealth_bayes_percentile(x, reference, prior = c(1, 1, 1),
  B = 9999L, cred = 0.95, seed = 1L)

soilhealth_bayes_proportion(success, n, prior = c(1, 1), cred = 0.95)

soilhealth_uncertainty_sources(x, id_col = "sample_id", group_col = NULL,
  weights = NULL,
  sources = c(measurement = TRUE, reference = TRUE, scoring = TRUE,
              weights = TRUE, units = TRUE),
  measurement_sd = 0.02, scoring_sd = 0.10, reference_n = 30,
  concentration = 50, delta = 0, reference_group = NULL, B = 4999L,
  cred = 0.95, seed = 1L, min_features = 2L, alpha = 0.5)

soilhealth_bayes(formula, data, family = c("beta", "gaussian"),
  prior_scale = c(1, 2.5), delta = 0, cred = 0.95, seed = 1L,
  chains = 4L, iter = 2000L, warmup = 1000L, cores = 1L,
  delta_response = NULL, response_contrast = TRUE, ...)
```

## Arguments

- x:

  Posterior draws (`soilhealth_hdi`), score/function/index object or
  data frame (bootstrap), indicator/function scores (weights, sources),
  or study data (percentile).

- cred:

  Credible mass of the highest-density interval.

- value_col, unit_col:

  Response column and independent experimental-unit identifier.

- group:

  Optional single grouping column for group means and pairwise
  differences.

- delta:

  Practical-difference threshold in response units, declared by the
  analyst. `prob_rope` is P(\|difference\| \<= delta).

- B:

  Number of posterior/Monte Carlo draws. Use at least 9999 for reported
  probabilities; Monte Carlo standard errors are reported regardless,
  with a 1/B upper-bound floor when all draws agree.

- seed:

  Reproducibility seed; the caller's RNG state is restored.

- na_rm:

  Remove missing responses within unit aggregation.

- reference_group:

  Optional reference group for differences.

- alpha:

  Symmetric Dirichlet prior parameter over experimental-unit weights
  (Bayesian bootstrap and the `units` uncertainty source). Default 0.5,
  the Jeffreys prior, declared and chosen from package calibration
  simulations; `alpha = 1` reproduces the canonical Rubin Bayesian
  bootstrap. Smaller alpha widens the posterior; report sensitivity when
  n is small. Alpha is recorded in the estimates and metadata.

- weights:

  Optional baseline feature weights.

- id_col:

  Sampling-unit identifier.

- concentration:

  Dirichlet concentration(s) for the weight prior. Guide (equal
  weights): 5–10 diffuse, 20–50 moderate, 100–200 mild, above that
  near-fixed. At least two values are reported by default so prior
  sensitivity is visible.

- min_features:

  Minimum non-missing features per unit.

- reference:

  A `SoilHealthReference` object.

- prior:

  Dirichlet prior over (below, equal, above) for the percentile, or Beta
  prior for the proportion.

- success, n:

  Successes and trials for the proportion posterior.

- group_col:

  Optional grouping column, constant within unit.

- sources:

  Named logical vector switching uncertainty sources (measurement,
  reference, scoring, weights, units) on or off. Each source's
  assumption is declared in the output metadata; sources are independent
  by construction, so switch one off if two describe the same physical
  error.

- measurement_sd:

  Score-scale measurement sd (scalar or named).

- scoring_sd:

  Logit-scale shared scoring-curve sd (scalar or named).

- reference_n:

  Reference sample size behind percentile scores.

- formula, data:

  Model formula and data frame for the brms tier.

- family:

  `beta` for scores in (0, 1) (exact 0/1 squeezed by (y(n-1)+0.5)/n and
  counted) or `gaussian`.

- prior_scale:

  Normal(0, scale) prior sd for fixed effects; each value is fitted and
  reported for prior sensitivity.

- chains, iter, warmup, cores:

  Passed to
  [`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html).

- delta_response:

  Practical threshold for the response-scale contrast ROPE in
  `soilhealth_bayes()`, in response (score) units. `NULL` (default)
  reuses the numeric value of `delta`, declared as such in metadata;
  supply it explicitly when the logit-scale and response-scale
  thresholds should differ. Note `delta` itself is on the coefficient
  (link) scale for this function: logit units for the beta family,
  response units for gaussian.

- response_contrast:

  Add the response-scale contrast row when eligible (beta family,
  exactly one non-intercept coefficient, no interaction):
  `plogis(Intercept + coefficient) - plogis(Intercept)` per draw,
  population-level with random effects at zero. When not computed, the
  status and reason are declared in metadata, never silently absent.
  Intercept and distributional-parameter rows are not differences, so
  their pd/ROPE entries are `NA`.

- ...:

  Additional arguments passed to
  [`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html).

## Value

`soilhealth_hdi` returns named lower/upper bounds.
`soilhealth_bayes_bootstrap`, `soilhealth_bayes_weights`,
`soilhealth_uncertainty_sources` and `soilhealth_bayes` return
`SoilHealthUncertainty` objects with estimates, retained draws and
provenance metadata (priors, diagnostics for brms, source assumptions
and rank intervals for the decomposition). `soilhealth_bayes_percentile`
and `soilhealth_bayes_proportion` return data frames.

## Details

Calibration is declared, not promised. `pd` is two-sided
(`max(p, 1 - p)`), so a calibrated `pd > 0.95` occurs in 10% of null
replicates (5% per tail), not 5%. In package simulations with known
truth (2000 replicates, B = 999, default alpha = 0.5) the nominal 95%
HDI covered the true group mean in 80.1–95.6% of replicates (Beta(2,5):
80.1% at n = 4, 90.3% at n = 6, 94.2% at n = 10; Normal:
83.3/90.7/95.6%) and the true difference in 88.0–97.0% (Beta:
88.0/94.2/96.8%; Normal: 88.6/93.4/97.0%) at n = 4–10 units per group,
and `pd > 0.95` occurred in 15.8–15.9% (n = 4), 8.8–10.3% (n = 6) and
5.8–6.3% (n = 10) of null replicates. The group mean still under-covers
at small n, n = 4 remains poor, and the difference can over-cover at n =
10. The value of this layer is interpretation – probability statements
about a difference against an analyst-declared delta – not guaranteed
interval coverage: for a calibrated interval use the studentized
bootstrap (about 92–96% for nominal 95% in the same scenarios) and
report both, labelled. See the Bayesian vignette for the executed table.
Bayes factors are deliberately not computed by default in the brms tier.

## References

Rubin, D. B. (1981). The Bayesian bootstrap. *The Annals of Statistics*,
9(1), 130–134.

Burkner, P.-C. (2017). brms: An R package for Bayesian multilevel models
using Stan. *Journal of Statistical Software*, 80(1), 1–28. brms is an
optional Suggests backend (GPL \>= 2), never an Import.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_uncertainty](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md),
[soilhealth_interpretation](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)

## Examples

``` r
d <- data.frame(unit = paste0("u", 1:12),
                trt = rep(c("A", "B"), each = 6),
                score = c(0.80, 0.70, 0.75, 0.65, 0.72, 0.68,
                          0.45, 0.50, 0.40, 0.55, 0.48, 0.42))
bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                 group = "trt", delta = 0.05, B = 1999)
bb@estimates[bb@estimates$kind == "difference",
             c("label", "lower", "upper", "pd", "prob_gt_delta",
               "prob_rope")]
#>   label     lower    upper pd prob_gt_delta prob_rope
#> 3 A - B 0.1823787 0.319205  1             1         0
soilhealth_bayes_proportion(7, 10)
#>   success  n observed prior_alpha prior_beta posterior_alpha posterior_beta
#> 1       7 10      0.7           1          1               8              4
#>   posterior_mean posterior_median posterior_sd     lower     upper
#> 1      0.6666667        0.6761955    0.1307441 0.4120584 0.9066386
#>        interval_type cred probability_type
#> 1 posterior_hdi_beta 0.95   posterior_beta


# HDI of arbitrary posterior draws.
set.seed(1)
soilhealth_hdi(rnorm(1000))
#>     lower     upper 
#> -2.088340  2.027056 

# Weight prior and uncertainty-by-source decomposition on scores.
bsc <- data.frame(sample_id = rep(paste0("s", 1:8), 3),
  indicator = rep(c("soc", "ph", "agg"), each = 8),
  score = c(seq(.3, .8, length.out = 8), seq(.8, .4, length.out = 8),
            rep(c(.5, .6), 4)),
  treatment = rep(rep(c("A", "B"), each = 4), 3))
head(soilhealth_bayes_weights(bsc, B = 499, seed = 2)@estimates)
#>   sample_id concentration  observed posterior_mean posterior_median
#> 1        s1            10 0.5333333      0.5312746        0.5291397
#> 2        s2            10 0.5714286      0.5699732        0.5719737
#> 3        s3            10 0.5428571      0.5418202        0.5391480
#> 4        s4            10 0.5809524      0.5805188        0.5814902
#> 5        s5            10 0.5523810      0.5523658        0.5523990
#> 6        s6            10 0.5904762      0.5910644        0.5916744
#>   posterior_sd     lower     upper                   interval_type cred
#> 1   0.06215457 0.4118147 0.6463742 posterior_hdi_dirichlet_weights 0.95
#> 2   0.04696664 0.4758084 0.6558637 posterior_hdi_dirichlet_weights 0.95
#> 3   0.03092243 0.4840185 0.5983741 posterior_hdi_dirichlet_weights 0.95
#> 4   0.01499061 0.5505021 0.6073815 posterior_hdi_dirichlet_weights 0.95
#> 5   0.01099974 0.5321127 0.5728339 posterior_hdi_dirichlet_weights 0.95
#> 6   0.01775845 0.5581788 0.6251958 posterior_hdi_dirichlet_weights 0.95
#>   rank_median rank_lower rank_upper probability_best probability_best_mc_se
#> 1           8          1          8       0.03807615            0.008575949
#> 2           4          1          7       0.33667335            0.021176463
#> 3           7          3          7       0.00000000            0.002004008
#> 4           3          2          5       0.00000000            0.002004008
#> 5           6          4          7       0.00000000            0.002004008
#> 6           2          2          6       0.00000000            0.002004008
#>   probability_best_mc_se_type            probability_type n_features   B status
#> 1              standard_error posterior_dirichlet_weights          3 499     ok
#> 2              standard_error posterior_dirichlet_weights          3 499     ok
#> 3        upper_bound_1_over_B posterior_dirichlet_weights          3 499     ok
#> 4        upper_bound_1_over_B posterior_dirichlet_weights          3 499     ok
#> 5        upper_bound_1_over_B posterior_dirichlet_weights          3 499     ok
#> 6        upper_bound_1_over_B posterior_dirichlet_weights          3 499     ok
head(soilhealth_uncertainty_sources(bsc, group_col = "treatment",
  B = 499, seed = 4)@estimates)
#>   estimand               source     variance          sd
#> 1    B - A          measurement 6.778307e-05 0.008233047
#> 2    B - A            reference 1.211798e-03 0.034810893
#> 3    B - A              scoring 3.204468e-06 0.001790103
#> 4    B - A              weights 8.613349e-04 0.029348507
#> 5    B - A                units 2.527536e-04 0.015898227
#> 6    B - A interaction_residual 1.462338e-03          NA
#>   share_of_single_source_variance share_of_total_variance posterior_mean
#> 1                     0.028279777            0.0175639632             NA
#> 2                     0.505574403            0.3140014263             NA
#> 3                     0.001336936            0.0008303423             NA
#> 4                     0.359357543            0.2231892685             NA
#> 5                     0.105451342            0.0654935683             NA
#> 6                              NA            0.3789214314             NA
#>   posterior_median lower upper pd prob_gt_delta prob_rope
#> 1               NA    NA    NA NA            NA        NA
#> 2               NA    NA    NA NA            NA        NA
#> 3               NA    NA    NA NA            NA        NA
#> 4               NA    NA    NA NA            NA        NA
#> 5               NA    NA    NA NA            NA        NA
#> 6               NA    NA    NA NA            NA        NA
#>                       interval_type cred delta              probability_type
#> 1 posterior_hdi_uncertainty_sources 0.95     0 posterior_monte_carlo_sources
#> 2 posterior_hdi_uncertainty_sources 0.95     0 posterior_monte_carlo_sources
#> 3 posterior_hdi_uncertainty_sources 0.95     0 posterior_monte_carlo_sources
#> 4 posterior_hdi_uncertainty_sources 0.95     0 posterior_monte_carlo_sources
#> 5 posterior_hdi_uncertainty_sources 0.95     0 posterior_monte_carlo_sources
#> 6 posterior_hdi_uncertainty_sources 0.95     0 posterior_monte_carlo_sources
#>     B
#> 1 499
#> 2 499
#> 3 499
#> 4 499
#> 5 499
#> 6 499

# Finite-reference percentile posterior.
long <- data.frame(sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6), indicator = "soc",
  value = c(10:15, 14:19), unit = "g kg-1")
r1 <- soilhealth_reference_group(long, group = "treatment",
  reference = "Control", strata = NULL, min_n = 3)
soilhealth_bayes_percentile(long[long$treatment == "Cover", ], r1,
  B = 499, seed = 1)
#>   row observed_percentile reference_n reference_unit eligible status
#> 1   1           0.7500000           6         g kg-1     TRUE     ok
#> 2   2           0.9166667           6         g kg-1     TRUE     ok
#> 3   3           1.0000000           6         g kg-1     TRUE     ok
#> 4   4           1.0000000           6         g kg-1     TRUE     ok
#> 5   5           1.0000000           6         g kg-1     TRUE     ok
#> 6   6           1.0000000           6         g kg-1     TRUE     ok
#>   posterior_mean posterior_median posterior_sd     lower     upper
#> 1      0.6564430        0.6601263    0.1308388 0.4055645 0.9012624
#> 2      0.7865407        0.8036919    0.1059518 0.5693800 0.9622252
#> 3      0.8279687        0.8487250    0.1101033 0.6206081 0.9894632
#> 4      0.8279473        0.8477968    0.1083358 0.6164702 0.9932098
#> 5      0.8346397        0.8569739    0.1089694 0.6135815 0.9962234
#> 6      0.8298665        0.8533767    0.1137130 0.6051319 0.9923598
#>                       interval_type cred              probability_type
#> 1 posterior_hdi_dirichlet_reference 0.95 posterior_dirichlet_reference
#> 2 posterior_hdi_dirichlet_reference 0.95 posterior_dirichlet_reference
#> 3 posterior_hdi_dirichlet_reference 0.95 posterior_dirichlet_reference
#> 4 posterior_hdi_dirichlet_reference 0.95 posterior_dirichlet_reference
#> 5 posterior_hdi_dirichlet_reference 0.95 posterior_dirichlet_reference
#> 6 posterior_hdi_dirichlet_reference 0.95 posterior_dirichlet_reference

# Tier 2 needs the optional brms/Stan toolchain, so it is not run here.
if (FALSE) { # \dontrun{
fit <- soilhealth_bayes(score ~ trt, data = d, delta = 0.05)
fit@estimates
} # }
```
