\name{soilhealth_index}
\alias{soilhealth_weights}
\alias{soilhealth_index}
\alias{soilhealth_index_linear}
\alias{soilhealth_index_pca}
\alias{soilhealth_index_entropy}
\alias{soilhealth_index_fuzzy}
\alias{soilhealth_index_topsis}
\alias{soilhealth_index_custom}
\alias{soilhealth_index_compare}
\title{Optional Integrated Soil Health Indices}
\usage{
soilhealth_weights(x, method = c("equal", "entropy", "pca"),
  id_col = "sample_id", cumulative = 0.8, impute = c("median", "none"))

soilhealth_index(x,
  method = c("weighted_mean", "geometric", "minimum", "topsis"),
  weights = NULL, id_col = "sample_id", min_features = 2L)

soilhealth_index_linear(x, weights = NULL, id_col = "sample_id",
  min_features = 2L)

soilhealth_index_pca(x, id_col = "sample_id", min_features = 2L,
  cumulative = 0.8)

soilhealth_index_entropy(x, id_col = "sample_id", min_features = 2L)

soilhealth_index_fuzzy(x, weights = NULL, id_col = "sample_id",
  min_features = 2L)

soilhealth_index_topsis(x, weights = NULL, id_col = "sample_id",
  min_features = 2L)

soilhealth_index_custom(x, fun, id_col = "sample_id", min_features = 2L, ...)

soilhealth_index_compare(..., id_col = "sample_id")
}
\arguments{
\item{x}{Indicator scores or soil-function scores.}
\item{method}{Weighting or aggregation method, according to the function.}
\item{id_col}{Sampling-unit identifier.}
\item{cumulative}{Cumulative variance used for PCA-derived weights.}
\item{impute}{Missing-value strategy for data-driven weights.}
\item{weights}{Optional named or tabular feature weights.}
\item{min_features}{Minimum available features required for aggregation.}
\item{fun}{Custom function returning one bounded score.}
\item{...}{Additional arguments passed to a custom function or index comparison inputs.}
}
\value{
Weighting returns a data frame. Index calculators return a
\code{SoilHealthIndex} object. Comparison returns aligned values and pairwise
agreement summaries.
}
\description{
Calculates optional integrated summaries from already scaled indicator or
soil-function scores. The package preserves disaggregated results and does not
present an integrated index as a substitute for the underlying soil functions.
}
\details{
Weights for unknown features are an error. A unit whose available features
have zero total weight receives an \code{NA} index with
\code{index_status = "zero_available_weight"} and a warning, never a silent
\code{NaN}.

PCA and entropy weights are descriptive data-driven weights. They do not encode
agronomic importance. \code{soilhealth_index_fuzzy()} aggregates membership
scores that were already created by a declared fuzzy scoring rule. TOPSIS is a
relative synthesis over the observed alternatives and should be interpreted as
such.
}
\references{
OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_functions}, \link{soilhealth_uncertainty}, \link{soilhealth_bayesian}
}
\examples{
d <- data.frame(sample_id = rep(paste0("S", 1:6), each = 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), 6),
  score = c(rbind(seq(0.2, 0.8, length.out = 6),
    seq(0.3, 0.9, length.out = 6), seq(0.4, 0.85, length.out = 6))))
soilhealth_weights(d, method = "equal")
soilhealth_weights(d, method = "entropy")
soilhealth_index(d)
soilhealth_index_linear(d)
soilhealth_index_pca(d)
soilhealth_index_entropy(d)
soilhealth_index_fuzzy(d)
soilhealth_index_topsis(d)
soilhealth_index_custom(d, mean)
a <- soilhealth_index_linear(d)
b <- soilhealth_index_entropy(d)
soilhealth_index_compare(linear = a, entropy = b)
}
