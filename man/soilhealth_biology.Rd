\name{soilhealth_biology}
\alias{soilhealth_biology}
\alias{soilhealth_respiration}
\alias{soilhealth_microbial_biomass}
\alias{soilhealth_enzymes}
\alias{soilhealth_plfa}
\alias{soilhealth_diversity}
\alias{soilhealth_microbiome}
\alias{soilhealth_biofunction}
\title{Biological and microbiological soil health analysis}
\description{
Tools for auditable biological and microbiological indicators,
including incubation respiration, fumigation-extraction biomass, extracellular
enzyme activities, explicitly mapped PLFA profiles, descriptive alpha diversity,
processed microbiome abundance tables, and aggregation of pre-scored indicators
into biological functions.
}
\usage{
soilhealth_biology(x, id_col = NULL, indicator_col = "indicator",
  value_col = "value", unit_col = "unit", method_col = "method",
  replicate_col = NULL, strict_registry = FALSE)

soilhealth_respiration(x, id_col = NULL, co2_col, soil_mass_col, duration_col,
  co2_basis = c("CO2-C", "CO2"), co2_unit = c("mg", "ug", "g"),
  soil_mass_unit = c("g", "kg"), duration_unit = c("h", "d"),
  biomass_c_col = NULL)

soilhealth_microbial_biomass(x, id_col = NULL, fumigated_col,
  nonfumigated_col, k, element = c("C", "N"),
  concentration_unit = NULL, negative = c("error", "na", "keep"))

soilhealth_enzymes(x, id_col = NULL, enzyme_col = "enzyme",
  activity_col = "activity", unit_col = NULL, unit = NULL,
  method_col = NULL, method = NULL, mapping = NULL, aggregate_process = FALSE)

soilhealth_plfa(x, id_col = NULL, marker_col = "marker",
  abundance_col = "abundance", marker_map, unit_col = NULL,
  unit = NULL, unmapped = c("error", "keep"))

soilhealth_diversity(x, id_col = NULL, taxon_col = "taxon",
  abundance_col = "abundance",
  measures = c("richness", "shannon", "simpson", "inverse_simpson", "pielou"),
  log_base = exp(1))

soilhealth_microbiome(x, id_col = NULL, taxon_col = "taxon",
  abundance_col = "abundance", transform = c("relative", "none"),
  distance = c("bray_curtis", "jaccard", "none"))

soilhealth_biofunction(x, id_col = NULL, indicator_col = "indicator",
  score_col = "score", mapping = NULL)
}
\arguments{
\item{x}{A compatible data frame or supported soil-health object. Microbiome
and PLFA inputs are expected to be already processed laboratory outputs.}
\item{id_col}{Column identifying the biological sample or analysis unit.}
\item{indicator_col}{Indicator-name column.}
\item{value_col}{Numeric indicator-value column.}
\item{unit_col}{Optional measurement-unit column.}
\item{method_col}{Optional analytical-method column.}
\item{method}{Optional scalar analytical-method label when no method column is used.}
\item{replicate_col}{Optional explicit technical-replicate identifier.}
\item{strict_registry}{Require every indicator to be registered by the package.}
\item{co2_col}{Cumulative carbon dioxide or carbon dioxide carbon column.}
\item{soil_mass_col}{Dry soil mass column.}
\item{duration_col}{Incubation-duration column.}
\item{co2_basis}{Whether cumulative gas is expressed as CO2-C or molecular CO2.}
\item{co2_unit}{Mass unit of cumulative carbon dioxide.}
\item{soil_mass_unit}{Dry soil mass unit.}
\item{duration_unit}{Incubation-duration unit.}
\item{biomass_c_col}{Optional microbial biomass C column in mg C kg-1 for qCO2.}
\item{fumigated_col}{Fumigated extract concentration column.}
\item{nonfumigated_col}{Non-fumigated extract concentration column.}
\item{k}{Explicit fumigation-extraction coefficient in (0, 1]. No universal
value is supplied automatically.}
\item{element}{Carbon or nitrogen microbial biomass.}
\item{concentration_unit}{Unit retained for microbial biomass. If \code{NULL},
defaults to mg C kg-1 or mg N kg-1 according to \code{element}.}
\item{negative}{Policy for a negative fumigation flush.}
\item{enzyme_col}{Enzyme-name column.}
\item{activity_col}{Extracellular-enzyme activity column.}
\item{unit}{Explicit scalar unit when no unit column is used.}
\item{mapping}{For enzymes, a data frame with \code{enzyme} and \code{process}.
For biological functions, a data frame with \code{indicator},
\code{biofunction}, and optional \code{weight}.}
\item{aggregate_process}{Sum enzyme activities within a process only when unit
and method compatibility has been established.}
\item{marker_col}{PLFA-marker column.}
\item{abundance_col}{Non-negative processed abundance column.}
\item{marker_map}{User-supplied data frame with one \code{marker} to one
\code{group} assignment.}
\item{unmapped}{Whether an unmapped PLFA marker is an error or retained as
\code{"unmapped"}.}
\item{taxon_col}{Processed microbial feature, taxon, OTU, or ASV column.}
\item{measures}{Alpha-diversity metrics to retain.}
\item{log_base}{Logarithm base used for Shannon and Pielou metrics.}
\item{transform}{Optional total-sum scaling to relative abundance.}
\item{distance}{Optional descriptive Bray-Curtis or Jaccard dissimilarity.}
\item{score_col}{Indicator score column in [0, 1].}
}
\value{
A \code{SoilHealthBiology} object containing the original data, compact derived
estimates, method-specific components, a unit label, and provenance metadata.
}
\details{
The version 0.8.0 layer intentionally does not perform raw 16S or ITS sequence
processing, denoising, ASV or OTU calling, taxonomic assignment, automatic
rarefaction, differential-abundance inference, or universal PLFA biomarker
assignment.

\code{soilhealth_microbial_biomass()} requires an explicit extraction
coefficient because fumigation-extraction calibration depends on the analytical
protocol and context. \code{soilhealth_plfa()} requires a user-supplied marker
map because individual PLFA markers are not treated as universally specific to
one microbial group.

\code{soilhealth_diversity()} returns descriptive metrics for observed,
processed abundances. It does not correct for unobserved taxa or unequal
sampling depth. \code{soilhealth_biofunction()} aggregates only already scored
indicators, never raw enzyme activities, PLFA abundances, or sequence counts.
}
\references{
Vance, E. D., Brookes, P. C. and Jenkinson, D. S. (1987). An extraction
method for measuring soil microbial biomass C. \emph{Soil Biology and
Biochemistry}, 19(6), 703--707. \doi{10.1016/0038-0717(87)90052-6}.

Brookes, P. C., Landman, A., Pruden, G. and Jenkinson, D. S. (1985).
Chloroform fumigation and the release of soil nitrogen. \emph{Soil
Biology and Biochemistry}, 17(6), 837--842.
\doi{10.1016/0038-0717(85)90144-0}.

Frostegard, A., Tunlid, A. and Baath, E. (2011). Use and misuse of PLFA
measurements in soils. \emph{Soil Biology and Biochemistry}, 43(8),
1621--1625. \doi{10.1016/j.soilbio.2010.11.021}.

Taggart, M. G. et al. (2025). Fitting soil extracellular enzyme activity
into the complex network of abiotic and biotic soil properties often
associated with soil health. \emph{Frontiers in Microbiology}, 16,
1638267. \doi{10.3389/fmicb.2025.1638267}.

Peterson, C. B., Saha, S. and Do, K.-A. (2024). Analysis of microbiome
data. \emph{Annual Review of Statistics and Its Application}, 11,
483--504. \doi{10.1146/annurev-statistics-040522-120734}.

Shannon, C. E. (1948). A mathematical theory of communication.
\emph{Bell System Technical Journal}, 27(3), 379--423.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_indicators}, \link{soilhealth_functions}, \link{soilhealth_diagnose}
}
\examples{
# soilhealth_biology(): three uses
bio_long <- data.frame(sample_id = c("S1", "S1", "S2", "S2"),
  indicator = rep(c("respiration", "microbial_biomass_c"), 2),
  value = c(120, 320, 145, 360),
  unit = rep(c("mg CO2-C kg-1 d-1", "mg kg-1"), 2), method = "declared")
soilhealth_biology(bio_long)
soilhealth_biology(bio_long, id_col = "sample_id", strict_registry = TRUE)
bio_rep <- transform(bio_long, replicate = rep(1:2, each = 2))
soilhealth_biology(bio_rep, replicate_col = "replicate")

# soilhealth_respiration(): three unit/basis specifications
inc <- data.frame(sample_id = c("S1", "S2"), co2 = c(12, 15),
  mass = c(50, 50), hours = c(24, 24), mbc = c(300, 340))
soilhealth_respiration(inc, co2_col = "co2", soil_mass_col = "mass",
  duration_col = "hours")
soilhealth_respiration(inc, co2_col = "co2", soil_mass_col = "mass",
  duration_col = "hours", biomass_c_col = "mbc")
soilhealth_respiration(transform(inc, co2 = co2 * 44/12), co2_col = "co2",
  soil_mass_col = "mass", duration_col = "hours", co2_basis = "CO2")

# soilhealth_microbial_biomass(): three explicit coefficient/policy uses
fe <- data.frame(sample_id = c("S1", "S2"), fum = c(190, 220), unf = c(60, 70))
soilhealth_microbial_biomass(fe, fumigated_col = "fum", nonfumigated_col = "unf",
  k = 0.45, element = "C")
soilhealth_microbial_biomass(fe, fumigated_col = "fum", nonfumigated_col = "unf",
  k = 0.54, element = "N")
soilhealth_microbial_biomass(transform(fe, fum = c(55, 220)), fumigated_col = "fum",
  nonfumigated_col = "unf", k = 0.45, negative = "na")

# soilhealth_enzymes(): three mapping/aggregation uses
enz <- data.frame(sample_id = rep(c("S1", "S2"), each = 4),
  enzyme = rep(c("beta_glucosidase", "nag", "phosphatase", "arylsulfatase"), 2),
  activity = c(.9,.5,1.2,.3, 1.1,.6,1.4,.4))
soilhealth_enzymes(enz, unit = "umol pNP g-1 h-1")
soilhealth_enzymes(enz, unit = "umol pNP g-1 h-1", method = "synthetic_assay",
  aggregate_process = TRUE)
custom_map <- data.frame(enzyme = "beta_glucosidase", process = "C_cycle")
soilhealth_enzymes(subset(enz, enzyme == "beta_glucosidase"), unit = "umol pNP g-1 h-1",
  mapping = custom_map)

# soilhealth_plfa(): three explicit marker-map uses
pl <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
  marker = rep(c("M1", "M2", "M3"), 2), abundance = c(2,1,.5, 3,1.2,.8))
pm <- data.frame(marker = c("M1", "M2", "M3"), group = c("bacteria", "fungi", "other"))
soilhealth_plfa(pl, marker_map = pm, unit = "nmol g-1")
soilhealth_plfa(subset(pl, marker != "M3"), marker_map = pm, unit = "nmol g-1")
soilhealth_plfa(transform(pl, marker = ifelse(marker == "M3", "UNKNOWN", marker)),
  marker_map = pm, unit = "nmol g-1", unmapped = "keep")

# soilhealth_diversity(): three descriptive specifications
ab <- data.frame(sample_id = rep(c("S1", "S2"), each = 4),
  taxon = rep(paste0("T", 1:4), 2), abundance = c(10,4,2,1, 5,5,5,5))
soilhealth_diversity(ab)
soilhealth_diversity(ab, measures = c("richness", "shannon"))
soilhealth_diversity(ab, measures = c("shannon", "pielou"), log_base = 2)

# soilhealth_microbiome(): three processed-table summaries
soilhealth_microbiome(ab)
soilhealth_microbiome(ab, transform = "none", distance = "none")
soilhealth_microbiome(ab, transform = "relative", distance = "jaccard")

# soilhealth_biofunction(): three score mappings
sc <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
  indicator = rep(c("respiration", "microbial_biomass_c", "beta_glucosidase"), 2),
  score = c(.5,.6,.7,.7,.8,.9))
soilhealth_biofunction(sc)
soilhealth_biofunction(sc, id_col = "sample_id")
bm <- data.frame(indicator = c("respiration", "microbial_biomass_c"),
  biofunction = c("activity", "biomass"), weight = c(1, 2))
soilhealth_biofunction(subset(sc, indicator != "beta_glucosidase"), mapping = bm)
}
