# Create and Manage Soil Health Data

Create typed long-format data and preserve sampling, depth, and
analytical provenance needed for later soil health interpretation.

## Usage

``` r
soilhealth_data(data, metadata = list(), normalize_indicators = TRUE)

soilhealth_dictionary()

soilhealth_metadata(x)

soilhealth_depth(x, top, bottom, unit = NULL, mode = c("exact", "contained", "overlap"))

soilhealth_method(x, indicator, method, laboratory = NULL, overwrite = FALSE)
```

## Arguments

- data:

  A data frame in long format.

- metadata:

  Optional named provenance metadata.

- normalize_indicators:

  Match recognised aliases to canonical names.

- x:

  A data frame or an agriSoilHealth object, as applicable.

- top, bottom:

  Requested soil depth boundaries.

- unit:

  Optional length unit for the requested interval: `m`, `cm`, or `mm`.

- mode:

  Depth selection rule.

- indicator:

  Indicator name.

- method:

  Analytical method label.

- laboratory:

  Optional laboratory label.

- overwrite:

  Whether existing non-missing provenance values may be replaced.

## Value

`soilhealth_data()` returns a `SoilHealthData` object.
`soilhealth_dictionary()` returns a data frame. `soilhealth_metadata()`
returns a list. Depth and method helpers return the same broad data type
supplied as input.

## Details

The required columns are `sample_id`, `indicator`, `value`, and `unit`.
Additional columns are preserved. When depth boundaries are present,
`depth_unit` is recommended and is required for unambiguous cross-study
interpretation. Optional `composite_id` and `subsample_id` preserve
sampling hierarchy. Depth selection never averages or extrapolates
values to a new interval.

## Examples

``` r
d <- data.frame(sample_id = c("S1", "S2"), indicator = c("soc", "soc"),
  value = c(1.5, 18), unit = c("%", "g kg-1"), depth_top = 0, depth_bottom = 10,
  depth_unit = "cm", composite_id = c("S1", "S2"))
x <- soilhealth_data(d)
soilhealth_dictionary()[1:6, ]
#>         column      type required                       role
#> 1    sample_id character     TRUE            sample identity
#> 2 composite_id character    FALSE composite-sample hierarchy
#> 3 subsample_id character    FALSE        subsample hierarchy
#> 4    indicator character     TRUE         indicator identity
#> 5        value   numeric     TRUE                measurement
#> 6         unit character     TRUE           measurement unit
soilhealth_metadata(x)
#> $package_version
#> [1] "1.0.0"
#> 
#> $created
#> [1] "2026-09-03 04:37:02 UTC"
#> 
#> $source
#> [1] "user"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $n_rows
#> [1] 2
#> 
#> $n_samples
#> [1] 2
#> 
#> $n_indicators
#> [1] 1
#> 

x10 <- soilhealth_depth(x, 0, 10, unit = "cm")
nrow(x10@data)
#> [1] 2

p <- data.frame(sample_id = "S1", indicator = "ph", value = 6, unit = "pH")
soilhealth_method(p, "ph", "1:2.5 soil:water", laboratory = "Example laboratory")
#>   sample_id indicator value unit           method         laboratory
#> 1        S1        ph     6   pH 1:2.5 soil:water Example laboratory
```
