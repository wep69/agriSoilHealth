\name{soilhealth_report}
\alias{soilhealth_provenance}
\alias{soilhealth_as_tidy}
\alias{soilhealth_table}
\alias{soilhealth_plot}
\alias{soilhealth_report}
\alias{soilhealth_dashboard}
\alias{soilhealth_export}
\title{Reporting, Visualization, Provenance, and Interoperability}
\description{Extract interoperable tables and provenance, generate diagnostic plots, create auditable reports and static dashboards, and export package objects for downstream workflows.}
\usage{
soilhealth_provenance(x)

soilhealth_as_tidy(x, part = c("auto", "data", "summary", "scores", "selected",
  "index", "estimates", "diagnosis", "components", "drivers", "limitations",
  "uncertainty", "files"))

soilhealth_table(x, type = c("auto", "diagnosis", "components", "drivers",
  "limitations", "uncertainty", "provenance"))

soilhealth_plot(x, type = c("profile", "drivers", "limitations"), id = NULL,
  threshold = NULL, top_n = NULL, ...)

soilhealth_report(x, format = c("markdown", "html", "docx", "pdf"), file = NULL,
  title = "agriSoilHealth diagnostic report", overwrite = FALSE)

soilhealth_dashboard(x, file = NULL,
  title = "agriSoilHealth diagnostic dashboard", overwrite = FALSE)

soilhealth_export(x, path, format = c("csv_bundle", "rds"), overwrite = FALSE)
}
\arguments{
  \item{x}{An agriSoilHealth object. Report and dashboard functions require \code{SoilHealthDiagnosis}.}
  \item{part}{Object table to extract.}
  \item{type}{Table or diagnostic plot type.}
  \item{id}{Identifier displayed by diagnostic plots.}
  \item{threshold}{Optional classification threshold(s) on the score scale
    for \code{soilhealth_plot()}. Defaults to the thresholds stored in the
    diagnosis metadata; threshold lines are drawn only on the profile
    (score) scale.}
  \item{top_n}{For \code{soilhealth_plot()} with
    \code{type = "drivers"} or \code{"limitations"}, show only the
    \code{top_n} largest attributions (still in fixed component order) and
    announce the omitted count. Defaults to all drivers, or the limitations
    retained in the object.}
  \item{...}{Graphical overrides honoured for \code{main}, \code{xlab},
    and \code{col} in \code{soilhealth_plot()}; other \code{barplot()}
    arguments that would break the declared layout are ignored with a
    warning.}
  \item{format}{Output format. DOCX and PDF use optional \pkg{rmarkdown}.}
  \item{file}{Report or dashboard output file.}
  \item{title}{Output title.}
  \item{overwrite}{Whether existing output may be replaced.}
  \item{path}{Export directory for CSV bundle or file path for RDS.}
}
\value{Table and provenance functions return data frames;
\code{soilhealth_plot()} invisibly returns the plotted data, including
\code{plot_order}, \code{is_missing}, \code{value}, and the unit band
(\code{band_lower}, \code{band_upper}, \code{band_type}); report,
dashboard, and export functions return \code{SoilHealthReport}.}
\details{
\code{soilhealth_plot()} draws horizontal bar displays for one diagnosis
unit. Component order is fixed by first appearance in the diagnosis object
and is never sorted by value, so profiles stay comparable across units.
Missing scores are drawn as empty dotted slots labelled \code{"NA"}. When
the unit carries an aligned uncertainty band, the profile draws it as a
shaded range around the overall index: a
\code{scenario_lower}/\code{scenario_upper} range is labelled as a
weight-sensitivity range, not a sampling confidence interval. Driver and
limitation subtitles state the attained/limiting sums and their relation to
the overall index when the same weights define it, and the limitations
display announces how many components are omitted. Attributions are
descriptive diagnostics, not causal effects.

HTML reports and dashboards are static self-contained snapshots. They are
not reactive applications. Displayed numbers are rounded for reading
(scores/estimates to 3 decimals, probabilities to 3, Monte Carlo standard
errors to 4, p-values to 3 with \code{<0.001}); long tables declare how
many rows are shown and omitted rather than truncating silently, and
\code{scenario_*} columns are renamed and labelled as weight-sensitivity
ranges (\code{weight_sensitivity_*}), never as sampling confidence
intervals. When the aligned uncertainty carries usable estimates, reports
and dashboards also include the standard interpretation table (see
\code{\link{soilhealth_interpretation_table}}). Export bundles preserve
separate diagnostic tables rather than flattening all semantic layers into
one table, and the CSV export stays complete and unformatted with the
original column names.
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
\link{soilhealth_diagnose}, \link{soilhealth_interpretation}, \link{SoilHealthReport}
}
\examples{
s <- data.frame(
  sample_id = rep(c("A", "B"), each = 2),
  indicator = rep(c("soc", "respiration"), 2),
  score = c(0.8, 0.4, 0.6, 0.3)
)
d <- soilhealth_diagnose(s)
soilhealth_table(d)
soilhealth_provenance(d)
pdf(NULL)
soilhealth_plot(d, "profile", id = "A", threshold = 0.50)
soilhealth_plot(d, "limitations", id = "A", top_n = 1)
dev.off()


# Tidy extraction and file outputs go to a temporary directory.
soilhealth_as_tidy(d)
out <- file.path(tempdir(), "agriSoilHealth-example")
dir.create(out, showWarnings = FALSE)
soilhealth_report(d, format = "markdown",
  file = file.path(out, "report.md"), overwrite = TRUE)@files
soilhealth_dashboard(d, file = file.path(out, "dashboard.html"),
  overwrite = TRUE)@files
soilhealth_export(d, file.path(out, "bundle"), overwrite = TRUE)@files
}
