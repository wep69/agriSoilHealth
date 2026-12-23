\name{soilhealth_functions}
\alias{soilhealth_function}
\alias{soilhealth_function_score}
\alias{soilhealth_functions}
\alias{soilhealth_function_profile}
\alias{soilhealth_multifunction}
\title{Map Indicators to Soil Functions and Calculate Function Scores}
\usage{
soilhealth_function(name, indicators, weights = NULL, description = "")

soilhealth_function_score(x, mapping = NULL, mds = NULL,
  id_col = "sample_id", method = c("weighted_mean", "geometric", "minimum"),
  min_indicators = 1L, require_ok = TRUE)

soilhealth_functions(x, mapping = NULL, mds = NULL,
  id_col = "sample_id", method = c("weighted_mean", "geometric", "minimum"),
  min_indicators = 1L, require_ok = TRUE)

soilhealth_function_profile(x, by = NULL)

soilhealth_multifunction(x, threshold = 0.7, id_col = "sample_id",
  min_functions = 2L)
}
\arguments{
\item{name}{Soil-function name.}
\item{indicators}{Indicators contributing to a function.}
\item{weights}{Optional positive mapping weights.}
\item{description}{Optional function description.}
\item{x}{Indicator scores or a \code{SoilHealthFunctions} object, according to the function.}
\item{mapping}{Indicator-to-function mapping. The registry mapping is the default.}
\item{mds}{Optional \code{SoilHealthMDS} restricting contributing indicators.}
\item{id_col}{Sampling-unit identifier.}
\item{method}{Function aggregation method.}
\item{min_indicators}{Minimum observed indicators required for a function score.}
\item{require_ok}{Retain only successful indicator scores.}
\item{by}{Optional grouping columns for a descriptive function profile.}
\item{threshold}{Threshold used for multifunctionality.}
\item{min_functions}{Minimum functions required for a multifunctionality summary.}
}
\value{
\code{soilhealth_function()} returns a mapping data frame.
\code{soilhealth_function_score()} and \code{soilhealth_functions()} return a
\code{SoilHealthFunctions} object. Profile and multifunctionality helpers return
data frames.
}
\description{
Aggregates transparent indicator scores into interpretable soil-function
profiles while retaining the contributing indicators and optional MDS filter.
}
\details{
A single indicator may inform more than one soil function. Function scores are
therefore not assumed to be statistically independent. Multifunctionality is a
descriptive summary and should be interpreted together with the complete
function profile.
}
\references{
OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped
with the package.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_mds}, \link{soilhealth_index}, \link{soilhealth_indicators}
}
\examples{
d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), 2),
  score = c(0.8, 0.7, 0.6, 0.9, 0.8, 0.7))
f <- soilhealth_functions(d)
soilhealth_function_profile(f)
soilhealth_multifunction(f, threshold = 0.7)
m <- soilhealth_function("carbon_support", c("soc", "respiration"), c(2, 1))
soilhealth_function_score(d, mapping = m)
}
