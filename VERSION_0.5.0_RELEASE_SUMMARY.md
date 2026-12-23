# agriSoilHealth 0.5.0 release summary

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release objective

Version 0.5.0 adds uncertainty propagation and sensitivity analysis to
the design-aware soil-health workflow established in versions 0.1.0
through 0.4.0. The release keeps each source of uncertainty identifiable
rather than reducing all variability to one generic interval.

## New public API

- `SoilHealthUncertainty`
- [`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_uncertainty()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_weight_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_reference_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_scoring_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_rank_stability()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
- [`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)

The complete package now exposes 82 symbols.

## Main capabilities

### Cluster-aware bootstrap

[`soilhealth_bootstrap()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
resamples complete independent units, optionally within declared strata.
Long-format indicator rows are never treated as independent bootstrap
observations. The resampling unit must be declared explicitly.

### Complete-pipeline propagation

[`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
reruns a deterministic user-defined pipeline for each bootstrap dataset.
The callback can rebuild references, scoring rules, MDS, soil functions,
integrated indices, and fitted models. Failed replicates are retained in
provenance, and the function enforces a minimum success fraction and
stable estimand names.

### Deterministic scenario sensitivity

[`soilhealth_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md),
[`soilhealth_reference_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md),
and
[`soilhealth_scoring_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
quantify dependence on declared analytical choices. Their spreads are
reported as scenario ranges, not confidence intervals.

### Feature-weight sensitivity

[`soilhealth_weight_sensitivity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
uses controlled Dirichlet perturbations around a baseline weight vector.
The resulting central interval is labeled with `scenario_lower`,
`scenario_upper`, and `scenario_range`. Metadata explicitly identifies
it as a sensitivity-quantile interval rather than a sampling confidence
interval.

### Ranking stability and superiority

[`soilhealth_rank_stability()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
estimates treatment or management rank distributions. It resamples units
within groups when no block is declared and resamples complete blocks
when a block structure is provided.
[`soilhealth_superiority()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md)
converts the same bootstrap scheme into pairwise differences and
probabilities that one management is better than another under the
declared direction of benefit.

## Scientific guardrails

Version 0.5.0:

- requires explicit resampling units;
- rejects units crossing bootstrap strata;
- rejects multiple ranking outcomes for the same independent unit;
- requires every declared block to contain every ranked group;
- preserves the caller’s random-number state;
- requires stable names for pipeline estimands;
- records failed pipeline replicates;
- distinguishes scenario sensitivity from sampling confidence intervals;
- keeps MDS stability separate from complete uncertainty propagation;
- does not introduce p-value-driven model selection or arbitrary model
  averaging.

## Documentation and tests

The source contains:

- 19 R source files;
- 24 testthat files;
- 6 progressive vignettes;
- a dedicated uncertainty and sensitivity vignette;
- a complete local release-validation protocol;
- a source manifest with SHA-256 hashes.

## Static validation

The final source passed 329 static checks before packaging. The final
TAR.GZ and ZIP must also be extracted and subjected to the same
validator and manifest verification before distribution.

## Executable release status

The current environment does not contain R or Rscript. Therefore the
distributed archive is a deterministic source archive, not a tarball
generated by `R CMD build`. The canonical R release gate remains:

1.  parse all R files;
2.  regenerate roxygen2 documentation;
3.  run the complete testthat suite;
4.  render all six vignettes;
5.  install into a clean library;
6.  execute `R CMD build`;
7.  execute `R CMD check --as-cran` on the exact built tarball;
8.  freeze checksums for that exact artifact.

Detailed commands are provided in `LOCAL_VALIDATION.md`.
