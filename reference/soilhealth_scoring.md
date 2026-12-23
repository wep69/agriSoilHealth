# Transparent Indicator-Level Soil Health Scoring

Scores individual indicators with explicit anchors or context-aware
empirical references. Indicator-level scoring remains separate from the
optional MDS, soil-function, and integrated-index layer introduced in
version 0.3.0.

## Usage

``` r
soilhealth_score(
  x,
  method = c("percentile", "rules"),
  reference = NULL,
  rules = NULL,
  direction = NULL,
  ties = c("midrank", "upper", "lower"),
  metadata = list()
)

soilhealth_score_more(value, low, high, curve = c("linear", "logistic"), steepness = 8,
  clamp = TRUE)

soilhealth_score_less(value, low, high, curve = c("linear", "logistic"), steepness = 8,
  clamp = TRUE)

soilhealth_score_optimum(value, optimum, tolerance, shape = c("triangular", "gaussian"))

soilhealth_score_range(value, outer_low, ideal_low, ideal_high, outer_high)

soilhealth_score_fuzzy(value, a, b, c, d)

soilhealth_score_reference(x, reference, direction = NULL,
  ties = c("midrank", "upper", "lower"))

soilhealth_score_custom(value, fun, ..., clamp = TRUE)
```

## Arguments

- x:

  Study data.

- method:

  Percentile-reference scoring or explicit rules.

- reference:

  A `SoilHealthReference` object for percentile scoring.

- rules:

  Named list of explicit indicator scoring rules.

- direction:

  Optional direction override for percentile scoring.

- ties:

  Empirical-percentile convention.

- metadata:

  Optional provenance metadata.

- value:

  Numeric indicator values.

- low, high:

  Anchors for monotonic scoring.

- curve:

  Linear or logistic monotonic scoring.

- steepness:

  Logistic steepness.

- clamp:

  Constrain output to the interval from zero to one.

- optimum:

  Declared optimum.

- tolerance:

  Positive distance controlling decline from the optimum.

- shape:

  Triangular or Gaussian optimum response.

- outer_low, ideal_low, ideal_high, outer_high:

  Ordered anchors for a range score.

- a, b, c, d:

  Ordered trapezoidal fuzzy anchors.

- fun:

  User-defined scoring function.

- ...:

  Additional arguments passed to `fun`.

## Value

Scalar scoring helpers return numeric vectors.
`soilhealth_score_reference()` returns a row-aligned data frame.
`soilhealth_score()` returns a `SoilHealthScores` object.

## Details

Automatic percentile scoring is restricted to indicators declared
more-is-better or less-is-better. A reference distribution alone does
not define an agronomic optimum, so optimum and acceptable-range
indicators require an explicit scoring rule.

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
[soilhealth_context](https://wep69.github.io/agriSoilHealth/reference/soilhealth_context.md),
[soilhealth_index](https://wep69.github.io/agriSoilHealth/reference/soilhealth_index.md)

## Examples

``` r
soilhealth_score_more(c(10, 15, 20), low = 10, high = 20)
#> [1] 0.0 0.5 1.0
soilhealth_score_less(c(1.2, 1.4, 1.6), low = 1.2, high = 1.6)
#> [1] 1.0 0.5 0.0
soilhealth_score_more(c(10, 15, 20), low = 10, high = 20, curve = "logistic")
#> [1] 0.01798621 0.50000000 0.98201379

soilhealth_score_optimum(c(5, 6, 7), optimum = 6, tolerance = 1)
#> [1] 0 1 0
soilhealth_score_optimum(c(5, 6, 7), optimum = 6, tolerance = 1, shape = "gaussian")
#> [1] 0.6065307 1.0000000 0.6065307
soilhealth_score_range(c(4, 5.5, 6.2, 8), 4, 5.5, 6.5, 8)
#> [1] 0 1 1 0

soilhealth_score_fuzzy(c(0, 1, 2, 3, 4), 0, 1, 3, 4)
#> [1] 0 1 1 1 0
soilhealth_score_custom(c(0, 5, 10), function(x) x / 10)
#> [1] 0.0 0.5 1.0
soilhealth_score_custom(c(0, 10, 20), function(x, k) x / k, k = 10)
#> [1] 0 1 1

d <- data.frame(sample_id = paste0("S", 1:6), indicator = "soc", value = 10:15,
  unit = "g kg-1", texture = "clay", depth_top = 0, depth_bottom = 10,
  depth_unit = "cm")
ref <- soilhealth_reference_local(d, min_n = 3)
soilhealth_score_reference(d, ref)
#>   row indicator direction percentile      score reference_n reference_unit
#> 1   1       soc      more 0.08333333 0.08333333           6         g kg-1
#> 2   2       soc      more 0.25000000 0.25000000           6         g kg-1
#> 3   3       soc      more 0.41666667 0.41666667           6         g kg-1
#> 4   4       soc      more 0.58333333 0.58333333           6         g kg-1
#> 5   5       soc      more 0.75000000 0.75000000           6         g kg-1
#> 6   6       soc      more 0.91666667 0.91666667           6         g kg-1
#>   score_status
#> 1           ok
#> 2           ok
#> 3           ok
#> 4           ok
#> 5           ok
#> 6           ok
soilhealth_score(d, reference = ref)
#> <agriSoilHealth::SoilHealthScores>
#>  @ scores   : 'data.frame':  6 obs. of  16 variables:
#>  .. $ sample_id           : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ indicator           : chr  "soc" "soc" "soc" "soc" ...
#>  .. $ value               : int  10 11 12 13 14 15
#>  .. $ unit                : chr  "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  .. $ texture             : chr  "clay" "clay" "clay" "clay" ...
#>  .. $ depth_top           : num  0 0 0 0 0 0
#>  .. $ depth_bottom        : num  10 10 10 10 10 10
#>  .. $ depth_unit          : chr  "cm" "cm" "cm" "cm" ...
#>  .. $ score               : num  0.0833 0.25 0.4167 0.5833 0.75 ...
#>  .. $ scoring_method      : chr  "percentile" "percentile" "percentile" "percentile" ...
#>  .. $ score_status        : chr  "ok" "ok" "ok" "ok" ...
#>  .. $ score_direction     : chr  "more" "more" "more" "more" ...
#>  .. $ score_rule_unit     : chr  NA NA NA NA ...
#>  .. $ reference_percentile: num  0.0833 0.25 0.4167 0.5833 0.75 ...
#>  .. $ reference_n         : int  6 6 6 6 6 6
#>  .. $ reference_unit      : chr  "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  @ scoring  : chr "percentile"
#>  @ reference: List of 3
#>  .. $ object: <agriSoilHealth::SoilHealthReference>
#>  ..  ..@ data    : 'data.frame': 6 obs. of  8 variables:
#>  .. .. .. $ sample_id   : chr [1:6] "S1" "S2" "S3" "S4" ...
#>  .. .. .. $ indicator   : chr [1:6] "soc" "soc" "soc" "soc" ...
#>  .. .. .. $ value       : int [1:6] 10 11 12 13 14 15
#>  .. .. .. $ unit        : chr [1:6] "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  .. .. .. $ texture     : chr [1:6] "clay" "clay" "clay" "clay" ...
#>  .. .. .. $ depth_top   : num [1:6] 0 0 0 0 0 0
#>  .. .. .. $ depth_bottom: num [1:6] 10 10 10 10 10 10
#>  .. .. .. $ depth_unit  : chr [1:6] "cm" "cm" "cm" "cm" ...
#>  ..  ..@ summary : 'data.frame': 1 obs. of  17 variables:
#>  .. .. .. $ indicator   : chr "soc"
#>  .. .. .. $ texture     : chr "clay"
#>  .. .. .. $ depth_top   : num 0
#>  .. .. .. $ depth_bottom: num 10
#>  .. .. .. $ depth_unit  : chr "cm"
#>  .. .. .. $ unit        : chr "g kg-1"
#>  .. .. .. $ n           : int 6
#>  .. .. .. $ mean        : num 12.5
#>  .. .. .. $ sd          : num 1.87
#>  .. .. .. $ min         : int 10
#>  .. .. .. $ max         : int 15
#>  .. .. .. $ q050        : num 10.2
#>  .. .. .. $ q250        : num 11.2
#>  .. .. .. $ q500        : num 12.5
#>  .. .. .. $ q750        : num 13.8
#>  .. .. .. $ q950        : num 14.8
#>  .. .. .. $ eligible    : logi TRUE
#>  ..  ..@ type    : chr "local"
#>  ..  ..@ strata  : chr [1:4] "texture" "depth_top" "depth_bottom" "depth_unit"
#>  ..  ..@ context : List of 2
#>  .. .. .. $ group    : NULL
#>  .. .. .. $ reference: NULL
#>  ..  ..@ metadata: List of 9
#>  .. .. .. $ package_version    : chr "1.2.0"
#>  .. .. .. $ created            : chr "2026-12-23 03:01:57 UTC"
#>  .. .. .. $ source             : chr "reference"
#>  .. .. .. $ provenance_version : int 1
#>  .. .. .. $ type               : chr "local"
#>  .. .. .. $ min_n              : int 3
#>  .. .. .. $ probs              : num [1:5] 0.05 0.25 0.5 0.75 0.95
#>  .. .. .. $ n_reference_rows   : int 6
#>  .. .. .. $ n_reference_samples: int 6
#>  .. $ type  : chr "local"
#>  .. $ strata: chr [1:4] "texture" "depth_top" "depth_bottom" "depth_unit"
#>  @ metadata : List of 8
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:57 UTC"
#>  .. $ source            : chr "scoring"
#>  .. $ provenance_version: int 1
#>  .. $ method            : chr "percentile"
#>  .. $ ties              : chr "midrank"
#>  .. $ n_scored          : int 6
#>  .. $ n_total           : int 6
soilhealth_score(d, method = "rules",
  rules = list(soc = list(type = "more", low = 8, high = 18)))
#> <agriSoilHealth::SoilHealthScores>
#>  @ scores   : 'data.frame':  6 obs. of  16 variables:
#>  .. $ sample_id           : chr  "S1" "S2" "S3" "S4" ...
#>  .. $ indicator           : chr  "soc" "soc" "soc" "soc" ...
#>  .. $ value               : int  10 11 12 13 14 15
#>  .. $ unit                : chr  "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  .. $ texture             : chr  "clay" "clay" "clay" "clay" ...
#>  .. $ depth_top           : num  0 0 0 0 0 0
#>  .. $ depth_bottom        : num  10 10 10 10 10 10
#>  .. $ depth_unit          : chr  "cm" "cm" "cm" "cm" ...
#>  .. $ score               : num  0.2 0.3 0.4 0.5 0.6 0.7
#>  .. $ scoring_method      : chr  "rules" "rules" "rules" "rules" ...
#>  .. $ score_status        : chr  "ok" "ok" "ok" "ok" ...
#>  .. $ score_direction     : chr  "more" "more" "more" "more" ...
#>  .. $ score_rule_unit     : chr  "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  .. $ reference_percentile: num  NA NA NA NA NA NA
#>  .. $ reference_n         : int  NA NA NA NA NA NA
#>  .. $ reference_unit      : chr  NA NA NA NA ...
#>  @ scoring  : chr "rules"
#>  @ reference: list()
#>  @ metadata : List of 8
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:57 UTC"
#>  .. $ source            : chr "scoring"
#>  .. $ provenance_version: int 1
#>  .. $ method            : chr "rules"
#>  .. $ ties              : chr "midrank"
#>  .. $ n_scored          : int 6
#>  .. $ n_total           : int 6
```
