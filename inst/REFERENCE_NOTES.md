# Reference and method notes

These notes record conceptual sources and implementation policies. They ship
with the package (`inst/REFERENCE_NOTES.md`) so that users who install the
tarball can read the literature behind each layer; the help pages cite the
key sources per topic and point here for the full list. A state-of-the-art
review was executed on 2026-12-22 (see "Positioning" below); versions and
licences of other packages are those declared on their official pages as
indexed on that date and may have changed since.

## Soil-health frameworks

The package architecture recognises that widely used soil-health frameworks combine physical, chemical, carbon-related, and biological indicators while interpreting them relative to soil context, analytical method, and management objective. No external framework is treated as a universal calibration source.

## Reference policy

Local, management-group, paired, historical, and user-supplied references are empirical comparison populations. Their distributions do not automatically establish sufficiency or agronomic optima. Monotonic empirical percentile scoring is permitted only for indicators explicitly registered as `more` or `less`.

## 0.3.0 MDS policy

Minimum-data-set selection is a reduction problem with method uncertainty. PCA, common-factor analysis, and correlation clustering are implemented as transparent alternatives. PCA selection records component retention, explained variance, loading candidates, correlation-based removals, and settings. Factor MDS stores factor loadings and communalities, while cluster MDS uses absolute correlation only to define descriptive groups and selects a representative deterministically. Neither method assigns causal importance.

## Selection stability

`soilhealth_mds_stability()` uses nonparametric resampling of sampling units to estimate indicator inclusion probabilities. This remains a selector-stability diagnostic. Version 0.5.0 can carry MDS variability downstream by rerunning MDS inside `soilhealth_propagate()` when the full declared workflow is resampled.

## Function aggregation policy

The indicator registry maps indicators to soil functions in a many-to-many structure. Function aggregation is therefore an interpretive synthesis and does not create statistically independent response variables. Custom mappings and weights must remain visible in output provenance.

## Integrated-index policy

Equal weighting is the neutral default when an overall index is requested. PCA-derived and entropy weights are descriptive data-driven alternatives. TOPSIS is treated as a relative multi-criteria synthesis among observed alternatives. Fuzzy index aggregation assumes membership scores were already calculated using explicit fuzzy rules. None of these weighting schemes is automatically interpreted as agronomic importance.

## State-of-the-art re-verification

Executed on 2026-12-22 for the positioning section below. Before any
software article or claim of novelty, reverify current versions, methods and
metadata against primary documentation again: the figures below are a dated
snapshot, not a standing claim.

## 0.4.0 experimental-model policy

Fixed-effect treatment models use base R linear-model infrastructure. Gaussian mixed, repeated-measures, and split-plot workflows use the optional `nlme` backend because it supports explicit random effects, variance functions, and within-group correlation structures. At implementation time, CRAN listed `nlme` version 3.1-170, published 2026-07-15.

Estimated marginal means, pairwise comparisons, planned contrasts, and standardized marginal-mean effects use the optional `emmeans` backend. At implementation time, CRAN listed `emmeans` version 2.0.4, published 2026-07-15.

These external packages provide numerical engines. `agriSoilHealth` remains responsible for soil-health data semantics, response selection, experimental-unit checks, provenance, and workflow guardrails.

## Repeated-measures policy

Longitudinal analysis separates two concepts that are often conflated: a random subject effect and the residual correlation among repeated observations. The user must select AR(1), compound symmetry, or conditional residual independence. No covariance structure is selected automatically from the smallest p-value or information criterion.

## Contrast policy

Treatment comparisons are model-based, not raw repeated t-tests. Multiplicity adjustment is visible in the call and output. Planned contrasts are preferred when they correspond to pre-specified scientific questions.

## MANOVA policy

The 0.4.0 multivariate wrapper uses classical MANOVA for fixed-effect designs only. Pillai trace is the default multivariate statistic. The wrapper does not claim that classical MANOVA models nested plots, repeated measurements, or spatial dependence.


## 0.5.0 uncertainty policy

Nonparametric bootstrap resamples declared analysis units or complete experimental blocks. The package does not use row-wise bootstrap on long-format indicator data because technical rows, repeated observations, and multiple indicators from one unit are not independent replications.

`soilhealth_propagate()` is intentionally callback-based. This avoids hard-coding one universal uncertainty model for all soil-health studies. The callback is deterministic and auditable, while the resampling scheme is explicit. Failed replicates and the required minimum success fraction are retained in provenance.

Alternative references and scoring-rule sets are scenario analyses. Their ranges are not confidence intervals. Weight perturbation uses a Dirichlet distribution centred on baseline weights as a controlled sensitivity device; without external calibration it is not interpreted as a posterior or prior distribution over true agronomic importance.

Ranking stability resamples units within groups when no block is declared and resamples whole blocks when a block is declared. Probability of superiority is calculated from the same bootstrap draw distribution, so it inherits the assumptions of that resampling scheme.


## 0.6.0 temporal monitoring policy

The temporal layer treats repeated soil measurements as linked observations from declared monitoring units. NRCS soil-health guidance explicitly supports comparison of measurements through time, and the National Soil Survey Handbook defines monitoring as repeated measurement of soil and related properties over time. The package therefore preserves persistent-unit identity and rejects duplicate analysed responses within a unit-time combination.

Minimum detectable mean change is based on the paired-difference variance and the paired t-test power framework. `soilhealth_mdc()` delegates the detectable difference calculation to base R `stats::power.t.test()` after estimating the standard deviation of within-unit baseline-to-follow-up differences. The resulting quantity applies to the group mean under the paired design. It must not be interpreted as a laboratory method detection limit or as an individual-sample threshold.

Treatment comparisons through time follow the design-aware inference policy from 0.4.0. Separate tests of change from baseline within treatment groups are not used as evidence that treatments differ. When repeated experimental units are present, `soilhealth_trend()` requires a mixed longitudinal model and may use the optional `nlme` backend for AR(1), compound-symmetry, or conditionally independent residual structures.

Current supporting sources checked during 0.6.0 implementation include the USDA NRCS Soil Health Assessment page, the USDA NRCS National Soil Survey Handbook amended in August 2024, and the paired t-test power framework implemented by base R `stats::power.t.test()`.

## 0.7.0 spatial policy

The spatial layer uses established R spatial infrastructure as optional numerical backends rather than reimplementing geometry, variograms, kriging, or neighbourhood statistics.

Dependency metadata verified on CRAN on 2026-08-29:

- `sf` 1.1-2, published 2026-07-23, DOI 10.32614/CRAN.package.sf. The package provides simple-feature geometry, coordinate transformations, and GDAL/GEOS/PROJ integration.
- `terra` 1.9-46, published 2026-08-22, DOI 10.32614/CRAN.package.terra. The package provides raster and vector spatial data operations.
- `gstat` 2.1-6, published 2026-03-30, DOI 10.32614/CRAN.package.gstat. The package provides variogram modelling, kriging, spatio-temporal geostatistics, and simulation.
- `spdep` 1.4-2, published 2026-02-13, DOI 10.32614/CRAN.package.spdep. The package provides spatial-neighbour graphs, weights, and global/local spatial autocorrelation statistics.

Distance-based analysis in `agriSoilHealth` requires a projected CRS. The package does not interpret decimal degrees as Euclidean distance. Global and local Moran statistics are diagnostic measures under a declared spatial-weights graph. Local tests are accompanied by adjusted p-values and do not establish causal management effects.

Empirical and fitted variograms are treated as model components requiring scientific scrutiny. A numerically fitted range, sill, or nugget is not automatically accepted as a meaningful soil-process scale. Kriging output retains prediction variance and standard error, and mapping returns uncertainty with the estimated surface.

Leave-one-out kriging validation is explicitly labelled as not spatially blocked. Users may supply folds that reflect the prediction domain and intended spatial transfer task.


## Version 0.8.0 biological and microbiological references

Metadata below were checked against at least two independent bibliographic or publisher records where a DOI is used.

### Fumigation-extraction microbial biomass C

Vance, E. D., Brookes, P. C., & Jenkinson, D. S. (1987). An extraction method for measuring soil microbial biomass C. *Soil Biology and Biochemistry*, 19(6), 703-707. DOI: `10.1016/0038-0717(87)90052-6`.

Verification: Elsevier/ScienceDirect and independent bibliographic records report the same title, authors, volume, pages, year, and DOI. The 0.8.0 API requires the extraction coefficient explicitly rather than hard-coding a universal value.

### Fumigation-extraction microbial biomass N

Brookes, P. C., Landman, A., Pruden, G., & Jenkinson, D. S. (1985). Chloroform fumigation and the release of soil nitrogen: A rapid direct extraction method to measure microbial biomass nitrogen in soil. *Soil Biology and Biochemistry*, 17(6), 837-842. DOI: `10.1016/0038-0717(85)90144-0`.

Verification: CiNii/Crossref-linked metadata and OpenAIRE report the same authors, journal, pages, year, and DOI.

### PLFA interpretation

Frostegard, A., Tunlid, A., & Baath, E. (2011). Use and misuse of PLFA measurements in soils. *Soil Biology and Biochemistry*, 43(8), 1621-1625. DOI: `10.1016/j.soilbio.2010.11.021`.

Verification: ScienceDirect and Lund University metadata agree on title, authors, journal, pages, year, and DOI. The paper specifically cautions against over-specific interpretation of individual PLFA markers and against inappropriate diversity interpretation of PLFA profiles. This supports the package decision to require a user-supplied marker map and to avoid automatic PLFA diversity.

### Extracellular enzymes and soil-health context

Taggart, M. G., et al. (2025). Fitting soil extracellular enzyme activity into the complex network of abiotic and biotic soil properties often associated with soil health. *Frontiers in Microbiology*, 16, 1638267. DOI: `10.3389/fmicb.2025.1638267`.

Verification: Frontiers and PubMed/PMC agree on publication metadata and DOI. The review emphasizes contextual interpretation with pH, moisture, temperature, and nutrient conditions, supporting the decision not to treat a single enzyme activity as a direct in-situ process rate.

### Statistical analysis of microbiome abundance data

Peterson, C. B., Saha, S., & Do, K.-A. (2024). Analysis of Microbiome Data. *Annual Review of Statistics and Its Application*, 11, 483-504. DOI: `10.1146/annurev-statistics-040522-120734`.

Verification: Annual Reviews and PubMed/PMC agree on title, authors, journal, pages, year, and DOI. The review highlights compositional structure, differential abundance, regression, and network-inference issues. Version 0.8.0 therefore limits its microbiome API to processed-table descriptive summaries rather than pretending that relative abundance is ordinary independent continuous data.

### Current NRCS soil-health testing context

The USDA NRCS CEMA 216 Soil Health Testing materials were updated in 2026. The current official NRCS program page lists CEMA 216 Soil Health Testing dated 04-2026, while the January 2026 implementation webinar documents the updated testing framework. This supports keeping respiration and advanced biological indicators inside the wider soil-health workflow while retaining method-specific interpretation.

## Version 0.9.0 reporting and interpretation note

Version 0.9.0 introduces no new agronomic scoring thresholds or universal diagnostic standards. Classification thresholds in `soilhealth_diagnose()` are user-visible analytical settings and must be justified for the intended application. The package therefore does not cite them as agronomic sufficiency limits.

The terms diagnostic contribution, limiting pressure, and driver are operational descriptors of the declared score profile. They are explicitly documented as non-causal. Report generation uses package-owned Markdown/HTML serialization; optional DOCX/PDF conversion delegates rendering to `rmarkdown` without changing analytical results.
## Version 1.0.0 consolidation note

Version 1.0.0 introduces no new agronomic thresholds or universal reference curves. The consolidation release freezes the existing scientific contracts, deterministic teaching data, API, and validation workflow. Numerical and cross-platform release validation must therefore evaluate implementation fidelity without converting teaching anchors into claims of agronomic sufficiency.

## Uncertainty corrections and interpretation layer (development after 1.0.0)

The bootstrap layer resamples experimental units (rows within a unit are
averaged first), stratifies by unit-level grouping columns by default, and
retains singleton strata explicitly. The default interval for a mean is the
studentized (bootstrap-t) interval; in package simulations with known truth
its coverage was roughly 92-96% for a nominal 95% interval across Beta and
Normal scenarios at 4-10 units per group, with residual undercoverage at
small group sizes under skewness. Percentile intervals undercovered more
strongly. No interval is promised to attain exactly 95% at small n.
Superiority and ranking probabilities are bootstrap frequencies over
resampled experimental units, labelled
`bootstrap_frequency_not_posterior`, with Monte Carlo standard errors
(including the 1/B upper-bound floor at probabilities of exactly 0 or 1).

Efron, B. and Tibshirani, R. J. (1993). *An Introduction to the Bootstrap*.
Chapman and Hall.

OECD and Joint Research Centre (2008). *Handbook on Constructing Composite
Indicators: Methodology and User Guide*. OECD Publishing. This is the source
of the Monte Carlo uncertainty/sensitivity discipline (propagate every
declared choice, decompose variance by source, report rank intervals) that
the uncertainty, interpretation and source-decomposition layers follow.

## Bayesian layer (development after 1.0.0)

Tier 1 needs no new dependency. The Dirichlet Bayesian bootstrap puts
Dirichlet weights over experimental units within each group; the default
symmetric prior parameter is alpha = 0.5 (Jeffreys prior), declared in the
output, and alpha = 1 reproduces the canonical Rubin Bayesian bootstrap.
Calibration is declared from executed simulation (2000 replicates,
B = 999): at alpha = 0.5 the nominal 95% highest-density interval covered
the true difference in 88.0/94.2/96.8% of replicates at n = 4/6/10 units
per group (Beta(2,5)) and the true group mean in 80.1/90.3/94.2%; group
means still under-cover at small n and n = 4 remains poor. The probability
of direction pd is two-sided, so a calibrated pd > 0.95 occurs in 10% of
null replicates (5% per tail), not 5%. This layer is for probability
statements against an analyst-declared practical threshold delta
(pd, P(difference > delta), ROPE mass); the studentized bootstrap remains
the calibrated-interval tool. Posterior probabilities are labelled as
posterior under the stated prior and are never mixed silently with
bootstrap frequencies.

Rubin, D. B. (1981). The Bayesian bootstrap. *The Annals of Statistics*,
9(1), 130-134.

Tier 2, `soilhealth_bayes()`, is optional: it fits a beta (or Gaussian)
regression with the Suggests package brms/Stan when installed (brms is
GPL >= 2 and is never an Import of this MIT package), with explicit priors
fitted at two scales, mandatory convergence diagnostics, and no Bayes
factor by default. Coefficient summaries are on the link scale; an
eligible response-scale contrast row is added with its own declared
threshold (`delta_response`).

Burkner, P.-C. (2017). brms: An R package for Bayesian multilevel models
using Stan. *Journal of Statistical Software*, 80(1), 1-28.

## Positioning against neighbouring tools (snapshot of 2026-12-22)

- **SQIpro** (CRAN, version 0.1.0 and GPL >= 3 as indexed on 2026-12-22,
  https://cran.rstudio.com/web/packages/SQIpro/index.html) computes a
  single 0-1 Soil Quality Index by six established methods (linear,
  regression-based, PCA-based, fuzzy logic, entropy weighting, TOPSIS),
  with PCA-based minimum-data-set selection and one-way ANOVA/Tukey
  comparisons. It is a catalogue of index recipes. agriSoilHealth overlaps
  in some index methods but is built around the experimental design:
  declared experimental units, design-aware inference, uncertainty
  propagated by resampling units, function profiles before any optional
  index, temporal monitoring with minimum detectable change, and a
  Bayesian interpretation layer. A one-way ANOVA does not respect block or
  repeated-measure structure; that difference is the point of this package.
- **SMAF and Cornell CASH** are assessment frameworks/services, not R
  packages: no official open R implementation was confirmed in the
  2026-12-22 review. SMAF scores indicators with non-linear curves adjusted
  by site factors (texture, climate, mineralogy); CASH scores against
  cumulative-normal-distribution functions by textural group on a 0-100
  scale and averages scores unweighted, with the manual itself warning
  that constrained indicators matter more than the overall score
  (https://www.css.cornell.edu/extension/soil-health/report.pdf).
  agriSoilHealth deliberately ships no published scoring curves and no
  universal thresholds: references and scoring rules are declared by the
  analyst for the context at hand. The cost of that choice is real - there
  is no external benchmark to compare against - and the benefit is that no
  calibration from a dissimilar pedoclimatic context is imported silently.
- **aqp** (CRAN, version 2.3.3 and GPL >= 3 as indexed on 2026-12-22,
  https://cran.r-project.org/web/packages/aqp/index.html) is quantitative
  pedology: SoilProfileCollection objects, horizon/depth handling,
  visualisation and classification of soil profiles. It is complementary,
  not competing: profile structure belongs there; experimental soil-health
  inference belongs here.
- Composite-indicator methodology (OECD/JRC handbook above) is the source
  of the uncertainty discipline; the soil-health literature reviewed in
  2026-12-22 rarely propagates index uncertainty or validates interval
  coverage by simulation, which is the gap the uncertainty and Bayesian
  layers address with declared, executed calibration numbers instead of
  promises.

