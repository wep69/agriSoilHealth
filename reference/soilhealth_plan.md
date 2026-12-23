# Build a Design-Aware Soil Health Analysis Plan

Summarises available domains, design structure, metadata gaps, and the
next scientific steps. The planning function itself does not execute
scoring, MDS, index synthesis, or inferential modelling.

## Usage

``` r
soilhealth_plan(x, design = NULL)
```

## Arguments

- x:

  A data frame or `SoilHealthData` object.

- design:

  Optional explicit `SoilHealthDesign` object.

## Value

A `SoilHealthPlan` object.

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
[soilhealth_validate](https://wep69.github.io/agriSoilHealth/reference/soilhealth_validate.md)

## Examples

``` r
d <- data.frame(sample_id = c("P1Y1", "P1Y2"), indicator = c("ph", "ph"),
  value = c(5.8, 5.9), unit = "pH", plot = "P1", time = c("Y1", "Y2"))
x <- soilhealth_data(d)
design <- soilhealth_design(x, plot = "plot", time = "time", sample_unit = "plot")
p <- soilhealth_plan(x, design)
p@recommendations
#>  [1] "Preserve sample hierarchy and confirm the independent experimental or monitoring unit before inference."                                                                          
#>  [2] "Use soilhealth_repeated() so repeated measurements of the same experimental unit are not treated as independent replicates."                                                      
#>  [3] "After QC, define a defensible reference population with soilhealth_reference() before scoring individual indicators."                                                             
#>  [4] "Use empirical percentile scoring automatically only for more-is-better or less-is-better indicators; optimum and range indicators require explicit scientific rules."             
#>  [5] "Screen indicator quality and redundancy before selecting a minimum data set."                                                                                                     
#>  [6] "Assess MDS selection stability before treating a reduced indicator set as fixed."                                                                                                 
#>  [7] "Report soil-function profiles before any optional integrated soil health index."                                                                                                  
#>  [8] "Treat integrated indices as summaries, not replacements for indicators or soil functions."                                                                                        
#>  [9] "Quantify sampling uncertainty by resampling independent analysis units or complete blocks rather than long-format indicator rows."                                                
#> [10] "Use soilhealth_propagate() when uncertainty from reference construction, scoring, MDS, weighting, and downstream analysis must be carried through the declared workflow."         
#> [11] "Keep reference/scoring-rule scenarios and weight-perturbation sensitivity distinct from sampling-based confidence intervals."                                                     
#> [12] "Report rank stability or probability of superiority when management ordering is a substantive conclusion."                                                                        
#> [13] "For monitoring data, declare persistent monitoring units and time explicitly before baseline, change, trajectory, or trend analysis."                                             
#> [14] "Use minimum detectable mean change only for paired group-level monitoring questions, not as an individual sample threshold."                                                      
#> [15] "Keep spatial interpolation distinct from treatment-effect inference; a kriged surface does not create experimental replication."                                                  
#> [16] "Keep raw amplicon/metagenomic bioinformatics outside agriSoilHealth; import only processed abundance tables with documented preprocessing when microbiome summaries are required."
#> [17] "Use soilhealth_diagnose() only after component scores are scientifically defensible; supply an explicit SoilHealthIndex if an overall condition is required."                     
#> [18] "Interpret soilhealth_drivers() as diagnostic attribution and limiting pressure, never as causal effect decomposition."                                                            
#> [19] "Use soilhealth_provenance() and soilhealth_export() when moving results into manuscripts, external workflows, or other packages."                                                 
#> [20] "Generate soilhealth_report() or soilhealth_dashboard() only from an auditable SoilHealthDiagnosis object so component profiles and provenance remain visible."                    
#> [21] "For publication or audit, archive final typed objects, session information, random seeds, scoring/reference definitions, and the checksum of the validated 1.2.0 tarball."        

p2 <- soilhealth_plan(x)
p2@warnings
#> [1] "Design metadata were inferred from canonical column names. Confirm them explicitly with soilhealth_design()."
```
