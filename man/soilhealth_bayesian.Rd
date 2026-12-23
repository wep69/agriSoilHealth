\name{soilhealth_bayesian}
\alias{soilhealth_bayesian}
\alias{soilhealth_hdi}
\alias{soilhealth_bayes_bootstrap}
\alias{soilhealth_bayes_weights}
\alias{soilhealth_bayes_percentile}
\alias{soilhealth_bayes_proportion}
\alias{soilhealth_uncertainty_sources}
\alias{soilhealth_bayes}
\title{Bayesian layer: Dirichlet core and optional brms model}
\description{
Phase 3 Bayesian layer in two tiers. Tier 1 needs no new dependency:
Dirichlet Bayesian bootstrap over experimental units, Dirichlet prior
over aggregation weights with a concentration guide, Beta/Dirichlet
posteriors for proportions and reference percentiles, and a Monte Carlo
decomposition over declared uncertainty sources. Posterior statements
are labelled as posterior under the stated prior and are never mixed
silently with bootstrap frequencies. Tier 2,
\code{soilhealth_bayes()}, fits a brms/Stan model when the Suggests
package brms (GPL >= 2, never an Import of this MIT package) is
installed; without it an instructive error is raised.
}
\usage{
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
}
\arguments{
\item{x}{Posterior draws (\code{soilhealth_hdi}), score/function/index
object or data frame (bootstrap), indicator/function scores (weights,
sources), or study data (percentile).}
\item{cred}{Credible mass of the highest-density interval.}
\item{value_col, unit_col}{Response column and independent
experimental-unit identifier.}
\item{group}{Optional single grouping column for group means and
pairwise differences.}
\item{delta}{Practical-difference threshold in response units, declared
by the analyst. \code{prob_rope} is P(|difference| <= delta).}
\item{B}{Number of posterior/Monte Carlo draws. Use at least 9999 for
reported probabilities; Monte Carlo standard errors are reported
regardless, with a 1/B upper-bound floor when all draws agree.}
\item{seed}{Reproducibility seed; the caller's RNG state is restored.}
\item{na_rm}{Remove missing responses within unit aggregation.}
\item{reference_group}{Optional reference group for differences.}
\item{alpha}{Symmetric Dirichlet prior parameter over experimental-unit
weights (Bayesian bootstrap and the \code{units} uncertainty source).
Default 0.5, the Jeffreys prior, declared and chosen from package
calibration simulations; \code{alpha = 1} reproduces the canonical
Rubin Bayesian bootstrap. Smaller alpha widens the posterior; report
sensitivity when n is small. Alpha is recorded in the estimates and
metadata.}
\item{weights}{Optional baseline feature weights.}
\item{id_col}{Sampling-unit identifier.}
\item{concentration}{Dirichlet concentration(s) for the weight prior.
Guide (equal weights): 5--10 diffuse, 20--50 moderate, 100--200 mild,
above that near-fixed. At least two values are reported by default so
prior sensitivity is visible.}
\item{min_features}{Minimum non-missing features per unit.}
\item{reference}{A \code{SoilHealthReference} object.}
\item{prior}{Dirichlet prior over (below, equal, above) for the
percentile, or Beta prior for the proportion.}
\item{success, n}{Successes and trials for the proportion posterior.}
\item{group_col}{Optional grouping column, constant within unit.}
\item{sources}{Named logical vector switching uncertainty sources
(measurement, reference, scoring, weights, units) on or off. Each
source's assumption is declared in the output metadata; sources are
independent by construction, so switch one off if two describe the
same physical error.}
\item{measurement_sd}{Score-scale measurement sd (scalar or named).}
\item{scoring_sd}{Logit-scale shared scoring-curve sd (scalar or named).}
\item{reference_n}{Reference sample size behind percentile scores.}
\item{formula, data}{Model formula and data frame for the brms tier.}
\item{family}{\code{beta} for scores in (0, 1) (exact 0/1 squeezed by
(y(n-1)+0.5)/n and counted) or \code{gaussian}.}
\item{prior_scale}{Normal(0, scale) prior sd for fixed effects; each
value is fitted and reported for prior sensitivity.}
\item{chains, iter, warmup, cores}{Passed to \code{brms::brm()}.}
\item{delta_response}{Practical threshold for the response-scale
contrast ROPE in \code{soilhealth_bayes()}, in response (score) units.
\code{NULL} (default) reuses the numeric value of \code{delta}, declared
as such in metadata; supply it explicitly when the logit-scale and
response-scale thresholds should differ. Note \code{delta} itself is on
the coefficient (link) scale for this function: logit units for the beta
family, response units for gaussian.}
\item{response_contrast}{Add the response-scale contrast row when
eligible (beta family, exactly one non-intercept coefficient, no
interaction): \code{plogis(Intercept + coefficient) -
plogis(Intercept)} per draw, population-level with random effects at
zero. When not computed, the status and reason are declared in metadata,
never silently absent. Intercept and distributional-parameter rows are
not differences, so their pd/ROPE entries are \code{NA}.}
\item{...}{Additional arguments passed to \code{brms::brm()}.}
}
\value{
\code{soilhealth_hdi} returns named lower/upper bounds.
\code{soilhealth_bayes_bootstrap}, \code{soilhealth_bayes_weights},
\code{soilhealth_uncertainty_sources} and \code{soilhealth_bayes}
return \code{SoilHealthUncertainty} objects with estimates, retained
draws and provenance metadata (priors, diagnostics for brms, source
assumptions and rank intervals for the decomposition).
\code{soilhealth_bayes_percentile} and
\code{soilhealth_bayes_proportion} return data frames.
}
\details{
Calibration is declared, not promised. \code{pd} is two-sided
(\code{max(p, 1 - p)}), so a calibrated \code{pd > 0.95} occurs in
10\% of null replicates (5\% per tail), not 5\%. In package
simulations with known truth (2000 replicates, B = 999, default
alpha = 0.5) the nominal 95\% HDI covered the true group mean in
80.1--95.6\% of replicates (Beta(2,5): 80.1\% at n = 4, 90.3\% at
n = 6, 94.2\% at n = 10; Normal: 83.3/90.7/95.6\%) and the true
difference in 88.0--97.0\% (Beta: 88.0/94.2/96.8\%; Normal:
88.6/93.4/97.0\%) at n = 4--10 units per group, and
\code{pd > 0.95} occurred in 15.8--15.9\% (n = 4), 8.8--10.3\%
(n = 6) and 5.8--6.3\% (n = 10) of null replicates. The group mean
still under-covers at small n, n = 4 remains poor, and the difference
can over-cover at n = 10. The value of this layer is interpretation
-- probability statements about a difference against an
analyst-declared delta -- not guaranteed interval coverage: for a
calibrated interval use the studentized bootstrap (about 92--96\%
for nominal 95\% in the same scenarios) and report both, labelled.
See the Bayesian vignette for the executed table. Bayes factors are
deliberately not computed by default in the brms tier.
}
\references{
Rubin, D. B. (1981). The Bayesian bootstrap. \emph{The Annals of
Statistics}, 9(1), 130--134.

Burkner, P.-C. (2017). brms: An R package for Bayesian multilevel models
using Stan. \emph{Journal of Statistical Software}, 80(1), 1--28.
brms is an optional Suggests backend (GPL >= 2), never an Import.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_uncertainty}, \link{soilhealth_interpretation}
}
\examples{
d <- data.frame(unit = paste0("u", 1:12),
                trt = rep(c("A", "B"), each = 6),
                score = c(0.80, 0.70, 0.75, 0.65, 0.72, 0.68,
                          0.45, 0.50, 0.40, 0.55, 0.48, 0.42))
bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                 group = "trt", delta = 0.05, B = 1999)
bb@estimates[bb@estimates$kind == "difference",
             c("label", "lower", "upper", "pd", "prob_gt_delta",
               "prob_rope")]
soilhealth_bayes_proportion(7, 10)


# HDI of arbitrary posterior draws.
set.seed(1)
soilhealth_hdi(rnorm(1000))

# Weight prior and uncertainty-by-source decomposition on scores.
bsc <- data.frame(sample_id = rep(paste0("s", 1:8), 3),
  indicator = rep(c("soc", "ph", "agg"), each = 8),
  score = c(seq(.3, .8, length.out = 8), seq(.8, .4, length.out = 8),
            rep(c(.5, .6), 4)),
  treatment = rep(rep(c("A", "B"), each = 4), 3))
head(soilhealth_bayes_weights(bsc, B = 499, seed = 2)@estimates)
head(soilhealth_uncertainty_sources(bsc, group_col = "treatment",
  B = 499, seed = 4)@estimates)

# Finite-reference percentile posterior.
long <- data.frame(sample_id = paste0("S", 1:12),
  treatment = rep(c("Control", "Cover"), each = 6), indicator = "soc",
  value = c(10:15, 14:19), unit = "g kg-1")
r1 <- soilhealth_reference_group(long, group = "treatment",
  reference = "Control", strata = NULL, min_n = 3)
soilhealth_bayes_percentile(long[long$treatment == "Cover", ], r1,
  B = 499, seed = 1)

# Tier 2 needs the optional brms/Stan toolchain, so it is not run here.
\dontrun{
fit <- soilhealth_bayes(score ~ trt, data = d, delta = 0.05)
fit@estimates
}
}
