# Context, Reference Populations, and Indicator Scoring

Version 0.2.0 introduced context-aware reference populations and
transparent indicator-level scoring. This vignette deliberately stops at
that layer; version 0.3.0 adds MDS, soil functions, and optional
integrated synthesis in a separate workflow.

## Load and harmonise the simulated example

``` r

p <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
raw <- utils::read.csv(p, stringsAsFactors = FALSE)
x <- soilhealth_data(raw)
soilhealth_context(x)
#>       variable available n_missing proportion_missing n_unique
#> 1   soil_class      TRUE         0                  0        1
#> 2      texture      TRUE         0                  0        1
#> 3    depth_top      TRUE         0                  0        1
#> 4 depth_bottom      TRUE         0                  0        1
#> 5   depth_unit      TRUE         0                  0        1
#> 6         crop      TRUE         0                  0        1
#> 7       system      TRUE         0                  0        3
#> 8         site      TRUE         0                  0        1
#>                       values_preview
#> 1            simulated_tropical_soil
#> 2                          clay_loam
#> 3                                  0
#> 4                                 10
#> 5                                 cm
#> 6                              maize
#> 7 Conventional | CoverCrop | Compost
#> 8                         SIM_SITE_A
xh <- soilhealth_harmonize(x)
```

The demonstration data deliberately contain compatible mixed units for
soil organic carbon and bulk density. Reference construction therefore
requires explicit harmonisation.

## Local reference population

``` r

ref_local <- soilhealth_reference_local(xh)
soilhealth_benchmark(ref_local, indicator = "soc")
#>   indicator   texture depth_top depth_bottom depth_unit   unit  n     mean
#> 1       soc clay_loam         0           10         cm g kg-1 24 17.37196
#>         sd      min      max     q050     q250    q500    q750     q950
#> 1 2.685188 13.84999 21.18542 13.87726 14.34886 17.6339 20.0013 21.08538
#>   eligible
#> 1     TRUE
```

The reference stores the empirical observations as well as
context-stratified summaries and minimum sample-size eligibility.

## Reference management group

``` r

ref_conv <- soilhealth_reference_group(
  xh,
  group = "treatment",
  reference = "Conventional"
)
soilhealth_benchmark(ref_conv, eligible_only = TRUE)
#>                 indicator   texture depth_top depth_bottom depth_unit
#> 1            bulk_density clay_loam         0           10         cm
#> 2                     soc clay_loam         0           10         cm
#> 3     aggregate_stability clay_loam         0           10         cm
#> 4                      ph clay_loam         0           10         cm
#> 5 electrical_conductivity clay_loam         0           10         cm
#> 6             respiration clay_loam         0           10         cm
#>                unit n      mean          sd      min      max      q050
#> 1            Mg m-3 8  1.476485 0.010393545  1.45658  1.48876  1.461998
#> 2            g kg-1 8 14.117197 0.244299752 13.84999 14.51590 13.853703
#> 3                 % 8 45.239815 0.955402125 44.03891 46.74508 44.147816
#> 4                pH 8  5.514409 0.040638532  5.45002  5.57428  5.461538
#> 5            dS m-1 8  0.164535 0.007592671  0.15170  0.17458  0.154773
#> 6 mg CO2-C kg-1 d-1 8 40.228135 1.303245385 38.37817 41.91095 38.442804
#>        q250      q500      q750      q950 eligible
#> 1  1.472697  1.475215  1.485455  1.487724     TRUE
#> 2 13.943902 14.082000 14.226565 14.478835     TRUE
#> 3 44.541470 45.127200 45.789583 46.592109     TRUE
#> 4  5.487152  5.516080  5.538740  5.567007     TRUE
#> 5  0.160870  0.162970  0.170025  0.174314     TRUE
#> 6 39.451898 40.289980 41.156047 41.821462     TRUE
```

A declared reference group is not automatically interpreted as a
desirable condition. It is only the comparison population specified by
the analyst.

## Empirical percentiles

``` r

pct <- soilhealth_percentile(xh, ref_local)
head(pct)
#>   row percentile reference_n    reference_unit eligible status
#> 1   1 0.72916667          24            Mg m-3     TRUE     ok
#> 2   2 0.02083333          24            g kg-1     TRUE     ok
#> 3   3 0.02083333          24                 %     TRUE     ok
#> 4   4 0.02083333          24                pH     TRUE     ok
#> 5   5 0.02083333          24            dS m-1     TRUE     ok
#> 6   6 0.02083333          24 mg CO2-C kg-1 d-1     TRUE     ok
```

Percentiles are calculated within matching indicator and context strata.
Units are converted only when a registered compatible conversion is
available.

## Reference-based scoring

``` r

sr <- soilhealth_score_reference(xh, ref_local)
head(sr)
#>   row               indicator direction percentile      score reference_n
#> 1   1            bulk_density      less 0.72916667 0.27083333          24
#> 2   2                     soc      more 0.02083333 0.02083333          24
#> 3   3     aggregate_stability      more 0.02083333 0.02083333          24
#> 4   4                      ph   optimum 0.02083333         NA          24
#> 5   5 electrical_conductivity     range 0.02083333         NA          24
#> 6   6             respiration      more 0.02083333 0.02083333          24
#>      reference_unit                     score_status
#> 1            Mg m-3                               ok
#> 2            g kg-1                               ok
#> 3                 %                               ok
#> 4                pH direction_requires_explicit_rule
#> 5            dS m-1 direction_requires_explicit_rule
#> 6 mg CO2-C kg-1 d-1                               ok
```

Registered `more` indicators use the empirical percentile as the score.
Registered `less` indicators use one minus the percentile. Indicators
such as pH, whose registry direction is `optimum`, remain unscored
because the empirical reference distribution alone cannot define the
agronomic optimum.

``` r

unique(sr[sr$indicator == "ph", c("direction", "score_status")])
#>   direction                     score_status
#> 4   optimum direction_requires_explicit_rule
```

## Explicit scoring rules

``` r

rules <- list(
  soc = list(type = "more", low = 10, high = 25),
  bulk_density = list(type = "less", low = 1.2, high = 1.7),
  ph = list(type = "range", outer_low = 4.0, ideal_low = 5.5,
            ideal_high = 6.5, outer_high = 8.0)
)
sc <- soilhealth_score(xh, method = "rules", rules = rules)
head(sc@scores[, c("indicator", "value", "unit", "score", "score_status")])
#>                 indicator    value              unit    score score_status
#> 1            bulk_density  1.47206            Mg m-3 0.455880           ok
#> 2                     soc 13.84999            g kg-1 0.256666           ok
#> 3     aggregate_stability 44.03891                 %       NA   not_scored
#> 4                      ph  5.45002                pH 0.966680           ok
#> 5 electrical_conductivity  0.15170            dS m-1       NA   not_scored
#> 6             respiration 38.37817 mg CO2-C kg-1 d-1       NA   not_scored
```

Each rule is explicit and therefore reviewable. The package does not
infer pH thresholds or other optimum ranges from the demonstration data.

## Scoring helpers

``` r

soilhealth_score_more(c(10, 15, 20), 10, 20)
#> [1] 0.0 0.5 1.0
soilhealth_score_less(c(1.2, 1.4, 1.6), 1.2, 1.6)
#> [1] 1.0 0.5 0.0
soilhealth_score_optimum(c(5, 6, 7), optimum = 6, tolerance = 1)
#> [1] 0 1 0
soilhealth_score_range(c(4, 5.5, 6.2, 8), 4, 5.5, 6.5, 8)
#> [1] 0 1 1 0
soilhealth_score_fuzzy(c(0, 1, 2, 3, 4), 0, 1, 3, 4)
#> [1] 0 1 1 1 0
```

## Provenance

``` r

soilhealth_metadata(ref_conv)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:22:25 UTC"
#> 
#> $source
#> [1] "reference"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $type
#> [1] "group"
#> 
#> $min_n
#> [1] 5
#> 
#> $probs
#> [1] 0.05 0.25 0.50 0.75 0.95
#> 
#> $group
#> [1] "treatment"
#> 
#> $reference
#> [1] "Conventional"
#> 
#> $n_reference_rows
#> [1] 48
#> 
#> $n_reference_samples
#> [1] 8
soilhealth_metadata(sc)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:22:25 UTC"
#> 
#> $source
#> [1] "scoring"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $method
#> [1] "rules"
#> 
#> $ties
#> [1] "midrank"
#> 
#> $n_scored
#> [1] 72
#> 
#> $n_total
#> [1] 144
```

The reference type, context strata, minimum reference size, scoring
method, and package provenance remain attached to the resulting objects.
