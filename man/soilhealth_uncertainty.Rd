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
Tools for cluster-aware resampling, deterministic scenario
analysis, feature-weight sensitivity, rank stability, and complete-pipeline
bootstrap propagation. Resampling occurs at declared analysis-unit or block
levels rather than by individual long-format indicator rows.
}
\usage{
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
}
\arguments{
\item{x}{A package soil-health object or compatible data frame. For
\code{soilhealth_propagate()}, raw study data or a \code{SoilHealthData} object.}
\item{value_col}{Numeric response column. Inferred for score, function, and index objects.}
\item{unit_col}{Independent resampling or experimental unit identifier. It must be declared explicitly for bootstrap or ranking analyses.}
\item{group}{Grouping columns for bootstrap summaries, or one treatment/group column for ranking.}
\item{strata}{Optional unit-level resampling strata. If \code{NULL} and \code{group} is supplied to \code{soilhealth_bootstrap()}, unit-level grouping columns (for example treatment) are used as strata by default, preserving group sample sizes. A singleton stratum retains its only unit in every replicate and triggers a warning.}
\item{clone_cols}{Additional identifiers made unique when a sampled unit is drawn repeatedly.}
\item{statistic}{Bootstrap summary statistic.}
\item{B}{Number of bootstrap or perturbation replicates. Use at least 999 for reported intervals and probabilities; small \code{B} adds Monte Carlo error.}
\item{conf}{Interval confidence level. For weight sensitivity it defines a descriptive sensitivity-quantile interval and is not a sampling confidence interval.}
\item{interval}{Interval type. For \code{soilhealth_bootstrap()}: \code{studentized} (bootstrap-t, default for the mean), \code{percentile} (default for the median, with an explicit undercoverage warning), or \code{bca}; fallbacks are flagged in \code{interval_type}/\code{status}. Coverage is scenario-dependent and the studentized interval is not a guaranteed 95\% interval at small n: roughly 92--96\% for a nominal 95\% interval across Beta/Normal scenarios at n = 4--10 per group (94.6--96.0\% in a 2000-replicate prototype simulation, B = 999; 92.2\% at n = 6 and 93.3\% at n = 4 in an independent Beta(2,5) verification simulation, 500 replicates, B = 499), with residual undercoverage at small group sizes under skewness; percentile coverage was 79.6--90.3\% in the prototype simulation. Endpoints are truncated to [0, 1] when every observed unit value lies in that support, declared in \code{interval_truncated_to_support}/\code{status}. For \code{soilhealth_superiority()}: studentized (Welch) or percentile interval for the difference (truncated to [-1, 1] for scores). Bootstrap probabilities of exactly 0 or 1 report an upper-bound Monte Carlo standard error floor of 1/B, flagged in the companion \code{*_mc_se_type} column, instead of a silent zero.}
\item{delta}{Practical-difference threshold in response units for \code{soilhealth_superiority()} (default 0). \code{soilhealth_superiority()} also returns \code{n_units_a}/\code{n_units_b}: experimental units with finite values in each compared group, so figures and interpretation tables can state the sample size behind each comparison.}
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
differences and probabilities that group A is better than group B, overall
and by more than \code{delta}. Probabilities are bootstrap frequencies, not
posterior probabilities, and carry Monte Carlo standard errors
(\code{*_mc_se}) plus an explicit \code{probability_type} label.
\code{probability_best} from \code{soilhealth_rank_stability()} shares tie
credit so probabilities sum to one and also carries a Monte Carlo standard
error. Estimates include \code{n_units} and \code{status}; at least two
units with finite values per group are required, rows within a unit are
averaged before resampling, and \code{successful_bootstraps} counts only
finite replicates.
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
\references{
Efron, B. and Tibshirani, R. J. (1993). \emph{An Introduction to the Bootstrap}. Chapman and Hall.

OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_bayesian}, \link{soilhealth_interpretation}, \link{soilhealth_inference}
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


# soilhealth_uncertainty() is the same machinery under a generic name.
soilhealth_uncertainty(d, value_col = "soil_health_index",
  unit_col = "sample_id", group = "treatment", B = 20, seed = 10)@estimates

# Complete-pipeline propagation: the pipeline reruns on resampled units.
pipe <- function(z) c(diff =
  mean(z$soil_health_index[z$treatment == "Cover"]) -
  mean(z$soil_health_index[z$treatment == "Control"]))
soilhealth_propagate(d, pipe, unit_col = "sample_id",
  strata = "treatment", B = 20, seed = 10)@estimates

# Weight, reference and scoring-rule sensitivity are scenario analyses,
# not sampling confidence intervals.
sc <- data.frame(sample_id = rep(paste0("S", 1:8), 2),
  indicator = rep(c("soc", "resp"), each = 8),
  score = c(seq(.4, .75, length.out = 8), seq(.7, .35, length.out = 8)))
head(soilhealth_weight_sensitivity(sc, B = 20, seed = 10)@estimates)
long <- data.frame(sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6), indicator = "soc",
  value = c(10:15, 14:19), unit = "g kg-1")
r1 <- soilhealth_reference_group(long, group = "treatment",
  reference = "Control", strata = NULL, min_n = 3)
r2 <- soilhealth_reference_group(long, group = "treatment",
  reference = "Cover", strata = NULL, min_n = 3)
soilhealth_reference_sensitivity(long,
  list(control = r1, cover = r2))@estimates
rulesets <- list(
  conservative = list(soc = list(type = "more", low = 10, high = 20,
                                 unit = "g kg-1")),
  permissive = list(soc = list(type = "more", low = 8, high = 16,
                               unit = "g kg-1")))
soilhealth_scoring_sensitivity(long, rulesets)@estimates

# Ranking stability and superiority against a declared delta.
soilhealth_rank_stability(d, group = "treatment",
  value_col = "soil_health_index", unit_col = "sample_id",
  B = 20, seed = 10)@estimates
soilhealth_superiority(d, group = "treatment",
  value_col = "soil_health_index", unit_col = "sample_id",
  B = 20, seed = 10, delta = 0.05)
}
