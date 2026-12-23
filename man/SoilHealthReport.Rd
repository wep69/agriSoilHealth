\name{SoilHealthReport}
\alias{SoilHealthReport}
\title{Soil Health Report and Export Artifact}
\description{S7 container recording sections, tables, generated files, format, and provenance for reports, static dashboards, and interoperability exports.}
\usage{SoilHealthReport}
\details{Users normally create this object with \code{soilhealth_report()}, \code{soilhealth_dashboard()}, or \code{soilhealth_export()}.}
\value{An S7 object of class \code{SoilHealthReport}.}
\references{
Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_report}, \link{soilhealth_diagnose}
}
\keyword{classes}
