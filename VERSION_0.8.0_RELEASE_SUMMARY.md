# agriSoilHealth 0.8.0 release summary

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release theme

**Biological & Microbiological Soil Health**

Version 0.8.0 extends the soil-health workflow from physical, chemical,
carbon, experimental, temporal, and spatial analysis to biological and
microbiological measurements while preserving method provenance and
scientific scope boundaries.

## Added public interface

New S7 class:

- `SoilHealthBiology`

New functions:

- [`soilhealth_biology()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_respiration()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_microbial_biomass()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_enzymes()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_plfa()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_diversity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_microbiome()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
- [`soilhealth_biofunction()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)

The package contains 109 exported symbols after this release.

## Methodological safeguards

- Fumigation-extraction coefficients are explicit inputs, not universal
  constants.
- Negative fumigation flushes are never silently converted to positive
  biomass.
- Respiration conversion requires the CO2 basis, gas unit, dry-soil
  mass, and duration.
- Enzyme process aggregation requires compatible units and
  analytical-method provenance.
- PLFA marker-to-group mapping is supplied by the user; the package does
  not ship a universal biomarker dictionary.
- A PLFA marker cannot be assigned to multiple groups silently.
- Microbiome functions operate on processed abundance tables only.
- No automatic rarefaction, differential abundance, compositional
  inference, or raw sequence processing is performed.
- Biological-function aggregation accepts scores in `[0,1]`, not
  heterogeneous raw laboratory measurements.
- Context-sensitive microbial metrics are not automatically interpreted
  as `more is better`.

## Teaching data

Four deterministic synthetic resources were added:

- 12-sample biological assay dataset;
- 8-marker synthetic PLFA mapping table;
- 96-row synthetic PLFA abundance dataset;
- 240-row processed synthetic microbiome abundance dataset.

All are explicitly flagged as simulated.

## Documentation

The release contains:

- 22 R source files;
- 53 test files;
- 9 progressive vignettes;
- a dedicated 0.8.0 biological/microbiological vignette;
- updated architecture, scientific scope, roadmap, reference notes, and
  local validation protocol.

## Static validation

Before release sealing, the source tree reports:

``` text
STATIC VALIDATION PASSED
checks: 511 exports: 109 R files: 22 tests: 53 vignettes: 9
```

The archive verification step must repeat the same checks after
extracting TAR.GZ and ZIP independently and must verify all
source-manifest hashes.

## Source sealing

The final development tree contains 151 files after both manifests are
written. The internal reproducibility manifest covers 130 build-relevant
source files. The top-level source manifest covers 150 files, including
the internal manifest and excluding only itself.

## Runtime release gate

R/Rscript is unavailable in the current execution environment and
external repository access is blocked. Consequently, the delivered
`.tar.gz` is a deterministic source archive rather than a tarball
created by `R CMD build`.

Before a formal R release, execute the complete `LOCAL_VALIDATION.md`
protocol on one immutable source snapshot, including `testthat`, all
nine vignette renders, clean installation, `R CMD build`, and
`R CMD check --as-cran` on exactly the built tarball.
