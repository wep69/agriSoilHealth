\name{soilhealth_diagnose}
\alias{soilhealth_diagnose}
\alias{soilhealth_drivers}
\alias{soilhealth_limiting}
\alias{soilhealth_explain}
\title{Integrated and Explainable Soil Health Diagnosis}
\description{Build an auditable diagnosis from bounded component scores, quantify weighted diagnostic contributions and deficits, identify limiting components, and produce concise non-causal explanations.}
\usage{
soilhealth_diagnose(x, index = NULL, uncertainty = NULL, id_col = "sample_id",
  thresholds = NULL, labels = NULL,
  weights = NULL, limit_threshold = 0.50, top_n = 3L)

soilhealth_drivers(x, weights = NULL, id_col = "sample_id", top_n = NULL)

soilhealth_limiting(x, threshold = 0.5, top_n = 3L, weights = NULL,
  id_col = "sample_id")

soilhealth_explain(x, id = NULL, top_n = 1L)
}
\arguments{
  \item{x}{Component scores or a \code{SoilHealthDiagnosis}, as required by the function.}
  \item{index}{Optional explicit \code{SoilHealthIndex}. No overall index is generated implicitly.}
  \item{uncertainty}{Optional aligned uncertainty result.}
  \item{id_col}{Sampling-unit identifier.}
  \item{thresholds}{Optional user-supplied strictly increasing score thresholds inside zero and one. No universal classification is applied when omitted.}
  \item{labels}{Condition labels supplied together with `thresholds`, one more than the number of thresholds.}
  \item{weights}{Optional non-negative component weights.}
  \item{limit_threshold}{Score below which a component is flagged as below threshold.}
  \item{top_n}{Number of leading components retained or explained. For
    \code{soilhealth_explain()}, the number of leading attained and
    limiting components mentioned in the text; the numeric columns always
    describe the single strongest and limiting component.}
  \item{threshold}{Limitation threshold in the closed interval zero to one.}
  \item{id}{Optional diagnosis identifiers to explain.}
}
\value{\code{soilhealth_diagnose()} returns \code{SoilHealthDiagnosis};
the other functions return plain data frames. \code{soilhealth_explain()}
keeps the historical identifier and \code{explanation} columns first and
adds the numeric quantities behind the text: \code{overall_score},
\code{overall_condition}, \code{nearest_threshold},
\code{distance_to_threshold} (signed, \code{overall_score -
nearest_threshold}), \code{sensitivity_lower},
\code{sensitivity_upper}, \code{class_stable},
\code{n_components_present}, \code{n_components_expected},
\code{completeness}, and the strongest/limiting component names, scores,
and diagnostic attributions (\code{strongest_component},
\code{strongest_component_score}, \code{strongest_contribution},
\code{limiting_component}, \code{limiting_component_score},
\code{limiting_pressure}).}
\details{The term driver refers to diagnostic attribution. It does not
imply causal influence. Overall condition is reported only when an explicit
integrated index is supplied. Categorical condition labels are not assigned
unless the user explicitly supplies thresholds and labels.
\code{soilhealth_explain()} reports the nearest classification threshold
and the signed distance to it, the weight-sensitivity range and whether the
class is stable across it (a range crossing a threshold makes the class
unstable under weight perturbation), and component completeness; a
weight-sensitivity range is not a sampling confidence interval. Read the
numeric columns together with the explanation text, and do not conclude
that the strongest or limiting component caused the overall condition.}
\references{
OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_interpretation}, \link{soilhealth_report}, \link{SoilHealthDiagnosis}
}
\examples{
s <- data.frame(
  sample_id = rep(c("A", "B"), each = 3),
  indicator = rep(c("soc", "respiration", "aggregate_stability"), 2),
  score = c(0.8, 0.4, 0.7, 0.6, 0.3, 0.5)
)
d <- soilhealth_diagnose(s)
soilhealth_limiting(s, top_n = 2)
soilhealth_explain(d)

soilhealth_drivers(s)
}
