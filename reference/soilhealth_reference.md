# Construct and Query Context-Aware Soil Health References

Constructs empirical comparison populations while preserving units,
context, sample size, and provenance. A reference population is not
treated as an agronomic sufficiency threshold.

## Usage

``` r
soilhealth_reference(
  x,
  type = c("local", "group", "paired", "historical", "user"),
  reference_data = NULL,
  group = NULL,
  reference = NULL,
  strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
  min_n = 5L,
  probs = c(0.05, 0.25, 0.5, 0.75, 0.95),
  harmonize = FALSE,
  metadata = list()
)

soilhealth_reference_local(
  x,
  strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
  min_n = 5L,
  probs = c(0.05, 0.25, 0.5, 0.75, 0.95),
  harmonize = FALSE,
  metadata = list()
)

soilhealth_reference_group(
  x,
  group,
  reference,
  strata = c("texture", "depth_top", "depth_bottom", "depth_unit"),
  min_n = 5L,
  probs = c(0.05, 0.25, 0.5, 0.75, 0.95),
  harmonize = FALSE,
  metadata = list()
)

soilhealth_benchmark(reference, indicator = NULL, context = list(), eligible_only = FALSE)

soilhealth_percentile(x, reference, ties = c("midrank", "upper", "lower"))
```

## Arguments

- x:

  Study data as a data frame or `SoilHealthData` object.

- type:

  Reference type.

- reference_data:

  External reference data for paired, historical, or user references.

- group:

  Column identifying groups in the study data.

- reference:

  For group construction, values defining the reference group; for
  benchmark functions, a `SoilHealthReference` object.

- strata:

  Context columns defining comparable empirical strata.

- min_n:

  Minimum reference observations required for scoring.

- probs:

  Quantiles retained in benchmark summaries.

- harmonize:

  Whether compatible registered units should be harmonised explicitly
  during reference construction.

- metadata:

  Optional provenance metadata.

- indicator:

  Optional indicator filter.

- context:

  Named list of stratum values used to filter benchmark summaries.

- eligible_only:

  Return only strata meeting `min_n`.

- ties:

  Convention used for empirical percentiles when values tie.

## Value

Reference constructors return `SoilHealthReference`.
`soilhealth_benchmark()` and `soilhealth_percentile()` return data
frames.

## Details

Mixed units are not pooled silently. Use
[`soilhealth_harmonize()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_units.md)
first or set `harmonize = TRUE` when conversions are registered and
scientifically appropriate. Reference strata below `min_n` remain
visible but are marked ineligible for scoring.

## References

Cornell Soil Health Program. *Comprehensive Assessment of Soil Health
(CASH) manual and report materials*. Cornell University.
<https://www.css.cornell.edu/extension/soil-health/report.pdf>

Soil Management Assessment Framework (SMAF) literature: indicator
selection, non-linear scoring curves adjusted by site factors, and
integration into an index; reviewed in the reference notes shipped with
the package.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_context](https://wep69.github.io/agriSoilHealth/reference/soilhealth_context.md),
[soilhealth_scoring](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md),
[soilhealth_bayesian](https://wep69.github.io/agriSoilHealth/reference/soilhealth_bayesian.md)

## Examples

``` r
d <- data.frame(
  sample_id = paste0("S", 1:6), indicator = "soc", value = 10:15,
  unit = "g kg-1", texture = "clay", depth_top = 0, depth_bottom = 10,
  depth_unit = "cm", treatment = rep(c("A", "B"), each = 3)
)
r1 <- soilhealth_reference_local(d, min_n = 3)
soilhealth_benchmark(r1, "soc")
#>   indicator texture depth_top depth_bottom depth_unit   unit n mean       sd
#> 1       soc    clay         0           10         cm g kg-1 6 12.5 1.870829
#>   min max  q050  q250 q500  q750  q950 eligible
#> 1  10  15 10.25 11.25 12.5 13.75 14.75     TRUE
soilhealth_percentile(d, r1)
#>   row percentile reference_n reference_unit eligible status
#> 1   1 0.08333333           6         g kg-1     TRUE     ok
#> 2   2 0.25000000           6         g kg-1     TRUE     ok
#> 3   3 0.41666667           6         g kg-1     TRUE     ok
#> 4   4 0.58333333           6         g kg-1     TRUE     ok
#> 5   5 0.75000000           6         g kg-1     TRUE     ok
#> 6   6 0.91666667           6         g kg-1     TRUE     ok

r2 <- soilhealth_reference_group(d, group = "treatment", reference = "A", min_n = 3)
soilhealth_benchmark(r2, eligible_only = TRUE)
#>   indicator texture depth_top depth_bottom depth_unit   unit n mean sd min max
#> 1       soc    clay         0           10         cm g kg-1 3   11  1  10  12
#>   q050 q250 q500 q750 q950 eligible
#> 1 10.1 10.5   11 11.5 11.9     TRUE
soilhealth_percentile(d[d$treatment == "B", ], r2)
#>   row percentile reference_n reference_unit eligible status
#> 1   1          1           3         g kg-1     TRUE     ok
#> 2   2          1           3         g kg-1     TRUE     ok
#> 3   3          1           3         g kg-1     TRUE     ok

hist <- d
hist$value <- hist$value - 2
r3 <- soilhealth_reference(d, type = "historical", reference_data = hist, min_n = 3)
soilhealth_benchmark(r3, context = list(texture = "clay"))
#>   indicator texture depth_top depth_bottom depth_unit   unit n mean       sd
#> 1       soc    clay         0           10         cm g kg-1 6 10.5 1.870829
#>   min max q050 q250 q500  q750  q950 eligible
#> 1   8  13 8.25 9.25 10.5 11.75 12.75     TRUE
soilhealth_percentile(d, r3, ties = "upper")
#>   row percentile reference_n reference_unit eligible status
#> 1   1  0.5000000           6         g kg-1     TRUE     ok
#> 2   2  0.6666667           6         g kg-1     TRUE     ok
#> 3   3  0.8333333           6         g kg-1     TRUE     ok
#> 4   4  1.0000000           6         g kg-1     TRUE     ok
#> 5   5  1.0000000           6         g kg-1     TRUE     ok
#> 6   6  1.0000000           6         g kg-1     TRUE     ok
```
