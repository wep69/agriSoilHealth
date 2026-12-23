# agriSoilHealth API stability policy

Updated 2026-12-22. Repository process document; excluded from the
tarball by `.Rbuildignore`. The user-facing summary of breaking changes
lives in `NEWS.md`.

## Stable public surface

Version 1.0.0 froze the first stable API at 122 exported classes and
functions, regression-tested by
`tests/testthat/test-api-stability-100.R` and the package `NAMESPACE`.
The development cycle after 1.0.0 added symbols without removing or
renaming any: +6 interpretation functions (Phase 2, 128 exports) and +7
Bayesian functions (Phase 3, 135 exports). The full surface is
enumerated in the pkgdown reference index (`_pkgdown.yml`), grouped by
theme, and every export has a help alias.

### Maturity tiers

- **Stable core (1.0.0 surface):** data/design semantics, context and
  scoring, MDS/functions/indices, experimental inference, monitoring,
  spatial, biology, diagnosis and reporting. Signatures do not change
  without a deprecation period.
- **Corrected machinery (Phase 1):** the uncertainty functions keep
  their names, but defaults and estimands were corrected where 1.0.0 was
  silently wrong (group-stratified resampling by default, unit-level
  estimand, studentized default interval, explicit guardrails). These
  are declared behaviour changes in `NEWS.md`, not silent drift; results
  from 1.0.0 for grouped bootstrap analyses should be recomputed.
- **Newer layers (Phases 2-3):** interpretation tables/figures and the
  Bayesian tier are public and documented, with calibration declared
  from executed simulation. Their output columns may still gain elements
  in development releases; column removals or renames require a NEWS
  entry.

### Compatibility rule

A public symbol must not be removed or renamed in a maintenance release.
A future breaking change requires a documented deprecation period, an
entry in `NEWS.md`, migration guidance, and a major-version decision
when appropriate. Correcting a silently wrong default or estimand is
treated as a declared breaking change, never shipped unannounced.

### Object compatibility

The public S7 classes are part of the stable interface. Their scientific
meaning is stable, but internal metadata may gain new named elements in
backward-compatible releases. Downstream code should access documented
properties and must not depend on undocumented list ordering inside
metadata.

### Reproducibility rule

All analytical objects record package provenance. Analyses used in
publications should save the final typed object as RDS together with
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html), the package
tarball checksum, the scoring/reference definitions, and random seeds
when stochastic methods are used.
