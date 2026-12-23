# agriSoilHealth architecture

> **Historical record (marked 2026-12-22).** This document describes the
> architecture as designed up to 1.0.0 as it stood then. Counts,
> versions and validation claims below are not the current state of the
> package (135 exports, 12 vignettes, development version in
> `DESCRIPTION`); see `RELEASE_STATUS.md` for the executed current
> numbers. Kept for provenance; excluded from the built tarball.

## Stable scientific pipeline in 1.0.0

``` text
sampling and experimental design
        |
        v
data semantics and QC
        |
        +----------------------------+
        |                            |
        v                            v
context and references        biological laboratory layer
        |                            |
        v                            +--> respiration
indicator scoring                   +--> microbial biomass
        |                            +--> enzymes
        |                            +--> PLFA with explicit marker map
        |                            +--> processed microbiome descriptors
        |                            |
        +-------------<--------------+
        |
        v
screening, redundancy, and MDS
        |
        v
soil-function and biological-function profiles
        |
        +--> multifunctionality
        +--> optional integrated synthesis
        |
        v
design-aware experimental inference
        |
        v
uncertainty and sensitivity
        |
        +-------------------------+
        |                         |
        v                         v
temporal monitoring          spatial soil health
        |                         |
        +------------+------------+
                     |
                     v
       integrated diagnosis and explanation
                     |
          +----------+----------+
          |                     |
          v                     v
      reporting            interoperability
```

## Stable S7 objects in 1.0.0

- `SoilHealthData`
- `SoilHealthDesign`
- `SoilHealthIndicator`
- `SoilHealthPlan`
- `SoilHealthReference`
- `SoilHealthScores`
- `SoilHealthMDS`
- `SoilHealthFunctions`
- `SoilHealthIndex`
- `SoilHealthModel`
- `SoilHealthUncertainty`
- `SoilHealthMonitoring`
- `SoilHealthSpatial`
- `SoilHealthBiology`
- `SoilHealthDiagnosis`
- `SoilHealthReport`

## Biological object contract

`SoilHealthBiology` stores:

- original input data;
- method-specific derived estimates;
- method-specific components such as PLFA marker tables, abundance
  matrices, dissimilarities, or mappings;
- unit or unit-family label;
- provenance metadata.

The class does not imply that different biological measurements are
directly comparable. Comparability is established only after a
defensible reference/scoring step.

## Biological invariants

1.  A fumigation-extraction coefficient is explicit and stored in
    provenance.
2.  A negative fumigation flush is never silently absolutized.
3.  Respiration conversion preserves carbon basis, soil mass, incubation
    duration, and conversion provenance.
4.  Enzyme activities are not pooled across incompatible units or
    analytical methods.
5.  PLFA markers have no universal built-in group assignment.
6.  One PLFA marker is not double-counted across groups by default.
7.  PLFA diversity is not inferred automatically from a marker profile.
8.  Microbiome input is an already processed abundance table.
9.  Automatic rarefaction is not performed.
10. Alpha diversity is labelled descriptive and observed-feature based.
11. Raw sequence bioinformatics and differential-abundance inference
    remain outside the package core.
12. Biological functions aggregate only indicator scores in \[0, 1\],
    never raw activities or counts.

## Cross-layer invariants

1.  Samples, composites, subsamples, and technical replicates are not
    interchangeable experimental units.
2.  Depth boundaries are not interpreted without explicit depth units.
3.  Analytical methods and units remain part of provenance.
4.  Reference populations are empirical comparison sets, not universal
    sufficiency standards.
5.  Mixed units are not pooled silently.
6.  A reference distribution cannot manufacture an agronomic optimum.
7.  MDS selection rules and stability remain inspectable.
8.  Integrated indices are optional and do not replace indicator or
    function profiles.
9.  Repeated observations are not analysed as independent replicates.
10. P-values are not automatic model-selection rules.
11. Bootstrap resampling occurs at declared independent units or
    complete blocks.
12. Scenario ranges are not labelled confidence intervals.
13. Minimum detectable change is a paired group mean-change quantity.
14. Distance-based spatial methods require a projected CRS.
15. Kriging estimates retain prediction variance and standard error.
16. Spatial interpolation and treatment-effect inference remain distinct
    analytical tasks.

## Diagnosis and reporting invariants retained in 1.0.0

1.  Diagnosis operates on already bounded component scores.

2.  An overall condition requires an explicitly supplied integrated
    index.

3.  Component profiles remain available even when an overall index
    exists.

4.  Diagnostic contribution and limiting pressure are descriptive
    attributions, not causal effects.

5.  Duplicate identifier-component scores are rejected rather than
    aggregated silently.

6.  Reports retain limitations, drivers, explanation, and provenance as
    separate auditable sections.

7.  The HTML dashboard is a static snapshot and performs no hidden
    recalculation.

8.  CSV exports preserve semantic tables separately; RDS export
    preserves the complete typed object. \## 1.0.0 release-engineering
    invariants

9.  The complete NAMESPACE is regression tested as a stable public
    surface.

10. Deterministic teaching datasets are frozen by SHA-256.

11. Source validation, R parsing, testthat, vignette rendering,
    numerical smoke controls, build, and check are separate gates.

12. The final release artifact is the tarball produced by `R CMD build`,
    not a manually compressed source archive.

13. `R CMD check --as-cran` must run on exactly the tarball that is
    archived or submitted.

14. The checked tarball is reinstalled into a clean library and the
    numerical smoke test is rerun.

15. The final tarball SHA-256 is archived with `00check.log` and session
    information.
