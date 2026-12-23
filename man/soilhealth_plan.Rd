\name{soilhealth_plan}
\alias{soilhealth_plan}
\title{Build a Design-Aware Soil Health Analysis Plan}
\usage{
soilhealth_plan(x, design = NULL)
}
\arguments{
\item{x}{A data frame or \code{SoilHealthData} object.}
\item{design}{Optional explicit \code{SoilHealthDesign} object.}
}
\value{A \code{SoilHealthPlan} object.}
\description{
Summarises available domains, design structure, metadata gaps, and the next
scientific steps. The planning function itself does not execute scoring, MDS,
index synthesis, or inferential modelling.
}
\references{
Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_data}, \link{soilhealth_design}, \link{soilhealth_validate}
}
\examples{
d <- data.frame(sample_id = c("P1Y1", "P1Y2"), indicator = c("ph", "ph"),
  value = c(5.8, 5.9), unit = "pH", plot = "P1", time = c("Y1", "Y2"))
x <- soilhealth_data(d)
design <- soilhealth_design(x, plot = "plot", time = "time", sample_unit = "plot")
p <- soilhealth_plan(x, design)
p@recommendations

p2 <- soilhealth_plan(x)
p2@warnings
}
