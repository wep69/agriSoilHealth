# agriSoilHealth 0.5.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release objective

Version 0.5.0 adds an explicit uncertainty and sensitivity layer without
changing the scientific semantics of the data, reference, scoring, MDS,
soil-function, index, or experimental-inference layers implemented
previously. The central rule is that uncertainty must be attached to a
declared source and resampling unit. Individual rows from long-format
indicator data are never treated automatically as independent bootstrap
replicates.

## New S7 class

`SoilHealthUncertainty` retains:

- compact estimates;
- replicate-level or scenario-level results;
- method name;
- source layer;
- complete provenance metadata.

Deterministic scenario analyses are marked separately from stochastic
bootstrap distributions.

## New public API

### `soilhealth_bootstrap()`

Performs nonparametric cluster bootstrap at the declared analysis-unit
level. It accepts optional resampling strata and can clone additional
identifier columns when a unit is drawn repeatedly. Default summaries
are means or medians. Percentile intervals are returned with
replicate-level draws.

### `soilhealth_uncertainty()`

Semantic front end to the cluster bootstrap for score, soil-function,
integrated-index, and compatible numeric data-frame outcomes.

### `soilhealth_propagate()`

Reruns a user-declared deterministic pipeline on every resampled
dataset. The callback may reconstruct reference populations, scoring,
MDS selection, soil functions, weights, integrated indices, and fitted
models. The function requires stable estimand names across successful
replicates, records failure messages, and enforces a minimum
successful-replicate fraction.

### `soilhealth_sensitivity()`

Runs deterministic one-at-a-time scenario analysis for an explicit
parameter. Scenario ranges are not called confidence intervals.

### `soilhealth_weight_sensitivity()`

Perturbs a baseline feature-weight vector with a Dirichlet distribution
centered on the declared weights. The concentration parameter controls
perturbation magnitude. All generated weight vectors and sample-level
index results are retained. The distribution is documented as a
sensitivity device, not as a calibrated probability model for expert
uncertainty unless externally justified. Compact summaries use
`scenario_lower`, `scenario_upper`, and `scenario_range`; these are
sensitivity quantiles, not sampling confidence limits.

### `soilhealth_reference_sensitivity()`

Scores the same study observations against alternative declared
empirical references and reports the resulting scenario spread for each
sample-indicator combination.

### `soilhealth_scoring_sensitivity()`

Scores the same study observations under alternative explicit
scoring-rule sets and reports the resulting scenario spread.

### `soilhealth_rank_stability()`

Bootstraps treatment or management rankings. Without blocks,
experimental units are resampled within treatment groups. With blocks,
whole blocks are resampled to preserve the joint treatment structure.
The output includes observed rank, mean bootstrap rank, a rank interval,
and probability of being ranked first.

### `soilhealth_superiority()`

Uses the same declared resampling scheme as ranking stability to
estimate pairwise bootstrap differences and the probability that one
group is better than another. The interpretation of better is controlled
by `higher_better`.

## Scientific distinctions

### Sampling uncertainty

Bootstrap confidence intervals represent repeated resampling of declared
independent analysis units or complete blocks under the chosen empirical
resampling scheme.

### Reference and scoring uncertainty

Alternative reference populations and alternative scoring rules are
deterministic sensitivity scenarios unless a scientifically justified
probability model over those scenarios is supplied externally. Their
spreads are therefore reported as scenario ranges, not confidence
intervals.

### MDS uncertainty

[`soilhealth_mds_stability()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_mds.md)
from version 0.3.0 remains the dedicated selector-stability diagnostic.
Full pipeline propagation can rerun MDS within each bootstrap replicate
when selector uncertainty must affect downstream quantities.

### Weight sensitivity

Feature-weight perturbation quantifies dependence of an integrated
conclusion on the chosen weight vector. It does not imply that feature
weights are random biological variables.

### Model uncertainty

Version 0.5.0 does not average over arbitrary model families or select
models by p value. When fitted-model uncertainty must be propagated
through the workflow, the model fit belongs inside the deterministic
callback supplied to
[`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
so the declared model is refitted on every resampled dataset.

## Reproducibility

All stochastic functions:

- require an explicit integer seed;
- preserve and restore the caller’s `.Random.seed`;
- retain replicate identifiers;
- retain the resampling unit and scheme in provenance;
- keep failed complete-pipeline replicates visible in metadata.

## Scope boundary

Version 0.5.0 does not yet implement:

- longitudinal monitoring trajectories or minimum detectable change;
- spatial covariance models, variograms, kriging, or spatial
  cross-validation;
- Bayesian posterior propagation;
- automated biological or microbiome pipelines;
- automated reporting and dashboards.

Those capabilities remain assigned to later milestones.
