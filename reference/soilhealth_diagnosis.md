# Integrated and Explainable Soil Health Diagnosis

Build an auditable diagnosis from bounded component scores, quantify
weighted diagnostic contributions and deficits, identify limiting
components, and produce concise non-causal explanations.

## Usage

``` r
soilhealth_diagnose(x, index = NULL, uncertainty = NULL, id_col = "sample_id",
  thresholds = NULL, labels = NULL,
  weights = NULL, limit_threshold = 0.50, top_n = 3L)

soilhealth_drivers(x, weights = NULL, id_col = "sample_id", top_n = NULL)

soilhealth_limiting(x, threshold = 0.5, top_n = 3L, weights = NULL,
  id_col = "sample_id")

soilhealth_explain(x, id = NULL, top_n = 1L)
```

## Arguments

- x:

  Component scores or a `SoilHealthDiagnosis`, as required by the
  function.

- index:

  Optional explicit `SoilHealthIndex`. No overall index is generated
  implicitly.

- uncertainty:

  Optional aligned uncertainty result.

- id_col:

  Sampling-unit identifier.

- thresholds:

  Optional user-supplied strictly increasing score thresholds inside
  zero and one. No universal classification is applied when omitted.

- labels:

  Condition labels supplied together with \`thresholds\`, one more than
  the number of thresholds.

- weights:

  Optional non-negative component weights.

- limit_threshold:

  Score below which a component is flagged as below threshold.

- top_n:

  Number of leading components retained or explained. For
  `soilhealth_explain()`, the number of leading attained and limiting
  components mentioned in the text; the numeric columns always describe
  the single strongest and limiting component.

- threshold:

  Limitation threshold in the closed interval zero to one.

- id:

  Optional diagnosis identifiers to explain.

## Value

`soilhealth_diagnose()` returns `SoilHealthDiagnosis`; the other
functions return plain data frames. `soilhealth_explain()` keeps the
historical identifier and `explanation` columns first and adds the
numeric quantities behind the text: `overall_score`,
`overall_condition`, `nearest_threshold`, `distance_to_threshold`
(signed, `overall_score - nearest_threshold`), `sensitivity_lower`,
`sensitivity_upper`, `class_stable`, `n_components_present`,
`n_components_expected`, `completeness`, and the strongest/limiting
component names, scores, and diagnostic attributions
(`strongest_component`, `strongest_component_score`,
`strongest_contribution`, `limiting_component`,
`limiting_component_score`, `limiting_pressure`).

## Details

The term driver refers to diagnostic attribution. It does not imply
causal influence. Overall condition is reported only when an explicit
integrated index is supplied. Categorical condition labels are not
assigned unless the user explicitly supplies thresholds and labels.
`soilhealth_explain()` reports the nearest classification threshold and
the signed distance to it, the weight-sensitivity range and whether the
class is stable across it (a range crossing a threshold makes the class
unstable under weight perturbation), and component completeness; a
weight-sensitivity range is not a sampling confidence interval. Read the
numeric columns together with the explanation text, and do not conclude
that the strongest or limiting component caused the overall condition.

## References

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_interpretation](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md),
[soilhealth_report](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md),
[SoilHealthDiagnosis](https://wep69.github.io/agriSoilHealth/reference/SoilHealthDiagnosis.md)

## Examples

``` r
s <- data.frame(
  sample_id = rep(c("A", "B"), each = 3),
  indicator = rep(c("soc", "respiration", "aggregate_stability"), 2),
  score = c(0.8, 0.4, 0.7, 0.6, 0.3, 0.5)
)
d <- soilhealth_diagnose(s)
soilhealth_limiting(s, top_n = 2)
#>   sample_id           component score nominal_weight available_weight_mass
#> 1         A         respiration   0.4      0.3333333                     1
#> 2         A aggregate_stability   0.7      0.3333333                     1
#> 3         B         respiration   0.3      0.3333333                     1
#> 4         B aggregate_stability   0.5      0.3333333                     1
#>      weight attained_contribution limiting_pressure attained_rank limiting_rank
#> 1 0.3333333             0.1333333         0.2000000             3             1
#> 2 0.3333333             0.2333333         0.1000000             2             2
#> 3 0.3333333             0.1000000         0.2333333             3             1
#> 4 0.3333333             0.1666667         0.1666667             2             2
#>                      interpretation below_threshold
#> 1 diagnostic_attribution_not_causal            TRUE
#> 2 diagnostic_attribution_not_causal           FALSE
#> 3 diagnostic_attribution_not_causal            TRUE
#> 4 diagnostic_attribution_not_causal           FALSE
soilhealth_explain(d)
#>   sample_id
#> 1         A
#> 2         B
#>                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           explanation
#> 1 No integrated index was supplied; interpretation remains profile based. No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (3 of 3 components present). Strongest attained component(s): soc (score 0.800, attained contribution 0.267). Largest diagnostic limitation(s): respiration (score 0.400, limiting pressure 0.200). Component attributions are descriptive diagnostics and are not causal effects.
#> 2 No integrated index was supplied; interpretation remains profile based. No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (3 of 3 components present). Strongest attained component(s): soc (score 0.600, attained contribution 0.200). Largest diagnostic limitation(s): respiration (score 0.300, limiting pressure 0.233). Component attributions are descriptive diagnostics and are not causal effects.
#>   overall_score                overall_condition nearest_threshold
#> 1            NA profile_only_no_integrated_index                NA
#> 2            NA profile_only_no_integrated_index                NA
#>   distance_to_threshold sensitivity_lower sensitivity_upper class_stable
#> 1                    NA                NA                NA           NA
#> 2                    NA                NA                NA           NA
#>   n_components_present n_components_expected completeness strongest_component
#> 1                    3                     3            1                 soc
#> 2                    3                     3            1                 soc
#>   strongest_component_score strongest_contribution limiting_component
#> 1                       0.8              0.2666667        respiration
#> 2                       0.6              0.2000000        respiration
#>   limiting_component_score limiting_pressure
#> 1                      0.4         0.2000000
#> 2                      0.3         0.2333333

soilhealth_drivers(s)
#>   sample_id           component score nominal_weight available_weight_mass
#> 1         A                 soc   0.8      0.3333333                     1
#> 2         A         respiration   0.4      0.3333333                     1
#> 3         A aggregate_stability   0.7      0.3333333                     1
#> 4         B                 soc   0.6      0.3333333                     1
#> 5         B         respiration   0.3      0.3333333                     1
#> 6         B aggregate_stability   0.5      0.3333333                     1
#>      weight attained_contribution limiting_pressure attained_rank limiting_rank
#> 1 0.3333333             0.2666667        0.06666667             1             3
#> 2 0.3333333             0.1333333        0.20000000             3             1
#> 3 0.3333333             0.2333333        0.10000000             2             2
#> 4 0.3333333             0.2000000        0.13333333             1             3
#> 5 0.3333333             0.1000000        0.23333333             3             1
#> 6 0.3333333             0.1666667        0.16666667             2             2
#>                      interpretation
#> 1 diagnostic_attribution_not_causal
#> 2 diagnostic_attribution_not_causal
#> 3 diagnostic_attribution_not_causal
#> 4 diagnostic_attribution_not_causal
#> 5 diagnostic_attribution_not_causal
#> 6 diagnostic_attribution_not_causal
```
