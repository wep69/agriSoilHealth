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

soilhealth_plot(x, type = c("profile", "drivers", "limitations"), id = NULL, ...)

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
  \item{...}{Additional arguments passed to base \code{barplot()}.}
  \item{format}{Output format. DOCX and PDF use optional \pkg{rmarkdown}.}
  \item{file}{Report or dashboard output file.}
  \item{title}{Output title.}
  \item{overwrite}{Whether existing output may be replaced.}
  \item{path}{Export directory for CSV bundle or file path for RDS.}
}
\value{Table and provenance functions return data frames; \code{soilhealth_plot()} invisibly returns plotted data; report, dashboard, and export functions return \code{SoilHealthReport}.}
\details{HTML reports and dashboards are static self-contained snapshots. They are not reactive applications. Export bundles preserve separate diagnostic tables rather than flattening all semantic layers into one table.}
\examples{
s <- data.frame(
  sample_id = rep(c("A", "B"), each = 2),
  indicator = rep(c("soc", "respiration"), 2),
  score = c(0.8, 0.4, 0.6, 0.3)
)
d <- soilhealth_diagnose(s)
soilhealth_table(d)
soilhealth_provenance(d)
}
