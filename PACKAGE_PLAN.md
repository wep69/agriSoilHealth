# agriSoilHealth package plan

> **Historical record (marked 2026-12-22).** This document describes the
> original package plan as it stood then. Counts, versions and validation claims below
> are not the current state of the package (135 exports, 12 vignettes,
> development version in `DESCRIPTION`); see `RELEASE_STATUS.md` for the
> executed current numbers. Kept for provenance; excluded from the
> built tarball.


## Stable implementation boundary: 1.0.0

`agriSoilHealth` is an R-first workflow for soil-health data semantics, context-aware scoring, MDS and soil-function synthesis, experimental inference, uncertainty analysis, temporal monitoring, spatial prediction, biological integration, and audit-oriented diagnosis/reporting.

## 1.0.0 consolidation contract

Version 1.0.0 does not introduce a new scientific estimator. It consolidates the analytical layers developed from 0.1.0 through 0.9.0 and freezes their first stable public interface.

```text
field/laboratory observations
        |
        v
data semantics + design + QC
        |
        v
context + reference + scoring
        |
        +--> optional MDS
        |
        v
soil-function profile
        |
        +--> optional integrated index
        |
        +--> experimental inference / uncertainty
        |
        +--> temporal / spatial / biological branches
        |
        v
auditable diagnosis
        |
        v
report + provenance + export
```

## Stable-release assets

- frozen NAMESPACE and API regression test;
- frozen deterministic teaching datasets and SHA-256 manifest;
- 11 progressive vignettes including one end-to-end tutorial;
- static source validator;
- R preflight validator;
- deterministic numerical smoke script;
- local Windows/Linux validation procedure;
- release checklist;
- reproducibility and API-stability policies.

## Scientific boundaries retained

- integrated synthesis is optional;
- no universal diagnostic thresholds are package defaults;
- diagnostic attribution is non-causal;
- design and sampling hierarchy precede inference;
- uncertainty types remain distinct;
- spatial interpolation does not create replication;
- PLFA mappings and fumigation-extraction coefficients remain explicit;
- raw microbiome bioinformatics is out of scope.

## Post-1.0 development

Post-1.0 releases should prioritise backward-compatible improvements, additional validated reference profiles, performance, reporting ergonomics, and externally benchmarked numerical validation. Breaking API changes require an explicit deprecation and major-version decision.
