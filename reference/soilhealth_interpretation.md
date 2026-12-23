# Interpretation Figures and Reading Tables for Estimates and Differences

Draw forest, group-profile, bootstrap-superiority, heatmap, and
trajectory figures from supplied estimates, and build a standard
interpretation table with a declared reading rule against an
analyst-supplied practical threshold `delta`. These functions display
and read supplied estimates; they do not fit a new model and do not by
themselves establish causality.

## Usage

``` r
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
```

## Arguments

- x:

  Supplied estimates, in the shape required by each function.
  `soilhealth_plot_forest()` and `soilhealth_interpretation_table()`
  accept a data frame of contrasts (columns `label`/`contrast`,
  `estimate`/`observed_difference`, `lower`, `upper`, optionally
  `n_units`), a
  [`soilhealth_superiority`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  result, a
  [`soilhealth_compare`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
  result, bootstrap estimates, or a `SoilHealthUncertainty` object.
  `soilhealth_plot_profile()` accepts a data frame with `group` (or
  other grouping columns), `component`/`indicator`,
  `estimate`/`observed`, `lower`, `upper`, and optionally `n_units`, or
  a `SoilHealthUncertainty` object whose estimates have that shape.
  `soilhealth_plot_superiority()` accepts a
  [`soilhealth_superiority`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
  data frame (one or more rows), optionally with a numeric `draws`
  attribute. `soilhealth_plot_heatmap()` accepts a `SoilHealthDiagnosis`
  object or a long data frame with id, component/indicator, and score
  columns. `soilhealth_plot_trajectory()` accepts a data frame with
  `time`, optional `group`, `estimate`, and optional
  `lower`/`upper`/`n_units`/ `minimum_detectable_mean_change`, or a
  `SoilHealthMonitoring` object.

- delta:

  Practical-difference threshold in response units; the ROPE band is
  `[-delta, delta]`. For `soilhealth_plot_forest()`, `delta = 0` draws
  no band. For `soilhealth_plot_superiority()` and
  `soilhealth_interpretation_table()`, `delta = NULL` uses the `delta`
  column of a superiority table when it is unique, and otherwise
  `delta = 0` (declared in the `delta_source` attribute of the
  interpretation table). `delta` is declared by the analyst; it is never
  a package default agronomic threshold.

- main:

  Plot title.

- xlab:

  X-axis label; include the response unit when known. For
  `soilhealth_plot_profile()`, `xlab = NULL` labels the axis as the
  score scale 0-1 when every estimate and interval lies in `[0, 1]`, and
  as response units otherwise.

- ylab:

  Y-axis label for `soilhealth_plot_trajectory()`; include the response
  unit when known.

- show_values:

  For `soilhealth_plot_heatmap()`: show the numeric score inside each
  cell. The default `NULL` is adaptive: values are shown only when the
  row height on the current device fits them legibly (about 0.12 inches
  per row or more), and the subtitle declares when they are omitted and
  what device height would fit them. `TRUE`/`FALSE` force the choice;
  forced values still shrink to their cells.

- ...:

  Currently unused; reserved for graphical parameters.

## Value

The plotting functions return the plotted data invisibly:
`soilhealth_plot_forest()` includes `reading` and `plot_order`;
`soilhealth_plot_profile()` includes `plot_order`, `colour`, and
`symbol`; `soilhealth_plot_superiority()` declares what was drawn in the
`display` column (the bin table for the histogram display, one row per
comparison for the estimate display); `soilhealth_plot_heatmap()`
returns the plotted long data including `is_missing`, `row_order`, and
`col_order`, with `cell_values_shown`, `subtitle`,
`suggested_height_in`, `row_label_cex`, and `cell_value_cex` attributes;
`soilhealth_plot_trajectory()` returns the plotted trajectory data.

`soilhealth_interpretation_table()` returns a data frame with `label`,
`estimate`, `lower`, `upper`, `delta`, `probability`,
`probability_mc_se`, `n_units`, `status`, `reading`, and
`interpretation` (plus `n_units_a`/`n_units_b` when supplied), with
`delta_source` and `kind` attributes.

## Details

The declared reading rule compares the whole interval with the practical
threshold `delta`: `exceeds_delta` when the whole interval lies above
`delta`, `below_minus_delta` when it lies below `-delta`, `within_delta`
when it lies inside `[-delta, delta]`, and `inconclusive` otherwise
(including when no interval was supplied). Colour and symbol both encode
the reading in the forest and superiority figures, and the shaded band
is the analyst-declared ROPE \\\pm delta\\.

Bootstrap probabilities are reported only when the supplied table
contains the probability for exactly the requested `delta`; they are
never recomputed from a mismatched `delta`. They are bootstrap
frequencies over resampled experimental units, reported with their Monte
Carlo standard errors, and are not posterior probabilities. When a
numeric `draws` attribute (or a list column `draws`) of bootstrap
differences is supplied for a single comparison,
`soilhealth_plot_superiority()` draws a histogram of the draws with zero
and `delta` lines instead of the estimate-and-interval display.

Row labels in the forest/superiority figures and the interpretation
table carry the number of experimental units per group
(`n_units_a`/`n_units_b`) when the supplied table contains it;
[`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
and
[`soilhealth_compare()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
now supply those counts. The ROPE label sits inside the panel, clear of
the top border. A Monte Carlo standard error for a probability of
exactly 0 or 1 is shown as the `1/B` upper bound it is, not as an
estimated standard error. Constant components in the profile figure are
annotated `"constant, no interval"`, and a point on its interval edge
(truncation to the `[0, 1]` score support or strong asymmetry) is
declared in the subtitle. Trajectory figures use the full 0-1 axis for
scores and tick only at the observed occasions; a zoomed axis for other
responses is declared in the subtitle. Heatmap row labels and cell text
shrink adaptively to the device, cell text colour follows cell luminance
for maximum contrast, and component labels wrap at underscores instead
of compressing the matrix.

Component and unit order is fixed by first appearance in the supplied
object and is never re-sorted by value, so profiles stay comparable
across groups and units. Missing values are drawn explicitly (an empty
slot or a grey heatmap cell labelled `"NA"`), never as a silent gap or a
zero. Figures use base graphics only, the colourblind-safe Okabe-Ito
palette (an approximated cividis scale for the heatmap), and
symbol/line-type redundancy so colour is never the only encoding.
Subtitles name the interval type, the sample size when known, and the
non-causal reading, and [`par()`](https://rdrr.io/r/graphics/par.html)
is restored on exit.

For `soilhealth_plot_trajectory()`, monitor results use their
time-summary estimates; other `SoilHealthMonitoring` methods aggregate
the retained observations to descriptive group-by-time means (declared
in the subtitle), and MDC results error clearly because a
detectable-change summary is not a trajectory. A supplied
`minimum_detectable_mean_change` is annotated and drawn as \\\pm MDC\\
reference lines only on a change scale where that position is
meaningful.

Interpretation text is generated from the numbers in the table and is
explicitly non-causal: the reading is associational or model-based
unless the experimental design and model support a causal estimand. A
weight-sensitivity (`scenario_*`) range is not a sampling confidence
interval and must not be read as one.

## References

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_uncertainty](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md),
[soilhealth_bayesian](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md),
[soilhealth_diagnose](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md),
[soilhealth_report](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)

## Examples

``` r
contrasts <- data.frame(
  label = c("Cover - Conventional", "Organic - Conventional"),
  estimate = c(0.18, 0.31), lower = c(0.04, 0.12), upper = c(0.32, 0.50),
  n_units = c(12, 12), interval_type = "studentized"
)
soilhealth_interpretation_table(contrasts, delta = 0.10)
#>                    label estimate lower upper delta probability
#> 1   Cover - Conventional     0.18  0.04  0.32   0.1          NA
#> 2 Organic - Conventional     0.31  0.12  0.50   0.1          NA
#>   probability_mc_se probability_type pd prob_rope     kind n_units status
#> 1                NA             <NA> NA        NA estimate      12     ok
#> 2                NA             <NA> NA        NA estimate      12     ok
#>         reading
#> 1  inconclusive
#> 2 exceeds_delta
#>                                                                                                                                                                                                                                     interpretation
#> 1 Estimate 0.180, interval [0.040, 0.320]; the interval crosses the delta = 0.100 boundary, so the reading against the practical threshold is inconclusive. Based on n = 12 units. Descriptive/model-based reading, not by itself causal evidence.
#> 2         Estimate 0.310, interval [0.120, 0.500]; the whole interval lies above delta = 0.100, so the difference exceeds the declared practical threshold. Based on n = 12 units. Descriptive/model-based reading, not by itself causal evidence.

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
#>                    label estimate lower upper delta probability
#> 1   Cover - Conventional     0.18  0.04  0.32   0.1        0.90
#> 2 Organic - Conventional     0.31  0.12  0.50   0.1        0.99
#>   probability_mc_se probability_type pd prob_rope       kind n_units status
#> 1            0.0095             <NA> NA        NA difference      NA     ok
#> 2            0.0031             <NA> NA        NA difference      NA     ok
#>         reading
#> 1  inconclusive
#> 2 exceeds_delta
#>                                                                                                                                                                                                                                                                                                                                            interpretation
#> 1 Estimate 0.180, interval [0.040, 0.320]; the interval crosses the delta = 0.100 boundary, so the reading against the practical threshold is inconclusive. Bootstrap probability of exceeding delta = 0.900 (Monte Carlo SE 0.0095); a bootstrap frequency, not a posterior probability. Descriptive/model-based reading, not by itself causal evidence.
#> 2         Estimate 0.310, interval [0.120, 0.500]; the whole interval lies above delta = 0.100, so the difference exceeds the declared practical threshold. Bootstrap probability of exceeding delta = 0.990 (Monte Carlo SE 0.0031); a bootstrap frequency, not a posterior probability. Descriptive/model-based reading, not by itself causal evidence.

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
#> agg_record_1cc76efe447d 
#>                       2 
```
