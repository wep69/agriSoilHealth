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

soilhealth_plot(x, type = c("profile", "drivers", "limitations"), id = NULL,
  threshold = NULL, top_n = NULL, ...)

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

- threshold:

  Optional classification threshold(s) on the score scale for
  `soilhealth_plot()`. Defaults to the thresholds stored in the
  diagnosis metadata; threshold lines are drawn only on the profile
  (score) scale.

- top_n:

  For `soilhealth_plot()` with `type = "drivers"` or `"limitations"`,
  show only the `top_n` largest attributions (still in fixed component
  order) and announce the omitted count. Defaults to all drivers, or the
  limitations retained in the object.

- ...:

  Graphical overrides honoured for `main`, `xlab`, and `col` in
  `soilhealth_plot()`; other
  [`barplot()`](https://rdrr.io/r/graphics/barplot.html) arguments that
  would break the declared layout are ignored with a warning.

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
invisibly returns the plotted data, including `plot_order`,
`is_missing`, `value`, and the unit band (`band_lower`, `band_upper`,
`band_type`); report, dashboard, and export functions return
`SoilHealthReport`.

## Details

`soilhealth_plot()` draws horizontal bar displays for one diagnosis
unit. Component order is fixed by first appearance in the diagnosis
object and is never sorted by value, so profiles stay comparable across
units. Missing scores are drawn as empty dotted slots labelled `"NA"`.
When the unit carries an aligned uncertainty band, the profile draws it
as a shaded range around the overall index: a
`scenario_lower`/`scenario_upper` range is labelled as a
weight-sensitivity range, not a sampling confidence interval. Driver and
limitation subtitles state the attained/limiting sums and their relation
to the overall index when the same weights define it, and the
limitations display announces how many components are omitted.
Attributions are descriptive diagnostics, not causal effects.

HTML reports and dashboards are static self-contained snapshots. They
are not reactive applications. Displayed numbers are rounded for reading
(scores/estimates to 3 decimals, probabilities to 3, Monte Carlo
standard errors to 4, p-values to 3 with `<0.001`); long tables declare
how many rows are shown and omitted rather than truncating silently, and
`scenario_*` columns are renamed and labelled as weight-sensitivity
ranges (`weight_sensitivity_*`), never as sampling confidence intervals.
When the aligned uncertainty carries usable estimates, reports and
dashboards also include the standard interpretation table (see
[`soilhealth_interpretation_table`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)).
Export bundles preserve separate diagnostic tables rather than
flattening all semantic layers into one table, and the CSV export stays
complete and unformatted with the original column names.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_diagnose](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md),
[soilhealth_interpretation](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md),
[SoilHealthReport](https://wep69.github.io/agriSoilHealth/reference/SoilHealthReport.md)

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
#> 1                              1.2.0
#> 2            2026-12-23 03:18:11 UTC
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
pdf(NULL)
soilhealth_plot(d, "profile", id = "A", threshold = 0.50)
soilhealth_plot(d, "limitations", id = "A", top_n = 1)
dev.off()
#> agg_record_1cc7498dd34e 
#>                       2 


# Tidy extraction and file outputs go to a temporary directory.
soilhealth_as_tidy(d)
#>   sample_id n_components profile_completeness overall_score
#> 1         A            2                    1            NA
#> 2         B            2                    1            NA
#>                  overall_condition overall_basis
#> 1 profile_only_no_integrated_index          none
#> 2 profile_only_no_integrated_index          none
out <- file.path(tempdir(), "agriSoilHealth-example")
dir.create(out, showWarnings = FALSE)
soilhealth_report(d, format = "markdown",
  file = file.path(out, "report.md"), overwrite = TRUE)@files
#>                                               path   format exists
#> 1 /tmp/Rtmp2I4Mre/agriSoilHealth-example/report.md markdown   TRUE
soilhealth_dashboard(d, file = file.path(out, "dashboard.html"),
  overwrite = TRUE)@files
#>                                                    path    format exists
#> 1 /tmp/Rtmp2I4Mre/agriSoilHealth-example/dashboard.html dashboard   TRUE
soilhealth_export(d, file.path(out, "bundle"), overwrite = TRUE)@files
#>                                                                path   format
#> 1       /tmp/Rtmp2I4Mre/agriSoilHealth-example/bundle/diagnosis.csv      csv
#> 2      /tmp/Rtmp2I4Mre/agriSoilHealth-example/bundle/components.csv      csv
#> 3         /tmp/Rtmp2I4Mre/agriSoilHealth-example/bundle/drivers.csv      csv
#> 4     /tmp/Rtmp2I4Mre/agriSoilHealth-example/bundle/limitations.csv      csv
#> 5      /tmp/Rtmp2I4Mre/agriSoilHealth-example/bundle/provenance.csv      csv
#> 6 /tmp/Rtmp2I4Mre/agriSoilHealth-example/bundle/EXPORT_MANIFEST.txt manifest
#>   exists
#> 1   TRUE
#> 2   TRUE
#> 3   TRUE
#> 4   TRUE
#> 5   TRUE
#> 6   TRUE
```
