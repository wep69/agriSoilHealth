# agriSoilHealth 0.9.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Scientific objective

Version 0.9.0 consolidates the analytical layers implemented through
0.8.0 into an auditable diagnosis and communication layer. It does not
change upstream scoring, MDS, experimental inference, uncertainty,
monitoring, spatial, or biological calculations.

## New S7 classes

### `SoilHealthDiagnosis`

Stores:

- `diagnosis`: one row per diagnosis identifier;
- `components`: complete component score profile;
- `drivers`: attained contributions and limiting pressures;
- `limitations`: ranked limiting components;
- `uncertainty`: optional aligned uncertainty table;
- `level`: indicator/function/biological-function level;
- `method`: profile-only or profile plus explicit index;
- `metadata`: thresholds, identifier semantics, provenance, and
  interpretation.

Scientific invariant: an overall score or overall condition is never
generated unless the user supplies an explicit integrated index.

### `SoilHealthReport`

Stores report/export sections, component tables, generated files, output
format, and provenance. It is used for Markdown, HTML, optional
DOCX/PDF, static dashboard, and export-bundle results.

## New public API

### `soilhealth_diagnose()`

Input: bounded component scores, optional explicit integrated index,
optional aligned uncertainty.

Validation:

- one row per diagnosis identifier and component;
- scores inside `[0,1]`;
- complete identifier alignment for an explicit index;
- complete identifier semantics for supplied uncertainty;
- no universal classification thresholds by default;
- thresholds and labels must be supplied together when categorical
  classification is desired.

Output: `SoilHealthDiagnosis`.

### `soilhealth_drivers()`

Calculates normalized component weights within the available profile,
attained contribution `weight * score`, and limiting pressure
`weight * (1 - score)`.

Interpretation: diagnostic attribution only, explicitly non-causal.

### `soilhealth_limiting()`

Ranks components by weighted limiting pressure and records whether each
score is below a user-visible limitation threshold.

### `soilhealth_explain()`

Generates concise plain-language explanations for each diagnosis
identifier. Every explanation retains the statement that component
attribution is descriptive rather than causal.

### `soilhealth_provenance()`

Flattens package metadata into key-value tables suitable for audit and
export.

### `soilhealth_as_tidy()`

Extracts principal or selected tabular components from typed package
objects without changing the original object.

### `soilhealth_table()`

Standard entry point to diagnosis, component, driver, limitation,
uncertainty, or provenance tables.

### `soilhealth_plot()`

Base R diagnostic bar plots for component profiles, attained
contribution, and limiting pressure. The function returns the plotted
data invisibly.

### `soilhealth_report()`

- Markdown: package-owned serialization;
- HTML: self-contained static document with package-owned CSS;
- DOCX: optional
  [`rmarkdown::word_document`](https://pkgs.rstudio.com/rmarkdown/reference/word_document.html);
- PDF: optional
  [`rmarkdown::pdf_document`](https://pkgs.rstudio.com/rmarkdown/reference/pdf_document.html)
  and local LaTeX.

No report recalculates upstream analytical results.

### `soilhealth_dashboard()`

Creates a static self-contained HTML audit snapshot. It is explicitly
non-reactive and performs no hidden recalculation.

### `soilhealth_export()`

- `csv_bundle`: separate semantic tables plus provenance and manifest;
- `rds`: complete typed R object.

`overwrite=TRUE` removes stale contents of an existing CSV bundle before
writing the new bundle.

## Classification policy

[`soilhealth_diagnose()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
defaults to no categorical classification. Component conditions are
labelled `not_classified_no_thresholds`. If the user supplies thresholds
and labels, metadata records `threshold_source = "user_supplied"`.

This design prevents generic equal-width score bands from being
interpreted as universal agronomic sufficiency standards.

## Explainability policy

The word driver refers only to diagnostic attribution under the declared
score system. It must not be interpreted as:

- a causal effect;
- a structural-equation path coefficient;
- a treatment effect;
- a regression coefficient;
- a model-free statement that manipulating the component will improve
  the outcome.

## Interoperability policy

Tabular export preserves semantic layers rather than flattening every
result into one table. RDS export is preferred when full S7 structure
and metadata must be preserved within R.

## Tests added

Version 0.9.0 adds tests for:

1.  profile-only diagnosis;
2.  explicit-index diagnosis;
3.  diagnostic contribution arithmetic;
4.  limiting-component ranking;
5.  duplicate identifier-component rejection;
6.  plain-language non-causal explanation;
7.  explicit index and uncertainty alignment;
8.  absence of universal classification thresholds;
9.  tidy extraction and provenance;
10. Markdown and HTML report creation;
11. static dashboard semantics;
12. CSV bundle export;
13. RDS round trip;
14. diagnostic plotting;
15. stale export cleanup;
16. exact 0.9.0 API availability.

## Scope exclusions

Version 0.9.0 does not implement:

- reactive Shiny applications;
- automatic causal driver discovery;
- hidden rescoring or index construction inside reports;
- automatic publication claims;
- final cross-platform release certification.

Those exclusions preserve the separation between scientific analysis and
presentation.
