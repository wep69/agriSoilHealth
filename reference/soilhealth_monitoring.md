# Temporal monitoring and change detection for soil health

Version 0.6.0 tools for explicit baselines, paired changes, unit-level
trajectories, design-aware linear time trends, descriptive monitoring
summaries, and minimum detectable mean change. Monitoring units and time
columns must be declared explicitly, and duplicate unit-by-time
observations are rejected.

## Usage

``` r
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
```

## Arguments

- x:

  A package soil-health object or compatible data frame. For
  `soilhealth_change_classify()`, a `SoilHealthMonitoring` object
  returned by `soilhealth_mdc()`.

- value_col:

  Numeric response column. It is inferred for soil-health score,
  function, and integrated-index objects.

- unit_col:

  Column identifying the monitoring unit. It must be declared
  explicitly.

- time_col:

  Column identifying monitoring time.

- baseline_time:

  Optional exact common baseline time. If omitted, each unit's earliest
  ordered observation is used.

- followup_time:

  Optional exact common follow-up time. If omitted, each unit's latest
  ordered observation is used.

- group:

  Optional static grouping column or columns. A declared group may not
  change within a monitoring unit.

- indicator:

  Optional indicator selected from long-format input.

- function_name:

  Optional soil function selected from function scores.

- require_ok:

  For score objects, retain only rows with valid scoring status.

- time_unit:

  Time interpretation. Numeric time uses its native units. Date and
  POSIX time are expressed in days by default and in years when
  `time_unit = "year"`. Ordered factors require `"occasion"`.

- complete:

  Require every unit to contain the requested common baseline or
  follow-up time.

- scale:

  Change scale copied to the generic `change` column. Absolute,
  relative, and percent changes are retained in all cases.

- min_times:

  Minimum distinct monitoring occasions required.

- method:

  Trend engine. `auto` uses a mixed model for repeated units and an
  ordinary linear model for independent cross-sectional units.

- correlation:

  Residual correlation structure for a mixed longitudinal trend.

- block:

  Optional static block column included as a fixed adjustment in the
  trend formula.

- alpha:

  Type I error rate for detectable mean change.

- power:

  Target power for detectable mean change.

- direction:

  For `soilhealth_mdc()`, the alternative direction. For
  `soilhealth_change_classify()`, the scientific direction of benefit.

- conf:

  Confidence level for descriptive time-specific mean intervals.

- ...:

  Additional arguments passed to
  [`nlme::lme()`](https://rdrr.io/pkg/nlme/man/lme.html) for mixed
  trends.

## Value

All functions return a `SoilHealthMonitoring` object. The object retains
monitoring observations, a compact estimate table, baseline and
paired-change tables when relevant, an optional fitted trend model, and
provenance metadata.

## Details

`soilhealth_mdc()` estimates minimum detectable mean change for a paired
design using
[`stats::power.t.test()`](https://rdrr.io/r/stats/power.t.test.html) and
the observed standard deviation of within-unit differences. It is a
group-level planning and interpretation quantity. It is not an
individual sample measurement-error threshold.

A time-specific descriptive interval from `soilhealth_monitor()` does
not replace a repeated-measures treatment-by-time model. For randomized
experiments, causal interpretation must respect the experimental unit,
randomization, blocking, repeated-measures structure, and
treatment-by-time interaction.

## Examples

``` r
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
#>   treatment year n_units      mean          sd          se     lower     upper
#> 1   Control 2022       3 0.4233333 0.015275252 0.008819171 0.3853875 0.4612792
#> 2   Control 2023       3 0.4333333 0.015275252 0.008819171 0.3953875 0.4712792
#> 3   Control 2024       3 0.4400000 0.010000000 0.005773503 0.4151586 0.4648414
#> 4   Control 2025       3 0.4500000 0.010000000 0.005773503 0.4251586 0.4748414
#> 5     Cover 2022       3 0.5000000 0.010000000 0.005773503 0.4751586 0.5248414
#> 6     Cover 2023       3 0.5400000 0.010000000 0.005773503 0.5151586 0.5648414
#> 7     Cover 2024       3 0.5733333 0.005773503 0.003333333 0.5589912 0.5876755
#> 8     Cover 2025       3 0.6100000 0.010000000 0.005773503 0.5851586 0.6348414

ch <- soilhealth_change(d, value_col = "shi", unit_col = "plot",
  time_col = "year", group = "treatment", baseline_time = 2022,
  followup_time = 2025)
ch@changes
#>   plot treatment baseline_time baseline_value followup_time followup_value
#> 1   P1   Control          2022           0.42          2025           0.45
#> 2   P2   Control          2022           0.44          2025           0.46
#> 3   P3   Control          2022           0.41          2025           0.44
#> 4   P4     Cover          2022           0.50          2025           0.60
#> 5   P5     Cover          2022           0.51          2025           0.62
#> 6   P6     Cover          2022           0.49          2025           0.61
#>   change_absolute change_relative change_percent change_status change
#> 1            0.03      0.07142857       7.142857            ok   0.03
#> 2            0.02      0.04545455       4.545455            ok   0.02
#> 3            0.03      0.07317073       7.317073            ok   0.03
#> 4            0.10      0.20000000      20.000000            ok   0.10
#> 5            0.11      0.21568627      21.568627            ok   0.11
#> 6            0.12      0.24489796      24.489796            ok   0.12

md <- soilhealth_mdc(d, value_col = "shi", unit_col = "plot",
  time_col = "year", group = "treatment", baseline_time = 2022,
  followup_time = 2025, power = 0.8)
md@estimates
#>   treatment n_pairs observed_mean_change sd_difference se_mean_change
#> 1   Control       3           0.02666667   0.005773503    0.003333333
#> 2     Cover       3           0.11000000   0.010000000    0.005773503
#>        lower      upper minimum_detectable_mean_change power_message status
#> 1 0.01232449 0.04100884                     0.01884198          <NA>     ok
#> 2 0.08515862 0.13484138                     0.03263526          <NA>     ok
```
