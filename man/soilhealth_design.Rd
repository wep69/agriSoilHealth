\name{soilhealth_design}
\alias{soilhealth_design}
\title{Declare Experimental and Monitoring Design Semantics}
\usage{
soilhealth_design(data, treatment = NULL, block = NULL, plot = NULL,
  replicate = NULL, time = NULL, site = NULL, sample_unit = "sample_id",
  coordinates = NULL, repeated = NULL, metadata = list())
}
\arguments{
\item{data}{A data frame or \code{SoilHealthData} object.}
\item{treatment, block, plot, replicate, time, site}{Optional column names.}
\item{sample_unit}{Column identifying the independent or persistent observational unit.}
\item{coordinates}{Optional pair of coordinate column names.}
\item{repeated}{Logical or \code{NULL} for conservative inference from time and sample unit.}
\item{metadata}{Optional design metadata.}
}
\value{A \code{SoilHealthDesign} object.}
\description{
Records design semantics without fitting an inferential model. This prevents
measurement rows, subsamples, and repeated observations from being mistaken for
independent experimental replicates.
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
\link{soilhealth_data}, \link{soilhealth_inference}, \link{soilhealth_plan}
}
\examples{
d <- data.frame(sample_id = c("P1Y1", "P1Y2"), indicator = "ph",
  value = c(5.8, 5.9), unit = "pH", plot = "P1", time = c("Y1", "Y2"))
x <- soilhealth_data(d)
a <- soilhealth_design(x, plot = "plot", time = "time", sample_unit = "plot")
a@repeated

a2 <- soilhealth_design(x, plot = "plot", sample_unit = "plot", repeated = FALSE)
a2@metadata$n_sample_units
}
