# agriSoilHealth 0.6.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release objective

Version 0.6.0 adds temporal monitoring without changing the scientific
contracts frozen in versions 0.1.0 through 0.5.0. The new layer
preserves persistent monitoring-unit identity, explicit time order,
analytical provenance, experimental-design semantics, and the
distinction between descriptive change, model-based temporal inference,
and sampling uncertainty.

## Public API added

| Symbol | Purpose | Main output |
|----|----|----|
| `SoilHealthMonitoring` | Typed temporal result container | S7 object |
| [`soilhealth_baseline()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Common-time or unit-first baseline | Baseline table |
| [`soilhealth_change()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Paired change within monitoring units | Absolute, relative, percent change |
| [`soilhealth_trajectory()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Descriptive unit-level linear trajectories | Slopes, first-to-last change, R2 |
| [`soilhealth_trend()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Population-level linear time trend | `lm` or optional `nlme` model coefficients |
| [`soilhealth_mdc()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Minimum detectable mean change | Paired mean-change threshold |
| [`soilhealth_change_classify()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Direction-aware comparison with MDC | Group-level MDC classification |
| [`soilhealth_monitor()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md) | Time-specific descriptive monitoring summary | Mean, SD, SE, t interval, baseline, change |

The complete 0.6.0 namespace exposes 90 symbols.

## Input contract

Temporal functions accept a compatible data frame or the existing
`SoilHealthData`, `SoilHealthScores`, `SoilHealthFunctions`, or
`SoilHealthIndex` objects. The following fields are explicit:

- `unit_col`: persistent monitoring or independent sampling unit;
- `time_col`: ordered monitoring time;
- `value_col`: numeric outcome when not inferred from a typed object;
- `group`: optional static grouping columns;
- `indicator` or `function_name`: required when a long-format input
  contains more than one analysed outcome.

One analysed response is permitted per `unit_col` by `time_col`
combination. Depth layers, laboratory replicates, subsamples, or
duplicate records must be resolved before temporal analysis.

## Time semantics

Accepted time representations are:

- numeric;
- `Date`;
- POSIX date-time;
- numeric-like character or factor values;
- ordered factors when `time_unit = "occasion"`.

Unordered nonnumeric character labels are rejected because their
chronological order cannot be inferred safely.

For `Date` and POSIX inputs, the native linear time scale is days.
`time_unit = "year"` divides the day scale by 365.25. Numeric inputs
remain on their declared native scale.

## Baseline semantics

[`soilhealth_baseline()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
uses one of two explicit modes:

1.  `common_time`: the user supplies `baseline_time` and every unit is
    required to contain that time when `complete = TRUE`;
2.  `unit_first`: the earliest ordered observation is selected
    separately for each unit.

The mode is stored in provenance. A unit-first baseline must not be
described later as a common calendar baseline.

## Paired-change semantics

[`soilhealth_change()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
computes, within each unit:

- `change_absolute = followup - baseline`;
- `change_relative = change_absolute / baseline`;
- `change_percent = 100 * change_relative`.

When baseline is zero, relative and percent change remain `NA` and
`change_status` identifies the reason. No arbitrary offset is
introduced.

## Trajectory semantics

[`soilhealth_trajectory()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
fits one ordinary least-squares line per monitoring unit after time
ordering. The output includes number of times, first and last values,
absolute first-to-last change, slope, R2, and status.

These slopes are descriptive. They are not treatment tests, do not
create independent replication, and should not be averaged without
reference to the sampling or experimental design.

## Trend semantics

[`soilhealth_trend()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
implements transparent linear trends only.

### Independent cross-sectional monitoring

When each monitoring unit occurs once, `method = "auto"` selects base R
`lm`. The model contains linear time, an optional group-by-time
interaction, and optional block adjustment.

### Repeated monitoring units

When units recur through time, `method = "auto"` selects a mixed
longitudinal model and requires optional package `nlme`. A random
monitoring-unit intercept is fitted with one declared residual
structure:

- AR(1);
- compound symmetry;
- conditionally independent residuals.

`method = "lm"` is rejected for repeated units. Treatment-by-time
interaction is retained when a grouping factor is declared. No
covariance structure is selected by p-value or information criterion.

## Minimum detectable mean change

[`soilhealth_mdc()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
computes a group-level minimum detectable mean change for a paired
baseline-to-follow-up design. The function:

1.  forms within-unit paired differences;
2.  estimates their standard deviation;
3.  records the observed mean change and its t-based confidence
    interval;
4.  calls `stats::power.t.test(type = "paired")` with sample size,
    difference SD, Type I error, target power, and alternative
    direction;
5.  returns the absolute detectable mean difference.

This is not:

- a laboratory detection limit;
- a repeatability coefficient;
- an individual sample threshold;
- evidence of causality;
- a substitute for a treatment-by-time model.

A minimum of three finite pairs per group is required for a reported
MDC.

## Detectable-change classification

[`soilhealth_change_classify()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
compares the observed group mean change with the group-specific MDC.
Depending on scientific direction, labels include:

- `improvement_exceeds_mdc`;
- `degradation_exceeds_mdc`;
- `increase_exceeds_mdc`;
- `decrease_exceeds_mdc`;
- `within_mdc`;
- `not_estimable`.

The labels describe magnitude relative to a design-specific MDC. They
are not significance-test outcomes.

## Monitoring summary

[`soilhealth_monitor()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
returns time-specific mean, SD, SE, and t-based descriptive intervals
while retaining the baseline and paired-change tables. Since there is
one response per monitoring unit and time, `n_units` equals the number
of finite units contributing to a time-specific mean.

These intervals do not replace longitudinal inference.

## Relationship to 0.5.0 uncertainty

Temporal estimation and uncertainty propagation remain separate layers.
For a workflow in which references, scoring, MDS, weights, indices, and
temporal estimands are all uncertain, the user may place the temporal
estimand inside
[`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
so the complete declared pipeline is rerun for each resampled dataset.

## Files added or materially changed

- `R/monitoring.R`
- `R/classes.R`
- `R/utils.R`
- `R/plan.R`
- `DESCRIPTION`
- `NAMESPACE`
- `man/SoilHealth-classes.Rd`
- `man/soilhealth_monitoring.Rd`
- `vignettes/v06-temporal-monitoring.Rmd`
- `tests/testthat/helper-monitoring.R`
- seven new 0.6.0 monitoring/version test files
- package architecture, roadmap, scope, NEWS, README, release status,
  validation protocol, and reference notes

## Explicit exclusions from 0.6.0

The release does not implement:

- variograms;
- spatial autocorrelation diagnostics;
- kriging;
- spatially explicit mixed models;
- raster prediction;
- Bayesian temporal models;
- nonlinear trajectory families;
- changepoint detection;
- automated microbiome pipelines;
- automated final reporting.

Spatial monitoring is reserved for 0.7.0. Nonlinear or changepoint
temporal methods should be added only after a separate scientific
specification rather than being silently selected from the data.
