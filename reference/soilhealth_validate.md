# Validate Soil Health Data and Apply Conservative Quality Control

Checks structural integrity, indicator and unit metadata, depth
intervals, duplicate measurement keys, method heterogeneity, and design
consistency. Quality control adds only conservative physical-range
checks plus explicitly user-supplied rules.

## Usage

``` r
soilhealth_validate(x, design = NULL, quiet = FALSE)

soilhealth_qc(x, rules = NULL)
```

## Arguments

- x:

  A data frame or `SoilHealthData` object.

- design:

  Optional `SoilHealthDesign` object.

- quiet:

  Suppress summary messages.

- rules:

  Optional named list of user-defined `c(min, max)` QC ranges.

## Value

A data frame of audit findings.

## Details

Built-in QC limits are not agronomic sufficiency thresholds and should
not be used to classify soil health status.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_data](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md),
[soilhealth_design](https://wep69.github.io/agriSoilHealth/reference/soilhealth_design.md),
[soilhealth_plan](https://wep69.github.io/agriSoilHealth/reference/soilhealth_plan.md)

## Examples

``` r
d <- data.frame(sample_id = "A", indicator = "ph", value = 6, unit = "pH")
soilhealth_validate(d, quiet = TRUE)
#> [1] severity  code      row       indicator message  
#> <0 rows> (or 0-length row.names)

bad <- data.frame(sample_id = "A", indicator = "ph", value = 15, unit = "pH")
soilhealth_qc(bad)
#>   severity              code row indicator
#> 1    error built_in_qc_range   1        ph
#>                                         message
#> 1 Value lies outside built_in QC range [0, 14].

soc <- data.frame(sample_id = "A", indicator = "soc", value = 250, unit = "g kg-1")
soilhealth_qc(soc, rules = list(soc = c(0, 200)))
#>   severity          code row indicator
#> 1  warning user_qc_range   1       soc
#>                                      message
#> 1 Value lies outside user QC range [0, 200].
```
