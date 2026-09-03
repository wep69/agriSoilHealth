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
  \item{top_n}{Number of leading components retained or explained.}
  \item{threshold}{Limitation threshold in the closed interval zero to one.}
  \item{id}{Optional diagnosis identifiers to explain.}
}
\value{\code{soilhealth_diagnose()} returns \code{SoilHealthDiagnosis}; the other functions return plain data frames.}
\details{The term driver refers to diagnostic attribution. It does not imply causal influence. Overall condition is reported only when an explicit integrated index is supplied. Categorical condition labels are not assigned unless the user explicitly supplies thresholds and labels.}
\examples{
s <- data.frame(
  sample_id = rep(c("A", "B"), each = 3),
  indicator = rep(c("soc", "respiration", "aggregate_stability"), 2),
  score = c(0.8, 0.4, 0.7, 0.6, 0.3, 0.5)
)
d <- soilhealth_diagnose(s)
soilhealth_limiting(s, top_n = 2)
soilhealth_explain(d)
}
