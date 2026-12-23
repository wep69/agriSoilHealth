# agriSoilHealth 0.8.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release objective

Version 0.8.0 adds a design-aware biological and microbiological
soil-health layer without turning `agriSoilHealth` into a raw sequencing
or biomarker-assignment pipeline.

The implementation preserves the package sequence established in
versions 0.1.0 through 0.7.0:

1.  data/design semantics;
2.  references and scoring;
3.  MDS, soil functions, and optional indices;
4.  experimental inference;
5.  uncertainty and sensitivity;
6.  temporal monitoring;
7.  spatial analysis;
8.  biological and microbiological integration.

## New S7 class

### `SoilHealthBiology`

Stores:

- original or standardized biological data;
- calculated estimates;
- method-specific components;
- analysis method;
- unit label;
- provenance and metadata.

The class validator prevents empty estimate tables, undefined methods,
and ambiguous multi-unit objects where a single unit is required.

## Public API

### `soilhealth_biology()`

Standardizes already measured biological or microbiological indicators
in long format. It checks sample identity, indicator labels, units,
optional analytical methods, duplicates, registry compatibility, and
finite numeric values.

Registered physical or chemical indicators are rejected from this
dedicated layer. Custom biological indicators remain possible unless
strict registry enforcement is requested.

### `soilhealth_respiration()`

Converts cumulative incubation CO2 or CO2-C to a common respiration rate
in `mg CO2-C kg-1 d-1` using explicitly declared gas basis, gas unit,
dry-soil mass unit, and incubation duration unit.

Optional `qCO2` is calculated only when microbial biomass C is supplied
explicitly in compatible units.

### `soilhealth_microbial_biomass()`

Implements fumigation-extraction microbial biomass C or N from the
fumigated-minus-nonfumigated flush divided by an explicitly supplied
extraction coefficient `k`.

No universal `kEC` or `kEN` is hard-coded. Negative flushes are never
converted with [`abs()`](https://rdrr.io/r/base/MathFun.html); the user
must select `error`, `na`, or `keep` explicitly.

### `soilhealth_enzymes()`

Standardizes extracellular enzyme activities and maps recognized enzymes
to broad nutrient-acquisition processes. Process aggregation is
permitted only when unit and analytical-method provenance are
compatible.

No automatic enzyme stoichiometry or in-situ process-rate interpretation
is performed.

### `soilhealth_plfa()`

Aggregates processed PLFA marker abundances using an explicit
user-supplied marker-to-group map. A marker cannot be silently assigned
to multiple microbial groups. Total PLFA and group proportions are
returned, with a fungal:bacterial ratio only when those groups are
explicitly present.

No universal marker dictionary and no automatic PLFA diversity metric
are included.

### `soilhealth_diversity()`

Calculates descriptive observed richness, Shannon diversity,
Gini-Simpson diversity, inverse Simpson diversity, and Pielou evenness
from nonnegative processed abundances.

The function does not rarefy, estimate unobserved richness, correct for
sequencing depth, or perform inferential testing.

### `soilhealth_microbiome()`

Accepts processed sample-by-feature abundance information in long
format, builds an abundance matrix, optionally converts to relative
abundance, calculates descriptive alpha diversity, and optionally
produces Bray-Curtis or presence/absence Jaccard dissimilarities.

It explicitly records that raw sequence processing, rarefaction,
differential-abundance inference, and compositional inference were not
performed.

### `soilhealth_biofunction()`

Aggregates already-scored biological indicators into broad biological
functions. Inputs must already be on a `[0,1]` score scale. Raw
laboratory measurements are not averaged across incompatible units.

## Indicator registry expansion

Version 0.8.0 adds or formalizes registry entries for:

- microbial biomass N;
- metabolic quotient (`qCO2`);
- N-acetyl-beta-glucosaminidase;
- arylsulfatase;
- total PLFA;
- bacterial PLFA;
- fungal PLFA;
- observed microbial richness;
- Shannon diversity;
- Pielou evenness.

Context-sensitive metrics are not automatically assigned a universal
`more is better` direction.

## Synthetic teaching datasets

Four deterministic files are included under `inst/extdata`:

- `soilhealth_biology_demo.csv`, 12 samples;
- `soilhealth_plfa_marker_map.csv`, 8 generic synthetic markers;
- `soilhealth_plfa_demo.csv`, 96 sample-marker records;
- `soilhealth_microbiome_demo.csv`, 240 processed sample-feature
  records.

Every dataset is explicitly flagged as simulated. Generic PLFA marker
labels are intentional and prevent teaching data from implying that a
universal real-world biomarker dictionary is endorsed by the package.

## Documentation and pedagogy

Version 0.8.0 adds `v08-biological-microbiological-soil-health.Rmd`,
bringing the package to nine progressive vignettes. The vignette covers
respiration, microbial biomass, enzyme activities, explicit PLFA
mapping, processed microbiome tables, and biological-function
aggregation.

Every new exported function has at least three documented examples in
the source documentation.

## Scientific boundaries

The following remain intentionally outside version 0.8.0:

- FASTQ parsing and demultiplexing;
- denoising;
- ASV/OTU calling;
- taxonomic assignment;
- phylogenetic-tree construction;
- automatic rarefaction;
- differential-abundance inference;
- automatic compositional-data correction;
- universal PLFA marker assignments;
- automatic ecological enzyme stoichiometry;
- causal interpretation of biological indicators without an appropriate
  experimental design.

## Tests

The release contains 53 `testthat` source files. New tests cover:

- the biological-data contract;
- exact respiration conversions;
- explicit fumigation-extraction coefficients;
- negative-flush policy;
- enzyme unit/method compatibility;
- PLFA mapping ambiguity;
- known-value diversity calculations;
- processed microbiome matrices and dissimilarities;
- score-only biological-function aggregation;
- teaching-data determinism;
- version 0.8.0 API exposure.

Historical version tests were retained as compatibility tests, while
only the current release test requires exact package version 0.8.0.

## Release validation status in this environment

The source tree passes the Python-based static validation suite. The
environment does not contain R/Rscript and external repository access is
unavailable, so runtime parsing, `testthat`, vignette rendering,
`R CMD build`, and `R CMD check --as-cran` remain mandatory local
release gates.
