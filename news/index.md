# Changelog

## agriSoilHealth 1.2.0 (2026-12-22)

This release corrects the uncertainty machinery, adds an interpretation
layer, and adds a Bayesian layer. Behaviour changes are declared first,
because several 1.0.0 results change: they were silently wrong.

### Breaking and behaviour changes (read before upgrading)

- Bootstrap resampling is now stratified by unit-level grouping columns
  (for example treatment) by default when `group` is supplied and
  `strata` is `NULL`. Version 1.0.0 resampled pooled across groups,
  which understated interval width. Group sample sizes are now preserved
  in every replicate.
- The bootstrap/ranking/superiority estimand is a summary over
  experimental units: rows within a unit are averaged before resampling,
  so unequal subsampling no longer outweighs units. Ranking no longer
  requires one row per unit.
- A stratum with one unit always retains that unit (with a warning)
  instead of sampling units from other strata. This affected
  [`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  and
  [`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md).
- Grouping keys are collision-safe: labels containing `.` no longer
  merge distinct groups.
- Guardrails are now errors or explicit flags instead of silent values:
  fewer than two units with finite values per group, all-missing
  responses and infinite responses are errors; constant groups warn and
  are flagged `status = "constant_values"`; `successful_bootstraps`
  counts only finite replicates; an index whose available features have
  zero total weight is `NA` with
  `index_status = "zero_available_weight"` (never a silent `NaN`);
  weights for unknown features are an error.
- The default bootstrap interval for a mean is now the studentized
  (bootstrap-t) interval (`interval = "studentized"`, with
  `"percentile"` and `"bca"` available). Coverage is scenario-dependent
  and declared, not promised: roughly 92-96% for a nominal 95%
  studentized interval across Beta/Normal simulations at 4-10 units per
  group, with residual undercoverage at small group sizes under
  skewness. Percentile intervals undercovered more strongly (about
  80-90%), which is why the median’s percentile interval warns
  explicitly. Endpoints are truncated to \[0, 1\] when every observed
  unit value is a score in that support, and the truncation is declared.
- [`soilhealth_mdc()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  declares its basis (`mdc_basis = "planning_sd"` vs descriptive
  `"posthoc_observed_sd"`, new `planning_sd` argument); zero-variance
  paired differences give `status = "zero_variance"` and an `NA` MDC,
  never zero.
  [`soilhealth_change_classify()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  is now three-way (`*_exceeds_mdc`, `*_below_mdc_ci_excludes_zero`,
  `inconclusive_within_mdc`), replacing `within_mdc`.
- [`soilhealth_compare()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md),
  [`soilhealth_contrast()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  and
  [`soilhealth_effect()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  reconstruct the reference grid from the analysis data stored in the
  model object (new `data` argument), fixing repeated-measures fits, and
  carry an `interaction_note` when a model interaction is significant,
  because marginal means average over the interacting factor.
- Report/dashboard `scenario_*` columns are renamed and labelled as
  weight-sensitivity ranges (`weight_sensitivity_*`), never as sampling
  confidence intervals. The CSV export bundle keeps the original column
  names and stays complete and unformatted.

### Phase 1: uncertainty corrections

- New `interval` argument in
  [`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)/
  [`soilhealth_uncertainty()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  and in
  [`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  (studentized Welch or percentile interval for the difference).
- [`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  gains `delta` (practical-difference threshold),
  `probability_a_better_by_delta`, Monte Carlo standard errors,
  `n_units_a`/`n_units_b`, and an explicit
  `probability_type = "bootstrap_frequency_not_posterior"` label:
  bootstrap probabilities are frequencies over resampled experimental
  units, not posterior probabilities.
  [`soilhealth_rank_stability()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  reports `probability_best_mc_se` and shares tie credit so
  `probability_best` sums to one. A bootstrap probability of exactly 0
  or 1 reports the upper-bound Monte Carlo standard error floor `1/B`
  (flagged `*_mc_se_type = "upper_bound_1_over_B"`) instead of a silent
  zero.
- [`soilhealth_trajectory()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  no longer leaks `essentially perfect fit` warnings; exact and constant
  trajectories are flagged through `status`.
- Vignettes v05 and v10 updated to the corrected usage (stratified
  default, `B = 999` for reported intervals/probabilities).

### Phase 2: interpretation in tables and figures

No new estimator and no new dependency: every figure uses base graphics
only, the colourblind-safe Okabe-Ito palette (an approximated cividis
scale for the heatmap) with symbol/line-type redundancy, explicit
missing values, subtitles naming the interval type, sample size when
known, and the non-causal reading. Every plotting function restores
[`par()`](https://rdrr.io/r/graphics/par.html) on exit and returns the
plotted data invisibly.

- Six new exported functions (128 exports in total at that point):
  [`soilhealth_plot_forest()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)
  (one estimate/contrast and interval per row against zero and a
  declared practical threshold `delta`, with shaded ROPE band
  `[-delta, delta]`),
  [`soilhealth_plot_profile()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)
  (group-by-component estimates with intervals in fixed first-appearance
  order, never sorted by value),
  [`soilhealth_plot_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)
  (estimate-and-interval rows annotated with P(exceeding `delta`) and
  its Monte Carlo standard error, or a histogram of replicate draws),
  [`soilhealth_plot_heatmap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)
  (component scores by unit on a 0-1 scale, missing scores as grey cells
  labelled “NA”, adaptive label sizing and a `show_values` argument),
  [`soilhealth_plot_trajectory()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)
  (group trajectories with intervals and optional
  minimum-detectable-change annotation), and
  [`soilhealth_interpretation_table()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)
  (one row per estimate or difference with a declared reading against
  `delta`: `exceeds_delta`, `below_minus_delta`, `within_delta`,
  `inconclusive`, plus interpretation text generated from the numbers in
  the table).
- Reading rules are explicit and non-causal: a reading compares the
  whole interval with the declared `delta` band; causality still depends
  on the experimental design and model. Bootstrap probabilities appear
  only when the supplied table contains the probability for exactly the
  requested `delta`.
- Sample size travels with comparisons: `n_units_a`/`n_units_b` in
  superiority results and distinct experimental-unit counts attached by
  [`soilhealth_compare()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)/[`soilhealth_contrast()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)/[`soilhealth_effect()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  for a single `specs` factor, so figures and the interpretation table
  state `n` per group.
- [`soilhealth_plot()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
  is corrected and extended: fixed component order, missing scores as
  empty dotted slots labelled “NA”, new `threshold` argument for
  analyst-supplied (or stored) classification thresholds, and `top_n`
  limiting driver/limitation displays with the omitted count announced.
  Profile subtitles report the overall index and any aligned uncertainty
  band; driver/limitation subtitles state the attained/limiting sums and
  their relation to the overall index when the same weights define it.
- [`soilhealth_explain()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
  returns the numbers behind the text alongside the historical
  `id`/`explanation` columns: overall score and condition, nearest
  classification threshold and signed distance to it, the
  weight-sensitivity range and whether the class is stable across it,
  component completeness, and the strongest/limiting components with
  scores and diagnostic attributions. Attributions remain descriptive
  diagnostics, not causal effects.
- Reports and dashboards are formatted for reading without silent
  truncation: numbers rounded by column type (scores/estimates to 3
  decimals, probabilities to 3, Monte Carlo standard errors to 4,
  p-values to 3 with `<0.001`), long tables declaring rows shown and
  omitted (“full table in CSV export”), unstable classes under weight
  perturbation flagged, and the standard interpretation table included
  when aligned uncertainty carries usable estimates.

### Phase 3: Bayesian layer in tiers

Seven new exports, 135 in total. Posterior probabilities are labelled as
posterior under the stated prior and are never mixed silently with
bootstrap frequencies; the interpretation table and forest plot accept
Bayesian results with HDI/ROPE/pd labelled as posterior.

- Tier 1 (core, no new dependency):
  [`soilhealth_bayes_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  puts Dirichlet weights over experimental units within each group (unit
  estimand and Phase 1 guardrails retained) and returns group means and
  pairwise differences with posterior mean/median/sd, highest-density
  intervals
  ([`soilhealth_hdi()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md),
  own implementation), `pd`, P(difference \> delta), P(\|difference\|
  \<= delta) ROPE three-way probabilities against an analyst-declared
  `delta`, Monte Carlo standard errors with the 1/B floor, retained
  draws, and `probability_type = "posterior_dirichlet_bayes_bootstrap"`.
  The symmetric Dirichlet prior parameter `alpha` defaults to 0.5
  (Jeffreys prior, declared in estimates and metadata); `alpha = 1`
  reproduces the canonical Rubin Bayesian bootstrap. The same `alpha` is
  exposed by the `units` source of
  [`soilhealth_uncertainty_sources()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md).
- Calibration declared from executed simulation (2000 replicates, B =
  999, alpha = 0.5): nominal 95% HDI coverage of the difference was
  88.0/94.2/96.8% and of the group mean 80.1/90.3/94.2% at n = 4/6/10
  units per group (Beta(2,5)); group means still under-cover at small n,
  n = 4 remains poor, and differences can over-cover at n = 10. `pd` is
  two-sided, so a calibrated `pd > 0.95` occurs in 10% of null
  replicates (5% per tail), not 5%; observed null rates were about
  15.8-15.9% (n = 4), 8.8-10.3% (n = 6) and 5.8-6.3% (n = 10). There is
  no 95% promise: this layer is for probability interpretation against a
  declared `delta`, and the studentized bootstrap remains the
  calibrated-interval tool. Vignette `v11-bayesian-uncertainty` shows
  the executed table.
- [`soilhealth_bayes_weights()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  reports a declared Dirichlet weight prior at two concentrations by
  default, with a concentration guide (5-10 diffuse, 20-50 moderate,
  100-200 mild), index HDIs and rank intervals.
- [`soilhealth_bayes_proportion()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  (exact Beta posterior) and
  [`soilhealth_bayes_percentile()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  (Dirichlet posterior over below/equal/above reference counts)
  propagate finite-reference uncertainty instead of treating empirical
  percentiles as exact.
- [`soilhealth_uncertainty_sources()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  decomposes Monte Carlo variance by declared source (measurement,
  reference, scoring curve, weights, units), each switchable with its
  assumption stated, reporting single-source shares, total variance, the
  interaction residual and per-unit rank intervals. Sources are
  independent by construction; double counting is the analyst’s declared
  choice, never silent.
- The practical-difference `delta` reading and by-delta probability are
  restricted to difference rows; group-mean/estimate rows carry
  `reading = "not_a_difference"` in the interpretation table and forest
  plot.
- Tier 2 (optional):
  [`soilhealth_bayes()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  fits a brms/Stan beta (or Gaussian) regression when the Suggests
  package `brms` is installed (GPL \>= 2, Suggests only, never an
  Import), with explicit priors fitted at two scales for sensitivity,
  exact 0/1 squeezing declared and counted, mandatory
  R-hat/ESS/divergence diagnostics, HDI/pd/ROPE coefficient summaries on
  the link scale, an eligible response-scale contrast row with its own
  declared threshold (`delta_response`), and no Bayes factor by default.
  Without brms it raises an instructive error pointing to the Tier 1
  functions.

### Phase 4: documentation and release preparation

- Fixed a silent label permutation in
  [`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  when explicit `strata` crossed the summary groups (for example
  `group = "treatment", strata = "site"`): bootstrap means and intervals
  could be attached to the wrong group. Summaries are now matched by
  group value, never by first-appearance order; results for the default
  stratified case are unchanged at the same seed.
- [`soilhealth_bayes()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)
  labels the beta precision parameter `phi` (exponentiated from log phi)
  instead of `Intercept`, declares the scale of every estimate row
  (`logit`, `phi_precision`, `response`, …), restricts `pd`/ROPE/`delta`
  to difference/coefficient rows, and adds an eligible response-scale
  contrast with its own declared threshold (`delta_response`).
- Variogram fitting now derives declared initial parameters from the
  empirical variogram when the user does not supply them, captures gstat
  non-convergence into a package warning with context, and records
  `variogram_fit_status`/`fit_converged` instead of leaking a bare “No
  convergence” warning.
- Reference pages, pkgdown index, citation files and positioning notes
  were completed; see Documentation below. The README was rewritten for
  this release with five executed examples and figures in
  `man/figures/`, generated programmatically against the final 1.2.0
  source.

### Documentation

- Help pages now carry cross-references (`\seealso`) and literature
  references; the full reference and method notes ship inside the
  tarball as `inst/REFERENCE_NOTES.md`, including the positioning
  against SQIpro, SMAF/Cornell CASH and aqp (also summarised in the
  overview vignette). `inst/CITATION` and `CITATION.cff` were added.

## agriSoilHealth 1.0.0

### Stable consolidation release

- Consolidated the complete public scientific workflow implemented from
  0.1.0 through 0.9.0 without introducing a hidden new estimator.
- Froze the first stable public API at 122 exported classes/functions
  and added a complete API-regression test.
- Added an exact 1.0.0 version gate while converting the 0.9.0 version
  test to historical compatibility semantics.
- Froze all seven deterministic teaching datasets with
  `inst/extdata/DATASET_MANIFEST_SHA256.txt`.
- Added `tools/verify_datasets.R` to regenerate the seven teaching
  datasets from `data-raw/` in an isolated directory and compare their
  scientific content against the frozen release copies.
- Added `v10-foundations-to-advanced-tutorial.Rmd`, bringing the
  progressive documentation set to eleven vignettes.
- Added a core cross-layer integration test from data/design through
  harmonisation, explicit scoring, soil functions, optional synthesis,
  diagnosis, and tidy interoperability.
- Added deterministic numerical smoke controls for unit conversion,
  scoring, integrated synthesis, diagnosis, fumigation-extraction
  biomass, diversity, fixed-effect modelling, temporal change, frozen
  data, and Markdown reporting.
- Added `tools/preflight_release.R` for R parsing, DCF, dependency,
  vignette-code, manifest, and dataset checks.
- Added `RELEASE_CHECKLIST.md`, `NUMERICAL_VALIDATION.md`,
  `API_STABILITY.md`, and `REPRODUCIBILITY.md`.
- Rewrote `LOCAL_VALIDATION.md` as the stable Windows/Linux release
  protocol, including clean libraries, optional backends, all eleven
  vignettes, `R CMD build`, `R CMD check --as-cran`, clean tarball
  reinstall, numerical smoke retest, and final SHA-256.
- Updated the internal provenance version to 1.0.0 and the analysis-plan
  stage to the stable consolidated workflow.
- Preserved the scientific boundary that integrated indices and
  categorical diagnostic thresholds are explicit analyst choices, not
  package defaults.

## agriSoilHealth 0.9.0

- Added `SoilHealthDiagnosis` for integrated but auditable diagnosis
  while preserving full component profiles.
- Added
  [`soilhealth_diagnose()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md);
  an overall condition is produced only from an explicitly supplied
  `SoilHealthIndex`.
- Added
  [`soilhealth_drivers()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
  and
  [`soilhealth_limiting()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
  for weighted attained contribution and limiting pressure, explicitly
  labelled non-causal diagnostic attribution.
- Added
  [`soilhealth_explain()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
  for concise audit-oriented explanations that retain the non-causal
  interpretation.
- Added
  [`soilhealth_provenance()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md),
  [`soilhealth_as_tidy()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md),
  and
  [`soilhealth_table()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
  for interoperability without discarding typed source objects.
- Added
  [`soilhealth_plot()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
  using base R diagnostic profile, driver, and limitation displays.
- Added `SoilHealthReport` plus
  [`soilhealth_report()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
  for Markdown/HTML and optional DOCX/PDF output.
- Added
  [`soilhealth_dashboard()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
  as a static self-contained HTML audit snapshot rather than a reactive
  application.
- Added
  [`soilhealth_export()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
  for separated CSV bundles and complete RDS object export.
- Added the tenth progressive vignette covering diagnosis,
  explainability, reporting, and interoperability.
- Corrected the legacy 0.8.0 version test so it validates retained API
  rather than pinning a superseded package version.

## agriSoilHealth 0.8.0

### Biological and microbiological integration

- Added `SoilHealthBiology`.
- Added
  [`soilhealth_biology()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  for auditable long-format biological measurements.
- Added
  [`soilhealth_respiration()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  with explicit CO2/CO2-C basis, dry-soil mass, incubation-time
  conversion, and optional qCO2.
- Added
  [`soilhealth_microbial_biomass()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  for fumigation-extraction C or N with an explicit extraction
  coefficient and explicit handling of negative fumigation flushes.
- Added
  [`soilhealth_enzymes()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  with process mapping and guards against cross-unit or cross-method
  aggregation.
- Added
  [`soilhealth_plfa()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  requiring a user-supplied marker-to-group map and preventing implicit
  marker double-counting.
- Added
  [`soilhealth_diversity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  for descriptive observed richness, Shannon, Gini-Simpson, inverse
  Simpson, and Pielou metrics.
- Added
  [`soilhealth_microbiome()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  for already processed abundance tables with optional relative
  abundance and descriptive Bray-Curtis or Jaccard dissimilarity.
- Added
  [`soilhealth_biofunction()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
  to aggregate only pre-scored indicators into biological functions.
- Expanded the indicator registry with microbial biomass N, qCO2, NAG,
  arylsulfatase, PLFA summaries, and descriptive diversity indicators.
- Added deterministic synthetic biological, PLFA, marker-map, and
  processed-microbiome teaching data.
- Added a ninth progressive vignette.
- Updated the analysis planner with biological and microbiome
  guardrails.

### Scientific boundaries

- No universal kEC or kEN coefficient is imposed.
- No universal PLFA biomarker dictionary is included.
- No raw 16S/ITS processing, denoising, ASV/OTU inference, taxonomy
  assignment, automatic rarefaction, differential-abundance inference,
  or microbial network inference is performed.
- Alpha diversity is explicitly descriptive for observed processed
  abundances.
- Raw biological measurements are never directly averaged into a
  biological-function score.

## agriSoilHealth 0.7.0

- Added the S7 class `SoilHealthSpatial` for CRS-aware spatial
  observations, geostatistical models, predictions, diagnostics, and
  provenance.
- Added
  [`soilhealth_spatial()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  with explicit CRS declaration, optional reprojection, long-format
  indicator filtering, and duplicate-location guardrails.
- Added
  [`soilhealth_spatial_autocorrelation()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  for global Moran diagnostics using k-nearest-neighbour or
  distance-band weights.
- Added
  [`soilhealth_variogram()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  and
  [`soilhealth_spatial_model()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  for empirical variograms and fitted spherical, exponential, Gaussian,
  or Matern models through optional `gstat`.
- Added
  [`soilhealth_spatial_grid()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  and
  [`soilhealth_krige()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  for explicit regular grids and kriging with prediction variance and
  standard error retained.
- Added
  [`soilhealth_spatial_cv()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  with leave-one-out or user-supplied folds, explicitly labelling LOOCV
  as not spatially blocked.
- Added
  [`soilhealth_hotspots()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  for local Moran diagnostics with multiplicity-adjusted p-values and
  local association labels.
- Added
  [`soilhealth_map()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_spatial.md)
  to return estimate, variance, and standard-error rasters together
  through optional `terra`.
- Added a deterministic simulated 100-location spatial teaching dataset
  in EPSG:31985 and an eighth progressive vignette.
- Distance-based spatial methods reject geographic longitude/latitude
  CRS until data are transformed to a projected CRS.
- Spatial interpolation remains explicitly distinct from experimental
  treatment inference and does not create replication.
- Corrected legacy version tests so historical API tests remain valid in
  later package releases.
- Advanced biological and microbiological integration remains outside
  version 0.7.0.

## agriSoilHealth 0.6.0

- Added the S7 class `SoilHealthMonitoring` for temporal monitoring
  results and provenance.
- Added
  [`soilhealth_baseline()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for explicit common-time or unit-first baselines.
- Added
  [`soilhealth_change()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for paired absolute, relative, and percent changes.
- Added
  [`soilhealth_trajectory()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for descriptive unit-level linear trajectories.
- Added
  [`soilhealth_trend()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for linear temporal trends with automatic separation of independent
  cross-sectional and repeated-unit models.
- Added
  [`soilhealth_mdc()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for minimum detectable mean change in paired monitoring designs using
  sample size, within-unit difference variability, alpha, and target
  power.
- Added
  [`soilhealth_change_classify()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for directional interpretation of group-level detectable mean changes.
- Added
  [`soilhealth_monitor()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
  for time-specific descriptive summaries with retained baseline and
  paired-change tables.
- Added guardrails against duplicate unit-by-time responses, unordered
  ambiguous time labels, time-varying static groups, ordinary linear
  models applied to repeated units, and individual-level interpretation
  of group MDC.
- Added a seventh vignette dedicated to temporal monitoring and
  detectable change.
- Spatial covariance, variograms, kriging, and spatial uncertainty
  remain outside version 0.6.0.

## agriSoilHealth 0.5.0

- Added the S7 class `SoilHealthUncertainty` for uncertainty and
  sensitivity results with explicit provenance.
- Added
  [`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  and
  [`soilhealth_uncertainty()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  for cluster-aware nonparametric bootstrap of declared analysis units.
- Added
  [`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  to rerun a complete user-declared soil-health workflow within every
  bootstrap replicate.
- Added deterministic one-at-a-time sensitivity analysis with
  [`soilhealth_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md).
- Added Dirichlet feature-weight perturbation with
  [`soilhealth_weight_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  while explicitly distinguishing sensitivity distributions from
  calibrated prior uncertainty.
- Added reference-population and scoring-rule scenario analysis through
  [`soilhealth_reference_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  and
  [`soilhealth_scoring_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md).
- Added
  [`soilhealth_rank_stability()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  for group-rank distributions under group-stratified or whole-block
  bootstrap.
- Added
  [`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  for pairwise bootstrap differences and probability that one management
  group is better than another.
- Added safeguards against row-wise pseudoreplication, units that cross
  bootstrap strata, unstable pipeline estimand names, and unreported
  failed pipeline replicates.
- Added a sixth vignette dedicated to uncertainty, sensitivity,
  complete-pipeline propagation, and management ranking stability.
- Temporal monitoring and explicit spatial covariance remain outside
  version 0.5.0.

## agriSoilHealth 0.4.0

- Added `SoilHealthModel` as the typed container for
  experimental-inference results.
- Added
  [`soilhealth_model()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  for Gaussian fixed-effect models at a declared analysis-unit level.
- Added
  [`soilhealth_mixed()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  through optional `nlme` for explicit random-effects models.
- Added
  [`soilhealth_repeated()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  with subject random intercepts and AR(1), compound-symmetry, or
  conditionally independent residual structures.
- Added
  [`soilhealth_splitplot()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  with validation of whole-plot treatment assignment and nested
  whole-plot random effects.
- Added
  [`soilhealth_anova()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  for sequential or marginal univariate tests and Pillai, Wilks,
  Hotelling-Lawley, or Roy MANOVA statistics.
- Added model-based estimated marginal means and pairwise comparisons
  through
  [`soilhealth_compare()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md).
- Added planned contrasts through
  [`soilhealth_contrast()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md).
- Added standardized marginal-mean effects through
  [`soilhealth_effect()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md),
  with explicit residual scale and effective degrees of freedom.
- Added descriptive residual and influence diagnostics without automatic
  assumption pass/fail labels.
- Added classical fixed-effect MANOVA through
  [`soilhealth_multivariate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md).
- Added a deterministic longitudinal teaching dataset with 6 blocks, 3
  treatments, 4 times, 18 persistent plots, and 6 indicators.
- Fixed-effect inference now rejects repeated observations of the
  declared analysis unit and directs longitudinal analyses to the
  repeated-measures workflow.
- Mixed and repeated workflows verify unit-by-time uniqueness to prevent
  subsamples or technical replicates from becoming hidden replication.
- Full uncertainty propagation and spatial inference remain outside
  0.4.0.

## agriSoilHealth 0.3.0

- Added `SoilHealthMDS`, `SoilHealthFunctions`, and `SoilHealthIndex` S7
  classes.
- Added indicator screening and pairwise redundancy diagnostics.
- Added transparent PCA, common-factor, and correlation-cluster
  minimum-data-set workflows.
- Added bootstrap MDS selection stability and cross-method MDS
  comparison.
- Added soil-function aggregation, multifunctionality, alternative
  weights, and optional integrated indices.

## agriSoilHealth 0.2.0

- Added context-aware reference populations, benchmark summaries,
  percentiles, and transparent indicator scoring.

## agriSoilHealth 0.1.0

- Introduced typed S7 data, design, indicator, and planning classes with
  units, depth semantics, sample hierarchy, QC, and deterministic
  simulated data.
