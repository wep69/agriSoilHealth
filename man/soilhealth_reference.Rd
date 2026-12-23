\name{soilhealth_reference}
\alias{soilhealth_reference}
\alias{soilhealth_reference_local}
\alias{soilhealth_reference_group}
\alias{soilhealth_benchmark}
\alias{soilhealth_percentile}
\title{Construct and Query Context-Aware Soil Health References}
\usage{
soilhealth_reference(
  x,
  type = c("local", "group", "paired", "historical", "user"),
  reference_data = NULL,
  group = NULL,
  reference = NULL,
  strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
  min_n = 5L,
  probs = c(0.05, 0.25, 0.5, 0.75, 0.95),
  harmonize = FALSE,
  metadata = list()
)

soilhealth_reference_local(
  x,
  strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
  min_n = 5L,
  probs = c(0.05, 0.25, 0.5, 0.75, 0.95),
  harmonize = FALSE,
  metadata = list()
)

soilhealth_reference_group(
  x,
  group,
  reference,
  strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
  min_n = 5L,
  probs = c(0.05, 0.25, 0.5, 0.75, 0.95),
  harmonize = FALSE,
  metadata = list()
)

soilhealth_benchmark(reference, indicator = NULL, context = list(), eligible_only = FALSE)

soilhealth_percentile(x, reference, ties = c("midrank", "upper", "lower"))
}
\arguments{
\item{x}{Study data as a data frame or \code{SoilHealthData} object.}
\item{type}{Reference type.}
\item{reference_data}{External reference data for paired, historical, or user references.}
\item{group}{Column identifying groups in the study data.}
\item{reference}{For group construction, values defining the reference group; for benchmark functions, a \code{SoilHealthReference} object.}
\item{strata}{Context columns defining comparable empirical strata.}
\item{min_n}{Minimum reference observations required for scoring.}
\item{probs}{Quantiles retained in benchmark summaries.}
\item{harmonize}{Whether compatible registered units should be harmonised explicitly during reference construction.}
\item{metadata}{Optional provenance metadata.}
\item{indicator}{Optional indicator filter.}
\item{context}{Named list of stratum values used to filter benchmark summaries.}
\item{eligible_only}{Return only strata meeting \code{min_n}.}
\item{ties}{Convention used for empirical percentiles when values tie.}
}
\value{
Reference constructors return \code{SoilHealthReference}. \code{soilhealth_benchmark()}
and \code{soilhealth_percentile()} return data frames.
}
\description{
Constructs empirical comparison populations while preserving units, context,
sample size, and provenance. A reference population is not treated as an
agronomic sufficiency threshold.
}
\details{
Mixed units are not pooled silently. Use \code{soilhealth_harmonize()} first or
set \code{harmonize = TRUE} when conversions are registered and scientifically
appropriate. Reference strata below \code{min_n} remain visible but are marked
ineligible for scoring.
}
\references{
Cornell Soil Health Program. \emph{Comprehensive Assessment of Soil
Health (CASH) manual and report materials}. Cornell University.
\url{https://www.css.cornell.edu/extension/soil-health/report.pdf}

Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped
with the package.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_context}, \link{soilhealth_scoring}, \link{soilhealth_bayesian}
}
\examples{
d <- data.frame(
  sample_id = paste0("S", 1:6), indicator = "soc", value = 10:15,
  unit = "g kg-1", texture = "clay", depth_top = 0, depth_bottom = 10,
  depth_unit = "cm", treatment = rep(c("A", "B"), each = 3)
)
r1 <- soilhealth_reference_local(d, min_n = 3)
soilhealth_benchmark(r1, "soc")
soilhealth_percentile(d, r1)

r2 <- soilhealth_reference_group(d, group = "treatment", reference = "A", min_n = 3)
soilhealth_benchmark(r2, eligible_only = TRUE)
soilhealth_percentile(d[d$treatment == "B", ], r2)

hist <- d
hist$value <- hist$value - 2
r3 <- soilhealth_reference(d, type = "historical", reference_data = hist, min_n = 3)
soilhealth_benchmark(r3, context = list(texture = "clay"))
soilhealth_percentile(d, r3, ties = "upper")
}
