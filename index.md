# agriSoilHealth

`agriSoilHealth` is an R-first scientific workflow for context-aware
assessment, synthesis, experimental inference, uncertainty analysis,
temporal monitoring, spatial prediction, and biological integration of
soil health in agricultural systems.

## Stable release: 1.0.0

Version 1.0.0 consolidates nine completed scientific layers and freezes
the first stable public API, deterministic teaching datasets,
progressive documentation, numerical smoke controls, and local
release-validation workflow.

1.  **Scientific data foundations**: typed data, experimental-design
    metadata, unit harmonisation, analytical provenance, depth
    semantics, sample hierarchy, QC, and analysis planning.
2.  **Context, references, and scoring**: local and structured empirical
    reference populations, benchmarks, percentiles, and transparent
    indicator scoring.
3.  **MDS, functions, and optional synthesis**: indicator screening,
    redundancy diagnostics, PCA, common-factor, and correlation-cluster
    minimum data sets, selection stability, soil-function profiles,
    multifunctionality, and optional integrated indices.
4.  **Experimental inference**: fixed-effect models, Gaussian mixed
    models, repeated-measures models, split-plot models, estimated
    marginal means, planned contrasts, standardized effects, descriptive
    diagnostics, and classical MANOVA.
5.  **Uncertainty and sensitivity**: cluster-aware bootstrap,
    complete-pipeline propagation, alternative-reference and
    alternative-scoring scenarios, weight perturbation, ranking
    stability, and probability of management superiority.
6.  **Temporal monitoring**: explicit baselines, paired change,
    unit-level trajectories, design-aware linear trends, descriptive
    monitoring summaries, minimum detectable mean change, and
    detectable-change classification.
7.  **Spatial soil health**: explicit CRS, global and local
    spatial-dependence diagnostics, empirical and fitted variograms,
    prediction grids, kriging, geostatistical validation, and paired
    estimate/uncertainty maps.
8.  **Biological and microbiological soil health**: incubation
    respiration, fumigation-extraction microbial biomass, extracellular
    enzymes, user-mapped PLFA profiles, descriptive diversity, processed
    microbiome abundance tables, and biological-function summaries from
    pre-scored indicators.
9.  **Integrated diagnosis, reporting, and interoperability**: explicit
    profile diagnosis, optional overall condition from a supplied index,
    limiting-component ranking, non-causal diagnostic attribution,
    provenance, standard tables/plots, reports, static dashboards, and
    CSV/RDS export.

The package does not treat soil health as a single number by default.
Indicator scores and soil-function profiles remain inspectable even when
an integrated index is calculated.

## Integrated diagnosis and reporting

\`\`\`\`r score_table \<- data.frame( sample_id = rep(c(“M01”, “M02”),
each = 3), indicator = rep(c(“soc”, “aggregate_stability”,
“respiration”), 2), score = c(0.82, 0.76, 0.48, 0.67, 0.58, 0.31) )

idx \<- soilhealth_index(score_table, method = “weighted_mean”) dx \<-
soilhealth_diagnose( score_table, index = idx, thresholds = c(0.25,
0.50, 0.75), labels = c(“critical”, “low”, “moderate”, “good”) )

soilhealth_limiting(score_table) soilhealth_explain(dx)
soilhealth_provenance(dx)


    If `index` is omitted, `soilhealth_diagnose()` remains profile based and does not manufacture an overall score. If `thresholds` and `labels` are omitted, it also avoids universal categorical classification. `soilhealth_drivers()` reports diagnostic attribution and weighted deficit, not causal effects. Markdown and HTML reports are available without an additional reporting framework; DOCX/PDF rendering remains optional through `rmarkdown`.

    ## Biological workflow added in 0.8.0

    ````r
    bio <- utils::read.csv(
      system.file("extdata", "soilhealth_biology_demo.csv", package = "agriSoilHealth"),
      stringsAsFactors = FALSE
    )

    resp <- soilhealth_respiration(
      bio,
      co2_col = "co2_c_mg",
      soil_mass_col = "soil_mass_g",
      duration_col = "duration_h"
    )

    mbc <- soilhealth_microbial_biomass(
      bio,
      fumigated_col = "c_fumigated_mgkg",
      nonfumigated_col = "c_nonfumigated_mgkg",
      k = 0.45,
      element = "C"
    )

The coefficient in the example is supplied explicitly for the synthetic
exercise. `agriSoilHealth` does not impose a universal
fumigation-extraction coefficient.

### PLFA

\`\`\`\`r plfa \<- utils::read.csv( system.file(“extdata”,
“soilhealth_plfa_demo.csv”, package = “agriSoilHealth”),
stringsAsFactors = FALSE ) plfa_map \<- utils::read.csv(
system.file(“extdata”, “soilhealth_plfa_marker_map.csv”, package =
“agriSoilHealth”), stringsAsFactors = FALSE )

p \<- soilhealth_plfa( plfa, marker_map = plfa_map\[, c(“marker”,
“group”)\], unit_col = “unit” )


    Marker assignments are user supplied. The package does not ship a universal PLFA biomarker dictionary.

    ### Processed microbiome abundance tables

    ````r
    micro <- utils::read.csv(
      system.file("extdata", "soilhealth_microbiome_demo.csv", package = "agriSoilHealth"),
      stringsAsFactors = FALSE
    )

    mic <- soilhealth_microbiome(
      micro,
      taxon_col = "taxon",
      abundance_col = "abundance",
      transform = "relative",
      distance = "bray_curtis"
    )

This is a descriptive integration layer. It does not perform raw
sequence processing, denoising, ASV/OTU calling, taxonomic assignment,
automatic rarefaction, differential-abundance analysis, or compositional
inference.

## Stable 1.0.0 release engineering

The 1.0.0 source freezes the complete NAMESPACE in an API-stability test
and freezes all deterministic teaching datasets with SHA-256 hashes.
`tools/preflight_release.R` checks source parsing, manifests, dataset
structure, and validation dependencies. After installation,
`tools/numerical_smoke.R` checks deterministic numerical identities
across conversion, scoring, synthesis, diagnosis, biology, modelling,
monitoring, and reporting.

`LOCAL_VALIDATION.md` defines the required local release gate. The final
validated artifact is the tarball produced by `R CMD build` and checked
with `R CMD check --as-cran`, not a manually compressed source archive.

## Scientific interpretation

- The experimental or monitoring unit is declared before inference or
  bootstrap analysis.
- Subsamples, depth layers, repeated observations, technical replicates,
  and long-format indicator rows are not counted as independent
  replication.
- Random effects and residual-correlation structures are not added
  silently.
- Integrated indices remain optional summaries and should be reported
  with their components.
- Bootstrap confidence intervals, deterministic sensitivity scenarios,
  MDS stability, and spatial prediction uncertainty are distinct
  quantities.
- Minimum detectable change is a group-level paired mean-change
  quantity, not an individual laboratory threshold.
- Spatial distance calculations require a projected CRS with meaningful
  linear units.
- Kriging predictions are reported with prediction variance and standard
  error.
- Interpolated cells or pixels do not create experimental replication or
  treatment-effect evidence.
- Biological assays retain incubation, extraction, unit, and method
  provenance.
- Negative fumigation flushes are never converted to positive biomass
  silently.
- PLFA group summaries require explicit marker assignments.
- Alpha diversity from processed abundance tables is descriptive and
  does not correct for unobserved taxa or unequal sequencing depth.
- Raw enzyme activities, PLFA abundances, and sequencing counts are
  never combined directly into a biological-function score.

## Progressive documentation

The eleven vignettes cover:

- package architecture and scope;
- data structure, experimental design, units, depth, methods, and QC;
- context, reference populations, and indicator scoring;
- minimum data sets, soil functions, multifunctionality, and integrated
  indices;
- design-aware experimental inference;
- uncertainty, sensitivity, complete-pipeline propagation, and ranking
  stability;
- temporal monitoring, trajectories, trends, and minimum detectable mean
  change;
- spatial dependence, variograms, kriging, validation, hotspots, and
  uncertainty maps;
- biological and microbiological soil-health integration.
- integrated diagnosis, explainability, reporting, and interoperability.
- a complete foundations-to-advanced 1.0.0 tutorial connecting the core
  workflow.

All included teaching data are explicitly simulated and are not
experimental evidence.

## Installation (validated 1.0.0)

``` r

remotes::install_github(
    "wep69/agriSoilHealth",
    dependencies = TRUE,
    build_vignettes = TRUE,
    upgrade = "ask",
    force = FALSE
)
```

Alternative with pak (fast, without vignette rebuild):

``` r

pak::pak("wep69/agriSoilHealth")
```

Validated source tarball: `artifacts/agriSoilHealth_1.0.0.tar.gz` (+
SHA-256 in `artifacts/agriSoilHealth_1.0.0_VALIDATED_SHA256.txt`)
produced by `R CMD build` and checked with `R CMD check --as-cran` (0
ERROR, 0 WARNING, 2 NOTEs: New submission + Rd line widths). Site:
<https://wep69.github.io/agriSoilHealth/>
