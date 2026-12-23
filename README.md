# agriSoilHealth

Design-aware soil-health diagnosis, monitoring and reporting in R: declared experimental units, transparent scoring, component profiles before any single index, and uncertainty that is propagated and labelled rather than hidden. Version 1.2.0, 135 exports (119 functions and 16 S7 classes), 12 vignettes.

## Installation

Install from GitHub with either `remotes` or `pak` (equivalent routes; use whichever you already have):

```r
# Option A: remotes
# install.packages("remotes")  # if needed
remotes::install_github("wep69/agriSoilHealth")

# Option B: pak
# install.packages("pak")  # if needed
pak::pak("wep69/agriSoilHealth")

library(agriSoilHealth)
```

The core needs only `S7` (plus base/recommended R), so either command above is sufficient for diagnosis, scoring, bootstrap, Bayesian-bootstrap, interpretation and monitoring workflows. Optional layers use packages declared in `Suggests` and fail with an instructive error when absent: `sf`/`terra`/`gstat`/`spdep` for spatial analysis, `brms` for hierarchical Bayesian models, `emmeans`/`nlme` for model-based contrasts. To install those optional dependencies as well, add `dependencies = TRUE`:

```r
# With all optional (Suggests) dependencies:
remotes::install_github("wep69/agriSoilHealth", dependencies = TRUE)
# or
pak::pak("wep69/agriSoilHealth", dependencies = TRUE)
```

## What this package does differently

- **The experimental unit is declared first.** Subsamples, depth layers, repeated occasions and long-format indicator rows are never counted as independent replication; bootstrap resampling moves whole units within declared strata.
- **Profiles before indices.** Indicator scores and soil-function profiles stay inspectable; an integrated index is an explicit, optional summary reported with its components, and categorical thresholds are analyst choices, never package defaults.
- **Uncertainty with a label.** Studentized bootstrap intervals, bootstrap frequencies, Dirichlet (Bayesian bootstrap) posteriors and weight-sensitivity ranges are distinct quantities, named as such in every table and figure, with Monte Carlo standard errors for reported probabilities.
- **Practical thresholds are declared.** Forest plots, ROPE probabilities and interpretation tables are read against an analyst-supplied `delta`, not against zero alone and not with significance letters.
- **Monitoring is paired.** Change, trajectories and minimum detectable change (MDC) are computed on paired units, with a three-way classification (below).

All data in the examples are simulated teaching data. They demonstrate the workflow and its reading; they are not experimental evidence about any management practice.

## Example 1 - Diagnosis and component profile (teaching data, 2026)

```r
raw <- utils::read.csv(
  system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth"),
  stringsAsFactors = FALSE
)
x <- soilhealth_data(raw)
design <- soilhealth_design(x, treatment = "treatment", block = "block",
                            plot = "plot", time = "time",
                            sample_unit = "plot")
xh <- soilhealth_harmonize(x)
rules <- list(
  bulk_density = list(type = "less", low = 1.2, high = 1.7, unit = "Mg m-3"),
  soc = list(type = "more", low = 10, high = 25, unit = "g kg-1"),
  aggregate_stability = list(type = "more", low = 30, high = 70, unit = "%"),
  ph = list(type = "range", outer_low = 4.0, ideal_low = 5.5,
            ideal_high = 6.5, outer_high = 8.0, unit = "pH"),
  electrical_conductivity = list(type = "less", low = 0.1, high = 0.5,
                                 unit = "dS m-1"),
  respiration = list(type = "more", low = 30, high = 80,
                     unit = "mg CO2-C kg-1 d-1")
)
scores <- soilhealth_score(xh, method = "rules", rules = rules)
index <- soilhealth_index(scores, method = "weighted_mean",
                          id_col = "sample_id")
ws <- soilhealth_weight_sensitivity(scores, B = 999, seed = 42)
dx <- soilhealth_diagnose(scores, index = index, uncertainty = ws@estimates,
                          thresholds = c(0.25, 0.50, 0.75),
                          labels = c("critical", "low", "moderate", "good"))
soilhealth_explain(dx, id = "B1-COVER-2026")
```

![Component profile for one teaching-data sample](man/figures/01-diagnosis-profile.svg)

Mean index by treatment in 2026 (equal weights, explicit rules):

| treatment | n_plots | mean_index |
|---|---|---|
| Compost | 4 | 0.765 |
| Conventional | 4 | 0.526 |
| CoverCrop | 4 | 0.693 |

Explanation generated for one sample: "Explicit overall index = 0.684 (moderate). Nearest classification threshold = 0.750; signed distance (index - threshold) = -0.066. Weight-sensitivity range [0.638, 0.734] (not a sampling confidence interval); the class is stable across this range. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 1.000, attained contribution 0.167). Largest diagnostic limitation(s): soc (score 0.527, limiting pressure 0.079). Component attributions are descriptive diagnostics and are not causal effects."

Largest limiting components for that sample (diagnostic attribution):

| component | score | limiting_pressure |
|---|---|---|
| soc | 0.527 | 0.079 |
| respiration | 0.533 | 0.078 |
| bulk_density | 0.607 | 0.066 |

**How to read it.** Start from the component profile, not the index: which components attain little, how complete the profile is, and how far the index sits from any threshold *you* declared. The weight-sensitivity range shows whether the class survives plausible reweighting; it is not a sampling confidence interval.

**What not to conclude.** Limiting-component ranking is descriptive attribution, not a causal effect of changing that component, and the class labels come from the thresholds supplied in the call - the package ships no universal cut-offs.

Examples 2-4 use the same declared simulation (2 sites x 3 treatments x 6 plots = 36 plots, one index value per plot) so the three uncertainty readings can be compared on identical numbers. Each example is self-contained: the simulation block is repeated inside it, so any example can be copied and run on its own in a fresh session (after `library(agriSoilHealth)`). The same holds for Examples 1 and 5.

## Example 2 - Stratified bootstrap with studentized intervals

```r
set.seed(20261222)
trial <- expand.grid(rep = 1:6,
                     treatment = c("Conventional", "CoverCrop", "Compost"),
                     site = c("SiteA", "SiteB"),
                     stringsAsFactors = FALSE)
mu <- c(Conventional = 0.52, CoverCrop = 0.60, Compost = 0.63)[trial$treatment] +
  ifelse(trial$site == "SiteB", 0.02, -0.02)
trial$plot <- paste(trial$site, trial$treatment, trial$rep, sep = "-")
trial$index <- pmin(0.98, pmax(0.02, stats::rnorm(nrow(trial), mu, 0.06)))

boot <- soilhealth_bootstrap(
  trial, value_col = "index", unit_col = "plot",
  group = c("treatment", "site"), strata = c("treatment", "site"),
  B = 4999, seed = 42, interval = "studentized"
)
boot@estimates
```

![Stratified bootstrap means with studentized intervals](man/figures/02-stratified-bootstrap.svg)

| treatment | site | observed | lower | upper | n_units | interval_type | status |
|---|---|---|---|---|---|---|---|
| Conventional | SiteA | 0.484 | 0.431 | 0.592 | 6 | studentized | ok |
| Conventional | SiteB | 0.547 | 0.491 | 0.629 | 6 | studentized | ok |
| CoverCrop | SiteA | 0.606 | 0.572 | 0.678 | 6 | studentized | ok |
| CoverCrop | SiteB | 0.582 | 0.494 | 0.669 | 6 | studentized | ok |
| Compost | SiteA | 0.576 | 0.430 | 0.619 | 6 | studentized | ok |
| Compost | SiteB | 0.679 | 0.620 | 0.733 | 6 | studentized | ok |

**How to read it.** Whole plots are resampled *within* each treatment x site stratum, so the design composition is preserved in every replicate; the interval is the studentized (bootstrap-t) interval for the mean, truncated to [0, 1] only when declared in `status`. Report `n_units` (plots), never row counts.

**What not to conclude.** A nominal 95% studentized interval is not a guarantee: in package simulations with known truth it covered about 92-96% for a nominal 95% interval, with residual undercoverage at very small group sizes under skewness. Percentile intervals undercover more and are not the default for means.

## Example 3 - Forest plot, ROPE band and interpretation table (delta = 0.05)

```r
set.seed(20261222)
trial <- expand.grid(rep = 1:6,
                     treatment = c("Conventional", "CoverCrop", "Compost"),
                     site = c("SiteA", "SiteB"),
                     stringsAsFactors = FALSE)
mu <- c(Conventional = 0.52, CoverCrop = 0.60, Compost = 0.63)[trial$treatment] +
  ifelse(trial$site == "SiteB", 0.02, -0.02)
trial$plot <- paste(trial$site, trial$treatment, trial$rep, sep = "-")
trial$index <- pmin(0.98, pmax(0.02, stats::rnorm(nrow(trial), mu, 0.06)))

sup <- soilhealth_superiority(
  trial, group = "treatment", value_col = "index", unit_col = "plot",
  reference_group = "Conventional", delta = 0.05, B = 9999, seed = 42
)
soilhealth_interpretation_table(sup, delta = 0.05)
```

![Forest plot of differences against a ROPE band](man/figures/03-forest-rope.svg)

| contrast | estimate | lower | upper | delta | prob_exceeds_delta | mc_se | reading | n |
|---|---|---|---|---|---|---|---|---|
| Compost - Conventional | 0.112 | 0.047 | 0.171 | 0.050 | 0.984 | 0.001 | inconclusive | 12 vs 12 |
| CoverCrop - Conventional | 0.078 | 0.019 | 0.134 | 0.050 | 0.851 | 0.004 | inconclusive | 12 vs 12 |

Generated reading, first contrast: "Estimate 0.112, interval [0.047, 0.171]; the interval crosses the delta = 0.050 boundary, so the reading against the practical threshold is inconclusive. Bootstrap probability of exceeding delta = 0.984 (Monte Carlo SE 0.0013); a bootstrap frequency, not a posterior probability. Based on n = 12 vs 12 units. Descriptive/model-based reading, not by itself causal evidence."

**How to read it.** Compare the whole interval with the ROPE band [-delta, delta] = [-0.05, 0.05], not only with zero: `exceeds_delta`, `within_delta` and `inconclusive` are different conclusions, and `inconclusive` is an honest answer at small n. The probability is a bootstrap frequency (labelled `bootstrap_frequency_not_posterior`), reported with its Monte Carlo SE.

**What not to conclude.** Exceeding delta in a simulated or observational comparison is not by itself causal evidence; causality comes from the design and its assumptions, which the plot does not establish.

## Example 4 - Bayesian bootstrap (Dirichlet alpha = 0.5, Jeffreys)

```r
set.seed(20261222)
trial <- expand.grid(rep = 1:6,
                     treatment = c("Conventional", "CoverCrop", "Compost"),
                     site = c("SiteA", "SiteB"),
                     stringsAsFactors = FALSE)
mu <- c(Conventional = 0.52, CoverCrop = 0.60, Compost = 0.63)[trial$treatment] +
  ifelse(trial$site == "SiteB", 0.02, -0.02)
trial$plot <- paste(trial$site, trial$treatment, trial$rep, sep = "-")
trial$index <- pmin(0.98, pmax(0.02, stats::rnorm(nrow(trial), mu, 0.06)))

bb <- soilhealth_bayes_bootstrap(
  trial, value_col = "index", unit_col = "plot", group = "treatment",
  reference_group = "Conventional", delta = 0.05,
  B = 9999, seed = 42, alpha = 0.5
)
bb@estimates[bb@estimates$kind == "difference", ]
```

![Posterior density with ROPE band and HDI](man/figures/04-bayesian-posterior-rope.svg)

| contrast | observed | hdi_lower | hdi_upper | pd | prob_gt_delta | prob_rope | prob_lt_minus_delta | alpha | n |
|---|---|---|---|---|---|---|---|---|---|
| CoverCrop - Conventional | 0.078 | 0.010 | 0.144 | 0.988 | 0.805 | 0.195 | 0.000 | 0.500 | 12 vs 12 |
| Compost - Conventional | 0.112 | 0.042 | 0.185 | 0.998 | 0.949 | 0.051 | 0.000 | 0.500 | 12 vs 12 |

**How to read it.** `pd` is the (two-sided) posterior probability of direction, `prob_gt_delta` the posterior probability that the difference exceeds the declared practical threshold, and `prob_rope` the posterior mass inside the ROPE; the three probabilities `prob_gt_delta + prob_rope + prob_lt_minus_delta` sum to 1. The interval is a highest-density interval (HDI) under the declared symmetric Dirichlet prior over unit weights (alpha = 0.5, Jeffreys; alpha = 1 reproduces the canonical Rubin Bayesian bootstrap).

**Calibration, declared not promised.** In package simulations (Beta(2,5), alpha = 0.5) the nominal 95% HDI for a two-group difference covered the truth in 88.0% (n = 4 per group), 94.2% (n = 6) and 96.8% (n = 10); the group-mean HDI undercovers at small n, and a two-sided `pd > 0.95` occurs at a nominal 10% rate under the null (5% per tail), not 5%. Report the Bayesian reading alongside the studentized bootstrap interval, each labelled.

## Example 5 - Monitoring, MDC and three-way change classification

```r
raw <- utils::read.csv(
  system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth"),
  stringsAsFactors = FALSE
)
x <- soilhealth_data(raw)
xh <- soilhealth_harmonize(x)
rules <- list(
  bulk_density = list(type = "less", low = 1.2, high = 1.7, unit = "Mg m-3"),
  soc = list(type = "more", low = 10, high = 25, unit = "g kg-1"),
  aggregate_stability = list(type = "more", low = 30, high = 70, unit = "%"),
  ph = list(type = "range", outer_low = 4.0, ideal_low = 5.5,
            ideal_high = 6.5, outer_high = 8.0, unit = "pH"),
  electrical_conductivity = list(type = "less", low = 0.1, high = 0.5,
                                 unit = "dS m-1"),
  respiration = list(type = "more", low = 30, high = 80,
                     unit = "mg CO2-C kg-1 d-1")
)
scores <- soilhealth_score(xh, method = "rules", rules = rules)
index <- soilhealth_index(scores, method = "weighted_mean",
                          id_col = "sample_id")

mdc <- soilhealth_mdc(index@index, value_col = "soil_health_index",
                      unit_col = "plot", time_col = "time",
                      group = "treatment")
classified <- soilhealth_change_classify(mdc, direction = "higher_better")
classified@estimates
monitor <- soilhealth_monitor(index@index,
                              value_col = "soil_health_index",
                              unit_col = "plot", time_col = "time",
                              group = "treatment")
```

![Monitoring trajectory by treatment](man/figures/05-monitoring-trajectory.svg)

| treatment | n_pairs | observed_mean_change | lower | upper | mdc | classification | status |
|---|---|---|---|---|---|---|---|
| Conventional | 4 | 0.005 | -0.003 | 0.013 | 0.010 | inconclusive_within_mdc | ok |
| CoverCrop | 4 | 0.035 | 0.030 | 0.041 | 0.008 | improvement_exceeds_mdc | ok |
| Compost | 4 | 0.027 | 0.022 | 0.032 | 0.007 | improvement_exceeds_mdc | ok |

**How to read it.** Change is paired by plot. The MDC is the minimum detectable *mean* change for the group at the declared alpha/power, given the variability of the paired differences - a group-level planning quantity, not an individual laboratory threshold. Classification is three-way: change exceeding the MDC; change below the MDC whose interval still excludes zero (`*_below_mdc_ci_excludes_zero`, positive evidence that must not be hidden); and `inconclusive_within_mdc` (interval includes zero).

In this teaching data the classifications obtained are: Conventional = inconclusive_within_mdc; CoverCrop = improvement_exceeds_mdc; Compost = improvement_exceeds_mdc. A change smaller than the MDC is not proof of no change, and an MDC computed from the observed SD (`mdc_basis = "posthoc_observed_sd"`) is a post-hoc planning figure, not a pre-registered detection guarantee.

## Positioning

`agriSoilHealth` does not try to be a catalogue of soil-quality index recipes, a calibrated laboratory scoring service, or a soil-profile database:

| Tool / framework | Centre of gravity | Relation to this package |
|---|---|---|
| SQIpro (R) | Several SQI construction methods (linear, regression, PCA, fuzzy, entropy, TOPSIS) with scoring options and group comparisons | Complementary recipe catalogue; agriSoilHealth instead centres the experimental design, propagated uncertainty and monitoring/MDC |
| SMAF / Cornell CASH | Established assessment frameworks: non-linear scoring adjusted by site factors (SMAF) and texture-grouped scores with interpretive bands (CASH) | Methodological references for scoring and interpretation; agriSoilHealth ships no universal curves or bands and makes reference, rules and thresholds explicit analyst inputs |
| aqp (R) | Quantitative pedology: soil-profile collections, horizon/depth handling, profile visualisation and aggregation | Interoperate on profile/depth semantics rather than compete; agriSoilHealth starts from declared sampling/experimental units and indicator tables |

The defensible niche is design-aware inference for soil-health experiments and monitoring: correct unit of replication, uncertainty with declared calibration, profiles with effects and intervals, and detectable-change planning.

## Limitations (honest list)

- **Small-n calibration.** Studentized bootstrap: about 92-96% for a nominal 95% interval. Bayesian bootstrap (alpha = 0.5): difference HDI coverage 88.0%/94.2%/96.8% at n = 4/6/10 per group (Beta(2,5) simulations), the group-mean HDI undercovers at small n, two-sided pd nominal 10% under the null. Neither interval should be quoted as an exact 95% guarantee at very small n.
- **Scores are only as defensible as their reference and rules.** The package makes them explicit and versionable; it cannot validate a benchmark for your soil, climate or function.
- **A single index compensates.** Equal or PCA weights are value choices; report components and weight sensitivity with any index, and expect method choice to move intermediate rankings.
- **Optional layers need optional packages.** Spatial (sf/terra/gstat/spdep) and hierarchical Bayesian (brms/Stan) workflows are in `Suggests`; the Bayesian layer reports coefficients on the link scale, so a delta on that scale must be declared as such.
- **Validation state.** Full test suite on a machine with all Suggests installed: 957 pass / 0 fail / 0 skip / 5 warn; on a minimal VM without the spatial/brms Suggests: 890 pass / 0 fail / 14 skip / 0 warn (skips are exactly those optional layers).
- **Not causal machinery.** Diagnosis, drivers and limiting components are descriptive attribution; treatment-effect claims require the design, randomisation and model assumptions to support them.

## Documentation

12 vignettes progress from foundations to advanced use:

- `v00-overview`
- `v01-data-design-and-qc`
- `v02-context-reference-scoring`
- `v03-mds-functions-indices`
- `v04-experimental-inference`
- `v05-uncertainty-sensitivity`
- `v06-temporal-monitoring`
- `v07-spatial-soil-health`
- `v08-biological-microbiological-soil-health`
- `v09-integrated-diagnosis-reporting`
- `v10-foundations-to-advanced-tutorial`
- `v11-bayesian-uncertainty`

License: MIT + file LICENSE.

---

*README generated programmatically by `release-1.2.0/gerar_readme.R` from agriSoilHealth 1.2.0 installed from the final release source, under R version 4.6.2 (2026-10-29). Every number above was produced by executing the printed code with the printed seeds; figures are in `man/figures/`. Calibration figures are the declared package simulation results cited in the text; test-suite figures are the final executed 1.2.0 validation results, not recomputed by this script.*
