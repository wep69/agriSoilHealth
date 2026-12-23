# S7 Classes Used by agriSoilHealth

Typed S7 classes representing measurements, experimental design,
indicator metadata, analysis plans, context-aware reference populations,
and indicator-level scores, minimum data sets, soil-function profiles,
optional integrated indices, design-aware inferential models, explicit
uncertainty or sensitivity results, temporal monitoring results,
CRS-aware spatial analysis results, and biological or microbiological
results.

## Usage

``` r
SoilHealthData(data, schema, metadata, audit)

SoilHealthDesign(treatment, block, plot, replicate, time, site, sample_unit,
  coordinates, repeated, metadata)

SoilHealthIndicator(name, domain, functions, unit, unit_dimension, direction,
  context, description, aliases)

SoilHealthPlan(data_summary, design_summary, recommendations, warnings, metadata)

SoilHealthReference(data, summary, type, strata, context, metadata)

SoilHealthScores(scores, scoring, reference, metadata)

SoilHealthMDS(selected, candidates, method, stability, diagnostics, metadata)

SoilHealthFunctions(scores, mapping, method, metadata)

SoilHealthIndex(index, method, weights, metadata)

SoilHealthModel(fit, analysis_data, response, engine, formula, random,
  correlation, anova, metadata)

SoilHealthUncertainty(estimates, draws, method, source, metadata)

SoilHealthMonitoring(observations, estimates, baseline, changes, fit, method,
  response, unit, time, metadata)

SoilHealthSpatial(data, predictions, variogram, model, diagnostics, method,
  response, coordinates, crs, metadata)

SoilHealthBiology(data, estimates, components, method, unit, metadata)
```

## Arguments

- data:

  Underlying data frame, scores, or estimates, depending on constructor.

- schema:

  Schema description for `SoilHealthData`.

- metadata:

  Provenance metadata list.

- audit:

  Audit diagnostics for `SoilHealthData`.

- treatment,block,plot,replicate,time,site,sample_unit,coordinates,repeated:

  Design elements for `SoilHealthDesign`.

- name,domain,functions,unit,unit_dimension,direction,context,description,aliases:

  Registry fields for `SoilHealthIndicator`.

- data_summary,design_summary,recommendations,warnings,summary:

  Plan summaries for `SoilHealthPlan`.

- type,strata:

  Reference type and stratification for `SoilHealthReference`.

- scores,scoring,reference:

  Score objects for `SoilHealthScores` and related constructors.

- selected,candidates,method,stability,diagnostics,mapping:

  Elements for `SoilHealthMDS` and `SoilHealthFunctions`.

- index,weights:

  Integrated index slots for `SoilHealthIndex`.

- fit,analysis_data,response,engine,formula,random,correlation,anova:

  Model slots for `SoilHealthModel`.

- estimates,draws,source:

  Uncertainty, monitoring and biology estimate slots.

- observations,baseline,changes:

  Monitoring slots for `SoilHealthMonitoring`.

- predictions,variogram,model,crs,components:

  Spatial and biology slots for `SoilHealthSpatial` and
  `SoilHealthBiology`.

## Details

Users should normally construct these objects with package functions
such as
[`soilhealth_data()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md),
[`soilhealth_design()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_design.md),
[`soilhealth_indicator()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_indicators.md),
[`soilhealth_plan()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_plan.md),
[`soilhealth_reference()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reference.md),
and
[`soilhealth_score()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_scoring.md)
because those functions add package-level validation and provenance
metadata. \`SoilHealthUncertainty\` is constructed by the bootstrap,
propagation, sensitivity, and ranking functions.
\`SoilHealthMonitoring\` is constructed by the baseline, change,
trajectory, trend, detectable-change, and monitoring functions.
\`SoilHealthSpatial\` is constructed by the CRS-aware spatial
diagnostics, variogram, kriging, cross-validation, hotspot, and mapping
functions. \`SoilHealthBiology\` is constructed by the biological and
microbiological functions and always retains method-specific provenance.

## Value

S7 class constructors; see the layer topics in
[`agriSoilHealth-package`](https://wep69.github.io/agriSoilHealth/reference/agriSoilHealth-package.md)
for the functions that create and consume each class.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_data](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md),
[soilhealth_diagnose](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md),
[soilhealth_report](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)

## Examples

``` r
d <- data.frame(sample_id = paste0("S", 1:5), indicator = "soc", value = 10:14,
  unit = "g kg-1", texture = "clay", depth_top = 0, depth_bottom = 10,
  depth_unit = "cm")
x <- soilhealth_data(d)
S7::S7_inherits(x, SoilHealthData)
#> [1] TRUE
soilhealth_metadata(x)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:21:59 UTC"
#> 
#> $source
#> [1] "user"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $n_rows
#> [1] 5
#> 
#> $n_samples
#> [1] 5
#> 
#> $n_indicators
#> [1] 1
#> 

ref <- soilhealth_reference_local(x, min_n = 3)
S7::S7_inherits(ref, SoilHealthReference)
#> [1] TRUE
soilhealth_metadata(ref)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:21:59 UTC"
#> 
#> $source
#> [1] "reference"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $type
#> [1] "local"
#> 
#> $min_n
#> [1] 3
#> 
#> $probs
#> [1] 0.05 0.25 0.50 0.75 0.95
#> 
#> $n_reference_rows
#> [1] 5
#> 
#> $n_reference_samples
#> [1] 5
#> 

sc <- soilhealth_score(x, reference = ref)
S7::S7_inherits(sc, SoilHealthScores)
#> [1] TRUE
soilhealth_metadata(sc)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:21:59 UTC"
#> 
#> $source
#> [1] "scoring"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $method
#> [1] "percentile"
#> 
#> $ties
#> [1] "midrank"
#> 
#> $n_scored
#> [1] 5
#> 
#> $n_total
#> [1] 5
#> 
```
