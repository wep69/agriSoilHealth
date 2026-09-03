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
#>                                                                                                                                                                                                      explanation
#> 1 Explicit overall index = 0.680 (moderate). Strongest attained component(s): soc. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
#> 2  Explicit overall index = 0.538 (moderate). Strongest attained component(s): ph. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
#> 3     Explicit overall index = 0.812 (good). Strongest attained component(s): soc. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
```

The explanation is deliberately concise and always includes the
non-causal interpretation of component attribution.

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
#> 1                              1.0.0
#> 2            2026-09-03 04:38:00 UTC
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
reporting framework.

``` r

soilhealth_report(d, format = "markdown", file = "soil-health-report.md")
soilhealth_report(d, format = "html", file = "soil-health-report.html")
```

DOCX and PDF rendering are optional and use `rmarkdown` plus the local
Pandoc and, for PDF, LaTeX toolchain.

``` r

soilhealth_report(d, format = "docx", file = "soil-health-report.docx")
soilhealth_report(d, format = "pdf", file = "soil-health-report.pdf")
```

## Static dashboard

``` r

soilhealth_dashboard(d, file = "soil-health-dashboard.html")
```

The dashboard is a static, self-contained audit snapshot. It is not a
reactive application and does not add hidden recalculation.

## Export

``` r

soilhealth_export(d, "soil-health-export", format = "csv_bundle")
soilhealth_export(d, "soil-health-diagnosis.rds", format = "rds")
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
