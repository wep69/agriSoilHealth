# Temporal monitoring, trajectories, and detectable change

## Monitoring is not a sequence of independent surveys

Repeated measurements from the same field, plot, or monitoring point are
linked through time. Version 0.6.0 therefore requires the monitoring
unit and time columns to be declared explicitly. Duplicate unit-by-time
responses are rejected rather than being interpreted as independent
observations.

The teaching data used below are simulated and deterministic. They are
included only to demonstrate the workflow.

``` r

p <- system.file("extdata", "soilhealth_longitudinal_demo.csv",
                 package = "agriSoilHealth")
d <- utils::read.csv(p, stringsAsFactors = FALSE)
soc <- d[d$indicator == "soc", ]
head(soc[c("plot", "block", "treatment", "time", "value", "unit")])
#>       plot block    treatment time    value   unit
#> 2  B1-CONV    B1 Conventional 2024 12.65269 g kg-1
#> 8  B1-CONV    B1 Conventional 2025 12.69943 g kg-1
#> 14 B1-CONV    B1 Conventional 2026 12.86456 g kg-1
#> 20 B1-CONV    B1 Conventional 2027 12.81839 g kg-1
#> 26  B1-COV    B1    CoverCrop 2024 13.82942 g kg-1
#> 32  B1-COV    B1    CoverCrop 2025 14.02226 g kg-1
```

## Baseline

A common calendar baseline is preferable when the scientific design
defines one. If no baseline time is supplied, the earliest defensibly
ordered observation is used within each monitoring unit and this choice
is retained in provenance.

``` r

b <- soilhealth_baseline(
  soc,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = c("treatment", "block"),
  baseline_time = min(soc$time)
)
head(b@baseline)
#>      plot    treatment block baseline_time baseline_value
#> 1 B1-CONV Conventional    B1          2024       12.65269
#> 2  B1-COV    CoverCrop    B1          2024       13.82942
#> 3  B1-ORG      Organic    B1          2024       14.67167
#> 4 B2-CONV Conventional    B2          2024       12.74195
#> 5  B2-COV    CoverCrop    B2          2024       13.92538
#> 6  B2-ORG      Organic    B2          2024       14.89970
#>   .baseline_time_numeric
#> 1                   2024
#> 2                   2024
#> 3                   2024
#> 4                   2024
#> 5                   2024
#> 6                   2024
```

## Paired change

Absolute, relative, and percent changes are calculated within the same
monitoring unit. Relative change is left undefined when a baseline is
zero.

``` r

ch <- soilhealth_change(
  soc,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = "treatment",
  baseline_time = min(soc$time),
  followup_time = max(soc$time)
)
head(ch@changes)
#>      plot    treatment baseline_time baseline_value followup_time
#> 1 B1-CONV Conventional          2024       12.65269          2027
#> 2  B1-COV    CoverCrop          2024       13.82942          2027
#> 3  B1-ORG      Organic          2024       14.67167          2027
#> 4 B2-CONV Conventional          2024       12.74195          2027
#> 5  B2-COV    CoverCrop          2024       13.92538          2027
#> 6  B2-ORG      Organic          2024       14.89970          2027
#>   followup_value change_absolute change_relative change_percent change_status
#> 1       12.81839         0.16570      0.01309603       1.309603            ok
#> 2       14.75378         0.92436      0.06684011       6.684011            ok
#> 3       16.20744         1.53577      0.10467588      10.467588            ok
#> 4       13.08167         0.33972      0.02666154       2.666154            ok
#> 5       14.89723         0.97185      0.06978984       6.978984            ok
#> 6       16.27600         1.37630      0.09237099       9.237099            ok
#>    change
#> 1 0.16570
#> 2 0.92436
#> 3 1.53577
#> 4 0.33972
#> 5 0.97185
#> 6 1.37630
```

A paired change table is descriptive. In a randomized experiment, a
treatment conclusion should be based on a model that represents
blocking, repeated measurement, and the treatment-by-time interaction
rather than on separate within-treatment tests against baseline.

## Unit-level trajectories

[`soilhealth_trajectory()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
estimates one descriptive linear slope per monitoring unit. It is useful
for identifying heterogeneous trajectories and for quality control
before fitting a population-level longitudinal model.

``` r

tr <- soilhealth_trajectory(
  soc,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = "treatment",
  min_times = 3
)
head(tr@estimates)
#>      plot n_time    treatment first_time last_time first_value last_value
#> 1 B1-CONV      4 Conventional       2024      2027    12.65269   12.81839
#> 2  B1-COV      4    CoverCrop       2024      2027    13.82942   14.75378
#> 3  B1-ORG      4      Organic       2024      2027    14.67167   16.20744
#> 4 B2-CONV      4 Conventional       2024      2027    12.74195   13.08167
#> 5  B2-COV      4    CoverCrop       2024      2027    13.92538   14.89723
#> 6  B2-ORG      4      Organic       2024      2027    14.89970   16.27600
#>   change_absolute    slope r_squared status
#> 1         0.16570 0.066223 0.7427923     ok
#> 2         0.92436 0.326701 0.9708261     ok
#> 3         1.53577 0.506634 0.9968140     ok
#> 4         0.33972 0.098492 0.8119754     ok
#> 5         0.97185 0.335507 0.9858577     ok
#> 6         1.37630 0.477061 0.9864423     ok
```

These slopes are descriptive. They are not independent treatment tests
and should not be averaged without considering the experimental design.

## Monitoring summaries

[`soilhealth_monitor()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
combines time-specific descriptive summaries, the baseline table, and
paired first-to-last or requested changes.

``` r

mon <- soilhealth_monitor(
  soc,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = "treatment",
  baseline_time = min(soc$time),
  followup_time = max(soc$time)
)
mon@estimates
#>       treatment time n_units     mean        sd         se    lower    upper
#> 1  Conventional 2024       6 12.99840 0.2670630 0.10902799 12.71814 13.27867
#> 2  Conventional 2025       6 13.08199 0.2407995 0.09830600 12.82929 13.33470
#> 3  Conventional 2026       6 13.17077 0.2645947 0.10802032 12.89309 13.44844
#> 4  Conventional 2027       6 13.23074 0.2475589 0.10106552 12.97095 13.49054
#> 5     CoverCrop 2024       6 14.11936 0.2580638 0.10535412 13.84854 14.39018
#> 6     CoverCrop 2025       6 14.43571 0.2573600 0.10506678 14.16562 14.70579
#> 7     CoverCrop 2026       6 14.82033 0.2489151 0.10161918 14.55911 15.08155
#> 8     CoverCrop 2027       6 15.13913 0.2648369 0.10811922 14.86121 15.41706
#> 9       Organic 2024       6 15.01318 0.2416481 0.09865243 14.75959 15.26678
#> 10      Organic 2025       6 15.49926 0.2670520 0.10902352 15.21901 15.77952
#> 11      Organic 2026       6 16.00111 0.2410373 0.09840305 15.74816 16.25406
#> 12      Organic 2027       6 16.51157 0.2642512 0.10788011 16.23425 16.78888
```

The reported time-specific intervals describe uncertainty around a mean
under the observed sampling structure. They do not replace design-aware
longitudinal inference.

## Linear temporal trend

For repeatedly measured plots,
[`soilhealth_trend()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
uses `nlme` when available. The default `auto` engine selects a mixed
trend when monitoring units repeat and an ordinary linear model only
when units are independent across times.

``` r

trend <- soilhealth_trend(
  soc,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = "treatment",
  block = "block",
  method = "mixed",
  correlation = "ar1"
)
trend@estimates
```

For nonlinear or clearly nonstationary trajectories, a linear slope
should not be forced merely because it is available. Version 0.6.0
deliberately limits this function to transparent linear trend models.
More complex temporal models can be supplied through the broader R
ecosystem and validated against the scientific question.

## Minimum detectable mean change

A small observed difference may be real but too small to distinguish
from the within-unit variability available in a monitoring program.
[`soilhealth_mdc()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_monitoring.md)
uses paired differences, sample size, Type I error, and target power to
estimate the smallest detectable group mean change through
[`stats::power.t.test()`](https://rdrr.io/r/stats/power.t.test.html).

``` r

md <- soilhealth_mdc(
  soc,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = "treatment",
  baseline_time = min(soc$time),
  followup_time = max(soc$time),
  alpha = 0.05,
  power = 0.80
)
md@estimates
#>      treatment n_pairs observed_mean_change sd_difference se_mean_change
#> 1 Conventional       6            0.2323417    0.09872402     0.04030391
#> 2    CoverCrop       6            1.0197783    0.10925478     0.04460308
#> 3      Organic       6            1.4983867    0.09800024     0.04000843
#>             mdc_basis     lower     upper minimum_detectable_mean_change
#> 1 posthoc_observed_sd 0.1287372 0.3359462                      0.1416255
#> 2 posthoc_observed_sd 0.9051225 1.1344342                      0.1567325
#> 3 posthoc_observed_sd 1.3955417 1.6012316                      0.1405872
#>   power_message status
#> 1          <NA>     ok
#> 2          <NA>     ok
#> 3          <NA>     ok
```

This quantity is a minimum detectable **mean** change for a paired
design. It is not a laboratory repeatability threshold and is not an
individual-sample classification limit.

``` r

cls <- soilhealth_change_classify(md, direction = "higher_better")
cls@estimates
#>      treatment n_pairs observed_mean_change sd_difference se_mean_change
#> 1 Conventional       6            0.2323417    0.09872402     0.04030391
#> 2    CoverCrop       6            1.0197783    0.10925478     0.04460308
#> 3      Organic       6            1.4983867    0.09800024     0.04000843
#>             mdc_basis     lower     upper minimum_detectable_mean_change
#> 1 posthoc_observed_sd 0.1287372 0.3359462                      0.1416255
#> 2 posthoc_observed_sd 0.9051225 1.1344342                      0.1567325
#> 3 posthoc_observed_sd 1.3955417 1.6012316                      0.1405872
#>   power_message status   change_classification
#> 1          <NA>     ok improvement_exceeds_mdc
#> 2          <NA>     ok improvement_exceeds_mdc
#> 3          <NA>     ok improvement_exceeds_mdc
```

The direction must be justified for the analysed outcome. For example,
higher soil organic carbon may be interpreted as beneficial within an
appropriate context, whereas lower bulk density can be beneficial only
within texture- and depth-dependent bounds.

## Connecting 0.6.0 to the earlier uncertainty layer

The temporal functions do not replace the 0.5.0 uncertainty tools. A
complete analysis may use
[`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
to repeat baseline construction, scoring, MDS selection, function
aggregation, index calculation, and the monitoring estimand within each
resampled dataset. This is preferable when the scientific conclusion
depends on uncertainty accumulated across the full workflow.
