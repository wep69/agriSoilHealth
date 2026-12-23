\name{soilhealth_mds}
\alias{soilhealth_screen}
\alias{soilhealth_redundancy}
\alias{soilhealth_mds}
\alias{soilhealth_mds_pca}
\alias{soilhealth_mds_factor}
\alias{soilhealth_mds_cluster}
\alias{soilhealth_mds_stability}
\alias{soilhealth_mds_compare}
\title{Screen, Diagnose Redundancy, and Select a Minimum Data Set}
\usage{
soilhealth_screen(x, value_col = NULL, max_missing = 0.2,
  min_sd = sqrt(.Machine$double.eps), min_unique = 3L, require_ok = TRUE)

soilhealth_redundancy(x, value_col = NULL, id_col = "sample_id",
  method = c("spearman", "pearson", "kendall"), threshold = 0.8,
  use = "pairwise.complete.obs", require_ok = TRUE,
  duplicate = c("error", "mean", "median"))

soilhealth_mds(x, method = c("pca", "factor", "cluster"), ...)

soilhealth_mds_pca(x, value_col = NULL, id_col = "sample_id",
  cumulative = 0.8, eigen_min = 1, loading_fraction = 0.9,
  corr_threshold = 0.8, na_action = c("complete", "median"),
  scale = TRUE, require_ok = TRUE,
  duplicate = c("error", "mean", "median"))

soilhealth_mds_factor(x, value_col = NULL, id_col = "sample_id",
  factors = NULL, loading_fraction = 0.9, corr_threshold = 0.8,
  rotation = c("varimax", "none"), na_action = c("complete", "median"),
  require_ok = TRUE, duplicate = c("error", "mean", "median"))

soilhealth_mds_cluster(x, value_col = NULL, id_col = "sample_id",
  corr_threshold = 0.8, method = c("spearman", "pearson"),
  require_ok = TRUE, duplicate = c("error", "mean", "median"))

soilhealth_mds_stability(x, B = 200L, method = c("pca", "factor", "cluster"),
  id_col = "sample_id", value_col = NULL, seed = 1L, ...)

soilhealth_mds_compare(...)
}
\arguments{
\item{x}{Long soil health measurements or indicator scores.}
\item{value_col}{Numeric measurement or score column.}
\item{max_missing}{Maximum tolerated missing proportion.}
\item{min_sd}{Minimum standard deviation.}
\item{min_unique}{Minimum number of distinct observed values.}
\item{require_ok}{For scored objects, retain only successful scores.}
\item{id_col}{Identifier defining one sampling unit in the analysis matrix.}
\item{method}{Correlation method or MDS method, according to the function.}
\item{threshold, corr_threshold}{Absolute-correlation thresholds.}
\item{use}{Missing-value option for \code{cor()}.}
\item{duplicate}{Explicit handling of repeated identifier-indicator records.}
\item{cumulative}{Target cumulative PCA variance.}
\item{factors}{Number of common factors or NULL for a constrained eigenvalue-based default.}
\item{rotation}{Factor rotation, either varimax or none.}
\item{eigen_min}{Minimum PCA eigenvalue for component retention.}
\item{loading_fraction}{Fraction of the largest loading defining PCA candidates.}
\item{na_action}{Complete-case analysis or median imputation.}
\item{scale}{Standardise indicator columns before PCA.}
\item{B}{Number of bootstrap selections.}
\item{seed}{Reproducibility seed.}
\item{...}{Additional arguments passed to the selected MDS method.}
}
\value{
Screening returns a data frame. Redundancy analysis returns correlation and
flagged-pair diagnostics. MDS selectors return \code{SoilHealthMDS} objects.
Stability returns inclusion probabilities. Comparison returns selections and
pairwise Jaccard similarities.
}
\description{
Provides explicit and reproducible workflows for screening indicators,
diagnosing redundancy, selecting a minimum data set, and examining selection
stability. PCA, common-factor analysis, and correlation clustering are alternatives, not interchangeable
claims about biological importance.
}
\details{
The PCA selector retains leading components according to declared eigenvalue and
cumulative-variance rules, identifies high-loading candidates, and resolves
highly correlated candidates deterministically. Bootstrap stability resamples
sampling units and quantifies selection frequency; it is not full uncertainty
propagation for the final soil health index.
}
\references{
Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped
with the package.

OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_functions}, \link{soilhealth_index}, \link{soilhealth_uncertainty}
}
\examples{
d <- data.frame(
  sample_id = rep(paste0("S", 1:10), 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), each = 10),
  score = c(seq(0.2, 0.9, length.out = 10),
    seq(0.25, 0.85, length.out = 10),
    rev(seq(0.2, 0.8, length.out = 10)))
)
soilhealth_screen(d, value_col = "score")
soilhealth_redundancy(d, value_col = "score", threshold = 0.7)
soilhealth_mds_pca(d, value_col = "score")
# Factor analysis requires a non-singular correlation matrix; the synthetic
# teaching data above are perfectly collinear, so we add a small jitter for
# the factor example while preserving the didactic structure.
set.seed(1)
d_factor <- transform(d, score = score + rnorm(nrow(d), sd = 0.02))
soilhealth_mds_factor(d_factor, value_col = "score", factors = 1)
soilhealth_mds_cluster(d, value_col = "score", corr_threshold = 0.7)
soilhealth_mds(d, method = "pca", value_col = "score")
soilhealth_mds_stability(d, B = 20, method = "cluster", value_col = "score")
a <- soilhealth_mds_pca(d, value_col = "score")
b <- soilhealth_mds_cluster(d, value_col = "score")
soilhealth_mds_compare(pca = a, cluster = b)
}

