# Soil Health Indicator Registry

Defines indicator semantics separately from future threshold and scoring
rules. The initial registry spans physical, chemical, carbon,
biological, microbiological, and inherent domains.

## Usage

``` r
soilhealth_indicator(name, domain, functions, unit, unit_dimension,
  direction = c("more", "less", "optimum", "range", "context", "none"),
  context = character(), description = "", aliases = character())

soilhealth_indicators(domain = NULL, names_only = FALSE)

soilhealth_register(indicator, overwrite = FALSE)

soilhealth_function_map(registry = soilhealth_indicators())
```

## Arguments

- name:

  Canonical snake_case indicator name.

- domain:

  Indicator domain.

- functions:

  Soil functions informed by the indicator.

- unit:

  Preferred measurement unit.

- unit_dimension:

  Physical dimension for safe conversion.

- direction:

  Interpretation-direction metadata.

- context:

  Context variables relevant to interpretation.

- description:

  Short description.

- aliases:

  Alternative names.

- names_only:

  Return only canonical names.

- indicator:

  A `SoilHealthIndicator` object.

- overwrite:

  Allow session-local replacement of an existing canonical indicator.

- registry:

  Indicator registry to map to soil functions.

## Value

A `SoilHealthIndicator`, a registry data frame, an invisible updated
registry, or a long indicator-function map, depending on the function.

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

[soilhealth_units](https://wep69.github.io/agriSoilHealth/reference/soilhealth_units.md),
[soilhealth_scoring](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md),
[soilhealth_biology](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)

## Examples

``` r
soilhealth_indicators(domain = "physical")
#>                     name   domain preferred_unit     unit_dimension direction
#> 1           bulk_density physical         Mg m-3       bulk_density      less
#> 2         total_porosity physical              % proportion_percent      more
#> 3    aggregate_stability physical              % proportion_percent      more
#> 4      infiltration_rate physical         mm h-1  infiltration_rate      more
#> 5 penetration_resistance physical            MPa           pressure      less
#>      functions      context                                       description
#> 1 rooting,.... texture,....                         Dry bulk density of soil.
#> 2 rooting,.... texture,....      Total pore volume expressed as a percentage.
#> 3 soil_str.... texture,.... Fraction or percentage of stable soil aggregates.
#> 4 water_re.... texture,....                          Water infiltration rate.
#> 5      rooting texture,....             Mechanical resistance to penetration.
#>        aliases
#> 1           bd
#> 2     porosity
#> 3          was
#> 4 infiltration
#> 5           pr
soilhealth_indicators(names_only = TRUE)[1:5]
#> [1] "bulk_density"           "total_porosity"         "aggregate_stability"   
#> [4] "infiltration_rate"      "penetration_resistance"
head(soilhealth_function_map())
#>             indicator   domain    function_name
#> 1        bulk_density physical          rooting
#> 2        bulk_density physical water_regulation
#> 3      total_porosity physical          rooting
#> 4      total_porosity physical water_regulation
#> 5 aggregate_stability physical   soil_structure
#> 6 aggregate_stability physical water_regulation

z <- soilhealth_indicator("custom_marker", "biological", "biological_activity",
  "marker unit", "project_marker", direction = "more",
  description = "A project-specific marker.")
soilhealth_register(z)
"custom_marker" 
#> [1] "custom_marker"
```
