# agriSoilHealth: Scientific Foundation and Progressive Workflow

## Why the package starts with data semantics before scoring

A soil health value can only be interpreted correctly when the
measurement, sampling unit, depth, analytical method, management
context, and experimental design are known. For this reason,
`agriSoilHealth` is not a Soil Quality Index calculator. It creates the
scientific data objects that the reference, scoring, uncertainty,
experimental, temporal, and spatial layers use.

The intended long-term flow is:

``` text
sampling and design
  -> quality control and provenance
  -> unit and depth handling
  -> contextual references
  -> indicator interpretation
  -> soil functions
  -> optional integrated synthesis
  -> inference and uncertainty
  -> diagnosis and reporting
```

The workflow runs from data foundations through
context/reference/scoring, MDS selection, soil-function aggregation,
optional integrated synthesis, design-aware experimental inference,
uncertainty and sensitivity, an interpretation layer read against a
declared practical threshold, a Bayesian layer, temporal monitoring,
spatial analysis, biological/microbiological integration, diagnosis,
reporting, and export.

## A deterministic teaching dataset

The package contains a deliberately simulated dataset. It has four
blocks, three management treatments, two years, and six indicators. It
does not represent a real farm or experiment.

``` r

path <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
raw <- read.csv(path, stringsAsFactors = FALSE)
dim(raw)
#> [1] 144  23
head(raw[c("sample_id", "indicator", "value", "unit", "block", "treatment", "time")])
#>      sample_id               indicator    value              unit block
#> 1 B1-CONV-2025            bulk_density  1.47206            Mg m-3    B1
#> 2 B1-CONV-2025                     soc 13.84999            g kg-1    B1
#> 3 B1-CONV-2025     aggregate_stability 44.03891                 %    B1
#> 4 B1-CONV-2025                      ph  5.45002                pH    B1
#> 5 B1-CONV-2025 electrical_conductivity  0.15170            dS m-1    B1
#> 6 B1-CONV-2025             respiration 38.37817 mg CO2-C kg-1 d-1    B1
#>      treatment time
#> 1 Conventional 2025
#> 2 Conventional 2025
#> 3 Conventional 2025
#> 4 Conventional 2025
#> 5 Conventional 2025
#> 6 Conventional 2025
```

The dataset deliberately contains two compatible units for soil organic
carbon and two compatible units for bulk density. This makes a common
data-management problem visible rather than hiding it before the package
is exercised.

``` r

with(raw, table(indicator, unit))
#>                          unit
#> indicator                  % dS m-1 g cm-3 g kg-1 mg CO2-C kg-1 d-1 Mg m-3 pH
#>   aggregate_stability     24      0      0      0                 0      0  0
#>   bulk_density             0      0     12      0                 0     12  0
#>   electrical_conductivity  0     24      0      0                 0      0  0
#>   ph                       0      0      0      0                 0      0 24
#>   respiration              0      0      0      0                24      0  0
#>   soc                     12      0      0     12                 0      0  0
```

## Constructing a typed data object

``` r

sh <- soilhealth_data(raw)
soilhealth_metadata(sh)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:02:11 UTC"
#> 
#> $source
#> [1] "user"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $n_rows
#> [1] 144
#> 
#> $n_samples
#> [1] 24
#> 
#> $n_indicators
#> [1] 6
```

`SoilHealthData` is an S7 object. Its main properties are accessible
with `@`:

``` r

nrow(sh@data)
#> [1] 144
nrow(sh@audit)
#> [1] 2
head(sh@audit)
#>   severity        code row    indicator
#> 1  warning mixed_units  NA bulk_density
#> 2  warning mixed_units  NA          soc
#>                                                                                           message
#> 1 Multiple units occur for this indicator: Mg m-3, g cm-3. Harmonise before comparative analysis.
#> 2      Multiple units occur for this indicator: g kg-1, %. Harmonise before comparative analysis.
```

The constructor does not discard extra columns. It standardizes the
required identity fields and keeps experimental and analytical metadata
available for later decisions.

## Declaring the experimental unit

A long soil dataset often contains many rows per plot because each plot
has multiple indicators and may be sampled at multiple times. Those rows
are not independent experimental replicates.

In this teaching example, the persistent experimental unit is the plot.
The same plot is observed in two years.

``` r

design <- soilhealth_design(
  sh,
  treatment = "treatment",
  block = "block",
  plot = "plot",
  time = "time",
  sample_unit = "plot"
)

design@repeated
#> [1] TRUE
design@metadata
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:02:11 UTC"
#> 
#> $source
#> [1] "design"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $n_sample_units
#> [1] 12
#> 
#> $n_treatments
#> [1] 3
#> 
#> $n_blocks
#> [1] 4
#> 
#> $n_times
#> [1] 2
```

The design object records semantics rather than fitting a model itself.
After the data layer has been validated, the inference functions
introduced in version 0.4.0 can use these declared units, blocks,
treatments, and repeated-measure structures.

## Validating before transformation

``` r

audit_before <- soilhealth_validate(sh, design, quiet = TRUE)
audit_before
#>   severity        code row    indicator
#> 1  warning mixed_units  NA bulk_density
#> 2  warning mixed_units  NA          soc
#>                                                                                           message
#> 1 Multiple units occur for this indicator: Mg m-3, g cm-3. Harmonise before comparative analysis.
#> 2      Multiple units occur for this indicator: g kg-1, %. Harmonise before comparative analysis.
```

The mixed-unit warnings are expected. They indicate a correctable
representation issue, not a biological problem with the soil.

## Harmonising compatible units

``` r

sh_h <- soilhealth_harmonize(sh)
with(sh_h@data, table(indicator, unit))
#>                          unit
#> indicator                  % dS m-1 g kg-1 mg CO2-C kg-1 d-1 Mg m-3 pH
#>   aggregate_stability     24      0      0                 0      0  0
#>   bulk_density             0      0      0                 0     24  0
#>   electrical_conductivity  0     24      0                 0      0  0
#>   ph                       0      0      0                 0      0 24
#>   respiration              0      0      0                24      0  0
#>   soc                      0      0     24                 0      0  0
```

For registered indicators, the preferred unit and its physical dimension
are known. Bulk density can therefore be converted between `g cm-3` and
`Mg m-3`, while soil organic carbon can be converted between percent by
mass and `g kg-1`.

The conversion engine is deliberately conservative. It cannot use unit
conversion to make two analytical methods scientifically equivalent.

``` r

soilhealth_convert(1.30, "g cm-3", "Mg m-3", dimension = "bulk_density")
#> [1] 1.3
soilhealth_convert(1.5, "%", "g kg-1", dimension = "mass_fraction")
#> [1] 15
try(soilhealth_convert(1, "MPa", "g kg-1"))
#> Error : The requested units do not share a compatible dimension.
```

## Depth is data, not formatting

``` r

sh_0_10 <- soilhealth_depth(sh_h, top = 0, bottom = 10, mode = "exact")
nrow(sh_0_10@data)
#> [1] 144
```

[`soilhealth_depth()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_data.md)
selects observations. It does not invent an average value for another
depth. A future depth-harmonisation method, if introduced, must declare
indicator-specific assumptions.

## Indicator semantics

The initial registry spans physical, chemical, carbon, biological,
microbiological, and inherent domains.

``` r

registry <- soilhealth_indicators()
table(registry$domain)
#> 
#>      biological          carbon        chemical        inherent microbiological 
#>               5               4               5               3              12 
#>        physical 
#>               5
registry[registry$name %in% c("bulk_density", "soc", "respiration"),
         c("name", "domain", "preferred_unit", "unit_dimension", "direction")]
#>            name     domain    preferred_unit       unit_dimension direction
#> 1  bulk_density   physical            Mg m-3         bulk_density      less
#> 11          soc     carbon            g kg-1        mass_fraction      more
#> 15  respiration biological mg CO2-C kg-1 d-1 respiration_specific      more
```

The `direction` field remains interpretation metadata. Scoring is
context-aware: `more` and `less` can be used for empirical percentile
scoring after a reference population is declared, while `optimum` and
`range` require explicit rules and context.

Soil functions are stored separately from domains:

``` r

head(soilhealth_function_map(), 12)
#>                  indicator   domain    function_name
#> 1             bulk_density physical          rooting
#> 2             bulk_density physical water_regulation
#> 3           total_porosity physical          rooting
#> 4           total_porosity physical water_regulation
#> 5      aggregate_stability physical   soil_structure
#> 6      aggregate_stability physical water_regulation
#> 7        infiltration_rate physical water_regulation
#> 8   penetration_resistance physical          rooting
#> 9                       ph chemical        buffering
#> 10                      ph chemical nutrient_cycling
#> 11 electrical_conductivity chemical        buffering
#> 12 electrical_conductivity chemical          rooting
```

This design permits an indicator to inform more than one soil function
without forcing all information into an overall index.

## Design-aware planning

After harmonisation, the package can build a plan for the next
scientific steps.

``` r

plan <- soilhealth_plan(sh_h, design)
plan@data_summary
#> $n_rows
#> [1] 144
#> 
#> $n_samples
#> [1] 24
#> 
#> $n_indicators
#> [1] 6
#> 
#> $registered_indicators
#> [1] 6
#> 
#> $domains
#> $domains$biological
#> [1] 1
#> 
#> $domains$carbon
#> [1] 1
#> 
#> $domains$chemical
#> [1] 2
#> 
#> $domains$physical
#> [1] 2
#> 
#> 
#> $missing_values
#> [1] 0
#> 
#> $depth_metadata
#> [1] TRUE
#> 
#> $depth_unit_metadata
#> [1] TRUE
#> 
#> $composite_metadata
#> [1] TRUE
#> 
#> $subsample_metadata
#> [1] TRUE
#> 
#> $method_metadata
#> [1] TRUE
#> 
#> $coordinate_metadata
#> [1] FALSE
plan@design_summary
#> $inferred
#> [1] FALSE
#> 
#> $treatment
#> [1] "treatment"
#> 
#> $block
#> [1] "block"
#> 
#> $plot
#> [1] "plot"
#> 
#> $replicate
#> character(0)
#> 
#> $time
#> [1] "time"
#> 
#> $site
#> character(0)
#> 
#> $sample_unit
#> [1] "plot"
#> 
#> $repeated
#> [1] TRUE
#> 
#> $coordinates
#> character(0)
plan@recommendations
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
#> [27] "For publication or audit, archive final typed objects, session information, random seeds, scoring/reference definitions, and the checksum of the validated 1.2.0 tarball."
```

The plan does not claim that one treatment is better. It identifies the
analysis structure that downstream experimental, uncertainty, temporal,
spatial, and biological modules must respect.

## What should happen before synthesis

A real project should verify the data dictionary, sampling hierarchy,
units, depth intervals, analytical methods, reference population, and
scoring rules against original field, laboratory, and scientific
documentation. MDS selection and any integrated synthesis should only
follow after these semantics and scoring assumptions are stable.

## Depth and compositing semantics

Depth is represented by `depth_top`, `depth_bottom`, and `depth_unit`.
The package does not assume centimetres when the unit is absent.
Optional `composite_id` and `subsample_id` preserve sampling hierarchy
and should never be treated automatically as independent replicates.

## Diagnosis and reporting

Diagnosis is explicit, non-causal diagnostic attribution,
limiting-component ranking, provenance extraction, standard tables and
plots, portable reports, a static HTML dashboard, and interoperable
export. An overall condition is never manufactured during diagnosis; it
is reported only when an explicit integrated index is supplied.

## Scope and positioning: what this package is and is not

`agriSoilHealth` is design-aware: the experimental or monitoring unit is
declared before inference, subsamples are never silently treated as
replication, uncertainty is propagated by resampling units (with
declared interval calibration), results are read as function profiles
and effects against an analyst-declared practical threshold, and an
integrated index or categorical threshold exists only when the analyst
asks for it. The table below states the neighbouring tools honestly;
versions and licences are those declared on the official pages as
indexed on 2026-12-22 and may have changed since. The full notes ship
with the package
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

| Tool | What it does | Relation to this package |
|----|----|----|
| SQIpro (CRAN, 0.1.0, GPL \>= 3 as indexed 2026-12-22) | Single 0-1 Soil Quality Index by six methods (linear, regression, PCA, fuzzy, entropy, TOPSIS), PCA minimum data set, one-way ANOVA/Tukey | A catalogue of index recipes; overlapping index methods, but no declared experimental design, unit-level uncertainty propagation, monitoring/MDC, or Bayesian layer. One-way ANOVA ignores block and repeated-measure structure |
| SMAF / Cornell CASH (frameworks and laboratory service; no official open R implementation confirmed in the 2026-12-22 review) | Non-linear scoring curves adjusted by site factors (SMAF); cumulative-normal scores by textural group, 0-100, unweighted mean (CASH) | Calibrated external benchmarks. This package ships no published curves and no universal thresholds, so there is no external benchmark to compare against; in exchange, no calibration from a dissimilar pedoclimatic context is imported silently |
| aqp (CRAN, 2.3.3, GPL \>= 3 as indexed 2026-12-22) | Quantitative pedology: soil profile collections, horizon/depth handling, profile visualisation and classification | Complementary, not competing: profile structure belongs there, experimental soil-health inference here |

Sources: SQIpro CRAN page
<https://cran.rstudio.com/web/packages/SQIpro/index.html>; aqp CRAN page
<https://cran.r-project.org/web/packages/aqp/index.html>; Cornell CASH
manual/report materials
<https://www.css.cornell.edu/extension/soil-health/report.pdf>; OECD and
Joint Research Centre (2008), *Handbook on Constructing Composite
Indicators*, for the Monte Carlo uncertainty discipline.

What the package refuses to do, and the cost: no universal index or
thresholds (conclusions stay relative to a declared reference), no
invented regional scoring curves (local calibration is the analyst’s
declared work), no causal reading of diagnostic attribution (drivers are
descriptive), and no interval or posterior promise beyond the executed
calibration numbers declared in the uncertainty and Bayesian vignettes.
