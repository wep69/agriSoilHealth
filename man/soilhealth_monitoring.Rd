\name{soilhealth_monitoring}
\alias{soilhealth_baseline}
\alias{soilhealth_change}
\alias{soilhealth_trajectory}
\alias{soilhealth_trend}
\alias{soilhealth_mdc}
\alias{soilhealth_change_classify}
\alias{soilhealth_monitor}
\title{Temporal monitoring and change detection for soil health}
\description{
Version 0.6.0 tools for explicit baselines, paired changes, unit-level
trajectories, design-aware linear time trends, descriptive monitoring summaries,
and minimum detectable mean change. Monitoring units and time columns must be
declared explicitly, and duplicate unit-by-time observations are rejected.
}
\usage{
soilhealth_baseline(x, value_col = NULL, unit_col, time_col,
  baseline_time = NULL, group = NULL, indicator = NULL,
  function_name = NULL, require_ok = TRUE,
  time_unit = c("native", "year", "occasion"), complete = TRUE)

soilhealth_change(x, value_col = NULL, unit_col, time_col,
  baseline_time = NULL, followup_time = NULL, group = NULL,
  indicator = NULL, function_name = NULL, require_ok = TRUE,
  time_unit = c("native", "year", "occasion"), complete = TRUE,
  scale = c("absolute", "relative", "percent"))

soilhealth_trajectory(x, value_col = NULL, unit_col, time_col,
  group = NULL, indicator = NULL, function_name = NULL,
  require_ok = TRUE, time_unit = c("native", "year", "occasion"),
  min_times = 3L)

soilhealth_trend(x, value_col = NULL, unit_col, time_col,
  group = NULL, block = NULL, indicator = NULL, function_name = NULL,
  require_ok = TRUE, time_unit = c("native", "year", "occasion"),
  method = c("auto", "mixed", "lm"),
  correlation = c("ar1", "compound_symmetry", "independent"),
  min_times = 3L, ...)

soilhealth_mdc(x, value_col = NULL, unit_col, time_col,
  baseline_time = NULL, followup_time = NULL, group = NULL,
  indicator = NULL, function_name = NULL, require_ok = TRUE,
  time_unit = c("native", "year", "occasion"), complete = TRUE,
  alpha = 0.05, power = 0.80,
  direction = c("two.sided", "increase", "decrease"))

soilhealth_change_classify(x,
  direction = c("higher_better", "lower_better", "neutral"))

soilhealth_monitor(x, value_col = NULL, unit_col, time_col,
  group = NULL, baseline_time = NULL, followup_time = NULL,
  indicator = NULL, function_name = NULL, require_ok = TRUE,
  time_unit = c("native", "year", "occasion"), complete = TRUE,
  conf = 0.95)
}
\arguments{
\item{x}{A package soil-health object or compatible data frame. For
\code{soilhealth_change_classify()}, a \code{SoilHealthMonitoring} object
returned by \code{soilhealth_mdc()}.}
\item{value_col}{Numeric response column. It is inferred for soil-health score,
function, and integrated-index objects.}
\item{unit_col}{Column identifying the monitoring unit. It must be declared
explicitly.}
\item{time_col}{Column identifying monitoring time.}
\item{baseline_time}{Optional exact common baseline time. If omitted, each
unit's earliest ordered observation is used.}
\item{followup_time}{Optional exact common follow-up time. If omitted, each
unit's latest ordered observation is used.}
\item{group}{Optional static grouping column or columns. A declared group may
not change within a monitoring unit.}
\item{indicator}{Optional indicator selected from long-format input.}
\item{function_name}{Optional soil function selected from function scores.}
\item{require_ok}{For score objects, retain only rows with valid scoring status.}
\item{time_unit}{Time interpretation. Numeric time uses its native units. Date
and POSIX time are expressed in days by default and in years when
\code{time_unit = "year"}. Ordered factors require \code{"occasion"}.}
\item{complete}{Require every unit to contain the requested common baseline or
follow-up time.}
\item{scale}{Change scale copied to the generic \code{change} column. Absolute,
relative, and percent changes are retained in all cases.}
\item{min_times}{Minimum distinct monitoring occasions required.}
\item{method}{Trend engine. \code{auto} uses a mixed model for repeated units
and an ordinary linear model for independent cross-sectional units.}
\item{correlation}{Residual correlation structure for a mixed longitudinal
trend.}
\item{block}{Optional static block column included as a fixed adjustment in the
trend formula.}
\item{alpha}{Type I error rate for detectable mean change.}
\item{power}{Target power for detectable mean change.}
\item{direction}{For \code{soilhealth_mdc()}, the alternative direction. For
\code{soilhealth_change_classify()}, the scientific direction of benefit.}
\item{conf}{Confidence level for descriptive time-specific mean intervals.}
\item{...}{Additional arguments passed to \code{nlme::lme()} for mixed trends.}
}
\value{
All functions return a \code{SoilHealthMonitoring} object. The object retains
monitoring observations, a compact estimate table, baseline and paired-change
tables when relevant, an optional fitted trend model, and provenance metadata.
}
\details{
\code{soilhealth_mdc()} estimates minimum detectable mean change for a paired
design using \code{stats::power.t.test()} and the observed standard deviation of
within-unit differences. It is a group-level planning and interpretation
quantity. It is not an individual sample measurement-error threshold.

A time-specific descriptive interval from \code{soilhealth_monitor()} does not
replace a repeated-measures treatment-by-time model. For randomized experiments,
causal interpretation must respect the experimental unit, randomization,
blocking, repeated-measures structure, and treatment-by-time interaction.
}
\examples{
d <- data.frame(
  plot = rep(paste0("P", 1:6), each = 4),
  treatment = rep(rep(c("Control", "Cover"), each = 3), each = 4),
  year = rep(2022:2025, 6),
  shi = c(
    .42,.43,.44,.45, .44,.45,.45,.46, .41,.42,.43,.44,
    .50,.54,.57,.60, .51,.55,.58,.62, .49,.53,.57,.61
  )
)

m <- soilhealth_monitor(d, value_col = "shi", unit_col = "plot",
  time_col = "year", group = "treatment")
m@estimates

ch <- soilhealth_change(d, value_col = "shi", unit_col = "plot",
  time_col = "year", group = "treatment", baseline_time = 2022,
  followup_time = 2025)
ch@changes

md <- soilhealth_mdc(d, value_col = "shi", unit_col = "plot",
  time_col = "year", group = "treatment", baseline_time = 2022,
  followup_time = 2025, power = 0.8)
md@estimates
}
