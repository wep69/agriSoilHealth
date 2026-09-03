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
```
