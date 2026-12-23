# Dimension-Safe Unit Conversion and Harmonisation

Converts only units with compatible physical dimensions and uses
registered indicator metadata to harmonise long-format soil
measurements.

## Usage

``` r
soilhealth_units()

soilhealth_convert(value, from, to, dimension = NULL)

soilhealth_harmonize(x, target_units = NULL,
  on_error = c("warn", "keep", "stop"))
```

## Arguments

- value:

  Numeric values to convert.

- from, to:

  Source and target unit labels.

- dimension:

  Optional physical dimension used to resolve ambiguity.

- x:

  A data frame or `SoilHealthData` object.

- target_units:

  Optional named character vector of indicator-specific target units.

- on_error:

  Behavior for incompatible or unsupported conversions.

## Value

`soilhealth_units()` returns the unit registry. `soilhealth_convert()`
returns numeric values. `soilhealth_harmonize()` returns the same broad
data type supplied as input.

## Details

These functions do not convert between analytical methods. Matching
dimensions are necessary for unit conversion but do not establish
laboratory-method equivalence.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_data](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md),
[soilhealth_indicators](https://wep69.github.io/agriSoilHealth/reference/soilhealth_indicators.md)

## Examples

``` r
soilhealth_convert(1.3, "g/cm3", "Mg m-3")
#> [1] 1.3
soilhealth_convert(1.5, "%", "g kg-1", dimension = "mass_fraction")
#> [1] 15
soilhealth_convert(10, "cmolc/kg", "mmolc kg-1")
#> [1] 100

x <- data.frame(sample_id = c("A", "B"), indicator = "soc",
  value = c(1.5, 18), unit = c("%", "g kg-1"))
soilhealth_harmonize(x)
#>   sample_id indicator value   unit
#> 1         A       soc    15 g kg-1
#> 2         B       soc    18 g kg-1

head(soilhealth_units())
#>         unit          dimension to_base  base_unit
#> 1    kg kg-1      mass_fraction   1e+00    kg kg-1
#> 2     g kg-1      mass_fraction   1e-03    kg kg-1
#> 3    mg kg-1      mass_fraction   1e-06    kg kg-1
#> 4          %      mass_fraction   1e-02    kg kg-1
#> 5          % proportion_percent   1e-02 proportion
#> 6 proportion proportion_percent   1e+00 proportion
```
