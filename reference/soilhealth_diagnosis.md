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

  Number of leading components retained or explained.

- threshold:

  Limitation threshold in the closed interval zero to one.

- id:

  Optional diagnosis identifiers to explain.

## Value

`soilhealth_diagnose()` returns `SoilHealthDiagnosis`; the other
functions return plain data frames.

## Details

The term driver refers to diagnostic attribution. It does not imply
causal influence. Overall condition is reported only when an explicit
integrated index is supplied. Categorical condition labels are not
assigned unless the user explicitly supplies thresholds and labels.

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
#>                                                                                                                                                                                                                                   explanation
#> 1 No integrated index was supplied; interpretation remains profile based. Strongest attained component(s): soc. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
#> 2 No integrated index was supplied; interpretation remains profile based. Strongest attained component(s): soc. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
```
