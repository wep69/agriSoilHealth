\name{soilhealth_data}
\alias{soilhealth_data}
\alias{soilhealth_dictionary}
\alias{soilhealth_metadata}
\alias{soilhealth_depth}
\alias{soilhealth_method}
\title{Create and Manage Soil Health Data}
\usage{
soilhealth_data(data, metadata = list(), normalize_indicators = TRUE)

soilhealth_dictionary()

soilhealth_metadata(x)

soilhealth_depth(x, top, bottom, unit = NULL, mode = c("exact", "contained", "overlap"))

soilhealth_method(x, indicator, method, laboratory = NULL, overwrite = FALSE)
}
\arguments{
\item{data}{A data frame in long format.}
\item{metadata}{Optional named provenance metadata.}
\item{normalize_indicators}{Match recognised aliases to canonical names.}
\item{x}{A data frame or an agriSoilHealth object, as applicable.}
\item{top, bottom}{Requested soil depth boundaries.}
\item{unit}{Optional length unit for the requested interval: \code{m}, \code{cm}, or \code{mm}.}
\item{mode}{Depth selection rule.}
\item{indicator}{Indicator name.}
\item{method}{Analytical method label.}
\item{laboratory}{Optional laboratory label.}
\item{overwrite}{Whether existing non-missing provenance values may be replaced.}
}
\value{
\code{soilhealth_data()} returns a \code{SoilHealthData} object.
\code{soilhealth_dictionary()} returns a data frame.
\code{soilhealth_metadata()} returns a list.
Depth and method helpers return the same broad data type supplied as input.
}
\description{
Create typed long-format data and preserve sampling, depth, and analytical
provenance needed for later soil health interpretation.
}
\details{
The required columns are \code{sample_id}, \code{indicator}, \code{value}, and
\code{unit}. Additional columns are preserved. When depth boundaries are present,
\code{depth_unit} is recommended and is required for unambiguous cross-study
interpretation. Optional \code{composite_id} and \code{subsample_id} preserve
sampling hierarchy. Depth selection never averages or extrapolates values to a
new interval.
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
\link{soilhealth_design}, \link{soilhealth_validate}, \link{soilhealth_units}
}
\examples{
d <- data.frame(sample_id = c("S1", "S2"), indicator = c("soc", "soc"),
  value = c(1.5, 18), unit = c("\%", "g kg-1"), depth_top = 0, depth_bottom = 10,
  depth_unit = "cm", composite_id = c("S1", "S2"))
x <- soilhealth_data(d)
soilhealth_dictionary()[1:6, ]
soilhealth_metadata(x)

x10 <- soilhealth_depth(x, 0, 10, unit = "cm")
nrow(x10@data)

p <- data.frame(sample_id = "S1", indicator = "ph", value = 6, unit = "pH")
soilhealth_method(p, "ph", "1:2.5 soil:water", laboratory = "Example laboratory")
}

