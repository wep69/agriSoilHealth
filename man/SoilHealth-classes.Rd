\name{SoilHealthData}
\alias{SoilHealthData}
\alias{SoilHealthDesign}
\alias{SoilHealthIndicator}
\alias{SoilHealthPlan}
\alias{SoilHealthReference}
\alias{SoilHealthScores}
\alias{SoilHealthMDS}
\alias{SoilHealthFunctions}
\alias{SoilHealthIndex}
\alias{SoilHealthModel}
\alias{SoilHealthUncertainty}
\alias{SoilHealthMonitoring}
\alias{SoilHealthSpatial}
\alias{SoilHealthBiology}
\title{S7 Classes Used by agriSoilHealth}
\description{
Typed S7 classes representing measurements, experimental design, indicator
metadata, analysis plans, context-aware reference populations, and
indicator-level scores, minimum data sets, soil-function profiles, optional integrated indices, design-aware inferential models, explicit uncertainty or sensitivity results, temporal monitoring results, CRS-aware spatial analysis results, and biological or microbiological results.
}
\usage{
SoilHealthData(data, schema, metadata, audit)

SoilHealthDesign(treatment, block, plot, replicate, time, site, sample_unit,
  coordinates, repeated, metadata)

SoilHealthIndicator(name, domain, functions, unit, unit_dimension, direction,
  context, description, aliases)

SoilHealthPlan(data_summary, design_summary, recommendations, warnings, metadata)

SoilHealthReference(data, summary, type, strata, context, metadata)

SoilHealthScores(scores, scoring, reference, metadata)

SoilHealthMDS(selected, candidates, method, stability, diagnostics, metadata)

SoilHealthFunctions(scores, mapping, method, metadata)

SoilHealthIndex(index, method, weights, metadata)

SoilHealthModel(fit, analysis_data, response, engine, formula, random,
  correlation, anova, metadata)

SoilHealthUncertainty(estimates, draws, method, source, metadata)

SoilHealthMonitoring(observations, estimates, baseline, changes, fit, method,
  response, unit, time, metadata)

SoilHealthSpatial(data, predictions, variogram, model, diagnostics, method,
  response, coordinates, crs, metadata)

SoilHealthBiology(data, estimates, components, method, unit, metadata)
}
\arguments{
  \item{data}{Underlying data frame, scores, or estimates, depending on constructor.}
  \item{schema}{Schema description for \code{SoilHealthData}.}
  \item{metadata}{Provenance metadata list.}
  \item{audit}{Audit diagnostics for \code{SoilHealthData}.}
  \item{treatment,block,plot,replicate,time,site,sample_unit,coordinates,repeated}{Design elements for \code{SoilHealthDesign}.}
  \item{name,domain,functions,unit,unit_dimension,direction,context,description,aliases}{Registry fields for \code{SoilHealthIndicator}.}
  \item{data_summary,design_summary,recommendations,warnings,summary}{Plan summaries for \code{SoilHealthPlan}.}
  \item{type,strata}{Reference type and stratification for \code{SoilHealthReference}.}
  \item{scores,scoring,reference}{Score objects for \code{SoilHealthScores} and related constructors.}
  \item{selected,candidates,method,stability,diagnostics,mapping}{Elements for \code{SoilHealthMDS} and \code{SoilHealthFunctions}.}
  \item{index,weights}{Integrated index slots for \code{SoilHealthIndex}.}
  \item{fit,analysis_data,response,engine,formula,random,correlation,anova}{Model slots for \code{SoilHealthModel}.}
  \item{estimates,draws,source}{Uncertainty, monitoring and biology estimate slots.}
  \item{observations,baseline,changes}{Monitoring slots for \code{SoilHealthMonitoring}.}
  \item{predictions,variogram,model,crs,components}{Spatial and biology slots for \code{SoilHealthSpatial} and \code{SoilHealthBiology}.}
}
\details{
Users should normally construct these objects with package functions such as
\code{soilhealth_data()}, \code{soilhealth_design()},
\code{soilhealth_indicator()}, \code{soilhealth_plan()},
\code{soilhealth_reference()}, and \code{soilhealth_score()} because those
functions add package-level validation and provenance metadata. `SoilHealthUncertainty` is constructed by the bootstrap, propagation, sensitivity, and ranking functions. `SoilHealthMonitoring` is constructed by the baseline, change, trajectory, trend, detectable-change, and monitoring functions. `SoilHealthSpatial` is constructed by the CRS-aware spatial diagnostics, variogram, kriging, cross-validation, hotspot, and mapping functions. `SoilHealthBiology` is constructed by the biological and microbiological functions and always retains method-specific provenance.
}
\value{
S7 class constructors; see the layer topics in \code{\link{agriSoilHealth-package}}
for the functions that create and consume each class.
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
\link{soilhealth_data}, \link{soilhealth_diagnose}, \link{soilhealth_report}
}
\examples{
d <- data.frame(sample_id = paste0("S", 1:5), indicator = "soc", value = 10:14,
  unit = "g kg-1", texture = "clay", depth_top = 0, depth_bottom = 10,
  depth_unit = "cm")
x <- soilhealth_data(d)
S7::S7_inherits(x, SoilHealthData)
soilhealth_metadata(x)

ref <- soilhealth_reference_local(x, min_n = 3)
S7::S7_inherits(ref, SoilHealthReference)
soilhealth_metadata(ref)

sc <- soilhealth_score(x, reference = ref)
S7::S7_inherits(sc, SoilHealthScores)
soilhealth_metadata(sc)
}
