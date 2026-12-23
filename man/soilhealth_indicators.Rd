\name{soilhealth_indicators}
\alias{soilhealth_indicator}
\alias{soilhealth_indicators}
\alias{soilhealth_register}
\alias{soilhealth_function_map}
\title{Soil Health Indicator Registry}
\usage{
soilhealth_indicator(name, domain, functions, unit, unit_dimension,
  direction = c("more", "less", "optimum", "range", "context", "none"),
  context = character(), description = "", aliases = character())

soilhealth_indicators(domain = NULL, names_only = FALSE)

soilhealth_register(indicator, overwrite = FALSE)

soilhealth_function_map(registry = soilhealth_indicators())
}
\arguments{
\item{name}{Canonical snake_case indicator name.}
\item{domain}{Indicator domain.}
\item{functions}{Soil functions informed by the indicator.}
\item{unit}{Preferred measurement unit.}
\item{unit_dimension}{Physical dimension for safe conversion.}
\item{direction}{Interpretation-direction metadata.}
\item{context}{Context variables relevant to interpretation.}
\item{description}{Short description.}
\item{aliases}{Alternative names.}
\item{names_only}{Return only canonical names.}
\item{indicator}{A \code{SoilHealthIndicator} object.}
\item{overwrite}{Allow session-local replacement of an existing canonical indicator.}
\item{registry}{Indicator registry to map to soil functions.}
}
\value{
A \code{SoilHealthIndicator}, a registry data frame, an invisible updated
registry, or a long indicator-function map, depending on the function.
}
\description{
Defines indicator semantics separately from future threshold and scoring rules.
The initial registry spans physical, chemical, carbon, biological,
microbiological, and inherent domains.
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
\link{soilhealth_units}, \link{soilhealth_scoring}, \link{soilhealth_biology}
}
\examples{
soilhealth_indicators(domain = "physical")
soilhealth_indicators(names_only = TRUE)[1:5]
head(soilhealth_function_map())

z <- soilhealth_indicator("custom_marker", "biological", "biological_activity",
  "marker unit", "project_marker", direction = "more",
  description = "A project-specific marker.")
soilhealth_register(z)
"custom_marker" %in% soilhealth_indicators(names_only = TRUE)
}
