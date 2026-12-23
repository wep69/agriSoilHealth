\name{soilhealth_units}
\alias{soilhealth_units}
\alias{soilhealth_convert}
\alias{soilhealth_harmonize}
\title{Dimension-Safe Unit Conversion and Harmonisation}
\usage{
soilhealth_units()

soilhealth_convert(value, from, to, dimension = NULL)

soilhealth_harmonize(x, target_units = NULL,
  on_error = c("warn", "keep", "stop"))
}
\arguments{
\item{value}{Numeric values to convert.}
\item{from, to}{Source and target unit labels.}
\item{dimension}{Optional physical dimension used to resolve ambiguity.}
\item{x}{A data frame or \code{SoilHealthData} object.}
\item{target_units}{Optional named character vector of indicator-specific target units.}
\item{on_error}{Behavior for incompatible or unsupported conversions.}
}
\value{
\code{soilhealth_units()} returns the unit registry.
\code{soilhealth_convert()} returns numeric values.
\code{soilhealth_harmonize()} returns the same broad data type supplied as input.
}
\description{
Converts only units with compatible physical dimensions and uses registered
indicator metadata to harmonise long-format soil measurements.
}
\details{
These functions do not convert between analytical methods. Matching dimensions
are necessary for unit conversion but do not establish laboratory-method equivalence.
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
\link{soilhealth_data}, \link{soilhealth_indicators}
}
\examples{
soilhealth_convert(1.3, "g/cm3", "Mg m-3")
soilhealth_convert(1.5, "\%", "g kg-1", dimension = "mass_fraction")
soilhealth_convert(10, "cmolc/kg", "mmolc kg-1")

x <- data.frame(sample_id = c("A", "B"), indicator = "soc",
  value = c(1.5, 18), unit = c("\%", "g kg-1"))
soilhealth_harmonize(x)

head(soilhealth_units())
}
