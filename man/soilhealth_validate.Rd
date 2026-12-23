\name{soilhealth_validate}
\alias{soilhealth_validate}
\alias{soilhealth_qc}
\title{Validate Soil Health Data and Apply Conservative Quality Control}
\usage{
soilhealth_validate(x, design = NULL, quiet = FALSE)

soilhealth_qc(x, rules = NULL)
}
\arguments{
\item{x}{A data frame or \code{SoilHealthData} object.}
\item{design}{Optional \code{SoilHealthDesign} object.}
\item{quiet}{Suppress summary messages.}
\item{rules}{Optional named list of user-defined \code{c(min, max)} QC ranges.}
}
\value{A data frame of audit findings.}
\description{
Checks structural integrity, indicator and unit metadata, depth intervals,
duplicate measurement keys, method heterogeneity, and design consistency.
Quality control adds only conservative physical-range checks plus explicitly
user-supplied rules.
}
\details{
Built-in QC limits are not agronomic sufficiency thresholds and should not be
used to classify soil health status.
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
\link{soilhealth_data}, \link{soilhealth_design}, \link{soilhealth_plan}
}
\examples{
d <- data.frame(sample_id = "A", indicator = "ph", value = 6, unit = "pH")
soilhealth_validate(d, quiet = TRUE)

bad <- data.frame(sample_id = "A", indicator = "ph", value = 15, unit = "pH")
soilhealth_qc(bad)

soc <- data.frame(sample_id = "A", indicator = "soc", value = 250, unit = "g kg-1")
soilhealth_qc(soc, rules = list(soc = c(0, 200)))
}
