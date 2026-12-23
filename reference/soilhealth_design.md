# Declare Experimental and Monitoring Design Semantics

Records design semantics without fitting an inferential model. This
prevents measurement rows, subsamples, and repeated observations from
being mistaken for independent experimental replicates.

## Usage

``` r
soilhealth_design(data, treatment = NULL, block = NULL, plot = NULL,
  replicate = NULL, time = NULL, site = NULL, sample_unit = "sample_id",
  coordinates = NULL, repeated = NULL, metadata = list())
```

## Arguments

- data:

  A data frame or `SoilHealthData` object.

- treatment, block, plot, replicate, time, site:

  Optional column names.

- sample_unit:

  Column identifying the independent or persistent observational unit.

- coordinates:

  Optional pair of coordinate column names.

- repeated:

  Logical or `NULL` for conservative inference from time and sample
  unit.

- metadata:

  Optional design metadata.

## Value

A `SoilHealthDesign` object.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_data](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md),
[soilhealth_inference](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md),
[soilhealth_plan](https://wep69.github.io/agriSoilHealth/reference/soilhealth_plan.md)

## Examples

``` r
d <- data.frame(sample_id = c("P1Y1", "P1Y2"), indicator = "ph",
  value = c(5.8, 5.9), unit = "pH", plot = "P1", time = c("Y1", "Y2"))
x <- soilhealth_data(d)
a <- soilhealth_design(x, plot = "plot", time = "time", sample_unit = "plot")
a@repeated
#> [1] TRUE

a2 <- soilhealth_design(x, plot = "plot", sample_unit = "plot", repeated = FALSE)
a2@metadata$n_sample_units
#> [1] 1
```
