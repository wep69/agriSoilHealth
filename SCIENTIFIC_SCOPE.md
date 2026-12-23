# Scientific scope and guardrails

## Scope

Updated 2026-12-22. Repository process document; excluded from the
tarball; the user-facing scope and positioning statement is in the
overview vignette and `inst/REFERENCE_NOTES.md`.

The package supports soil-health studies in agricultural experiments,
monitoring networks, farm comparisons, restoration studies, spatial
surveys, and studies with biological or microbiological indicators.
Physical, chemical, carbon-related, biological, microbiological, and
contextual indicators remain scientifically distinct even when
synthesized.

## Biological measurements are method dependent

Respiration, microbial biomass, enzymes, PLFA, and sequencing-derived
community summaries are strongly affected by sampling, storage,
moisture, temperature, incubation, extraction, assay chemistry,
platform, preprocessing, and analytical decisions. These metadata are
therefore part of the scientific result, not optional decoration.

## Fumigation-extraction

[`soilhealth_microbial_biomass()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
calculates the fumigation flush and divides by an explicitly supplied
extraction coefficient. The package does not impose one kEC or kEN
across methods, soils, or analytical platforms. Negative flushes are
treated as an analytical issue and are not converted to positive biomass
automatically.

## Soil respiration

[`soilhealth_respiration()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
standardizes cumulative CO2-C by dry soil mass and incubation time.
Molecular CO2 can be converted to CO2-C only when declared. qCO2 is
calculated only when microbial biomass C is provided in the required
unit and is treated as context dependent rather than universally
lower-is-better.

## Extracellular enzymes

Enzyme activity can inform potential nutrient transformations, but a
single activity is not equivalent to an in-situ process rate. The
package does not combine enzyme activities with different units or
analytical methods and does not automatically infer ecological enzyme
stoichiometry.

## PLFA

PLFA remains useful for microbial biomass/community-structure profiling,
but marker specificity is not universal.
[`soilhealth_plfa()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
therefore requires a user-supplied marker map, disallows implicit marker
double-counting, and does not calculate a PLFA diversity index
automatically.

## Processed microbiome tables

[`soilhealth_diversity()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
and
[`soilhealth_microbiome()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
operate on processed abundance tables. They do not perform read
processing, denoising, ASV/OTU calling, taxonomy assignment,
rarefaction, differential abundance, or compositional inference.
Observed richness and alpha-diversity metrics are descriptive and can be
influenced by sampling depth and unobserved taxa.

## Biological-function synthesis

Raw activities, abundances, ratios, and sequencing counts are not
averaged directly.
[`soilhealth_biofunction()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
requires indicator scores in \[0, 1\], so the reference population or
scoring rule remains visible before biological-function aggregation.

## Earlier scientific guardrails remain active

- experimental and monitoring units are declared before inference;
- subsamples and technical replicates are not independent replication;
- analytical methods and depth remain explicit;
- integrated indices are optional;
- MDS stability is separated from sampling uncertainty;
- repeated observations require repeated-measures structure;
- minimum detectable change is a group-level paired quantity;
- spatial distance methods require a projected CRS;
- interpolation does not create treatment replication.

## Tropical soil context

The package supports tropical and highly weathered soils but does not
ship invented Brazilian scoring curves. Context-specific scoring
parameters require verified provenance.

## Bayesian layer and remaining exclusions

A Bayesian layer is part of the package: a dependency-free Dirichlet
Bayesian bootstrap core (default alpha = 0.5, Jeffreys prior, declared;
alpha = 1 is the canonical Rubin bootstrap), Beta/Dirichlet posteriors
for proportions and reference percentiles, a declared-source Monte Carlo
decomposition, and an optional brms/Stan tier via Suggests (never an
Import). Calibration is declared from executed simulation (difference
HDI coverage 88.0/94.2/96.8% and group-mean 80.1/90.3/94.2% at n =
4/6/10 per group; two-sided pd nominal 10% under the null); the
studentized bootstrap remains the calibrated-interval tool. Bayesian
spatial models, automated anisotropy selection, raw microbiome sequence
processing, differential-abundance inference, microbial network
inference, and remote-sensing fusion remain outside the core. Reporting
is implemented, but it remains downstream of the scientific analysis and
does not hide model selection, rescoring, or index construction.

## Integrated diagnosis and explainability policy

Diagnosis is a downstream interpretation layer.
[`soilhealth_diagnose()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
accepts bounded indicator, soil-function, or biological-function scores
and retains their complete profile. It reports an overall condition only
when a `SoilHealthIndex` is supplied explicitly. Absence of an index is
represented as `profile_only_no_integrated_index`, not replaced by an
unannounced mean.

[`soilhealth_drivers()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
decomposes weighted attained score and weighted deficit. These
quantities identify diagnostic contributions and limitations under the
declared score system. They are not causal effects, path coefficients,
variable importance from an experimental model, or evidence that
changing one component will necessarily change the integrated outcome.

## Reporting and interoperability policy

Reports expose diagnosis, component profile, drivers, limiting
components, uncertainty when aligned, and provenance. Markdown and HTML
outputs are generated directly. DOCX/PDF rendering uses optional
`rmarkdown` and therefore depends on the local Pandoc and, for PDF,
LaTeX toolchain. The dashboard is deliberately static and
self-contained.

CSV export keeps semantic layers in separate files. RDS export preserves
the complete typed object. Export does not imply that downstream
software understands the scientific meaning of experimental units,
scoring references, or uncertainty; those semantics remain in provenance
and documentation.
