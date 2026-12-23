\name{agriSoilHealth-package}
\alias{agriSoilHealth-package}
\alias{agriSoilHealth}
\title{agriSoilHealth: Design-Aware Soil Health Assessment, Monitoring, Diagnosis and Reporting}
\description{
Provides typed soil-health data structures, experimental-design
metadata, unit and depth harmonisation, context-aware references, transparent
indicator scoring, redundancy diagnostics, minimum-data-set selection, soil-function
profiles, optional integrated soil health indices, design-aware experimental
inference, uncertainty and sensitivity analysis, temporal monitoring, spatial
analysis, biological and microbiological integration, and auditable diagnosis,
reporting, provenance, and export.
}
\details{
The package preserves the distinction between measured indicators, contextual
scores, soil functions, optional integrated summaries, experimental inference,
and diagnostic interpretation. Experimental and monitoring analyses respect
declared units, repeated measurements, random structures, split-plot hierarchy,
and spatial support. It does not impose a universal soil-health index, universal
diagnostic thresholds, universal PLFA biomarker assignments, or a universal
fumigation-extraction coefficient. Raw sequencing bioinformatics remains outside
the package core.
}
\references{
Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped
with the package.

Cornell Soil Health Program. \emph{Comprehensive Assessment of Soil
Health (CASH) manual and report materials}. Cornell University.
\url{https://www.css.cornell.edu/extension/soil-health/report.pdf}

OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_data}, \link{soilhealth_uncertainty}, \link{soilhealth_bayesian}, \link{soilhealth_interpretation}
}
