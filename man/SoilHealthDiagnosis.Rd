\name{SoilHealthDiagnosis}
\alias{SoilHealthDiagnosis}
\title{Integrated Soil Health Diagnosis}
\description{S7 container for component profiles, diagnostic attributions, limiting components, aligned uncertainty, and optional overall condition based only on an explicitly supplied integrated index.}
\usage{SoilHealthDiagnosis}
\details{Users normally create this object with \code{soilhealth_diagnose()}. Diagnostic attributions are descriptive and are not causal effects.}
\value{An S7 object of class \code{SoilHealthDiagnosis}.}
\references{
OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_diagnose}, \link{soilhealth_interpretation}, \link{soilhealth_report}
}
\keyword{classes}
