# agriSoilHealth implementation roadmap

> **Historical record (marked 2026-12-22).** This document describes the
> implementation roadmap up to 1.0.0 as it stood then. Counts, versions
> and validation claims below are not the current state of the package
> (135 exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

| Version | Scientific milestone | Status |
|----|----|----|
| 0.1.0 | Data structure, design, validation, units, indicator registry | Consolidated into 1.0.0 |
| 0.2.0 | Context, empirical references, benchmarks, indicator scoring | Consolidated into 1.0.0 |
| 0.3.0 | Redundancy, MDS, MDS stability, soil functions, optional indices | Consolidated into 1.0.0 |
| 0.4.0 | Experimental models, contrasts, repeated measures, split plots, MANOVA | Consolidated into 1.0.0 |
| 0.5.0 | Bootstrap, full-pipeline propagation, sensitivity, ranking stability | Consolidated into 1.0.0 |
| 0.6.0 | Temporal monitoring, trajectories, baseline change, minimum detectable change | Consolidated into 1.0.0 |
| 0.7.0 | Spatial diagnostics, geostatistics, maps, spatial uncertainty | Consolidated into 1.0.0 |
| 0.8.0 | Biological and microbiological integration | Consolidated into 1.0.0 |
| 0.9.0 | Diagnosis, explainability, reporting, interoperability | Consolidated into 1.0.0 |
| 1.0.0 | Stable API, frozen teaching data, end-to-end tutorial, numerical controls, release QA | Implemented in source |

## 1.0.0 release rule

The source is feature-complete for the stable release. Promotion from
source-complete to validated release requires executable local R
validation on the exact immutable source state, followed by
`R CMD build` and `R CMD check --as-cran` on the resulting tarball. The
checksum of that checked tarball becomes the release artifact
identifier.

## Post-1.0 priorities

1.  Validate minimum supported R 4.3.x, current R, and R-devel.
2.  Accumulate externally benchmarked numerical examples against
    independent implementations.
3.  Add reference profiles only when calibration sources and methods are
    fully documented.
4.  Improve performance without changing scientific defaults.
5.  Add report templates and downstream interoperability without hiding
    upstream choices.
6.  Maintain backward compatibility or use explicit deprecation before
    any breaking change.
