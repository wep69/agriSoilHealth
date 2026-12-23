# agriSoilHealth 0.9.0 release summary

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Milestone

Version 0.9.0 implements integrated diagnosis, explainability,
reporting, and interoperability on top of the scientific layers
completed through 0.8.0.

## Public surface

The release adds two S7 classes and eleven public functions, bringing
the source API to 122 exported symbols.

New classes:

- `SoilHealthDiagnosis`
- `SoilHealthReport`

New functions:

- [`soilhealth_diagnose()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
- [`soilhealth_drivers()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
- [`soilhealth_limiting()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
- [`soilhealth_explain()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
- [`soilhealth_provenance()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
- [`soilhealth_as_tidy()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
- [`soilhealth_table()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
- [`soilhealth_plot()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
- [`soilhealth_report()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
- [`soilhealth_dashboard()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)
- [`soilhealth_export()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_reporting.md)

## Scientific safeguards

- no integrated index is generated implicitly during diagnosis;
- no categorical soil-health thresholds are imposed by default;
- user classification thresholds are stored explicitly in provenance;
- driver attribution is explicitly non-causal;
- diagnosis rejects duplicate identifier-component scores;
- an explicit index must cover all diagnosis identifiers;
- supplied uncertainty must have an alignable identifier and recognized
  interval/dispersion columns;
- reports expose component profiles and provenance rather than only the
  final condition;
- the dashboard is static and non-reactive;
- CSV exports preserve separate semantic tables;
- RDS export preserves the complete typed object;
- stale CSV bundle files are removed when explicit overwrite is
  requested.

## Documentation

The progressive vignette set now contains ten documents.
`v09-integrated-diagnosis-reporting.Rmd` demonstrates profile-only
diagnosis, explicit-index diagnosis, optional user-supplied
classification, diagnostic contribution, limiting components,
explanation, provenance, reports, dashboard, and export.

## Validation status in the construction environment

Static validation currently reports:

``` text
STATIC VALIDATION PASSED
checks: 601 exports: 122 R files: 24 tests: 68 vignettes: 10
```

The construction environment still has no R/Rscript runtime. Therefore
source parsing, `testthat`, vignette rendering, installation,
`R CMD build`, and `R CMD check --as-cran` remain explicit local release
gates and are documented in `LOCAL_VALIDATION.md`.

The sealed source tree contains 175 files including
`SOURCE_MANIFEST_SHA256.txt`; the internal manifest covers the other 174
files. A top-level manifest distributed beside the archives covers all
175 files in the package tree.
