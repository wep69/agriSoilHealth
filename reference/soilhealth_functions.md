# Map Indicators to Soil Functions and Calculate Function Scores

Aggregates transparent indicator scores into interpretable soil-function
profiles while retaining the contributing indicators and optional MDS
filter.

## Usage

``` r
soilhealth_function(name, indicators, weights = NULL, description = "")

soilhealth_function_score(x, mapping = NULL, mds = NULL,
  id_col = "sample_id", method = c("weighted_mean", "geometric", "minimum"),
  min_indicators = 1L, require_ok = TRUE)

soilhealth_functions(x, mapping = NULL, mds = NULL,
  id_col = "sample_id", method = c("weighted_mean", "geometric", "minimum"),
  min_indicators = 1L, require_ok = TRUE)

soilhealth_function_profile(x, by = NULL)

soilhealth_multifunction(x, threshold = 0.7, id_col = "sample_id",
  min_functions = 2L)
```

## Arguments

- name:

  Soil-function name.

- indicators:

  Indicators contributing to a function.

- weights:

  Optional positive mapping weights.

- description:

  Optional function description.

- x:

  Indicator scores or a `SoilHealthFunctions` object, according to the
  function.

- mapping:

  Indicator-to-function mapping. The registry mapping is the default.

- mds:

  Optional `SoilHealthMDS` restricting contributing indicators.

- id_col:

  Sampling-unit identifier.

- method:

  Function aggregation method.

- min_indicators:

  Minimum observed indicators required for a function score.

- require_ok:

  Retain only successful indicator scores.

- by:

  Optional grouping columns for a descriptive function profile.

- threshold:

  Threshold used for multifunctionality.

- min_functions:

  Minimum functions required for a multifunctionality summary.

## Value

`soilhealth_function()` returns a mapping data frame.
`soilhealth_function_score()` and `soilhealth_functions()` return a
`SoilHealthFunctions` object. Profile and multifunctionality helpers
return data frames.

## Details

A single indicator may inform more than one soil function. Function
scores are therefore not assumed to be statistically independent.
Multifunctionality is a descriptive summary and should be interpreted
together with the complete function profile.

## References

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped with
the package.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_mds](https://wep69.github.io/agriSoilHealth/reference/soilhealth_mds.md),
[soilhealth_index](https://wep69.github.io/agriSoilHealth/reference/soilhealth_index.md),
[soilhealth_indicators](https://wep69.github.io/agriSoilHealth/reference/soilhealth_indicators.md)

## Examples

``` r
d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), 2),
  score = c(0.8, 0.7, 0.6, 0.9, 0.8, 0.7))
f <- soilhealth_functions(d)
soilhealth_function_profile(f)
#>         function_name n mean         sd median  min  max
#> 1 biological_activity 2 0.65 0.07071068   0.65 0.60 0.70
#> 2      carbon_cycling 2 0.75 0.07071068   0.75 0.70 0.80
#> 3      soil_structure 2 0.80 0.07071068   0.80 0.75 0.85
#> 4    water_regulation 2 0.80 0.07071068   0.80 0.75 0.85
soilhealth_multifunction(f, threshold = 0.7)
#>   sample_id n_functions mean_function_score multifunction_fraction threshold
#> 1        S1           4                 0.7                   0.75       0.7
#> 2        S2           4                 0.8                   1.00       0.7
m <- soilhealth_function("carbon_support", c("soc", "respiration"), c(2, 1))
soilhealth_function_score(d, mapping = m)
#> <agriSoilHealth::SoilHealthFunctions>
#>  @ scores  : 'data.frame':   2 obs. of  5 variables:
#>  .. $ sample_id     : chr  "S1" "S2"
#>  .. $ function_name : chr  "carbon_support" "carbon_support"
#>  .. $ function_score: num  0.733 0.833
#>  .. $ n_indicators  : int  2 2
#>  .. $ indicators    : chr  "respiration;soc" "respiration;soc"
#>  @ mapping : 'data.frame':   2 obs. of  4 variables:
#>  .. $ function_name: chr  "carbon_support" "carbon_support"
#>  .. $ indicator    : chr  "soc" "respiration"
#>  .. $ weight       : num  0.667 0.333
#>  .. $ description  : chr  "" ""
#>  @ method  : chr "weighted_mean"
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:18:08 UTC"
#>  .. $ source            : chr "soil_functions"
#>  .. $ provenance_version: int 1
#>  .. $ id_col            : chr "sample_id"
#>  .. $ min_indicators    : int 1
#>  .. $ mds_method        : chr NA
```
