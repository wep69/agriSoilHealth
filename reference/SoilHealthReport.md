# Soil Health Report and Export Artifact

S7 container recording sections, tables, generated files, format, and
provenance for reports, static dashboards, and interoperability exports.

## Usage

``` r
SoilHealthReport
```

## Details

Users normally create this object with
[`soilhealth_report()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md),
[`soilhealth_dashboard()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md),
or
[`soilhealth_export()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md).

## Value

An S7 object of class `SoilHealthReport`.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_report](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md),
[soilhealth_diagnose](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
