# Integrated diagnosis, explainability, reporting, and interoperability

## Scope of version 0.9.0

Version 0.9.0 consolidates the analytical layers built from 0.1.0
through 0.8.0 into an auditable diagnostic and reporting workflow. It
does not replace the underlying indicator scores, soil-function
profiles, experimental models, uncertainty analyses, monitoring results,
spatial products, or biological measurements.

A central rule is preserved: an overall soil-health condition is
reported only when the analyst explicitly supplies a `SoilHealthIndex`.
If no index is supplied, the diagnosis remains profile based.

## A small deterministic score profile

The following scores are synthetic teaching values. They are not
experimental evidence.

``` r

scores <- data.frame(
  sample_id = rep(c("M01", "M02", "M03"), each = 5),
  indicator = rep(c("soc", "aggregate_stability", "respiration", "bulk_density", "ph"), 3),
  score = c(
    0.82, 0.76, 0.48, 0.62, 0.72,
    0.67, 0.58, 0.31, 0.44, 0.69,
    0.91, 0.84, 0.73, 0.78, 0.80
  )
)
```

## Profile-only diagnosis

``` r

d_profile <- soilhealth_diagnose(scores)
d_profile@diagnosis
#>   sample_id n_components profile_completeness overall_score
#> 1       M01            5                    1            NA
#> 2       M02            5                    1            NA
#> 3       M03            5                    1            NA
#>                  overall_condition overall_basis
#> 1 profile_only_no_integrated_index          none
#> 2 profile_only_no_integrated_index          none
#> 3 profile_only_no_integrated_index          none
```

Because no index was supplied, `overall_score` is missing and
`overall_condition` is `profile_only_no_integrated_index`. This is
intentional.

## Explicit integrated diagnosis

An integrated index may be calculated separately when the scientific
question justifies that synthesis.

``` r

idx <- soilhealth_index(scores, method = "weighted_mean", id_col = "sample_id")
d <- soilhealth_diagnose(
  scores,
  index = idx,
  thresholds = c(0.25, 0.50, 0.75),
  labels = c("critical", "low", "moderate", "good")
)
d@diagnosis
#>   sample_id n_components profile_completeness overall_score index_n_features
#> 1       M01            5                    1         0.680                5
#> 2       M02            5                    1         0.538                5
#> 3       M03            5                    1         0.812                5
#>   index_completeness overall_condition          overall_basis
#> 1                  1          moderate explicit_weighted_mean
#> 2                  1          moderate explicit_weighted_mean
#> 3                  1              good explicit_weighted_mean
```

The index does not replace the component profile. Both are retained in
the diagnosis object. The four condition labels above are explicit
teaching settings, not universal agronomic thresholds.

## Diagnostic attribution and limiting components

``` r

soilhealth_drivers(scores)
#>    sample_id           component score nominal_weight available_weight_mass
#> 1        M01                 soc  0.82            0.2                     1
#> 2        M01 aggregate_stability  0.76            0.2                     1
#> 3        M01         respiration  0.48            0.2                     1
#> 4        M01        bulk_density  0.62            0.2                     1
#> 5        M01                  ph  0.72            0.2                     1
#> 6        M02                 soc  0.67            0.2                     1
#> 7        M02 aggregate_stability  0.58            0.2                     1
#> 8        M02         respiration  0.31            0.2                     1
#> 9        M02        bulk_density  0.44            0.2                     1
#> 10       M02                  ph  0.69            0.2                     1
#> 11       M03                 soc  0.91            0.2                     1
#> 12       M03 aggregate_stability  0.84            0.2                     1
#> 13       M03         respiration  0.73            0.2                     1
#> 14       M03        bulk_density  0.78            0.2                     1
#> 15       M03                  ph  0.80            0.2                     1
#>    weight attained_contribution limiting_pressure attained_rank limiting_rank
#> 1     0.2                 0.164             0.036             1             5
#> 2     0.2                 0.152             0.048             2             4
#> 3     0.2                 0.096             0.104             5             1
#> 4     0.2                 0.124             0.076             4             2
#> 5     0.2                 0.144             0.056             3             3
#> 6     0.2                 0.134             0.066             2             4
#> 7     0.2                 0.116             0.084             3             3
#> 8     0.2                 0.062             0.138             5             1
#> 9     0.2                 0.088             0.112             4             2
#> 10    0.2                 0.138             0.062             1             5
#> 11    0.2                 0.182             0.018             1             5
#> 12    0.2                 0.168             0.032             2             4
#> 13    0.2                 0.146             0.054             5             1
#> 14    0.2                 0.156             0.044             4             2
#> 15    0.2                 0.160             0.040             3             3
#>                       interpretation
#> 1  diagnostic_attribution_not_causal
#> 2  diagnostic_attribution_not_causal
#> 3  diagnostic_attribution_not_causal
#> 4  diagnostic_attribution_not_causal
#> 5  diagnostic_attribution_not_causal
#> 6  diagnostic_attribution_not_causal
#> 7  diagnostic_attribution_not_causal
#> 8  diagnostic_attribution_not_causal
#> 9  diagnostic_attribution_not_causal
#> 10 diagnostic_attribution_not_causal
#> 11 diagnostic_attribution_not_causal
#> 12 diagnostic_attribution_not_causal
#> 13 diagnostic_attribution_not_causal
#> 14 diagnostic_attribution_not_causal
#> 15 diagnostic_attribution_not_causal
soilhealth_limiting(scores, threshold = 0.50, top_n = 2)
#>   sample_id    component score nominal_weight available_weight_mass weight
#> 1       M01  respiration  0.48            0.2                     1    0.2
#> 2       M01 bulk_density  0.62            0.2                     1    0.2
#> 3       M02  respiration  0.31            0.2                     1    0.2
#> 4       M02 bulk_density  0.44            0.2                     1    0.2
#> 5       M03  respiration  0.73            0.2                     1    0.2
#> 6       M03 bulk_density  0.78            0.2                     1    0.2
#>   attained_contribution limiting_pressure attained_rank limiting_rank
#> 1                 0.096             0.104             5             1
#> 2                 0.124             0.076             4             2
#> 3                 0.062             0.138             5             1
#> 4                 0.088             0.112             4             2
#> 5                 0.146             0.054             5             1
#> 6                 0.156             0.044             4             2
#>                      interpretation below_threshold
#> 1 diagnostic_attribution_not_causal            TRUE
#> 2 diagnostic_attribution_not_causal           FALSE
#> 3 diagnostic_attribution_not_causal            TRUE
#> 4 diagnostic_attribution_not_causal            TRUE
#> 5 diagnostic_attribution_not_causal           FALSE
#> 6 diagnostic_attribution_not_causal           FALSE
```

`attained_contribution` represents the weighted share of the available
component score. `limiting_pressure` represents the corresponding
weighted deficit to the upper score bound. These are descriptive
diagnostic attributions. They are not causal effects.

## Plain-language explanation

``` r

soilhealth_explain(d)
#>   sample_id
#> 1       M01
#> 2       M02
#> 3       M03
#>                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    explanation
#> 1 Explicit overall index = 0.680 (moderate). Nearest classification threshold = 0.750; signed distance (index - threshold) = -0.070. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (5 of 5 components present). Strongest attained component(s): soc (score 0.820, attained contribution 0.164). Largest diagnostic limitation(s): respiration (score 0.480, limiting pressure 0.104). Component attributions are descriptive diagnostics and are not causal effects.
#> 2   Explicit overall index = 0.538 (moderate). Nearest classification threshold = 0.500; signed distance (index - threshold) = 0.038. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (5 of 5 components present). Strongest attained component(s): ph (score 0.690, attained contribution 0.138). Largest diagnostic limitation(s): respiration (score 0.310, limiting pressure 0.138). Component attributions are descriptive diagnostics and are not causal effects.
#> 3      Explicit overall index = 0.812 (good). Nearest classification threshold = 0.750; signed distance (index - threshold) = 0.062. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (5 of 5 components present). Strongest attained component(s): soc (score 0.910, attained contribution 0.182). Largest diagnostic limitation(s): respiration (score 0.730, limiting pressure 0.054). Component attributions are descriptive diagnostics and are not causal effects.
#>   overall_score overall_condition nearest_threshold distance_to_threshold
#> 1         0.680          moderate              0.75                -0.070
#> 2         0.538          moderate              0.50                 0.038
#> 3         0.812              good              0.75                 0.062
#>   sensitivity_lower sensitivity_upper class_stable n_components_present
#> 1                NA                NA           NA                    5
#> 2                NA                NA           NA                    5
#> 3                NA                NA           NA                    5
#>   n_components_expected completeness strongest_component
#> 1                     5            1                 soc
#> 2                     5            1                  ph
#> 3                     5            1                 soc
#>   strongest_component_score strongest_contribution limiting_component
#> 1                      0.82                  0.164        respiration
#> 2                      0.69                  0.138        respiration
#> 3                      0.91                  0.182        respiration
#>   limiting_component_score limiting_pressure
#> 1                     0.48             0.104
#> 2                     0.31             0.138
#> 3                     0.73             0.054
```

The explanation is deliberately concise and always includes the
non-causal interpretation of component attribution. The same call also
returns the numbers behind the text, so the prose can be audited instead
of trusted:

``` r

expl <- soilhealth_explain(d)
expl[, c("sample_id", "overall_score", "overall_condition",
         "nearest_threshold", "distance_to_threshold",
         "sensitivity_lower", "sensitivity_upper", "class_stable",
         "completeness", "strongest_component", "limiting_component")]
#>   sample_id overall_score overall_condition nearest_threshold
#> 1       M01         0.680          moderate              0.75
#> 2       M02         0.538          moderate              0.50
#> 3       M03         0.812              good              0.75
#>   distance_to_threshold sensitivity_lower sensitivity_upper class_stable
#> 1                -0.070                NA                NA           NA
#> 2                 0.038                NA                NA           NA
#> 3                 0.062                NA                NA           NA
#>   completeness strongest_component limiting_component
#> 1            1                 soc        respiration
#> 2            1                  ph        respiration
#> 3            1                 soc        respiration
```

What to look at: M01 scores 0.680 (`moderate`), 0.070 below the nearest
threshold at 0.75; M02 scores 0.538 (`moderate`), only 0.038 above the
0.50 threshold, so its class is the closest to a boundary; M03 scores
0.812 (`good`), 0.062 above 0.75. Completeness is 1 for all three units
and `respiration` is the limiting component in each. No
weight-sensitivity range was supplied for this diagnosis, so
`sensitivity_lower`/`sensitivity_upper` and `class_stable` are `NA`
rather than invented. What not to conclude: the strongest or limiting
component did not thereby cause the overall condition, and a small
distance to a threshold does not make the analyst-supplied labels
universal. If a `scenario_*` weight-sensitivity range is supplied, it is
reported as such and is not a sampling confidence interval.

## Standard tables and plots

``` r

soilhealth_table(d, "diagnosis")
#>   sample_id n_components profile_completeness overall_score index_n_features
#> 1       M01            5                    1         0.680                5
#> 2       M02            5                    1         0.538                5
#> 3       M03            5                    1         0.812                5
#>   index_completeness overall_condition          overall_basis
#> 1                  1          moderate explicit_weighted_mean
#> 2                  1          moderate explicit_weighted_mean
#> 3                  1              good explicit_weighted_mean
soilhealth_table(d, "limitations")
#>   sample_id           component score nominal_weight available_weight_mass
#> 1       M01         respiration  0.48            0.2                     1
#> 2       M01        bulk_density  0.62            0.2                     1
#> 3       M01                  ph  0.72            0.2                     1
#> 4       M02         respiration  0.31            0.2                     1
#> 5       M02        bulk_density  0.44            0.2                     1
#> 6       M02 aggregate_stability  0.58            0.2                     1
#> 7       M03         respiration  0.73            0.2                     1
#> 8       M03        bulk_density  0.78            0.2                     1
#> 9       M03                  ph  0.80            0.2                     1
#>   weight attained_contribution limiting_pressure attained_rank limiting_rank
#> 1    0.2                 0.096             0.104             5             1
#> 2    0.2                 0.124             0.076             4             2
#> 3    0.2                 0.144             0.056             3             3
#> 4    0.2                 0.062             0.138             5             1
#> 5    0.2                 0.088             0.112             4             2
#> 6    0.2                 0.116             0.084             3             3
#> 7    0.2                 0.146             0.054             5             1
#> 8    0.2                 0.156             0.044             4             2
#> 9    0.2                 0.160             0.040             3             3
#>                      interpretation below_threshold
#> 1 diagnostic_attribution_not_causal            TRUE
#> 2 diagnostic_attribution_not_causal           FALSE
#> 3 diagnostic_attribution_not_causal           FALSE
#> 4 diagnostic_attribution_not_causal            TRUE
#> 5 diagnostic_attribution_not_causal            TRUE
#> 6 diagnostic_attribution_not_causal           FALSE
#> 7 diagnostic_attribution_not_causal           FALSE
#> 8 diagnostic_attribution_not_causal           FALSE
#> 9 diagnostic_attribution_not_causal           FALSE
```

``` r

soilhealth_plot(d, "profile", id = "M01")
```

![](v09-integrated-diagnosis-reporting_files/figure-html/plot-profile-1.png)

The profile keeps the component order as first supplied (never sorted by
value), draws the stored classification thresholds 0.25/0.50/0.75
because they were declared in the diagnosis, and states the overall
index (0.680 for M01) and that no uncertainty band was supplied. Missing
scores, when present, appear as empty dotted slots labelled `NA`, never
as zeroes. The `threshold` argument can override the drawn thresholds
for a declared sensitivity view, and `top_n` limits the
driver/limitation displays while announcing the omitted count:

``` r

soilhealth_plot(d, "drivers", id = "M01")
```

![](v09-integrated-diagnosis-reporting_files/figure-html/plot-drivers-limitations-1.png)

``` r

soilhealth_plot(d, "limitations", id = "M01", top_n = 2)
```

![](v09-integrated-diagnosis-reporting_files/figure-html/plot-drivers-limitations-2.png)

What to look at: with equal weights the attained contributions sum to
the overall index (0.680), and the limiting pressures sum to 1 - 0.680 =
0.320; both subtitles state this instead of leaving the reader to guess
the scale. The limitations display shows the top 2 of 5 present
components and announces that 3 are omitted, retaining fixed component
order. What not to conclude: a large attained contribution or limiting
pressure is a descriptive decomposition of the score profile, not
evidence that changing that indicator would change the index by that
amount.

A heatmap puts every unit and component on the same 0-1 cividis scale:

``` r

soilhealth_plot_heatmap(d, main = "Component scores by unit (teaching data)")
```

![](v09-integrated-diagnosis-reporting_files/figure-html/plot-heatmap-1.png)

Rows and columns stay in first-appearance order, cell values are
printed, and a missing score would be a grey cell labelled `NA`. Read
patterns across a row or column descriptively; the heatmap carries no
interval and no test, so do not conclude that a darker cell is a
significant or causal difference.

## Provenance and interoperable tables

``` r

soilhealth_provenance(d)
#>                                             key
#> 1                               package_version
#> 2                                       created
#> 3                                        source
#> 4                            provenance_version
#> 5                                        id_col
#> 6                                    thresholds
#> 7                                        labels
#> 8                              threshold_source
#> 9                               limit_threshold
#> 10                                        top_n
#> 11 overall_index_required_for_overall_condition
#> 12                        driver_interpretation
#> 13                          uncertainty_aligned
#>                                value
#> 1                              1.2.0
#> 2            2026-12-23 03:14:42 UTC
#> 3               integrated_diagnosis
#> 4                                  1
#> 5                          sample_id
#> 6                    0.25; 0.5; 0.75
#> 7      critical; low; moderate; good
#> 8                      user_supplied
#> 9                                0.5
#> 10                                 3
#> 11                              TRUE
#> 12 diagnostic_attribution_not_causal
#> 13                             FALSE
head(soilhealth_as_tidy(d, "components"))
#>   sample_id           component score condition
#> 1       M01                 soc  0.82      good
#> 2       M01 aggregate_stability  0.76      good
#> 3       M01         respiration  0.48       low
#> 4       M01        bulk_density  0.62  moderate
#> 5       M01                  ph  0.72  moderate
#> 6       M02                 soc  0.67  moderate
```

These functions return plain data frames so that results can be passed
to other R packages without discarding the typed source object.

## Reports

Markdown and self-contained HTML reports do not require an additional
reporting framework, so they are executed here into temporary files:

``` r

report_md <- tempfile("soil-health-report-", fileext = ".md")
report_html <- tempfile("soil-health-report-", fileext = ".html")
soilhealth_report(d, format = "markdown", file = report_md, overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: List of 2
#>  .. $ diagnosis  :'data.frame':  3 obs. of  8 variables:
#>  ..  ..$ sample_id           : chr [1:3] "M01" "M02" "M03"
#>  ..  ..$ n_components        : int [1:3] 5 5 5
#>  ..  ..$ profile_completeness: num [1:3] 1 1 1
#>  ..  ..$ overall_score       : num [1:3] 0.68 0.538 0.812
#>  ..  ..$ index_n_features    : num [1:3] 5 5 5
#>  ..  ..$ index_completeness  : num [1:3] 1 1 1
#>  ..  ..$ overall_condition   : chr [1:3] "moderate" "moderate" "good"
#>  ..  ..$ overall_basis       : chr [1:3] "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean"
#>  .. $ explanation:'data.frame':  3 obs. of  18 variables:
#>  ..  ..$ sample_id                : chr [1:3] "M01" "M02" "M03"
#>  ..  ..$ explanation              : chr [1:3] "Explicit overall index = 0.680 (moderate). Nearest classification threshold = 0.750; signed distance (index - t"| __truncated__ "Explicit overall index = 0.538 (moderate). Nearest classification threshold = 0.500; signed distance (index - t"| __truncated__ "Explicit overall index = 0.812 (good). Nearest classification threshold = 0.750; signed distance (index - thres"| __truncated__
#>  ..  ..$ overall_score            : num [1:3] 0.68 0.538 0.812
#>  ..  ..$ overall_condition        : chr [1:3] "moderate" "moderate" "good"
#>  ..  ..$ nearest_threshold        : num [1:3] 0.75 0.5 0.75
#>  ..  ..$ distance_to_threshold    : num [1:3] -0.07 0.038 0.062
#>  ..  ..$ sensitivity_lower        : num [1:3] NA NA NA
#>  ..  ..$ sensitivity_upper        : num [1:3] NA NA NA
#>  ..  ..$ class_stable             : logi [1:3] NA NA NA
#>  ..  ..$ n_components_present     : int [1:3] 5 5 5
#>  ..  ..$ n_components_expected    : int [1:3] 5 5 5
#>  ..  ..$ completeness             : num [1:3] 1 1 1
#>  ..  ..$ strongest_component      : chr [1:3] "soc" "ph" "soc"
#>  ..  ..$ strongest_component_score: num [1:3] 0.82 0.69 0.91
#>  ..  ..$ strongest_contribution   : num [1:3] 0.164 0.138 0.182
#>  ..  ..$ limiting_component       : chr [1:3] "respiration" "respiration" "respiration"
#>  ..  ..$ limiting_component_score : num [1:3] 0.48 0.31 0.73
#>  ..  ..$ limiting_pressure        : num [1:3] 0.104 0.138 0.054
#>  @ tables  : List of 4
#>  .. $ components :'data.frame':  15 obs. of  4 variables:
#>  ..  ..$ sample_id: chr [1:15] "M01" "M01" "M01" "M01" ...
#>  ..  ..$ component: chr [1:15] "soc" "aggregate_stability" "respiration" "bulk_density" ...
#>  ..  ..$ score    : num [1:15] 0.82 0.76 0.48 0.62 0.72 0.67 0.58 0.31 0.44 0.69 ...
#>  ..  ..$ condition: chr [1:15] "good" "good" "low" "moderate" ...
#>  .. $ drivers    :'data.frame':  15 obs. of  11 variables:
#>  ..  ..$ sample_id            : chr [1:15] "M01" "M01" "M01" "M01" ...
#>  ..  ..$ component            : chr [1:15] "soc" "aggregate_stability" "respiration" "bulk_density" ...
#>  ..  ..$ score                : num [1:15] 0.82 0.76 0.48 0.62 0.72 0.67 0.58 0.31 0.44 0.69 ...
#>  ..  ..$ nominal_weight       : num [1:15] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 ...
#>  ..  ..$ available_weight_mass: num [1:15] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:15] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 ...
#>  ..  ..$ attained_contribution: num [1:15] 0.164 0.152 0.096 0.124 0.144 0.134 0.116 0.062 0.088 0.138 ...
#>  ..  ..$ limiting_pressure    : num [1:15] 0.036 0.048 0.104 0.076 0.056 0.066 0.084 0.138 0.112 0.062 ...
#>  ..  ..$ attained_rank        : int [1:15] 1 2 5 4 3 2 3 5 4 1 ...
#>  ..  ..$ limiting_rank        : int [1:15] 5 4 1 2 3 4 3 1 2 5 ...
#>  ..  ..$ interpretation       : chr [1:15] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  .. $ limitations:'data.frame':  9 obs. of  12 variables:
#>  ..  ..$ sample_id            : chr [1:9] "M01" "M01" "M01" "M02" ...
#>  ..  ..$ component            : chr [1:9] "respiration" "bulk_density" "ph" "respiration" ...
#>  ..  ..$ score                : num [1:9] 0.48 0.62 0.72 0.31 0.44 0.58 0.73 0.78 0.8
#>  ..  ..$ nominal_weight       : num [1:9] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2
#>  ..  ..$ available_weight_mass: num [1:9] 1 1 1 1 1 1 1 1 1
#>  ..  ..$ weight               : num [1:9] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2
#>  ..  ..$ attained_contribution: num [1:9] 0.096 0.124 0.144 0.062 0.088 0.116 0.146 0.156 0.16
#>  ..  ..$ limiting_pressure    : num [1:9] 0.104 0.076 0.056 0.138 0.112 0.084 0.054 0.044 0.04
#>  ..  ..$ attained_rank        : int [1:9] 5 4 3 5 4 3 5 4 3
#>  ..  ..$ limiting_rank        : int [1:9] 1 2 3 1 2 3 1 2 3
#>  ..  ..$ interpretation       : chr [1:9] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  ..  ..$ below_threshold      : logi [1:9] TRUE FALSE FALSE TRUE TRUE FALSE ...
#>  .. $ uncertainty:'data.frame':  0 obs. of  0 variables
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/Rtmp5cqceP/soil-health-report-236a78bdfabc.md"
#>  .. $ format: chr "markdown"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "markdown"
#>  @ metadata: List of 6
#>  .. $ package_version    : chr "1.2.0"
#>  .. $ created            : chr "2026-12-23 03:14:43 UTC"
#>  .. $ source             : chr "diagnostic_report"
#>  .. $ provenance_version : int 1
#>  .. $ title              : chr "agriSoilHealth diagnostic report"
#>  .. $ self_contained_html: logi FALSE
soilhealth_report(d, format = "html", file = report_html, overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: List of 2
#>  .. $ diagnosis  :'data.frame':  3 obs. of  8 variables:
#>  ..  ..$ sample_id           : chr [1:3] "M01" "M02" "M03"
#>  ..  ..$ n_components        : int [1:3] 5 5 5
#>  ..  ..$ profile_completeness: num [1:3] 1 1 1
#>  ..  ..$ overall_score       : num [1:3] 0.68 0.538 0.812
#>  ..  ..$ index_n_features    : num [1:3] 5 5 5
#>  ..  ..$ index_completeness  : num [1:3] 1 1 1
#>  ..  ..$ overall_condition   : chr [1:3] "moderate" "moderate" "good"
#>  ..  ..$ overall_basis       : chr [1:3] "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean"
#>  .. $ explanation:'data.frame':  3 obs. of  18 variables:
#>  ..  ..$ sample_id                : chr [1:3] "M01" "M02" "M03"
#>  ..  ..$ explanation              : chr [1:3] "Explicit overall index = 0.680 (moderate). Nearest classification threshold = 0.750; signed distance (index - t"| __truncated__ "Explicit overall index = 0.538 (moderate). Nearest classification threshold = 0.500; signed distance (index - t"| __truncated__ "Explicit overall index = 0.812 (good). Nearest classification threshold = 0.750; signed distance (index - thres"| __truncated__
#>  ..  ..$ overall_score            : num [1:3] 0.68 0.538 0.812
#>  ..  ..$ overall_condition        : chr [1:3] "moderate" "moderate" "good"
#>  ..  ..$ nearest_threshold        : num [1:3] 0.75 0.5 0.75
#>  ..  ..$ distance_to_threshold    : num [1:3] -0.07 0.038 0.062
#>  ..  ..$ sensitivity_lower        : num [1:3] NA NA NA
#>  ..  ..$ sensitivity_upper        : num [1:3] NA NA NA
#>  ..  ..$ class_stable             : logi [1:3] NA NA NA
#>  ..  ..$ n_components_present     : int [1:3] 5 5 5
#>  ..  ..$ n_components_expected    : int [1:3] 5 5 5
#>  ..  ..$ completeness             : num [1:3] 1 1 1
#>  ..  ..$ strongest_component      : chr [1:3] "soc" "ph" "soc"
#>  ..  ..$ strongest_component_score: num [1:3] 0.82 0.69 0.91
#>  ..  ..$ strongest_contribution   : num [1:3] 0.164 0.138 0.182
#>  ..  ..$ limiting_component       : chr [1:3] "respiration" "respiration" "respiration"
#>  ..  ..$ limiting_component_score : num [1:3] 0.48 0.31 0.73
#>  ..  ..$ limiting_pressure        : num [1:3] 0.104 0.138 0.054
#>  @ tables  : List of 4
#>  .. $ components :'data.frame':  15 obs. of  4 variables:
#>  ..  ..$ sample_id: chr [1:15] "M01" "M01" "M01" "M01" ...
#>  ..  ..$ component: chr [1:15] "soc" "aggregate_stability" "respiration" "bulk_density" ...
#>  ..  ..$ score    : num [1:15] 0.82 0.76 0.48 0.62 0.72 0.67 0.58 0.31 0.44 0.69 ...
#>  ..  ..$ condition: chr [1:15] "good" "good" "low" "moderate" ...
#>  .. $ drivers    :'data.frame':  15 obs. of  11 variables:
#>  ..  ..$ sample_id            : chr [1:15] "M01" "M01" "M01" "M01" ...
#>  ..  ..$ component            : chr [1:15] "soc" "aggregate_stability" "respiration" "bulk_density" ...
#>  ..  ..$ score                : num [1:15] 0.82 0.76 0.48 0.62 0.72 0.67 0.58 0.31 0.44 0.69 ...
#>  ..  ..$ nominal_weight       : num [1:15] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 ...
#>  ..  ..$ available_weight_mass: num [1:15] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:15] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 ...
#>  ..  ..$ attained_contribution: num [1:15] 0.164 0.152 0.096 0.124 0.144 0.134 0.116 0.062 0.088 0.138 ...
#>  ..  ..$ limiting_pressure    : num [1:15] 0.036 0.048 0.104 0.076 0.056 0.066 0.084 0.138 0.112 0.062 ...
#>  ..  ..$ attained_rank        : int [1:15] 1 2 5 4 3 2 3 5 4 1 ...
#>  ..  ..$ limiting_rank        : int [1:15] 5 4 1 2 3 4 3 1 2 5 ...
#>  ..  ..$ interpretation       : chr [1:15] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  .. $ limitations:'data.frame':  9 obs. of  12 variables:
#>  ..  ..$ sample_id            : chr [1:9] "M01" "M01" "M01" "M02" ...
#>  ..  ..$ component            : chr [1:9] "respiration" "bulk_density" "ph" "respiration" ...
#>  ..  ..$ score                : num [1:9] 0.48 0.62 0.72 0.31 0.44 0.58 0.73 0.78 0.8
#>  ..  ..$ nominal_weight       : num [1:9] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2
#>  ..  ..$ available_weight_mass: num [1:9] 1 1 1 1 1 1 1 1 1
#>  ..  ..$ weight               : num [1:9] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2
#>  ..  ..$ attained_contribution: num [1:9] 0.096 0.124 0.144 0.062 0.088 0.116 0.146 0.156 0.16
#>  ..  ..$ limiting_pressure    : num [1:9] 0.104 0.076 0.056 0.138 0.112 0.084 0.054 0.044 0.04
#>  ..  ..$ attained_rank        : int [1:9] 5 4 3 5 4 3 5 4 3
#>  ..  ..$ limiting_rank        : int [1:9] 1 2 3 1 2 3 1 2 3
#>  ..  ..$ interpretation       : chr [1:9] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  ..  ..$ below_threshold      : logi [1:9] TRUE FALSE FALSE TRUE TRUE FALSE ...
#>  .. $ uncertainty:'data.frame':  0 obs. of  0 variables
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/Rtmp5cqceP/soil-health-report-236a69bf1aa7.html"
#>  .. $ format: chr "html"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "html"
#>  @ metadata: List of 6
#>  .. $ package_version    : chr "1.2.0"
#>  .. $ created            : chr "2026-12-23 03:14:43 UTC"
#>  .. $ source             : chr "diagnostic_report"
#>  .. $ provenance_version : int 1
#>  .. $ title              : chr "agriSoilHealth diagnostic report"
#>  .. $ self_contained_html: logi TRUE
file.info(c(report_md, report_html))$size
#> [1]  7586 11362
head(readLines(report_md, warn = FALSE), 8)
#> [1] "# agriSoilHealth diagnostic report"                                                                                                                                                                                                                                 
#> [2] ""                                                                                                                                                                                                                                                                   
#> [3] "This report preserves the component profile and does not manufacture an integrated index. Diagnostic drivers are descriptive attributions, not causal effects. Displayed numbers are rounded for reading; the CSV export bundle keeps complete, unformatted values."
#> [4] ""                                                                                                                                                                                                                                                                   
#> [5] "## Integrated diagnosis"                                                                                                                                                                                                                                            
#> [6] ""                                                                                                                                                                                                                                                                   
#> [7] "| sample_id | n_components | profile_completeness | overall_score | index_n_features | index_completeness | overall_condition | overall_basis |"                                                                                                                    
#> [8] "| --- | --- | --- | --- | --- | --- | --- | --- |"
```

Displayed numbers in the report are rounded for reading (scores to 3
decimals), long tables declare how many rows are shown and omitted
instead of truncating silently, and any `scenario_*` columns are renamed
and labelled as weight-sensitivity ranges, not sampling confidence
intervals; this diagnosis has no such columns, so no sensitivity label
appears. The CSV export below stays complete and unformatted. What not
to conclude: a rounded displayed value is not the stored value, and an
omitted-row note means the full table must be read from the export, not
guessed from the report.

DOCX and PDF rendering are optional and use `rmarkdown` plus the local
Pandoc and, for PDF, LaTeX toolchain, so they remain `eval=FALSE` here
and are declared as optional-dependency routes:

``` r

soilhealth_report(d, format = "docx", file = "soil-health-report.docx")
soilhealth_report(d, format = "pdf", file = "soil-health-report.pdf")
```

## Static dashboard

``` r

dashboard_file <- tempfile("soil-health-dashboard-", fileext = ".html")
soilhealth_dashboard(d, file = dashboard_file, overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: List of 1
#>  .. $ diagnosis:'data.frame':    3 obs. of  8 variables:
#>  ..  ..$ sample_id           : chr [1:3] "M01" "M02" "M03"
#>  ..  ..$ n_components        : int [1:3] 5 5 5
#>  ..  ..$ profile_completeness: num [1:3] 1 1 1
#>  ..  ..$ overall_score       : num [1:3] 0.68 0.538 0.812
#>  ..  ..$ index_n_features    : num [1:3] 5 5 5
#>  ..  ..$ index_completeness  : num [1:3] 1 1 1
#>  ..  ..$ overall_condition   : chr [1:3] "moderate" "moderate" "good"
#>  ..  ..$ overall_basis       : chr [1:3] "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean"
#>  @ tables  : List of 2
#>  .. $ drivers    :'data.frame':  15 obs. of  11 variables:
#>  ..  ..$ sample_id            : chr [1:15] "M01" "M01" "M01" "M01" ...
#>  ..  ..$ component            : chr [1:15] "soc" "aggregate_stability" "respiration" "bulk_density" ...
#>  ..  ..$ score                : num [1:15] 0.82 0.76 0.48 0.62 0.72 0.67 0.58 0.31 0.44 0.69 ...
#>  ..  ..$ nominal_weight       : num [1:15] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 ...
#>  ..  ..$ available_weight_mass: num [1:15] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:15] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 ...
#>  ..  ..$ attained_contribution: num [1:15] 0.164 0.152 0.096 0.124 0.144 0.134 0.116 0.062 0.088 0.138 ...
#>  ..  ..$ limiting_pressure    : num [1:15] 0.036 0.048 0.104 0.076 0.056 0.066 0.084 0.138 0.112 0.062 ...
#>  ..  ..$ attained_rank        : int [1:15] 1 2 5 4 3 2 3 5 4 1 ...
#>  ..  ..$ limiting_rank        : int [1:15] 5 4 1 2 3 4 3 1 2 5 ...
#>  ..  ..$ interpretation       : chr [1:15] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  .. $ limitations:'data.frame':  9 obs. of  12 variables:
#>  ..  ..$ sample_id            : chr [1:9] "M01" "M01" "M01" "M02" ...
#>  ..  ..$ component            : chr [1:9] "respiration" "bulk_density" "ph" "respiration" ...
#>  ..  ..$ score                : num [1:9] 0.48 0.62 0.72 0.31 0.44 0.58 0.73 0.78 0.8
#>  ..  ..$ nominal_weight       : num [1:9] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2
#>  ..  ..$ available_weight_mass: num [1:9] 1 1 1 1 1 1 1 1 1
#>  ..  ..$ weight               : num [1:9] 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2 0.2
#>  ..  ..$ attained_contribution: num [1:9] 0.096 0.124 0.144 0.062 0.088 0.116 0.146 0.156 0.16
#>  ..  ..$ limiting_pressure    : num [1:9] 0.104 0.076 0.056 0.138 0.112 0.084 0.054 0.044 0.04
#>  ..  ..$ attained_rank        : int [1:9] 5 4 3 5 4 3 5 4 3
#>  ..  ..$ limiting_rank        : int [1:9] 1 2 3 1 2 3 1 2 3
#>  ..  ..$ interpretation       : chr [1:9] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  ..  ..$ below_threshold      : logi [1:9] TRUE FALSE FALSE TRUE TRUE FALSE ...
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/Rtmp5cqceP/soil-health-dashboard-236a49b06eb8.html"
#>  .. $ format: chr "dashboard"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "dashboard"
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:14:43 UTC"
#>  .. $ source            : chr "diagnostic_dashboard"
#>  .. $ provenance_version: int 1
#>  .. $ title             : chr "agriSoilHealth diagnostic dashboard"
#>  .. $ interactive       : logi FALSE
#>  .. $ self_contained    : logi TRUE
file.info(dashboard_file)$size
#> [1] 10066
```

The dashboard is a static, self-contained audit snapshot. It is not a
reactive application and does not add hidden recalculation.

## Export

``` r

export_dir <- tempfile("soil-health-export-")
export_rds <- tempfile("soil-health-diagnosis-", fileext = ".rds")
soilhealth_export(d, export_dir, format = "csv_bundle", overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: list()
#>  @ tables  : list()
#>  @ files   : 'data.frame':   6 obs. of  3 variables:
#>  .. $ path  : chr  "/tmp/Rtmp5cqceP/soil-health-export-236a734faa12/diagnosis.csv" "/tmp/Rtmp5cqceP/soil-health-export-236a734faa12/components.csv" "/tmp/Rtmp5cqceP/soil-health-export-236a734faa12/drivers.csv" "/tmp/Rtmp5cqceP/soil-health-export-236a734faa12/limitations.csv" ...
#>  .. $ format: chr  "csv" "csv" "csv" "csv" ...
#>  .. $ exists: logi  TRUE TRUE TRUE TRUE TRUE TRUE
#>  @ format  : chr "export_bundle"
#>  @ metadata: List of 5
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:14:43 UTC"
#>  .. $ source            : chr "interoperability_export"
#>  .. $ provenance_version: int 1
#>  .. $ export_format     : chr "csv_bundle"
soilhealth_export(d, export_rds, format = "rds", overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: list()
#>  @ tables  : list()
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/Rtmp5cqceP/soil-health-diagnosis-236a1c826857.rds"
#>  .. $ format: chr "rds"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "export_bundle"
#>  @ metadata: List of 5
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:14:43 UTC"
#>  .. $ source            : chr "interoperability_export"
#>  .. $ provenance_version: int 1
#>  .. $ export_format     : chr "rds"
sort(list.files(export_dir))
#> [1] "components.csv"      "diagnosis.csv"       "drivers.csv"        
#> [4] "EXPORT_MANIFEST.txt" "limitations.csv"     "provenance.csv"
file.info(export_rds)$size
#> [1] 5824
```

The CSV bundle preserves diagnosis, components, drivers, limitations,
uncertainty, and provenance as separate files. The RDS route preserves
the full typed R object.

## Recommended reporting sequence

A defensible workflow is therefore:

1.  validate sampling and experimental structure;
2.  harmonise methods and units;
3.  define context and reference populations;
4.  score indicators transparently;
5.  evaluate redundancy and MDS stability when reduction is needed;
6.  report soil-function profiles;
7.  create an integrated index only if scientifically justified;
8.  carry experimental, temporal, spatial, and biological uncertainty
    through the appropriate layer;
9.  diagnose limitations and diagnostic contributions;
10. export or report the complete auditable result.
