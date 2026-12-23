# Integrated Soil Health Diagnosis

S7 container for component profiles, diagnostic attributions, limiting
components, aligned uncertainty, and optional overall condition based
only on an explicitly supplied integrated index.

## Usage

``` r
SoilHealthDiagnosis
```

## Details

Users normally create this object with
[`soilhealth_diagnose()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md).
Diagnostic attributions are descriptive and are not causal effects.

## Value

An S7 object of class `SoilHealthDiagnosis`.

## References

OECD and Joint Research Centre (2008). *Handbook on Constructing
Composite Indicators: Methodology and User Guide*. OECD Publishing.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_diagnose](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md),
[soilhealth_interpretation](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md),
[soilhealth_report](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
