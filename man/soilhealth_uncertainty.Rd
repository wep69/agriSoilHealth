\name{soilhealth_uncertainty}
\alias{soilhealth_bootstrap}
\alias{soilhealth_uncertainty}
\alias{soilhealth_propagate}
\alias{soilhealth_sensitivity}
\alias{soilhealth_weight_sensitivity}
\alias{soilhealth_reference_sensitivity}
\alias{soilhealth_scoring_sensitivity}
\alias{soilhealth_rank_stability}
\alias{soilhealth_superiority}
\title{Uncertainty propagation and sensitivity analysis for soil health}
\description{
Version 0.5.0 tools for cluster-aware resampling, deterministic scenario
analysis, feature-weight sensitivity, rank stability, and complete-pipeline
bootstrap propagation. Resampling occurs at declared analysis-unit or block
levels rather than by individual long-format indicator rows.
}
\usage{
soilhealth_bootstrap(x, value_col = NULL, unit_col = NULL, group = NULL,
  strata = NULL, clone_cols = NULL, statistic = c("mean", "median"),
  B = 999L, conf = 0.95, seed = 1L, na_rm = TRUE)

soilhealth_uncertainty(x, value_col = NULL, unit_col = NULL, group = NULL,
  strata = NULL, clone_cols = NULL, statistic = c("mean", "median"),
  B = 999L, conf = 0.95, seed = 1L, na_rm = TRUE)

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
  conf = 0.95, seed = 1L)
}
\arguments{
\item{x}{A package soil-health object or compatible data frame. For
\code{soilhealth_propagate()}, raw study data or a \code{SoilHealthData} object.}
\item{value_col}{Numeric response column. Inferred for score, function, and index objects.}
\item{unit_col}{Independent resampling or experimental unit identifier. It must be declared explicitly for bootstrap or ranking analyses.}
\item{group}{Grouping columns for bootstrap summaries, or one treatment/group column for ranking.}
\item{strata}{Optional unit-level resampling strata.}
\item{clone_cols}{Additional identifiers made unique when a sampled unit is drawn repeatedly.}
\item{statistic}{Bootstrap summary statistic.}
\item{B}{Number of bootstrap or perturbation replicates.}
\item{conf}{Central percentile level. For bootstrap functions this defines a percentile confidence interval. For weight sensitivity it defines a descriptive sensitivity-quantile interval and is not a sampling confidence interval.}
\item{seed}{Reproducibility seed. The caller's random-number state is restored.}
\item{na_rm}{Whether missing responses are removed for summary statistics.}
\item{pipeline}{Deterministic function rerun on every resampled dataset. It returns a uniquely named numeric vector or an \code{estimand}/\code{estimate} data frame.}
\item{min_success}{Minimum acceptable fraction of successful pipeline runs.}
\item{parameter}{Name of a sensitivity parameter.}
\item{values}{Candidate deterministic scenario values.}
\item{evaluator}{Function receiving \code{x}, one scenario value, and optional additional arguments.}
\item{method}{Integrated-index method for weight sensitivity.}
\item{weights}{Optional baseline feature weights.}
\item{id_col}{Identifier used to align sample-level scenario results.}
\item{concentration}{Dirichlet concentration controlling the magnitude of weight perturbation.}
\item{min_features}{Minimum features used by the integrated index.}
\item{references}{Named list of at least two \code{SoilHealthReference} objects.}
\item{direction}{Optional direction override for empirical percentile scoring.}
\item{ties}{Empirical percentile convention.}
\item{rulesets}{Named list of at least two alternative scoring-rule sets.}
\item{block}{Optional block column for whole-block resampling.}
\item{higher_better}{Whether larger values represent a better soil-health outcome.}
\item{reference_group}{Optional group used as the common comparator in superiority calculations.}
\item{...}{Additional fixed arguments passed to a user-supplied function.}
}
\value{
Most functions return a \code{SoilHealthUncertainty} object containing compact
estimates, replicate or scenario-level results, method metadata, and provenance.
\code{soilhealth_superiority()} returns a data frame of pairwise bootstrap
differences and probabilities that group A is better than group B.
}
\details{
Bootstrap confidence intervals and deterministic scenario ranges answer
different questions. Reference and scoring sensitivity functions therefore do
not label their scenario ranges as confidence intervals. Likewise, the
Dirichlet distribution in weight sensitivity is a controlled perturbation
device unless its concentration has been externally calibrated to substantive
prior knowledge.

\code{soilhealth_propagate()} is the end-to-end mechanism. A pipeline may rebuild
reference populations, rescore observations, repeat MDS selection, aggregate
soil functions, recalculate weights or indices, and refit experimental models.
This preserves uncertainty introduced by the complete declared workflow rather
than treating intermediate outputs as fixed.
}
\examples{
# Small bootstrap example; use larger B for substantive analysis.
d <- data.frame(
  sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6),
  soil_health_index = c(0.45,0.48,0.44,0.50,0.46,0.47,0.62,0.65,0.61,0.66,0.63,0.64)
)
u <- soilhealth_bootstrap(d, value_col = "soil_health_index",
  unit_col = "sample_id", group = "treatment", B = 20, seed = 10)
u@estimates

# Deterministic one-at-a-time sensitivity.
s <- soilhealth_sensitivity(1, "multiplier", c(0.8, 1, 1.2),
  function(x, value) c(result = x * value))
s@draws
}
