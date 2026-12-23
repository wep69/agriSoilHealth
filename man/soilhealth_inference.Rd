\name{soilhealth_model}
\alias{soilhealth_inference}
\alias{soilhealth_model}
\alias{soilhealth_mixed}
\alias{soilhealth_repeated}
\alias{soilhealth_splitplot}
\alias{soilhealth_anova}
\alias{soilhealth_compare}
\alias{soilhealth_contrast}
\alias{soilhealth_effect}
\alias{soilhealth_model_diagnostics}
\alias{soilhealth_multivariate}
\title{Design-Aware Experimental Inference for Soil Health Outcomes}
\usage{
soilhealth_model(x, design = NULL, response = NULL, indicator = NULL,
  function_name = NULL, fixed = NULL, sample_unit = NULL,
  interaction_time = TRUE, include_block = TRUE, include_site = FALSE,
  require_ok = TRUE, na_action = stats::na.exclude, ...)

soilhealth_mixed(x, design = NULL, response = NULL, indicator = NULL,
  function_name = NULL, fixed = NULL, random = NULL, sample_unit = NULL,
  method = c("REML", "ML"), correlation = NULL, weights = NULL,
  require_ok = TRUE, ...)

soilhealth_repeated(x, design = NULL, response = NULL, indicator = NULL,
  function_name = NULL, fixed = NULL, subject = NULL, time = NULL,
  correlation = c("ar1", "compound_symmetry", "independent"),
  method = c("REML", "ML"), time_as_factor = TRUE, require_ok = TRUE, ...)

soilhealth_splitplot(x, response = NULL, indicator = NULL,
  function_name = NULL, block, whole_plot, whole_treatment, subplot,
  subplot_treatment, fixed = NULL, method = c("REML", "ML"),
  require_ok = TRUE, ...)

soilhealth_anova(model, type = c("sequential", "marginal"),
  test = c("Pillai", "Wilks", "Hotelling-Lawley", "Roy"))

soilhealth_compare(model, specs, by = NULL, pairwise = TRUE,
  adjust = "tukey", data = NULL, ...)

soilhealth_contrast(model, specs, method, by = NULL, adjust = "none",
  data = NULL, ...)

soilhealth_effect(model, specs, method = "pairwise", sigma = NULL,
  edf = NULL, by = NULL, data = NULL, ...)

soilhealth_model_diagnostics(model)

soilhealth_multivariate(x, indicators = NULL, value_col = NULL,
  id_col = "sample_id", fixed, duplicate = c("error", "mean", "median"),
  require_ok = TRUE, ...)
}
\arguments{
\item{x}{Soil health measurements, scores, function scores, integrated indices, or a compatible data frame.}
\item{design}{Optional \code{SoilHealthDesign} object.}
\item{response}{Numeric response column. Defaults according to the input class.}
\item{indicator}{Optional single indicator to analyse.}
\item{function_name}{Optional single soil function to analyse.}
\item{fixed}{One-sided or two-sided fixed-effect formula.}
\item{sample_unit}{Column identifying the independent analysis unit.}
\item{interaction_time}{Include treatment-by-time interaction in an automatically constructed fixed formula.}
\item{include_block}{Include declared block as a fixed effect in an automatic linear model.}
\item{include_site}{Include declared site as a fixed effect in an automatic linear model.}
\item{require_ok}{For scored input, retain only rows with successful scores.}
\item{na_action}{Missing-value action for \code{stats::lm()}.}
\item{random}{Random-effects formula accepted by \code{nlme::lme()}.}
\item{method}{Model-estimation method or contrast method, according to the function.}
\item{correlation}{Within-unit correlation specification.}
\item{weights}{Optional \code{nlme} variance-function object.}
\item{subject}{Repeatedly measured experimental-unit column.}
\item{time}{Measurement-occasion column.}
\item{time_as_factor}{Treat time as a categorical fixed effect.}
\item{block}{Split-plot block column.}
\item{whole_plot}{Whole-plot identifier nested within block.}
\item{whole_treatment}{Whole-plot treatment factor.}
\item{subplot}{Subplot identifier.}
\item{subplot_treatment}{Subplot treatment factor.}
\item{model}{A \code{SoilHealthModel} object.}
\item{type}{Sequential or marginal term tests.}
\item{test}{Multivariate test statistic for MANOVA.}
\item{specs}{Factors or formula defining estimated marginal means.}
\item{by}{Optional conditioning factors.}
\item{pairwise}{Return pairwise comparisons in addition to estimated marginal means.}
\item{adjust}{Multiplicity adjustment passed to \code{emmeans}.}
\item{data}{Data used to reconstruct the \pkg{emmeans} reference grid in \code{soilhealth_compare()}, \code{soilhealth_contrast()}, and \code{soilhealth_effect()}. Defaults to the analysis data stored in the model object, which repeated-measures (\pkg{nlme}) fits require. Outputs carry an \code{interaction_note} when a model interaction term is significant, because marginal means average over the interacting factor. For a single \code{specs} factor, means carry \code{n_units} and pairwise contrasts/effects carry \code{n_units_a}/\code{n_units_b}: distinct experimental units per level in the analysis data (the repeated-measures subject when declared); rows are never counted as units.}
\item{sigma}{Residual scale used to standardize effects.}
\item{edf}{Effective residual degrees of freedom used in standardized effects.}
\item{indicators}{Indicators included in classical MANOVA.}
\item{value_col}{Numeric long-format response used to construct the MANOVA matrix.}
\item{id_col}{Identifier defining one multivariate observation.}
\item{duplicate}{Handling of duplicate identifier-indicator combinations before MANOVA.}
\item{...}{Additional engine-specific arguments.}
}
\value{
Model-fitting functions return a \code{SoilHealthModel}. Inferential summaries
return data frames or, for \code{soilhealth_compare()} and diagnostics, named
lists containing the requested estimates and audit information.
}
\description{
Fits experimental models to individual soil health indicators, scored
indicators, soil-function scores, or integrated indices while preserving the
declared experimental unit. The layer separates fixed-effect, mixed,
longitudinal, split-plot, and classical multivariate workflows rather than
silently treating them as interchangeable analyses.
}
\details{
\code{soilhealth_model()} rejects repeated observations of the declared
analysis unit. Longitudinal data should normally use
\code{soilhealth_repeated()}, which represents subject-level dependence
explicitly. For repeated data, \code{soilhealth_mixed()} also requires an
explicit random structure and will not fall back silently to a block-only random
intercept. \code{soilhealth_splitplot()} checks whole-plot treatment
consistency before fitting the nested random structure.

\code{soilhealth_compare()}, \code{soilhealth_contrast()}, and
\code{soilhealth_effect()} require the optional \pkg{emmeans} package.
Mixed, repeated, and split-plot models require the optional \pkg{nlme}
package. The package does not select models based only on p-values and does not
automatically label model assumptions as passed or failed.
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
\link{soilhealth_design}, \link{soilhealth_uncertainty}, \link{soilhealth_interpretation}
}
\examples{
d <- data.frame(plot = paste0("P", 1:12), block = rep(LETTERS[1:4], each = 3),
  treatment = rep(c("Control", "Cover", "Organic"), 4),
  indicator = "soc", value = c(12.1, 14.0, 15.2, 11.8, 13.7, 15.4,
  12.5, 14.2, 15.8, 12.0, 13.9, 15.5), unit = "g kg-1")
design <- soilhealth_design(d, treatment = "treatment", block = "block",
  plot = "plot", sample_unit = "plot")
m <- soilhealth_model(d, design = design, indicator = "soc")
soilhealth_anova(m)
soilhealth_model_diagnostics(m)

m2 <- soilhealth_model(d, response = "value", indicator = "soc",
  fixed = ~ treatment + block, sample_unit = "plot")
soilhealth_anova(m2, type = "marginal")

if (requireNamespace("emmeans", quietly = TRUE)) {
  soilhealth_compare(m, specs = "treatment")
  soilhealth_contrast(m, specs = "treatment", method = "trt.vs.ctrl")
  soilhealth_effect(m, specs = "treatment")
}

if (requireNamespace("nlme", quietly = TRUE)) {
  long <- expand.grid(plot = paste0("P", 1:12), time = 1:3)
  long$block <- rep(rep(LETTERS[1:4], each = 3), 3)
  long$treatment <- rep(rep(c("Control", "Cover", "Organic"), 4), 3)
  long$indicator <- "soc"
  long$unit <- "g kg-1"
  long$value <- 12 + as.numeric(factor(long$treatment)) + 0.4 * long$time +
    rep(seq(-0.3, 0.3, length.out = 12), 3) +
    0.04 * sin(seq_len(nrow(long)) * 1.3)
  dl <- soilhealth_design(long, treatment = "treatment", block = "block",
    plot = "plot", time = "time", sample_unit = "plot")
  soilhealth_repeated(long, design = dl, indicator = "soc",
    subject = "plot", time = "time")

  sp <- expand.grid(block = LETTERS[1:4], whole_plot = 1:2, subplot = 1:3)
  sp$whole_trt <- ifelse(sp$whole_plot == 1, "A", "B")
  sp$sub_trt <- c("S1", "S2", "S3")[sp$subplot]
  sp$indicator <- "soc"; sp$unit <- "g kg-1"
  sp$value <- 10 + as.numeric(factor(sp$whole_trt)) +
    0.4 * as.numeric(factor(sp$sub_trt)) + rep(c(-0.2, 0.2, -0.1, 0.1), each = 6) +
    0.03 * sin(seq_len(nrow(sp)) * 1.7)
  soilhealth_splitplot(sp, indicator = "soc", block = "block",
    whole_plot = "whole_plot", whole_treatment = "whole_trt",
    subplot = "subplot", subplot_treatment = "sub_trt")
}

mv <- data.frame(sample_id = rep(paste0("S", 1:12), each = 2),
  indicator = rep(c("soc", "aggregate_stability"), 12),
  value = c(rbind(seq(10, 15, length.out = 12) + 0.05 * sin(seq_len(12) * 1.1),
    seq(35, 60, length.out = 12) + 0.17 * cos(seq_len(12) * 0.8))),
  treatment = rep(rep(c("Control", "Cover", "Organic"), 4), each = 2),
  block = rep(rep(LETTERS[1:4], each = 3), each = 2))
mm <- soilhealth_multivariate(mv, id_col = "sample_id", fixed = ~ treatment + block)
soilhealth_anova(mm, test = "Pillai")
soilhealth_anova(mm, test = "Wilks")
soilhealth_anova(mm, test = "Roy")
}
