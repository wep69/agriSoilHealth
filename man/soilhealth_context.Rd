\name{soilhealth_context}
\alias{soilhealth_context}
\title{Audit Soil Health Interpretation Context}
\usage{
soilhealth_context(
  x,
  variables = c("soil_class", "texture", "depth_top", "depth_bottom", "depth_unit", "crop", "system", "site"),
  require = NULL
)
}
\arguments{
\item{x}{A data frame or \code{SoilHealthData} object.}
\item{variables}{Context columns to audit.}
\item{require}{Optional context columns that must be present.}
}
\value{A data frame reporting availability, missingness, and distinct-value counts.}
\description{
Audits contextual variables needed for defensible construction and interpretation
of soil health reference populations. No thresholds are generated.
}
\examples{
d <- data.frame(sample_id = "S1", indicator = "soc", value = 15, unit = "g kg-1",
  texture = "clay", depth_top = 0, depth_bottom = 10, depth_unit = "cm")
soilhealth_context(d)
soilhealth_context(d, variables = c("texture", "soil_class"))
soilhealth_context(d, require = c("texture", "depth_unit"))
}
