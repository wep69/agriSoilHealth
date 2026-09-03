# Data Design, Units, Provenance and Quality Control

## 1. Canonical long format

The minimum valid record has four fields:

``` r

dict <- soilhealth_dictionary()
dict[dict$required, ]
#>      column      type required               role
#> 1 sample_id character     TRUE    sample identity
#> 4 indicator character     TRUE indicator identity
#> 5     value   numeric     TRUE        measurement
#> 6      unit character     TRUE   measurement unit
```

One row represents one measured indicator for one sample identity.
Additional columns describe experimental units, repeated times, sampling
depth, analytical methods, and context.

A small user dataset can therefore be created directly:

``` r

small <- data.frame(
  sample_id = c("P1-Y1", "P1-Y1", "P2-Y1", "P2-Y1"),
  indicator = c("soc", "ph", "soc", "ph"),
  value = c(1.8, 5.6, 21, 6.0),
  unit = c("%", "pH", "g kg-1", "pH"),
  depth_top = 0,
  depth_bottom = 10,
  plot = c("P1", "P1", "P2", "P2"),
  treatment = c("A", "A", "B", "B"),
  stringsAsFactors = FALSE
)

x <- soilhealth_data(small)
x@data
#>   sample_id indicator value   unit depth_top depth_bottom plot treatment
#> 1     P1-Y1       soc   1.8      %         0           10   P1         A
#> 2     P1-Y1        ph   5.6     pH         0           10   P1         A
#> 3     P2-Y1       soc  21.0 g kg-1         0           10   P2         B
#> 4     P2-Y1        ph   6.0     pH         0           10   P2         B
```

## 2. Experimental unit versus measurement row

The two indicators measured on `P1` do not create two replicates. If the
treatment was applied to the plot, the plot is the experimental unit.

``` r

d <- soilhealth_design(
  x,
  treatment = "treatment",
  plot = "plot",
  sample_unit = "plot",
  repeated = FALSE
)
d@metadata
#> $package_version
#> [1] "1.0.0"
#> 
#> $created
#> [1] "2026-09-03 04:37:24 UTC"
#> 
#> $source
#> [1] "design"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $n_sample_units
#> [1] 2
#> 
#> $n_treatments
#> [1] 2
```

For repeated monitoring, a persistent plot or other persistent subject
should normally be the sample unit used to recognize within-unit
dependence.

``` r

path <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
demo <- soilhealth_data(read.csv(path, stringsAsFactors = FALSE))
demo_design <- soilhealth_design(
  demo,
  treatment = "treatment",
  block = "block",
  plot = "plot",
  time = "time",
  sample_unit = "plot"
)
demo_design@repeated
#> [1] TRUE
```

## 3. Unit dimensions

[`soilhealth_units()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_units.md)
is a conversion registry rather than a biological interpretation table.

``` r

head(soilhealth_units(), 12)
#>          unit          dimension to_base  base_unit
#> 1     kg kg-1      mass_fraction   1e+00    kg kg-1
#> 2      g kg-1      mass_fraction   1e-03    kg kg-1
#> 3     mg kg-1      mass_fraction   1e-06    kg kg-1
#> 4           %      mass_fraction   1e-02    kg kg-1
#> 5           % proportion_percent   1e-02 proportion
#> 6  proportion proportion_percent   1e+00 proportion
#> 7      kg m-3       bulk_density   1e+00     kg m-3
#> 8      Mg m-3       bulk_density   1e+03     kg m-3
#> 9      g cm-3       bulk_density   1e+03     kg m-3
#> 10         Pa           pressure   1e+00         Pa
#> 11        kPa           pressure   1e+03         Pa
#> 12        MPa           pressure   1e+06         Pa
```

A conversion is accepted only if source and target share a physical
dimension.

``` r

soilhealth_convert(1.25, "g/cm3", "Mg m-3")
#> [1] 1.25
soilhealth_convert(15, "g/kg", "%", dimension = "mass_fraction")
#> [1] 1.5
soilhealth_convert(10, "cmolc/kg", "mmolc kg-1")
#> [1] 100
```

An incompatible request fails instead of guessing:

``` r

try(soilhealth_convert(2, "MPa", "g kg-1"))
#> Error : The requested units do not share a compatible dimension.
```

This behavior is particularly important for soil health data because
identical indicator labels can coexist with different laboratory
protocols, and unit conversion alone cannot resolve protocol
differences.

## 4. Harmonisation retains an audit trail

``` r

demo_h <- soilhealth_harmonize(demo)
meta <- soilhealth_metadata(demo_h)
length(meta$last_harmonisation$events)
#> [1] 24
head(meta$last_harmonisation$events, 3)
#> [[1]]
#> [[1]]$row
#> [1] 7
#> 
#> [[1]]$indicator
#> [1] "bulk_density"
#> 
#> [[1]]$status
#> [1] "converted"
#> 
#> [[1]]$from
#> [1] "g cm-3"
#> 
#> [[1]]$to
#> [1] "Mg m-3"
#> 
#> 
#> [[2]]
#> [[2]]$row
#> [1] 8
#> 
#> [[2]]$indicator
#> [1] "soc"
#> 
#> [[2]]$status
#> [1] "converted"
#> 
#> [[2]]$from
#> [1] "%"
#> 
#> [[2]]$to
#> [1] "g kg-1"
#> 
#> 
#> [[3]]
#> [[3]]$row
#> [1] 19
#> 
#> [[3]]$indicator
#> [1] "bulk_density"
#> 
#> [[3]]$status
#> [1] "converted"
#> 
#> [[3]]$from
#> [1] "g cm-3"
#> 
#> [[3]]$to
#> [1] "Mg m-3"
```

The data retain the converted values and target units while metadata
record the last harmonisation operation.

## 5. Analytical method provenance

If method labels are absent, they can be added explicitly:

``` r

method_example <- data.frame(
  sample_id = "S1",
  indicator = "ph",
  value = 5.8,
  unit = "pH",
  stringsAsFactors = FALSE
)
method_example <- soilhealth_method(
  method_example,
  indicator = "ph",
  method = "1:2.5 soil:water",
  laboratory = "Example laboratory"
)
method_example
#>   sample_id indicator value unit           method         laboratory
#> 1        S1        ph   5.8   pH 1:2.5 soil:water Example laboratory
```

Existing method labels are not replaced unless `overwrite = TRUE` is
explicitly requested.

## 6. Conservative quality control

The built-in QC layer checks structural or physical impossibilities for
a small set of measurements. It does not label an agronomic condition as
good or bad.

``` r

bad <- data.frame(
  sample_id = c("A", "B", "C"),
  indicator = c("ph", "aggregate_stability", "bulk_density"),
  value = c(15, 120, -1),
  unit = c("pH", "%", "Mg m-3"),
  depth_top = c(0, 0, 10),
  depth_bottom = c(10, 10, 5),
  stringsAsFactors = FALSE
)
soilhealth_qc(bad)
#>   severity               code row           indicator
#> 1    error      invalid_depth   3        bulk_density
#> 2  warning missing_depth_unit  NA                <NA>
#> 3    error  built_in_qc_range   1                  ph
#> 4    error  built_in_qc_range   2 aggregate_stability
#> 5    error  built_in_qc_range   3        bulk_density
#>                                                                                                message
#> 1                                                       Depth interval must satisfy 0 <= top < bottom.
#> 2 Depth boundaries are present but `depth_unit` is absent; cross-study depth interpretation is unsafe.
#> 3                                                        Value lies outside built_in QC range [0, 14].
#> 4                                                       Value lies outside built_in QC range [0, 100].
#> 5                                                       Value lies outside built_in QC range [0, Inf].
```

User-defined QC limits can be supplied when they are scientifically
justified for a particular project. They are returned as user rules
rather than package health thresholds.

``` r

soilhealth_qc(
  data.frame(sample_id = "A", indicator = "soc", value = 250, unit = "g kg-1"),
  rules = list(soc = c(0, 200))
)
#>   severity          code row indicator
#> 1  warning user_qc_range   1       soc
#>                                      message
#> 1 Value lies outside user QC range [0, 200].
```

## 7. Registering a project-specific indicator

A project may use an indicator not shipped in the default registry.

``` r

custom <- soilhealth_indicator(
  name = "custom_lab_marker",
  domain = "biological",
  functions = "biological_activity",
  unit = "marker unit",
  unit_dimension = "project_specific_marker",
  direction = "more",
  context = c("method", "temperature"),
  description = "Project-specific laboratory marker."
)
soilhealth_register(custom)
soilhealth_indicators()[soilhealth_indicators()$name == "custom_lab_marker", ]
#>                 name     domain preferred_unit          unit_dimension
#> 35 custom_lab_marker biological    marker unit project_specific_marker
#>    direction    functions      context                         description
#> 35      more biologic.... method, .... Project-specific laboratory marker.
#>    aliases
#> 35
```

The registration is session-local through 0.5.0. This avoids writing
hidden package settings into a user’s project.

## 8. Planning without over-interpreting

``` r

p <- soilhealth_plan(demo_h, demo_design)
p@warnings
#> character(0)
p@recommendations
#>  [1] "Preserve sample hierarchy and confirm the independent experimental or monitoring unit before inference."                                                                                                            
#>  [2] "Analyse or harmonise sampling depths explicitly; do not average depth intervals without a defensible rule."                                                                                                         
#>  [3] "Use soilhealth_repeated() so repeated measurements of the same experimental unit are not treated as independent replicates."                                                                                        
#>  [4] "Preserve incubation, moisture, temperature, extraction, and assay metadata for biological indicators when available."                                                                                               
#>  [5] "Use soilhealth_respiration() or soilhealth_microbial_biomass() only when the laboratory quantities and conversion coefficients are explicitly documented."                                                          
#>  [6] "For PLFA, provide an explicit marker-to-group map; do not assume universal biomarker specificity."                                                                                                                  
#>  [7] "For processed microbiome tables, treat alpha diversity and dissimilarity as descriptive unless a design-aware inferential model appropriate to sequencing depth and compositional structure is supplied separately."
#>  [8] "Aggregate biological functions only from already scored indicators, not directly from raw enzyme, PLFA, or sequencing abundances."                                                                                  
#>  [9] "After QC, define a defensible reference population with soilhealth_reference() before scoring individual indicators."                                                                                               
#> [10] "Use empirical percentile scoring automatically only for more-is-better or less-is-better indicators; optimum and range indicators require explicit scientific rules."                                               
#> [11] "Screen indicator quality and redundancy before selecting a minimum data set."                                                                                                                                       
#> [12] "Assess MDS selection stability before treating a reduced indicator set as fixed."                                                                                                                                   
#> [13] "Report soil-function profiles before any optional integrated soil health index."                                                                                                                                    
#> [14] "Treat integrated indices as summaries, not replacements for indicators or soil functions."                                                                                                                          
#> [15] "Quantify sampling uncertainty by resampling independent analysis units or complete blocks rather than long-format indicator rows."                                                                                  
#> [16] "Use soilhealth_propagate() when uncertainty from reference construction, scoring, MDS, weighting, and downstream analysis must be carried through the declared workflow."                                           
#> [17] "Keep reference/scoring-rule scenarios and weight-perturbation sensitivity distinct from sampling-based confidence intervals."                                                                                       
#> [18] "Report rank stability or probability of superiority when management ordering is a substantive conclusion."                                                                                                          
#> [19] "For monitoring data, declare persistent monitoring units and time explicitly before baseline, change, trajectory, or trend analysis."                                                                               
#> [20] "Use minimum detectable mean change only for paired group-level monitoring questions, not as an individual sample threshold."                                                                                        
#> [21] "Keep spatial interpolation distinct from treatment-effect inference; a kriged surface does not create experimental replication."                                                                                    
#> [22] "Keep raw amplicon/metagenomic bioinformatics outside agriSoilHealth; import only processed abundance tables with documented preprocessing when microbiome summaries are required."                                  
#> [23] "Use soilhealth_diagnose() only after component scores are scientifically defensible; supply an explicit SoilHealthIndex if an overall condition is required."                                                       
#> [24] "Interpret soilhealth_drivers() as diagnostic attribution and limiting pressure, never as causal effect decomposition."                                                                                              
#> [25] "Use soilhealth_provenance() and soilhealth_export() when moving results into manuscripts, external workflows, or other packages."                                                                                   
#> [26] "Generate soilhealth_report() or soilhealth_dashboard() only from an auditable SoilHealthDiagnosis object so component profiles and provenance remain visible."                                                      
#> [27] "For publication or audit, archive final typed objects, session information, random seeds, scoring/reference definitions, and the checksum of the validated 1.0.0 tarball."
```

The recommendations explicitly stop before scoring, treatment-effect
inference, and spatial or temporal modelling. That boundary is a feature
of the foundation release, not an incomplete scientific interpretation
presented as final.

## Depth and compositing semantics

Depth is represented by `depth_top`, `depth_bottom`, and `depth_unit`.
The package does not assume centimetres when the unit is absent.
Optional `composite_id` and `subsample_id` preserve sampling hierarchy
and should never be treated automatically as independent replicates.
