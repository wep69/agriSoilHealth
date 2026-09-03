# agriSoilHealth 1.0.0

## Stable consolidation release

- Consolidated the complete public scientific workflow implemented from 0.1.0 through 0.9.0 without introducing a hidden new estimator.
- Froze the first stable public API at 122 exported classes/functions and added a complete API-regression test.
- Added an exact 1.0.0 version gate while converting the 0.9.0 version test to historical compatibility semantics.
- Froze all seven deterministic teaching datasets with `inst/extdata/DATASET_MANIFEST_SHA256.txt`.
- Added `tools/verify_datasets.R` to regenerate the seven teaching datasets from `data-raw/` in an isolated directory and compare their scientific content against the frozen release copies.
- Added `v10-foundations-to-advanced-tutorial.Rmd`, bringing the progressive documentation set to eleven vignettes.
- Added a core cross-layer integration test from data/design through harmonisation, explicit scoring, soil functions, optional synthesis, diagnosis, and tidy interoperability.
- Added deterministic numerical smoke controls for unit conversion, scoring, integrated synthesis, diagnosis, fumigation-extraction biomass, diversity, fixed-effect modelling, temporal change, frozen data, and Markdown reporting.
- Added `tools/preflight_release.R` for R parsing, DCF, dependency, vignette-code, manifest, and dataset checks.
- Added `RELEASE_CHECKLIST.md`, `NUMERICAL_VALIDATION.md`, `API_STABILITY.md`, and `REPRODUCIBILITY.md`.
- Rewrote `LOCAL_VALIDATION.md` as the stable Windows/Linux release protocol, including clean libraries, optional backends, all eleven vignettes, `R CMD build`, `R CMD check --as-cran`, clean tarball reinstall, numerical smoke retest, and final SHA-256.
- Updated the internal provenance version to 1.0.0 and the analysis-plan stage to the stable consolidated workflow.
- Preserved the scientific boundary that integrated indices and categorical diagnostic thresholds are explicit analyst choices, not package defaults.

# agriSoilHealth 0.9.0

- Added `SoilHealthDiagnosis` for integrated but auditable diagnosis while preserving full component profiles.
- Added `soilhealth_diagnose()`; an overall condition is produced only from an explicitly supplied `SoilHealthIndex`.
- Added `soilhealth_drivers()` and `soilhealth_limiting()` for weighted attained contribution and limiting pressure, explicitly labelled non-causal diagnostic attribution.
- Added `soilhealth_explain()` for concise audit-oriented explanations that retain the non-causal interpretation.
- Added `soilhealth_provenance()`, `soilhealth_as_tidy()`, and `soilhealth_table()` for interoperability without discarding typed source objects.
- Added `soilhealth_plot()` using base R diagnostic profile, driver, and limitation displays.
- Added `SoilHealthReport` plus `soilhealth_report()` for Markdown/HTML and optional DOCX/PDF output.
- Added `soilhealth_dashboard()` as a static self-contained HTML audit snapshot rather than a reactive application.
- Added `soilhealth_export()` for separated CSV bundles and complete RDS object export.
- Added the tenth progressive vignette covering diagnosis, explainability, reporting, and interoperability.
- Corrected the legacy 0.8.0 version test so it validates retained API rather than pinning a superseded package version.

# agriSoilHealth 0.8.0

## Biological and microbiological integration

- Added `SoilHealthBiology`.
- Added `soilhealth_biology()` for auditable long-format biological measurements.
- Added `soilhealth_respiration()` with explicit CO2/CO2-C basis, dry-soil mass, incubation-time conversion, and optional qCO2.
- Added `soilhealth_microbial_biomass()` for fumigation-extraction C or N with an explicit extraction coefficient and explicit handling of negative fumigation flushes.
- Added `soilhealth_enzymes()` with process mapping and guards against cross-unit or cross-method aggregation.
- Added `soilhealth_plfa()` requiring a user-supplied marker-to-group map and preventing implicit marker double-counting.
- Added `soilhealth_diversity()` for descriptive observed richness, Shannon, Gini-Simpson, inverse Simpson, and Pielou metrics.
- Added `soilhealth_microbiome()` for already processed abundance tables with optional relative abundance and descriptive Bray-Curtis or Jaccard dissimilarity.
- Added `soilhealth_biofunction()` to aggregate only pre-scored indicators into biological functions.
- Expanded the indicator registry with microbial biomass N, qCO2, NAG, arylsulfatase, PLFA summaries, and descriptive diversity indicators.
- Added deterministic synthetic biological, PLFA, marker-map, and processed-microbiome teaching data.
- Added a ninth progressive vignette.
- Updated the analysis planner with biological and microbiome guardrails.

## Scientific boundaries

- No universal kEC or kEN coefficient is imposed.
- No universal PLFA biomarker dictionary is included.
- No raw 16S/ITS processing, denoising, ASV/OTU inference, taxonomy assignment, automatic rarefaction, differential-abundance inference, or microbial network inference is performed.
- Alpha diversity is explicitly descriptive for observed processed abundances.
- Raw biological measurements are never directly averaged into a biological-function score.

# agriSoilHealth 0.7.0

- Added the S7 class `SoilHealthSpatial` for CRS-aware spatial observations, geostatistical models, predictions, diagnostics, and provenance.
- Added `soilhealth_spatial()` with explicit CRS declaration, optional reprojection, long-format indicator filtering, and duplicate-location guardrails.
- Added `soilhealth_spatial_autocorrelation()` for global Moran diagnostics using k-nearest-neighbour or distance-band weights.
- Added `soilhealth_variogram()` and `soilhealth_spatial_model()` for empirical variograms and fitted spherical, exponential, Gaussian, or Matern models through optional `gstat`.
- Added `soilhealth_spatial_grid()` and `soilhealth_krige()` for explicit regular grids and kriging with prediction variance and standard error retained.
- Added `soilhealth_spatial_cv()` with leave-one-out or user-supplied folds, explicitly labelling LOOCV as not spatially blocked.
- Added `soilhealth_hotspots()` for local Moran diagnostics with multiplicity-adjusted p-values and local association labels.
- Added `soilhealth_map()` to return estimate, variance, and standard-error rasters together through optional `terra`.
- Added a deterministic simulated 100-location spatial teaching dataset in EPSG:31985 and an eighth progressive vignette.
- Distance-based spatial methods reject geographic longitude/latitude CRS until data are transformed to a projected CRS.
- Spatial interpolation remains explicitly distinct from experimental treatment inference and does not create replication.
- Corrected legacy version tests so historical API tests remain valid in later package releases.
- Advanced biological and microbiological integration remains outside version 0.7.0.

# agriSoilHealth 0.6.0

- Added the S7 class `SoilHealthMonitoring` for temporal monitoring results and provenance.
- Added `soilhealth_baseline()` for explicit common-time or unit-first baselines.
- Added `soilhealth_change()` for paired absolute, relative, and percent changes.
- Added `soilhealth_trajectory()` for descriptive unit-level linear trajectories.
- Added `soilhealth_trend()` for linear temporal trends with automatic separation of independent cross-sectional and repeated-unit models.
- Added `soilhealth_mdc()` for minimum detectable mean change in paired monitoring designs using sample size, within-unit difference variability, alpha, and target power.
- Added `soilhealth_change_classify()` for directional interpretation of group-level detectable mean changes.
- Added `soilhealth_monitor()` for time-specific descriptive summaries with retained baseline and paired-change tables.
- Added guardrails against duplicate unit-by-time responses, unordered ambiguous time labels, time-varying static groups, ordinary linear models applied to repeated units, and individual-level interpretation of group MDC.
- Added a seventh vignette dedicated to temporal monitoring and detectable change.
- Spatial covariance, variograms, kriging, and spatial uncertainty remain outside version 0.6.0.

# agriSoilHealth 0.5.0

- Added the S7 class `SoilHealthUncertainty` for uncertainty and sensitivity results with explicit provenance.
- Added `soilhealth_bootstrap()` and `soilhealth_uncertainty()` for cluster-aware nonparametric bootstrap of declared analysis units.
- Added `soilhealth_propagate()` to rerun a complete user-declared soil-health workflow within every bootstrap replicate.
- Added deterministic one-at-a-time sensitivity analysis with `soilhealth_sensitivity()`.
- Added Dirichlet feature-weight perturbation with `soilhealth_weight_sensitivity()` while explicitly distinguishing sensitivity distributions from calibrated prior uncertainty.
- Added reference-population and scoring-rule scenario analysis through `soilhealth_reference_sensitivity()` and `soilhealth_scoring_sensitivity()`.
- Added `soilhealth_rank_stability()` for group-rank distributions under group-stratified or whole-block bootstrap.
- Added `soilhealth_superiority()` for pairwise bootstrap differences and probability that one management group is better than another.
- Added safeguards against row-wise pseudoreplication, units that cross bootstrap strata, unstable pipeline estimand names, and unreported failed pipeline replicates.
- Added a sixth vignette dedicated to uncertainty, sensitivity, complete-pipeline propagation, and management ranking stability.
- Temporal monitoring and explicit spatial covariance remain outside version 0.5.0.

# agriSoilHealth 0.4.0

- Added `SoilHealthModel` as the typed container for experimental-inference results.
- Added `soilhealth_model()` for Gaussian fixed-effect models at a declared analysis-unit level.
- Added `soilhealth_mixed()` through optional `nlme` for explicit random-effects models.
- Added `soilhealth_repeated()` with subject random intercepts and AR(1), compound-symmetry, or conditionally independent residual structures.
- Added `soilhealth_splitplot()` with validation of whole-plot treatment assignment and nested whole-plot random effects.
- Added `soilhealth_anova()` for sequential or marginal univariate tests and Pillai, Wilks, Hotelling-Lawley, or Roy MANOVA statistics.
- Added model-based estimated marginal means and pairwise comparisons through `soilhealth_compare()`.
- Added planned contrasts through `soilhealth_contrast()`.
- Added standardized marginal-mean effects through `soilhealth_effect()`, with explicit residual scale and effective degrees of freedom.
- Added descriptive residual and influence diagnostics without automatic assumption pass/fail labels.
- Added classical fixed-effect MANOVA through `soilhealth_multivariate()`.
- Added a deterministic longitudinal teaching dataset with 6 blocks, 3 treatments, 4 times, 18 persistent plots, and 6 indicators.
- Fixed-effect inference now rejects repeated observations of the declared analysis unit and directs longitudinal analyses to the repeated-measures workflow.
- Mixed and repeated workflows verify unit-by-time uniqueness to prevent subsamples or technical replicates from becoming hidden replication.
- Full uncertainty propagation and spatial inference remain outside 0.4.0.

# agriSoilHealth 0.3.0

- Added `SoilHealthMDS`, `SoilHealthFunctions`, and `SoilHealthIndex` S7 classes.
- Added indicator screening and pairwise redundancy diagnostics.
- Added transparent PCA, common-factor, and correlation-cluster minimum-data-set workflows.
- Added bootstrap MDS selection stability and cross-method MDS comparison.
- Added soil-function aggregation, multifunctionality, alternative weights, and optional integrated indices.

# agriSoilHealth 0.2.0

- Added context-aware reference populations, benchmark summaries, percentiles, and transparent indicator scoring.

# agriSoilHealth 0.1.0

- Introduced typed S7 data, design, indicator, and planning classes with units, depth semantics, sample hierarchy, QC, and deterministic simulated data.
