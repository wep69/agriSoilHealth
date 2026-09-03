# Reporting, Visualization, Provenance, and Interoperability

Extract interoperable tables and provenance, generate diagnostic plots,
create auditable reports and static dashboards, and export package
objects for downstream workflows.

## Usage

``` r
soilhealth_provenance(x)

soilhealth_as_tidy(x, part = c("auto", "data", "summary", "scores", "selected",
  "index", "estimates", "diagnosis", "components", "drivers", "limitations",
  "uncertainty", "files"))

soilhealth_table(x, type = c("auto", "diagnosis", "components", "drivers",
  "limitations", "uncertainty", "provenance"))

soilhealth_plot(x, type = c("profile", "drivers", "limitations"), id = NULL, ...)

soilhealth_report(x, format = c("markdown", "html", "docx", "pdf"), file = NULL,
  title = "agriSoilHealth diagnostic report", overwrite = FALSE)

soilhealth_dashboard(x, file = NULL,
  title = "agriSoilHealth diagnostic dashboard", overwrite = FALSE)

soilhealth_export(x, path, format = c("csv_bundle", "rds"), overwrite = FALSE)
```

## Arguments

- x:

  An agriSoilHealth object. Report and dashboard functions require
  `SoilHealthDiagnosis`.

- part:

  Object table to extract.

- type:

  Table or diagnostic plot type.

- id:

  Identifier displayed by diagnostic plots.

- ...:

  Additional arguments passed to base
  [`barplot()`](https://rdrr.io/r/graphics/barplot.html).

- format:

  Output format. DOCX and PDF use optional rmarkdown.

- file:

  Report or dashboard output file.

- title:

  Output title.

- overwrite:

  Whether existing output may be replaced.

- path:

  Export directory for CSV bundle or file path for RDS.

## Value

Table and provenance functions return data frames; `soilhealth_plot()`
invisibly returns plotted data; report, dashboard, and export functions
return `SoilHealthReport`.

## Details

HTML reports and dashboards are static self-contained snapshots. They
are not reactive applications. Export bundles preserve separate
diagnostic tables rather than flattening all semantic layers into one
table.

## Examples

``` r
s <- data.frame(
  sample_id = rep(c("A", "B"), each = 2),
  indicator = rep(c("soc", "respiration"), 2),
  score = c(0.8, 0.4, 0.6, 0.3)
)
d <- soilhealth_diagnose(s)
soilhealth_table(d)
#>   sample_id n_components profile_completeness overall_score
#> 1         A            2                    1            NA
#> 2         B            2                    1            NA
#>                  overall_condition overall_basis
#> 1 profile_only_no_integrated_index          none
#> 2 profile_only_no_integrated_index          none
soilhealth_provenance(d)
#>                                             key
#> 1                               package_version
#> 2                                       created
#> 3                                        source
#> 4                            provenance_version
#> 5                                        id_col
#> 6                                    thresholds
#> 7                                        labels
#> 8                              threshold_source
#> 9                               limit_threshold
#> 10                                        top_n
#> 11 overall_index_required_for_overall_condition
#> 12                        driver_interpretation
#> 13                          uncertainty_aligned
#>                                value
#> 1                              1.0.0
#> 2            2026-09-03 04:37:05 UTC
#> 3               integrated_diagnosis
#> 4                                  1
#> 5                          sample_id
#> 6                                   
#> 7                                   
#> 8   none_no_universal_classification
#> 9                                0.5
#> 10                                 3
#> 11                              TRUE
#> 12 diagnostic_attribution_not_causal
#> 13                             FALSE
```
