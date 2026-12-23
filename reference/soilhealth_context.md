# Audit Soil Health Interpretation Context

Audits contextual variables needed for defensible construction and
interpretation of soil health reference populations. No thresholds are
generated.

## Usage

``` r
soilhealth_context(
  x,
  variables = c("soil_class", "texture", "depth_top", "depth_bottom",
                "depth_unit", "crop", "system", "site"),
  require = NULL
)
```

## Arguments

- x:

  A data frame or `SoilHealthData` object.

- variables:

  Context columns to audit.

- require:

  Optional context columns that must be present.

## Value

A data frame reporting availability, missingness, and distinct-value
counts.

## References

Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped with
the package.

Cornell Soil Health Program. *Comprehensive Assessment of Soil Health
(CASH) manual and report materials*. Cornell University.
<https://www.css.cornell.edu/extension/soil-health/report.pdf>

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_reference](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md),
[soilhealth_scoring](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)

## Examples

``` r
d <- data.frame(sample_id = "S1", indicator = "soc", value = 15, unit = "g kg-1",
  texture = "clay", depth_top = 0, depth_bottom = 10, depth_unit = "cm")
soilhealth_context(d)
#>       variable available n_missing proportion_missing n_unique values_preview
#> 1   soil_class     FALSE         1                  1        0               
#> 2      texture      TRUE         0                  0        1           clay
#> 3    depth_top      TRUE         0                  0        1              0
#> 4 depth_bottom      TRUE         0                  0        1             10
#> 5   depth_unit      TRUE         0                  0        1             cm
#> 6         crop     FALSE         1                  1        0               
#> 7       system     FALSE         1                  1        0               
#> 8         site     FALSE         1                  1        0               
soilhealth_context(d, variables = c("texture", "soil_class"))
#>     variable available n_missing proportion_missing n_unique values_preview
#> 1    texture      TRUE         0                  0        1           clay
#> 2 soil_class     FALSE         1                  1        0               
soilhealth_context(d, require = c("texture", "depth_unit"))
#>       variable available n_missing proportion_missing n_unique values_preview
#> 1   soil_class     FALSE         1                  1        0               
#> 2      texture      TRUE         0                  0        1           clay
#> 3    depth_top      TRUE         0                  0        1              0
#> 4 depth_bottom      TRUE         0                  0        1             10
#> 5   depth_unit      TRUE         0                  0        1             cm
#> 6         crop     FALSE         1                  1        0               
#> 7       system     FALSE         1                  1        0               
#> 8         site     FALSE         1                  1        0               
```
