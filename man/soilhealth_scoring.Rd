\name{soilhealth_score}
\alias{soilhealth_score}
\alias{soilhealth_scoring}
\alias{soilhealth_score_more}
\alias{soilhealth_score_less}
\alias{soilhealth_score_optimum}
\alias{soilhealth_score_range}
\alias{soilhealth_score_fuzzy}
\alias{soilhealth_score_reference}
\alias{soilhealth_score_custom}
\title{Transparent Indicator-Level Soil Health Scoring}
\usage{
soilhealth_score(
  x,
  method = c("percentile", "rules"),
  reference = NULL,
  rules = NULL,
  direction = NULL,
  ties = c("midrank", "upper", "lower"),
  metadata = list()
)

soilhealth_score_more(value, low, high, curve = c("linear", "logistic"), steepness = 8,
  clamp = TRUE)

soilhealth_score_less(value, low, high, curve = c("linear", "logistic"), steepness = 8,
  clamp = TRUE)

soilhealth_score_optimum(value, optimum, tolerance, shape = c("triangular", "gaussian"))

soilhealth_score_range(value, outer_low, ideal_low, ideal_high, outer_high)

soilhealth_score_fuzzy(value, a, b, c, d)

soilhealth_score_reference(x, reference, direction = NULL,
  ties = c("midrank", "upper", "lower"))

soilhealth_score_custom(value, fun, ..., clamp = TRUE)
}
\arguments{
\item{x}{Study data.}
\item{method}{Percentile-reference scoring or explicit rules.}
\item{reference}{A \code{SoilHealthReference} object for percentile scoring.}
\item{rules}{Named list of explicit indicator scoring rules.}
\item{direction}{Optional direction override for percentile scoring.}
\item{ties}{Empirical-percentile convention.}
\item{metadata}{Optional provenance metadata.}
\item{value}{Numeric indicator values.}
\item{low, high}{Anchors for monotonic scoring.}
\item{curve}{Linear or logistic monotonic scoring.}
\item{steepness}{Logistic steepness.}
\item{clamp}{Constrain output to the interval from zero to one.}
\item{optimum}{Declared optimum.}
\item{tolerance}{Positive distance controlling decline from the optimum.}
\item{shape}{Triangular or Gaussian optimum response.}
\item{outer_low, ideal_low, ideal_high, outer_high}{Ordered anchors for a range score.}
\item{a, b, c, d}{Ordered trapezoidal fuzzy anchors.}
\item{fun}{User-defined scoring function.}
\item{...}{Additional arguments passed to \code{fun}.}
}
\value{
Scalar scoring helpers return numeric vectors. \code{soilhealth_score_reference()}
returns a row-aligned data frame. \code{soilhealth_score()} returns a
\code{SoilHealthScores} object.
}
\description{
Scores individual indicators with explicit anchors or context-aware empirical
references. Indicator-level scoring remains separate from the optional MDS,
soil-function, and integrated-index layer introduced in version 0.3.0.
}
\details{
Automatic percentile scoring is restricted to indicators declared
more-is-better or less-is-better. A reference distribution alone does not define
an agronomic optimum, so optimum and acceptable-range indicators require an
explicit scoring rule.
}
\references{
Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped
with the package.

Cornell Soil Health Program. \emph{Comprehensive Assessment of Soil
Health (CASH) manual and report materials}. Cornell University.
\url{https://www.css.cornell.edu/extension/soil-health/report.pdf}

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_reference}, \link{soilhealth_context}, \link{soilhealth_index}
}
\examples{
soilhealth_score_more(c(10, 15, 20), low = 10, high = 20)
soilhealth_score_less(c(1.2, 1.4, 1.6), low = 1.2, high = 1.6)
soilhealth_score_more(c(10, 15, 20), low = 10, high = 20, curve = "logistic")

soilhealth_score_optimum(c(5, 6, 7), optimum = 6, tolerance = 1)
soilhealth_score_optimum(c(5, 6, 7), optimum = 6, tolerance = 1, shape = "gaussian")
soilhealth_score_range(c(4, 5.5, 6.2, 8), 4, 5.5, 6.5, 8)

soilhealth_score_fuzzy(c(0, 1, 2, 3, 4), 0, 1, 3, 4)
soilhealth_score_custom(c(0, 5, 10), function(x) x / 10)
soilhealth_score_custom(c(0, 10, 20), function(x, k) x / k, k = 10)

d <- data.frame(sample_id = paste0("S", 1:6), indicator = "soc", value = 10:15,
  unit = "g kg-1", texture = "clay", depth_top = 0, depth_bottom = 10,
  depth_unit = "cm")
ref <- soilhealth_reference_local(d, min_n = 3)
soilhealth_score_reference(d, ref)
soilhealth_score(d, reference = ref)
soilhealth_score(d, method = "rules",
  rules = list(soc = list(type = "more", low = 8, high = 18)))
}
