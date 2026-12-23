\name{soilhealth_interpretation}
\alias{soilhealth_interpretation}
\alias{soilhealth_plot_forest}
\alias{soilhealth_plot_profile}
\alias{soilhealth_plot_superiority}
\alias{soilhealth_plot_heatmap}
\alias{soilhealth_plot_trajectory}
\alias{soilhealth_interpretation_table}
\title{Interpretation Figures and Reading Tables for Estimates and Differences}
\description{
Draw forest, group-profile, bootstrap-superiority, heatmap, and trajectory
figures from supplied estimates, and build a standard interpretation table
with a declared reading rule against an analyst-supplied practical threshold
\code{delta}. These functions display and read supplied estimates; they do
not fit a new model and do not by themselves establish causality.
}
\usage{
soilhealth_plot_forest(x, delta = 0, main = "Estimates and intervals",
  xlab = "Estimate (response units)", ...)

soilhealth_plot_profile(x, main = "Component profile by group",
  xlab = NULL, ...)

soilhealth_plot_superiority(x, delta = NULL, main = "Bootstrap superiority",
  xlab = "Difference A - B (response units)", ...)

soilhealth_plot_heatmap(x, main = "Component scores by unit",
  show_values = NULL, ...)

soilhealth_plot_trajectory(x, main = "Monitoring trajectory", xlab = "Time",
  ylab = "Estimate (response units)", ...)

soilhealth_interpretation_table(x, delta = NULL)
}
\arguments{
  \item{x}{Supplied estimates, in the shape required by each function.
    \code{soilhealth_plot_forest()} and
    \code{soilhealth_interpretation_table()} accept a data frame of
    contrasts (columns \code{label}/\code{contrast},
    \code{estimate}/\code{observed_difference}, \code{lower}, \code{upper},
    optionally \code{n_units}), a \code{\link{soilhealth_superiority}}
    result, a \code{\link{soilhealth_compare}} result, bootstrap estimates,
    or a \code{SoilHealthUncertainty} object.
    \code{soilhealth_plot_profile()} accepts a data frame with \code{group}
    (or other grouping columns), \code{component}/\code{indicator},
    \code{estimate}/\code{observed}, \code{lower}, \code{upper}, and
    optionally \code{n_units}, or a \code{SoilHealthUncertainty} object
    whose estimates have that shape.
    \code{soilhealth_plot_superiority()} accepts a
    \code{\link{soilhealth_superiority}} data frame (one or more rows),
    optionally with a numeric \code{draws} attribute.
    \code{soilhealth_plot_heatmap()} accepts a \code{SoilHealthDiagnosis}
    object or a long data frame with id, component/indicator, and score
    columns. \code{soilhealth_plot_trajectory()} accepts a data frame with
    \code{time}, optional \code{group}, \code{estimate}, and optional
    \code{lower}/\code{upper}/\code{n_units}/
    \code{minimum_detectable_mean_change}, or a
    \code{SoilHealthMonitoring} object.}
  \item{delta}{Practical-difference threshold in response units; the ROPE
    band is \code{[-delta, delta]}. For
    \code{soilhealth_plot_forest()}, \code{delta = 0} draws no band. For
    \code{soilhealth_plot_superiority()} and
    \code{soilhealth_interpretation_table()}, \code{delta = NULL} uses the
    \code{delta} column of a superiority table when it is unique, and
    otherwise \code{delta = 0} (declared in the \code{delta_source}
    attribute of the interpretation table). \code{delta} is declared by the
    analyst; it is never a package default agronomic threshold.}
  \item{main}{Plot title.}
  \item{xlab}{X-axis label; include the response unit when known. For
    \code{soilhealth_plot_profile()}, \code{xlab = NULL} labels the axis as
    the score scale 0-1 when every estimate and interval lies in
    \code{[0, 1]}, and as response units otherwise.}
  \item{ylab}{Y-axis label for \code{soilhealth_plot_trajectory()};
    include the response unit when known.}
  \item{show_values}{For \code{soilhealth_plot_heatmap()}: show the
    numeric score inside each cell. The default \code{NULL} is adaptive:
    values are shown only when the row height on the current device fits
    them legibly (about 0.12 inches per row or more), and the subtitle
    declares when they are omitted and what device height would fit them.
    \code{TRUE}/\code{FALSE} force the choice; forced values still
    shrink to their cells.}
  \item{...}{Currently unused; reserved for graphical parameters.}
}
\value{
The plotting functions return the plotted data invisibly:
\code{soilhealth_plot_forest()} includes \code{reading} and
\code{plot_order}; \code{soilhealth_plot_profile()} includes
\code{plot_order}, \code{colour}, and \code{symbol};
\code{soilhealth_plot_superiority()} declares what was drawn in the
\code{display} column (the bin table for the histogram display, one row per
comparison for the estimate display); \code{soilhealth_plot_heatmap()}
returns the plotted long data including \code{is_missing},
\code{row_order}, and \code{col_order}, with \code{cell_values_shown},
\code{subtitle}, \code{suggested_height_in}, \code{row_label_cex}, and
\code{cell_value_cex} attributes;
\code{soilhealth_plot_trajectory()} returns the plotted trajectory data.

\code{soilhealth_interpretation_table()} returns a data frame with
\code{label}, \code{estimate}, \code{lower}, \code{upper}, \code{delta},
\code{probability}, \code{probability_mc_se}, \code{n_units},
\code{status}, \code{reading}, and \code{interpretation} (plus
\code{n_units_a}/\code{n_units_b} when supplied), with \code{delta_source}
and \code{kind} attributes.
}
\details{
The declared reading rule compares the whole interval with the practical
threshold \code{delta}: \code{exceeds_delta} when the whole interval lies
above \code{delta}, \code{below_minus_delta} when it lies below
\code{-delta}, \code{within_delta} when it lies inside
\code{[-delta, delta]}, and \code{inconclusive} otherwise (including when
no interval was supplied). Colour and symbol both encode the reading in
the forest and superiority figures, and the shaded band is the
analyst-declared ROPE \eqn{\pm delta}.

Bootstrap probabilities are reported only when the supplied table contains
the probability for exactly the requested \code{delta}; they are never
recomputed from a mismatched \code{delta}. They are bootstrap frequencies
over resampled experimental units, reported with their Monte Carlo
standard errors, and are not posterior probabilities. When a numeric
\code{draws} attribute (or a list column \code{draws}) of bootstrap
differences is supplied for a single comparison,
\code{soilhealth_plot_superiority()} draws a histogram of the draws with
zero and \code{delta} lines instead of the estimate-and-interval display.

Row labels in the forest/superiority figures and the interpretation
table carry the number of experimental units per group
(\code{n_units_a}/\code{n_units_b}) when the supplied table contains it;
\code{soilhealth_superiority()} and \code{soilhealth_compare()} now
supply those counts. The ROPE label sits inside the panel, clear of the
top border. A Monte Carlo standard error for a probability of exactly 0
or 1 is shown as the \code{1/B} upper bound it is, not as an estimated
standard error. Constant components in the profile figure are annotated
\code{"constant, no interval"}, and a point on its interval edge
(truncation to the \code{[0, 1]} score support or strong asymmetry) is
declared in the subtitle. Trajectory figures use the full 0-1 axis for
scores and tick only at the observed occasions; a zoomed axis for other
responses is declared in the subtitle. Heatmap row labels and cell text
shrink adaptively to the device, cell text colour follows cell
luminance for maximum contrast, and component labels wrap at
underscores instead of compressing the matrix.

Component and unit order is fixed by first appearance in the supplied
object and is never re-sorted by value, so profiles stay comparable across
groups and units. Missing values are drawn explicitly (an empty slot or a
grey heatmap cell labelled \code{"NA"}), never as a silent gap or a zero.
Figures use base graphics only, the colourblind-safe Okabe-Ito palette
(an approximated cividis scale for the heatmap), and symbol/line-type
redundancy so colour is never the only encoding. Subtitles name the
interval type, the sample size when known, and the non-causal reading,
and \code{par()} is restored on exit.

For \code{soilhealth_plot_trajectory()}, monitor results use their
time-summary estimates; other \code{SoilHealthMonitoring} methods
aggregate the retained observations to descriptive group-by-time means
(declared in the subtitle), and MDC results error clearly because a
detectable-change summary is not a trajectory. A supplied
\code{minimum_detectable_mean_change} is annotated and drawn as
\eqn{\pm MDC} reference lines only on a change scale where that position
is meaningful.

Interpretation text is generated from the numbers in the table and is
explicitly non-causal: the reading is associational or model-based unless
the experimental design and model support a causal estimand. A
weight-sensitivity (\code{scenario_*}) range is not a sampling confidence
interval and must not be read as one.
}
\references{
OECD and Joint Research Centre (2008). \emph{Handbook on Constructing
Composite Indicators: Methodology and User Guide}. OECD Publishing.

Method notes and the full reference list ship with the package in
\file{inst/REFERENCE_NOTES.md} (\code{system.file("REFERENCE_NOTES.md",
package = "agriSoilHealth")}).
}
\seealso{
\link{soilhealth_uncertainty}, \link{soilhealth_bayesian}, \link{soilhealth_diagnose}, \link{soilhealth_report}
}
\examples{
contrasts <- data.frame(
  label = c("Cover - Conventional", "Organic - Conventional"),
  estimate = c(0.18, 0.31), lower = c(0.04, 0.12), upper = c(0.32, 0.50),
  n_units = c(12, 12), interval_type = "studentized"
)
soilhealth_interpretation_table(contrasts, delta = 0.10)

pdf(NULL)
soilhealth_plot_forest(contrasts, delta = 0.10,
                       xlab = "Index difference (score units)")

profile <- data.frame(
  group = rep(c("Conventional", "Cover"), each = 3),
  component = rep(c("soc", "respiration", "ph"), 2),
  observed = c(0.45, 0.40, 0.70, 0.62, 0.55, 0.72),
  lower = c(0.36, 0.30, 0.62, 0.53, 0.45, 0.65),
  upper = c(0.54, 0.50, 0.78, 0.71, 0.65, 0.79),
  n_units = 6, interval_type = "studentized"
)
soilhealth_plot_profile(profile)

sup <- data.frame(
  group_a = c("Cover", "Organic"), group_b = "Conventional",
  observed_difference = c(0.18, 0.31), lower = c(0.04, 0.12),
  upper = c(0.32, 0.50), interval_type = "studentized", delta = 0.10,
  probability_a_better = c(0.995, 1.000),
  probability_a_better_mc_se = c(0.0022, 0.0010),
  probability_a_better_by_delta = c(0.90, 0.99),
  probability_a_better_by_delta_mc_se = c(0.0095, 0.0031)
)
soilhealth_plot_superiority(sup, xlab = "Index difference (score units)")
soilhealth_interpretation_table(sup)

heat <- data.frame(
  sample_id = rep(c("M01", "M02"), each = 3),
  component = rep(c("soc", "respiration", "ph"), 2),
  score = c(0.82, 0.48, 0.72, 0.67, NA, 0.69)
)
soilhealth_plot_heatmap(heat)

traj <- data.frame(
  time = rep(c(2024, 2025, 2026), 2),
  group = rep(c("Conventional", "Cover"), each = 3),
  estimate = c(0.45, 0.47, 0.48, 0.50, 0.58, 0.64),
  lower = c(0.40, 0.42, 0.43, 0.45, 0.53, 0.59),
  upper = c(0.50, 0.52, 0.53, 0.55, 0.63, 0.69),
  n_units = 6
)
soilhealth_plot_trajectory(traj, ylab = "Soil-health index (score units)")
dev.off()
}
