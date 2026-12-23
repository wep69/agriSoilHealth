# Biological and microbiological soil health analysis

Tools for auditable biological and microbiological indicators, including
incubation respiration, fumigation-extraction biomass, extracellular
enzyme activities, explicitly mapped PLFA profiles, descriptive alpha
diversity, processed microbiome abundance tables, and aggregation of
pre-scored indicators into biological functions.

## Usage

``` r
soilhealth_biology(x, id_col = NULL, indicator_col = "indicator",
  value_col = "value", unit_col = "unit", method_col = "method",
  replicate_col = NULL, strict_registry = FALSE)

soilhealth_respiration(x, id_col = NULL, co2_col, soil_mass_col, duration_col,
  co2_basis = c("CO2-C", "CO2"), co2_unit = c("mg", "ug", "g"),
  soil_mass_unit = c("g", "kg"), duration_unit = c("h", "d"),
  biomass_c_col = NULL)

soilhealth_microbial_biomass(x, id_col = NULL, fumigated_col,
  nonfumigated_col, k, element = c("C", "N"),
  concentration_unit = NULL, negative = c("error", "na", "keep"))

soilhealth_enzymes(x, id_col = NULL, enzyme_col = "enzyme",
  activity_col = "activity", unit_col = NULL, unit = NULL,
  method_col = NULL, method = NULL, mapping = NULL, aggregate_process = FALSE)

soilhealth_plfa(x, id_col = NULL, marker_col = "marker",
  abundance_col = "abundance", marker_map, unit_col = NULL,
  unit = NULL, unmapped = c("error", "keep"))

soilhealth_diversity(x, id_col = NULL, taxon_col = "taxon",
  abundance_col = "abundance",
  measures = c("richness", "shannon", "simpson", "inverse_simpson", "pielou"),
  log_base = exp(1))

soilhealth_microbiome(x, id_col = NULL, taxon_col = "taxon",
  abundance_col = "abundance", transform = c("relative", "none"),
  distance = c("bray_curtis", "jaccard", "none"))

soilhealth_biofunction(x, id_col = NULL, indicator_col = "indicator",
  score_col = "score", mapping = NULL)
```

## Arguments

- x:

  A compatible data frame or supported soil-health object. Microbiome
  and PLFA inputs are expected to be already processed laboratory
  outputs.

- id_col:

  Column identifying the biological sample or analysis unit.

- indicator_col:

  Indicator-name column.

- value_col:

  Numeric indicator-value column.

- unit_col:

  Optional measurement-unit column.

- method_col:

  Optional analytical-method column.

- method:

  Optional scalar analytical-method label when no method column is used.

- replicate_col:

  Optional explicit technical-replicate identifier.

- strict_registry:

  Require every indicator to be registered by the package.

- co2_col:

  Cumulative carbon dioxide or carbon dioxide carbon column.

- soil_mass_col:

  Dry soil mass column.

- duration_col:

  Incubation-duration column.

- co2_basis:

  Whether cumulative gas is expressed as CO2-C or molecular CO2.

- co2_unit:

  Mass unit of cumulative carbon dioxide.

- soil_mass_unit:

  Dry soil mass unit.

- duration_unit:

  Incubation-duration unit.

- biomass_c_col:

  Optional microbial biomass C column in mg C kg-1 for qCO2.

- fumigated_col:

  Fumigated extract concentration column.

- nonfumigated_col:

  Non-fumigated extract concentration column.

- k:

  Explicit fumigation-extraction coefficient in (0, 1\]. No universal
  value is supplied automatically.

- element:

  Carbon or nitrogen microbial biomass.

- concentration_unit:

  Unit retained for microbial biomass. If `NULL`, defaults to mg C kg-1
  or mg N kg-1 according to `element`.

- negative:

  Policy for a negative fumigation flush.

- enzyme_col:

  Enzyme-name column.

- activity_col:

  Extracellular-enzyme activity column.

- unit:

  Explicit scalar unit when no unit column is used.

- mapping:

  For enzymes, a data frame with `enzyme` and `process`. For biological
  functions, a data frame with `indicator`, `biofunction`, and optional
  `weight`.

- aggregate_process:

  Sum enzyme activities within a process only when unit and method
  compatibility has been established.

- marker_col:

  PLFA-marker column.

- abundance_col:

  Non-negative processed abundance column.

- marker_map:

  User-supplied data frame with one `marker` to one `group` assignment.

- unmapped:

  Whether an unmapped PLFA marker is an error or retained as
  `"unmapped"`.

- taxon_col:

  Processed microbial feature, taxon, OTU, or ASV column.

- measures:

  Alpha-diversity metrics to retain.

- log_base:

  Logarithm base used for Shannon and Pielou metrics.

- transform:

  Optional total-sum scaling to relative abundance.

- distance:

  Optional descriptive Bray-Curtis or Jaccard dissimilarity.

- score_col:

  Indicator score column in \[0, 1\].

## Value

A `SoilHealthBiology` object containing the original data, compact
derived estimates, method-specific components, a unit label, and
provenance metadata.

## Details

The version 0.8.0 layer intentionally does not perform raw 16S or ITS
sequence processing, denoising, ASV or OTU calling, taxonomic
assignment, automatic rarefaction, differential-abundance inference, or
universal PLFA biomarker assignment.

`soilhealth_microbial_biomass()` requires an explicit extraction
coefficient because fumigation-extraction calibration depends on the
analytical protocol and context. `soilhealth_plfa()` requires a
user-supplied marker map because individual PLFA markers are not treated
as universally specific to one microbial group.

`soilhealth_diversity()` returns descriptive metrics for observed,
processed abundances. It does not correct for unobserved taxa or unequal
sampling depth. `soilhealth_biofunction()` aggregates only already
scored indicators, never raw enzyme activities, PLFA abundances, or
sequence counts.

## References

Vance, E. D., Brookes, P. C. and Jenkinson, D. S. (1987). An extraction
method for measuring soil microbial biomass C. *Soil Biology and
Biochemistry*, 19(6), 703–707.
[doi:10.1016/0038-0717(87)90052-6](https://doi.org/10.1016/0038-0717%2887%2990052-6)
.

Brookes, P. C., Landman, A., Pruden, G. and Jenkinson, D. S. (1985).
Chloroform fumigation and the release of soil nitrogen. *Soil Biology
and Biochemistry*, 17(6), 837–842.
[doi:10.1016/0038-0717(85)90144-0](https://doi.org/10.1016/0038-0717%2885%2990144-0)
.

Frostegard, A., Tunlid, A. and Baath, E. (2011). Use and misuse of PLFA
measurements in soils. *Soil Biology and Biochemistry*, 43(8),
1621–1625.
[doi:10.1016/j.soilbio.2010.11.021](https://doi.org/10.1016/j.soilbio.2010.11.021)
.

Taggart, M. G. et al. (2025). Fitting soil extracellular enzyme activity
into the complex network of abiotic and biotic soil properties often
associated with soil health. *Frontiers in Microbiology*, 16, 1638267.
[doi:10.3389/fmicb.2025.1638267](https://doi.org/10.3389/fmicb.2025.1638267)
.

Peterson, C. B., Saha, S. and Do, K.-A. (2024). Analysis of microbiome
data. *Annual Review of Statistics and Its Application*, 11, 483–504.
[doi:10.1146/annurev-statistics-040522-120734](https://doi.org/10.1146/annurev-statistics-040522-120734)
.

Shannon, C. E. (1948). A mathematical theory of communication. *Bell
System Technical Journal*, 27(3), 379–423.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_indicators](https://wep69.github.io/agriSoilHealth/reference/soilhealth_indicators.md),
[soilhealth_functions](https://wep69.github.io/agriSoilHealth/reference/soilhealth_functions.md),
[soilhealth_diagnose](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)

## Examples

``` r
# soilhealth_biology(): three uses
bio_long <- data.frame(sample_id = c("S1", "S1", "S2", "S2"),
  indicator = rep(c("respiration", "microbial_biomass_c"), 2),
  value = c(120, 320, 145, 360),
  unit = rep(c("mg CO2-C kg-1 d-1", "mg kg-1"), 2), method = "declared")
soilhealth_biology(bio_long)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 4 obs. of  5 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ value    : num  120 320 145 360
#>  .. $ unit     : chr  "mg CO2-C kg-1 d-1" "mg kg-1" "mg CO2-C kg-1 d-1" "mg kg-1"
#>  .. $ method   : chr  "declared" "declared" "declared" "declared"
#>  @ estimates : 'data.frame': 4 obs. of  6 variables:
#>  .. $ sample_id          : chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator          : chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ canonical_indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ value              : num  120 320 145 360
#>  .. $ unit               : chr  "mg CO2-C kg-1 d-1" "mg kg-1" "mg CO2-C kg-1 d-1" "mg kg-1"
#>  .. $ analytical_method  : chr  "declared" "declared" "declared" "declared"
#>  @ components: List of 1
#>  .. $ registry:'data.frame': 34 obs. of  9 variables:
#>  ..  ..$ name          : chr [1:34] "bulk_density" "total_porosity" "aggregate_stability" "infiltration_rate" ...
#>  ..  ..$ domain        : chr [1:34] "physical" "physical" "physical" "physical" ...
#>  ..  ..$ preferred_unit: chr [1:34] "Mg m-3" "%" "%" "mm h-1" ...
#>  ..  ..$ unit_dimension: chr [1:34] "bulk_density" "proportion_percent" "proportion_percent" "infiltration_rate" ...
#>  ..  ..$ direction     : chr [1:34] "less" "more" "more" "more" ...
#>  ..  ..$ functions     :List of 34
#>  ..  .. ..$ : chr [1:2] "rooting" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "rooting" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "soil_structure" "water_regulation"
#>  ..  .. ..$ : chr "water_regulation"
#>  ..  .. ..$ : chr "rooting"
#>  ..  .. ..$ : chr [1:2] "buffering" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "buffering" "rooting"
#>  ..  .. ..$ : chr "nutrient_cycling"
#>  ..  .. ..$ : chr "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "rooting" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:3] "carbon_cycling" "soil_structure" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "carbon_cycling" "soil_structure"
#>  ..  .. ..$ : chr "carbon_cycling"
#>  ..  .. ..$ : chr [1:2] "carbon_cycling" "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "carbon_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "nutrient_cycling" "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "carbon_cycling"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  ..  ..$ context       :List of 34
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:3] "texture" "water_content" "depth"
#>  ..  .. ..$ : chr [1:2] "soil_class" "crop"
#>  ..  .. ..$ : chr [1:2] "soil_class" "crop"
#>  ..  .. ..$ : chr [1:2] "texture" "soil_class"
#>  ..  .. ..$ : chr "soil_class"
#>  ..  .. ..$ : chr "soil_class"
#>  ..  .. ..$ : chr [1:4] "texture" "soil_class" "depth" "climate"
#>  ..  .. ..$ : chr [1:3] "texture" "soil_class" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "method"
#>  ..  .. ..$ : chr [1:3] "temperature" "moisture" "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr [1:3] "temperature" "moisture" "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  ..  ..$ description   : chr [1:34] "Dry bulk density of soil." "Total pore volume expressed as a percentage." "Fraction or percentage of stable soil aggregates." "Water infiltration rate." ...
#>  ..  ..$ aliases       :List of 34
#>  ..  .. ..$ : chr "bd"
#>  ..  .. ..$ : chr "porosity"
#>  ..  .. ..$ : chr "was"
#>  ..  .. ..$ : chr "infiltration"
#>  ..  .. ..$ : chr "pr"
#>  ..  .. ..$ : chr "pH"
#>  ..  .. ..$ : chr "ec"
#>  ..  .. ..$ : chr "cation_exchange_capacity"
#>  ..  .. ..$ : chr "bs"
#>  ..  .. ..$ : chr "al_sat"
#>  ..  .. ..$ : chr "soil_organic_carbon"
#>  ..  .. ..$ : chr "soil_organic_matter"
#>  ..  .. ..$ : chr "particulate_organic_carbon"
#>  ..  .. ..$ : chr "permanganate_oxidizable_carbon"
#>  ..  .. ..$ : chr "soil_respiration"
#>  ..  .. ..$ : chr "mbc"
#>  ..  .. ..$ : chr "pmn"
#>  ..  .. ..$ : chr "soil_protein"
#>  ..  .. ..$ : chr "bg"
#>  ..  .. ..$ : chr "phos"
#>  ..  .. ..$ : chr "fb_ratio"
#>  ..  .. ..$ : chr "clay_pct"
#>  ..  .. ..$ : chr "silt_pct"
#>  ..  .. ..$ : chr "sand_pct"
#>  ..  .. ..$ : chr "mbn"
#>  ..  .. ..$ : chr "metabolic_quotient"
#>  ..  .. ..$ : chr "n_acetyl_glucosaminidase"
#>  ..  .. ..$ : chr "arylsulfatase_activity"
#>  ..  .. ..$ : chr "total_plfa"
#>  ..  .. ..$ : chr "bacteria_plfa"
#>  ..  .. ..$ : chr "fungi_plfa"
#>  ..  .. ..$ : chr "observed_richness"
#>  ..  .. ..$ : chr "shannon"
#>  ..  .. ..$ : chr "pielou"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  @ method    : chr "biology"
#>  @ unit      : chr "mixed"
#>  @ metadata  : List of 10
#>  .. $ package_version              : chr "1.2.0"
#>  .. $ created                      : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                       : chr "biology_biology"
#>  .. $ provenance_version           : int 1
#>  .. $ id_col                       : chr "sample_id"
#>  .. $ indicator_col                : chr "indicator"
#>  .. $ value_col                    : chr "value"
#>  .. $ unit_col                     : chr "unit"
#>  .. $ unknown_indicators           : chr(0) 
#>  .. $ raw_measurements_not_rescored: logi TRUE
soilhealth_biology(bio_long, id_col = "sample_id", strict_registry = TRUE)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 4 obs. of  5 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ value    : num  120 320 145 360
#>  .. $ unit     : chr  "mg CO2-C kg-1 d-1" "mg kg-1" "mg CO2-C kg-1 d-1" "mg kg-1"
#>  .. $ method   : chr  "declared" "declared" "declared" "declared"
#>  @ estimates : 'data.frame': 4 obs. of  6 variables:
#>  .. $ sample_id          : chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator          : chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ canonical_indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ value              : num  120 320 145 360
#>  .. $ unit               : chr  "mg CO2-C kg-1 d-1" "mg kg-1" "mg CO2-C kg-1 d-1" "mg kg-1"
#>  .. $ analytical_method  : chr  "declared" "declared" "declared" "declared"
#>  @ components: List of 1
#>  .. $ registry:'data.frame': 34 obs. of  9 variables:
#>  ..  ..$ name          : chr [1:34] "bulk_density" "total_porosity" "aggregate_stability" "infiltration_rate" ...
#>  ..  ..$ domain        : chr [1:34] "physical" "physical" "physical" "physical" ...
#>  ..  ..$ preferred_unit: chr [1:34] "Mg m-3" "%" "%" "mm h-1" ...
#>  ..  ..$ unit_dimension: chr [1:34] "bulk_density" "proportion_percent" "proportion_percent" "infiltration_rate" ...
#>  ..  ..$ direction     : chr [1:34] "less" "more" "more" "more" ...
#>  ..  ..$ functions     :List of 34
#>  ..  .. ..$ : chr [1:2] "rooting" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "rooting" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "soil_structure" "water_regulation"
#>  ..  .. ..$ : chr "water_regulation"
#>  ..  .. ..$ : chr "rooting"
#>  ..  .. ..$ : chr [1:2] "buffering" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "buffering" "rooting"
#>  ..  .. ..$ : chr "nutrient_cycling"
#>  ..  .. ..$ : chr "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "rooting" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:3] "carbon_cycling" "soil_structure" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "carbon_cycling" "soil_structure"
#>  ..  .. ..$ : chr "carbon_cycling"
#>  ..  .. ..$ : chr [1:2] "carbon_cycling" "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "carbon_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "nutrient_cycling" "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "carbon_cycling"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  ..  ..$ context       :List of 34
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:3] "texture" "water_content" "depth"
#>  ..  .. ..$ : chr [1:2] "soil_class" "crop"
#>  ..  .. ..$ : chr [1:2] "soil_class" "crop"
#>  ..  .. ..$ : chr [1:2] "texture" "soil_class"
#>  ..  .. ..$ : chr "soil_class"
#>  ..  .. ..$ : chr "soil_class"
#>  ..  .. ..$ : chr [1:4] "texture" "soil_class" "depth" "climate"
#>  ..  .. ..$ : chr [1:3] "texture" "soil_class" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "method"
#>  ..  .. ..$ : chr [1:3] "temperature" "moisture" "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr [1:3] "temperature" "moisture" "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  ..  ..$ description   : chr [1:34] "Dry bulk density of soil." "Total pore volume expressed as a percentage." "Fraction or percentage of stable soil aggregates." "Water infiltration rate." ...
#>  ..  ..$ aliases       :List of 34
#>  ..  .. ..$ : chr "bd"
#>  ..  .. ..$ : chr "porosity"
#>  ..  .. ..$ : chr "was"
#>  ..  .. ..$ : chr "infiltration"
#>  ..  .. ..$ : chr "pr"
#>  ..  .. ..$ : chr "pH"
#>  ..  .. ..$ : chr "ec"
#>  ..  .. ..$ : chr "cation_exchange_capacity"
#>  ..  .. ..$ : chr "bs"
#>  ..  .. ..$ : chr "al_sat"
#>  ..  .. ..$ : chr "soil_organic_carbon"
#>  ..  .. ..$ : chr "soil_organic_matter"
#>  ..  .. ..$ : chr "particulate_organic_carbon"
#>  ..  .. ..$ : chr "permanganate_oxidizable_carbon"
#>  ..  .. ..$ : chr "soil_respiration"
#>  ..  .. ..$ : chr "mbc"
#>  ..  .. ..$ : chr "pmn"
#>  ..  .. ..$ : chr "soil_protein"
#>  ..  .. ..$ : chr "bg"
#>  ..  .. ..$ : chr "phos"
#>  ..  .. ..$ : chr "fb_ratio"
#>  ..  .. ..$ : chr "clay_pct"
#>  ..  .. ..$ : chr "silt_pct"
#>  ..  .. ..$ : chr "sand_pct"
#>  ..  .. ..$ : chr "mbn"
#>  ..  .. ..$ : chr "metabolic_quotient"
#>  ..  .. ..$ : chr "n_acetyl_glucosaminidase"
#>  ..  .. ..$ : chr "arylsulfatase_activity"
#>  ..  .. ..$ : chr "total_plfa"
#>  ..  .. ..$ : chr "bacteria_plfa"
#>  ..  .. ..$ : chr "fungi_plfa"
#>  ..  .. ..$ : chr "observed_richness"
#>  ..  .. ..$ : chr "shannon"
#>  ..  .. ..$ : chr "pielou"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  @ method    : chr "biology"
#>  @ unit      : chr "mixed"
#>  @ metadata  : List of 10
#>  .. $ package_version              : chr "1.2.0"
#>  .. $ created                      : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                       : chr "biology_biology"
#>  .. $ provenance_version           : int 1
#>  .. $ id_col                       : chr "sample_id"
#>  .. $ indicator_col                : chr "indicator"
#>  .. $ value_col                    : chr "value"
#>  .. $ unit_col                     : chr "unit"
#>  .. $ unknown_indicators           : chr(0) 
#>  .. $ raw_measurements_not_rescored: logi TRUE
bio_rep <- transform(bio_long, replicate = rep(1:2, each = 2))
soilhealth_biology(bio_rep, replicate_col = "replicate")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 4 obs. of  6 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ value    : num  120 320 145 360
#>  .. $ unit     : chr  "mg CO2-C kg-1 d-1" "mg kg-1" "mg CO2-C kg-1 d-1" "mg kg-1"
#>  .. $ method   : chr  "declared" "declared" "declared" "declared"
#>  .. $ replicate: int  1 1 2 2
#>  @ estimates : 'data.frame': 4 obs. of  7 variables:
#>  .. $ sample_id          : chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator          : chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ canonical_indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ value              : num  120 320 145 360
#>  .. $ unit               : chr  "mg CO2-C kg-1 d-1" "mg kg-1" "mg CO2-C kg-1 d-1" "mg kg-1"
#>  .. $ analytical_method  : chr  "declared" "declared" "declared" "declared"
#>  .. $ replicate_id       : chr  "1" "1" "2" "2"
#>  @ components: List of 1
#>  .. $ registry:'data.frame': 34 obs. of  9 variables:
#>  ..  ..$ name          : chr [1:34] "bulk_density" "total_porosity" "aggregate_stability" "infiltration_rate" ...
#>  ..  ..$ domain        : chr [1:34] "physical" "physical" "physical" "physical" ...
#>  ..  ..$ preferred_unit: chr [1:34] "Mg m-3" "%" "%" "mm h-1" ...
#>  ..  ..$ unit_dimension: chr [1:34] "bulk_density" "proportion_percent" "proportion_percent" "infiltration_rate" ...
#>  ..  ..$ direction     : chr [1:34] "less" "more" "more" "more" ...
#>  ..  ..$ functions     :List of 34
#>  ..  .. ..$ : chr [1:2] "rooting" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "rooting" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "soil_structure" "water_regulation"
#>  ..  .. ..$ : chr "water_regulation"
#>  ..  .. ..$ : chr "rooting"
#>  ..  .. ..$ : chr [1:2] "buffering" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "buffering" "rooting"
#>  ..  .. ..$ : chr "nutrient_cycling"
#>  ..  .. ..$ : chr "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "rooting" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:3] "carbon_cycling" "soil_structure" "water_regulation"
#>  ..  .. ..$ : chr [1:2] "carbon_cycling" "soil_structure"
#>  ..  .. ..$ : chr "carbon_cycling"
#>  ..  .. ..$ : chr [1:2] "carbon_cycling" "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "carbon_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "nutrient_cycling" "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "carbon_cycling"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr "context"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr [1:2] "biological_activity" "nutrient_cycling"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..$ : chr "biological_activity"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  ..  ..$ context       :List of 34
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:3] "texture" "water_content" "depth"
#>  ..  .. ..$ : chr [1:2] "soil_class" "crop"
#>  ..  .. ..$ : chr [1:2] "soil_class" "crop"
#>  ..  .. ..$ : chr [1:2] "texture" "soil_class"
#>  ..  .. ..$ : chr "soil_class"
#>  ..  .. ..$ : chr "soil_class"
#>  ..  .. ..$ : chr [1:4] "texture" "soil_class" "depth" "climate"
#>  ..  .. ..$ : chr [1:3] "texture" "soil_class" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "depth"
#>  ..  .. ..$ : chr [1:2] "texture" "method"
#>  ..  .. ..$ : chr [1:3] "temperature" "moisture" "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr(0) 
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr [1:3] "temperature" "moisture" "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..$ : chr [1:2] "sequencing_depth" "method"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  ..  ..$ description   : chr [1:34] "Dry bulk density of soil." "Total pore volume expressed as a percentage." "Fraction or percentage of stable soil aggregates." "Water infiltration rate." ...
#>  ..  ..$ aliases       :List of 34
#>  ..  .. ..$ : chr "bd"
#>  ..  .. ..$ : chr "porosity"
#>  ..  .. ..$ : chr "was"
#>  ..  .. ..$ : chr "infiltration"
#>  ..  .. ..$ : chr "pr"
#>  ..  .. ..$ : chr "pH"
#>  ..  .. ..$ : chr "ec"
#>  ..  .. ..$ : chr "cation_exchange_capacity"
#>  ..  .. ..$ : chr "bs"
#>  ..  .. ..$ : chr "al_sat"
#>  ..  .. ..$ : chr "soil_organic_carbon"
#>  ..  .. ..$ : chr "soil_organic_matter"
#>  ..  .. ..$ : chr "particulate_organic_carbon"
#>  ..  .. ..$ : chr "permanganate_oxidizable_carbon"
#>  ..  .. ..$ : chr "soil_respiration"
#>  ..  .. ..$ : chr "mbc"
#>  ..  .. ..$ : chr "pmn"
#>  ..  .. ..$ : chr "soil_protein"
#>  ..  .. ..$ : chr "bg"
#>  ..  .. ..$ : chr "phos"
#>  ..  .. ..$ : chr "fb_ratio"
#>  ..  .. ..$ : chr "clay_pct"
#>  ..  .. ..$ : chr "silt_pct"
#>  ..  .. ..$ : chr "sand_pct"
#>  ..  .. ..$ : chr "mbn"
#>  ..  .. ..$ : chr "metabolic_quotient"
#>  ..  .. ..$ : chr "n_acetyl_glucosaminidase"
#>  ..  .. ..$ : chr "arylsulfatase_activity"
#>  ..  .. ..$ : chr "total_plfa"
#>  ..  .. ..$ : chr "bacteria_plfa"
#>  ..  .. ..$ : chr "fungi_plfa"
#>  ..  .. ..$ : chr "observed_richness"
#>  ..  .. ..$ : chr "shannon"
#>  ..  .. ..$ : chr "pielou"
#>  ..  .. ..- attr(*, "class")= chr "AsIs"
#>  @ method    : chr "biology"
#>  @ unit      : chr "mixed"
#>  @ metadata  : List of 11
#>  .. $ package_version              : chr "1.2.0"
#>  .. $ created                      : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                       : chr "biology_biology"
#>  .. $ provenance_version           : int 1
#>  .. $ id_col                       : chr "sample_id"
#>  .. $ indicator_col                : chr "indicator"
#>  .. $ value_col                    : chr "value"
#>  .. $ unit_col                     : chr "unit"
#>  .. $ replicate_col                : chr "replicate"
#>  .. $ unknown_indicators           : chr(0) 
#>  .. $ raw_measurements_not_rescored: logi TRUE

# soilhealth_respiration(): three unit/basis specifications
inc <- data.frame(sample_id = c("S1", "S2"), co2 = c(12, 15),
  mass = c(50, 50), hours = c(24, 24), mbc = c(300, 340))
soilhealth_respiration(inc, co2_col = "co2", soil_mass_col = "mass",
  duration_col = "hours")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  5 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ co2      : num  12 15
#>  .. $ mass     : num  50 50
#>  .. $ hours    : num  24 24
#>  .. $ mbc      : num  300 340
#>  @ estimates : 'data.frame': 2 obs. of  3 variables:
#>  .. $ sample_id  : chr  "S1" "S2"
#>  .. $ respiration: num  240 300
#>  .. $ unit       : chr  "mg CO2-C kg-1 d-1" "mg CO2-C kg-1 d-1"
#>  @ components: list()
#>  @ method    : chr "respiration"
#>  @ unit      : chr "mg CO2-C kg-1 d-1"
#>  @ metadata  : List of 11
#>  .. $ package_version       : chr "1.2.0"
#>  .. $ created               : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                : chr "biology_respiration"
#>  .. $ provenance_version    : int 1
#>  .. $ id_col                : chr "sample_id"
#>  .. $ co2_basis             : chr "CO2-C"
#>  .. $ co2_unit              : chr "mg"
#>  .. $ soil_mass_unit        : chr "g"
#>  .. $ duration_unit         : chr "h"
#>  .. $ carbon_conversion     : chr "none"
#>  .. $ biomass_c_unit_if_used: chr "mg C kg-1"
soilhealth_respiration(inc, co2_col = "co2", soil_mass_col = "mass",
  duration_col = "hours", biomass_c_col = "mbc")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  5 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ co2      : num  12 15
#>  .. $ mass     : num  50 50
#>  .. $ hours    : num  24 24
#>  .. $ mbc      : num  300 340
#>  @ estimates : 'data.frame': 2 obs. of  5 variables:
#>  .. $ sample_id  : chr  "S1" "S2"
#>  .. $ respiration: num  240 300
#>  .. $ unit       : chr  "mg CO2-C kg-1 d-1" "mg CO2-C kg-1 d-1"
#>  .. $ qco2       : num  0.8 0.882
#>  .. $ qco2_unit  : chr  "mg CO2-C mg-1 microbial-C d-1" "mg CO2-C mg-1 microbial-C d-1"
#>  @ components: list()
#>  @ method    : chr "respiration"
#>  @ unit      : chr "mg CO2-C kg-1 d-1"
#>  @ metadata  : List of 11
#>  .. $ package_version       : chr "1.2.0"
#>  .. $ created               : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                : chr "biology_respiration"
#>  .. $ provenance_version    : int 1
#>  .. $ id_col                : chr "sample_id"
#>  .. $ co2_basis             : chr "CO2-C"
#>  .. $ co2_unit              : chr "mg"
#>  .. $ soil_mass_unit        : chr "g"
#>  .. $ duration_unit         : chr "h"
#>  .. $ carbon_conversion     : chr "none"
#>  .. $ biomass_c_unit_if_used: chr "mg C kg-1"
soilhealth_respiration(transform(inc, co2 = co2 * 44/12), co2_col = "co2",
  soil_mass_col = "mass", duration_col = "hours", co2_basis = "CO2")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  5 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ co2      : num  44 55
#>  .. $ mass     : num  50 50
#>  .. $ hours    : num  24 24
#>  .. $ mbc      : num  300 340
#>  @ estimates : 'data.frame': 2 obs. of  3 variables:
#>  .. $ sample_id  : chr  "S1" "S2"
#>  .. $ respiration: num  240 300
#>  .. $ unit       : chr  "mg CO2-C kg-1 d-1" "mg CO2-C kg-1 d-1"
#>  @ components: list()
#>  @ method    : chr "respiration"
#>  @ unit      : chr "mg CO2-C kg-1 d-1"
#>  @ metadata  : List of 11
#>  .. $ package_version       : chr "1.2.0"
#>  .. $ created               : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                : chr "biology_respiration"
#>  .. $ provenance_version    : int 1
#>  .. $ id_col                : chr "sample_id"
#>  .. $ co2_basis             : chr "CO2"
#>  .. $ co2_unit              : chr "mg"
#>  .. $ soil_mass_unit        : chr "g"
#>  .. $ duration_unit         : chr "h"
#>  .. $ carbon_conversion     : chr "12/44"
#>  .. $ biomass_c_unit_if_used: chr "mg C kg-1"

# soilhealth_microbial_biomass(): three explicit coefficient/policy uses
fe <- data.frame(sample_id = c("S1", "S2"), fum = c(190, 220), unf = c(60, 70))
soilhealth_microbial_biomass(fe, fumigated_col = "fum", nonfumigated_col = "unf",
  k = 0.45, element = "C")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ fum      : num  190 220
#>  .. $ unf      : num  60 70
#>  @ estimates : 'data.frame': 2 obs. of  6 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ extraction_flush : num  130 150
#>  .. $ microbial_biomass: num  289 333
#>  .. $ indicator        : chr  "microbial_biomass_c" "microbial_biomass_c"
#>  .. $ unit             : chr  "mg C kg-1" "mg C kg-1"
#>  .. $ status           : chr  "ok" "ok"
#>  @ components: list()
#>  @ method    : chr "microbial_biomass"
#>  @ unit      : chr "mg C kg-1"
#>  @ metadata  : List of 10
#>  .. $ package_version                           : chr "1.2.0"
#>  .. $ created                                   : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                                    : chr "biology_microbial_biomass"
#>  .. $ provenance_version                        : int 1
#>  .. $ id_col                                    : chr "sample_id"
#>  .. $ element                                   : chr "C"
#>  .. $ extraction_coefficient                    : num 0.45
#>  .. $ negative_policy                           : chr "error"
#>  .. $ method                                    : chr "fumigation_extraction"
#>  .. $ coefficient_must_match_analytical_protocol: logi TRUE
soilhealth_microbial_biomass(fe, fumigated_col = "fum", nonfumigated_col = "unf",
  k = 0.54, element = "N")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ fum      : num  190 220
#>  .. $ unf      : num  60 70
#>  @ estimates : 'data.frame': 2 obs. of  6 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ extraction_flush : num  130 150
#>  .. $ microbial_biomass: num  241 278
#>  .. $ indicator        : chr  "microbial_biomass_n" "microbial_biomass_n"
#>  .. $ unit             : chr  "mg N kg-1" "mg N kg-1"
#>  .. $ status           : chr  "ok" "ok"
#>  @ components: list()
#>  @ method    : chr "microbial_biomass"
#>  @ unit      : chr "mg N kg-1"
#>  @ metadata  : List of 10
#>  .. $ package_version                           : chr "1.2.0"
#>  .. $ created                                   : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                                    : chr "biology_microbial_biomass"
#>  .. $ provenance_version                        : int 1
#>  .. $ id_col                                    : chr "sample_id"
#>  .. $ element                                   : chr "N"
#>  .. $ extraction_coefficient                    : num 0.54
#>  .. $ negative_policy                           : chr "error"
#>  .. $ method                                    : chr "fumigation_extraction"
#>  .. $ coefficient_must_match_analytical_protocol: logi TRUE
soilhealth_microbial_biomass(transform(fe, fum = c(55, 220)), fumigated_col = "fum",
  nonfumigated_col = "unf", k = 0.45, negative = "na")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ fum      : num  55 220
#>  .. $ unf      : num  60 70
#>  @ estimates : 'data.frame': 2 obs. of  6 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ extraction_flush : num  -5 150
#>  .. $ microbial_biomass: num  NA 333
#>  .. $ indicator        : chr  "microbial_biomass_c" "microbial_biomass_c"
#>  .. $ unit             : chr  "mg C kg-1" "mg C kg-1"
#>  .. $ status           : chr  "negative_flush_set_na" "ok"
#>  @ components: list()
#>  @ method    : chr "microbial_biomass"
#>  @ unit      : chr "mg C kg-1"
#>  @ metadata  : List of 10
#>  .. $ package_version                           : chr "1.2.0"
#>  .. $ created                                   : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                                    : chr "biology_microbial_biomass"
#>  .. $ provenance_version                        : int 1
#>  .. $ id_col                                    : chr "sample_id"
#>  .. $ element                                   : chr "C"
#>  .. $ extraction_coefficient                    : num 0.45
#>  .. $ negative_policy                           : chr "na"
#>  .. $ method                                    : chr "fumigation_extraction"
#>  .. $ coefficient_must_match_analytical_protocol: logi TRUE

# soilhealth_enzymes(): three mapping/aggregation uses
enz <- data.frame(sample_id = rep(c("S1", "S2"), each = 4),
  enzyme = rep(c("beta_glucosidase", "nag", "phosphatase", "arylsulfatase"), 2),
  activity = c(.9,.5,1.2,.3, 1.1,.6,1.4,.4))
soilhealth_enzymes(enz, unit = "umol pNP g-1 h-1")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ enzyme   : chr  "beta_glucosidase" "nag" "phosphatase" "arylsulfatase" ...
#>  .. $ activity : num  0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  @ estimates : 'data.frame': 8 obs. of  6 variables:
#>  .. $ sample_id        : chr  "S1" "S1" "S1" "S1" ...
#>  .. $ enzyme           : chr  "beta_glucosidase" "nag" "phosphatase" "arylsulfatase" ...
#>  .. $ process          : chr  "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition" ...
#>  .. $ activity         : num  0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  .. $ unit             : chr  "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" ...
#>  .. $ analytical_method: chr  NA NA NA NA ...
#>  @ components: List of 2
#>  .. $ enzyme_table:'data.frame': 8 obs. of  6 variables:
#>  ..  ..$ sample_id        : chr [1:8] "S1" "S1" "S1" "S1" ...
#>  ..  ..$ enzyme           : chr [1:8] "beta_glucosidase" "nag" "phosphatase" "arylsulfatase" ...
#>  ..  ..$ process          : chr [1:8] "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition" ...
#>  ..  ..$ activity         : num [1:8] 0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  ..  ..$ unit             : chr [1:8] "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" ...
#>  ..  ..$ analytical_method: chr [1:8] NA NA NA NA ...
#>  .. $ mapping     :'data.frame': 4 obs. of  2 variables:
#>  ..  ..$ enzyme : chr [1:4] "beta_glucosidase" "nag" "phosphatase" "arylsulfatase"
#>  ..  ..$ process: chr [1:4] "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition"
#>  @ method    : chr "enzymes"
#>  @ unit      : chr "umol pNP g-1 h-1"
#>  @ metadata  : List of 9
#>  .. $ package_version                      : chr "1.2.0"
#>  .. $ created                              : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                               : chr "biology_enzymes"
#>  .. $ provenance_version                   : int 1
#>  .. $ id_col                               : chr "sample_id"
#>  .. $ aggregate_process                    : logi FALSE
#>  .. $ unmapped_enzymes                     : chr(0) 
#>  .. $ no_cross_unit_aggregation            : logi TRUE
#>  .. $ no_automatic_stoichiometric_inference: logi TRUE
soilhealth_enzymes(enz, unit = "umol pNP g-1 h-1", method = "synthetic_assay",
  aggregate_process = TRUE)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ enzyme   : chr  "beta_glucosidase" "nag" "phosphatase" "arylsulfatase" ...
#>  .. $ activity : num  0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  @ estimates : 'data.frame': 8 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S1" "S1" "S1" ...
#>  .. $ process          : chr  "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition" ...
#>  .. $ activity         : num  0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  .. $ unit             : chr  "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" ...
#>  .. $ analytical_method: chr  "synthetic_assay" "synthetic_assay" "synthetic_assay" "synthetic_assay" ...
#>  @ components: List of 3
#>  .. $ enzyme_table   :'data.frame':  8 obs. of  6 variables:
#>  ..  ..$ sample_id        : chr [1:8] "S1" "S1" "S1" "S1" ...
#>  ..  ..$ enzyme           : chr [1:8] "beta_glucosidase" "nag" "phosphatase" "arylsulfatase" ...
#>  ..  ..$ process          : chr [1:8] "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition" ...
#>  ..  ..$ activity         : num [1:8] 0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  ..  ..$ unit             : chr [1:8] "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" ...
#>  ..  ..$ analytical_method: chr [1:8] "synthetic_assay" "synthetic_assay" "synthetic_assay" "synthetic_assay" ...
#>  .. $ mapping        :'data.frame':  4 obs. of  2 variables:
#>  ..  ..$ enzyme : chr [1:4] "beta_glucosidase" "nag" "phosphatase" "arylsulfatase"
#>  ..  ..$ process: chr [1:4] "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition"
#>  .. $ process_summary:'data.frame':  8 obs. of  5 variables:
#>  ..  ..$ sample_id        : chr [1:8] "S1" "S1" "S1" "S1" ...
#>  ..  ..$ process          : chr [1:8] "carbon_acquisition" "nitrogen_acquisition" "phosphorus_acquisition" "sulfur_acquisition" ...
#>  ..  ..$ activity         : num [1:8] 0.9 0.5 1.2 0.3 1.1 0.6 1.4 0.4
#>  ..  ..$ unit             : chr [1:8] "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" "umol pNP g-1 h-1" ...
#>  ..  ..$ analytical_method: chr [1:8] "synthetic_assay" "synthetic_assay" "synthetic_assay" "synthetic_assay" ...
#>  @ method    : chr "enzymes"
#>  @ unit      : chr "umol pNP g-1 h-1"
#>  @ metadata  : List of 9
#>  .. $ package_version                      : chr "1.2.0"
#>  .. $ created                              : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                               : chr "biology_enzymes"
#>  .. $ provenance_version                   : int 1
#>  .. $ id_col                               : chr "sample_id"
#>  .. $ aggregate_process                    : logi TRUE
#>  .. $ unmapped_enzymes                     : chr(0) 
#>  .. $ no_cross_unit_aggregation            : logi TRUE
#>  .. $ no_automatic_stoichiometric_inference: logi TRUE
custom_map <- data.frame(enzyme = "beta_glucosidase", process = "C_cycle")
soilhealth_enzymes(subset(enz, enzyme == "beta_glucosidase"), unit = "umol pNP g-1 h-1",
  mapping = custom_map)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 2 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S2"
#>  .. $ enzyme   : chr  "beta_glucosidase" "beta_glucosidase"
#>  .. $ activity : num  0.9 1.1
#>  @ estimates : 'data.frame': 2 obs. of  6 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ enzyme           : chr  "beta_glucosidase" "beta_glucosidase"
#>  .. $ process          : chr  "C_cycle" "C_cycle"
#>  .. $ activity         : num  0.9 1.1
#>  .. $ unit             : chr  "umol pNP g-1 h-1" "umol pNP g-1 h-1"
#>  .. $ analytical_method: chr  NA NA
#>  @ components: List of 2
#>  .. $ enzyme_table:'data.frame': 2 obs. of  6 variables:
#>  ..  ..$ sample_id        : chr [1:2] "S1" "S2"
#>  ..  ..$ enzyme           : chr [1:2] "beta_glucosidase" "beta_glucosidase"
#>  ..  ..$ process          : chr [1:2] "C_cycle" "C_cycle"
#>  ..  ..$ activity         : num [1:2] 0.9 1.1
#>  ..  ..$ unit             : chr [1:2] "umol pNP g-1 h-1" "umol pNP g-1 h-1"
#>  ..  ..$ analytical_method: chr [1:2] NA NA
#>  .. $ mapping     :'data.frame': 1 obs. of  2 variables:
#>  ..  ..$ enzyme : chr "beta_glucosidase"
#>  ..  ..$ process: chr "C_cycle"
#>  @ method    : chr "enzymes"
#>  @ unit      : chr "umol pNP g-1 h-1"
#>  @ metadata  : List of 9
#>  .. $ package_version                      : chr "1.2.0"
#>  .. $ created                              : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                               : chr "biology_enzymes"
#>  .. $ provenance_version                   : int 1
#>  .. $ id_col                               : chr "sample_id"
#>  .. $ aggregate_process                    : logi FALSE
#>  .. $ unmapped_enzymes                     : chr(0) 
#>  .. $ no_cross_unit_aggregation            : logi TRUE
#>  .. $ no_automatic_stoichiometric_inference: logi TRUE

# soilhealth_plfa(): three explicit marker-map uses
pl <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
  marker = rep(c("M1", "M2", "M3"), 2), abundance = c(2,1,.5, 3,1.2,.8))
pm <- data.frame(marker = c("M1", "M2", "M3"), group = c("bacteria", "fungi", "other"))
soilhealth_plfa(pl, marker_map = pm, unit = "nmol g-1")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 6 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S2" ...
#>  .. $ marker   : chr  "M1" "M2" "M3" "M1" ...
#>  .. $ abundance: num  2 1 0.5 3 1.2 0.8
#>  @ estimates : 'data.frame': 6 obs. of  7 variables:
#>  .. $ sample_id             : chr  "S1" "S1" "S1" "S2" ...
#>  .. $ unit                  : chr  "nmol g-1" "nmol g-1" "nmol g-1" "nmol g-1" ...
#>  .. $ group                 : chr  "bacteria" "fungi" "other" "bacteria" ...
#>  .. $ group_abundance       : num  2 1 0.5 3 1.2 0.8
#>  .. $ total_plfa            : num  3.5 3.5 3.5 5 5 5
#>  .. $ group_proportion      : num  0.571 0.286 0.143 0.6 0.24 ...
#>  .. $ fungal_bacterial_ratio: num  0.5 0.5 0.5 0.4 0.4 0.4
#>  @ components: List of 2
#>  .. $ marker_table:'data.frame': 6 obs. of  5 variables:
#>  ..  ..$ sample_id: chr [1:6] "S1" "S1" "S1" "S2" ...
#>  ..  ..$ marker   : chr [1:6] "M1" "M2" "M3" "M1" ...
#>  ..  ..$ group    : chr [1:6] "bacteria" "fungi" "other" "bacteria" ...
#>  ..  ..$ abundance: num [1:6] 2 1 0.5 3 1.2 0.8
#>  ..  ..$ unit     : chr [1:6] "nmol g-1" "nmol g-1" "nmol g-1" "nmol g-1" ...
#>  .. $ marker_map  :'data.frame': 3 obs. of  2 variables:
#>  ..  ..$ marker: chr [1:3] "M1" "M2" "M3"
#>  ..  ..$ group : chr [1:3] "bacteria" "fungi" "other"
#>  @ method    : chr "plfa"
#>  @ unit      : chr "nmol g-1"
#>  @ metadata  : List of 10
#>  .. $ package_version                 : chr "1.2.0"
#>  .. $ created                         : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                          : chr "biology_plfa"
#>  .. $ provenance_version              : int 1
#>  .. $ id_col                          : chr "sample_id"
#>  .. $ marker_map_source               : chr "user_supplied"
#>  .. $ no_builtin_biomarker_assignments: logi TRUE
#>  .. $ unmapped_policy                 : chr "error"
#>  .. $ unmapped_markers                : chr(0) 
#>  .. $ diversity_from_plfa_not_computed: logi TRUE
soilhealth_plfa(subset(pl, marker != "M3"), marker_map = pm, unit = "nmol g-1")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 4 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S2" "S2"
#>  .. $ marker   : chr  "M1" "M2" "M1" "M2"
#>  .. $ abundance: num  2 1 3 1.2
#>  @ estimates : 'data.frame': 4 obs. of  7 variables:
#>  .. $ sample_id             : chr  "S1" "S1" "S2" "S2"
#>  .. $ unit                  : chr  "nmol g-1" "nmol g-1" "nmol g-1" "nmol g-1"
#>  .. $ group                 : chr  "bacteria" "fungi" "bacteria" "fungi"
#>  .. $ group_abundance       : num  2 1 3 1.2
#>  .. $ total_plfa            : num  3 3 4.2 4.2
#>  .. $ group_proportion      : num  0.667 0.333 0.714 0.286
#>  .. $ fungal_bacterial_ratio: num  0.5 0.5 0.4 0.4
#>  @ components: List of 2
#>  .. $ marker_table:'data.frame': 4 obs. of  5 variables:
#>  ..  ..$ sample_id: chr [1:4] "S1" "S1" "S2" "S2"
#>  ..  ..$ marker   : chr [1:4] "M1" "M2" "M1" "M2"
#>  ..  ..$ group    : chr [1:4] "bacteria" "fungi" "bacteria" "fungi"
#>  ..  ..$ abundance: num [1:4] 2 1 3 1.2
#>  ..  ..$ unit     : chr [1:4] "nmol g-1" "nmol g-1" "nmol g-1" "nmol g-1"
#>  .. $ marker_map  :'data.frame': 3 obs. of  2 variables:
#>  ..  ..$ marker: chr [1:3] "M1" "M2" "M3"
#>  ..  ..$ group : chr [1:3] "bacteria" "fungi" "other"
#>  @ method    : chr "plfa"
#>  @ unit      : chr "nmol g-1"
#>  @ metadata  : List of 10
#>  .. $ package_version                 : chr "1.2.0"
#>  .. $ created                         : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                          : chr "biology_plfa"
#>  .. $ provenance_version              : int 1
#>  .. $ id_col                          : chr "sample_id"
#>  .. $ marker_map_source               : chr "user_supplied"
#>  .. $ no_builtin_biomarker_assignments: logi TRUE
#>  .. $ unmapped_policy                 : chr "error"
#>  .. $ unmapped_markers                : chr(0) 
#>  .. $ diversity_from_plfa_not_computed: logi TRUE
soilhealth_plfa(transform(pl, marker = ifelse(marker == "M3", "UNKNOWN", marker)),
  marker_map = pm, unit = "nmol g-1", unmapped = "keep")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 6 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S2" ...
#>  .. $ marker   : chr  "M1" "M2" "UNKNOWN" "M1" ...
#>  .. $ abundance: num  2 1 0.5 3 1.2 0.8
#>  @ estimates : 'data.frame': 6 obs. of  7 variables:
#>  .. $ sample_id             : chr  "S1" "S1" "S1" "S2" ...
#>  .. $ unit                  : chr  "nmol g-1" "nmol g-1" "nmol g-1" "nmol g-1" ...
#>  .. $ group                 : chr  "bacteria" "fungi" "unmapped" "bacteria" ...
#>  .. $ group_abundance       : num  2 1 0.5 3 1.2 0.8
#>  .. $ total_plfa            : num  3.5 3.5 3.5 5 5 5
#>  .. $ group_proportion      : num  0.571 0.286 0.143 0.6 0.24 ...
#>  .. $ fungal_bacterial_ratio: num  0.5 0.5 0.5 0.4 0.4 0.4
#>  @ components: List of 2
#>  .. $ marker_table:'data.frame': 6 obs. of  5 variables:
#>  ..  ..$ sample_id: chr [1:6] "S1" "S1" "S1" "S2" ...
#>  ..  ..$ marker   : chr [1:6] "M1" "M2" "UNKNOWN" "M1" ...
#>  ..  ..$ group    : chr [1:6] "bacteria" "fungi" "unmapped" "bacteria" ...
#>  ..  ..$ abundance: num [1:6] 2 1 0.5 3 1.2 0.8
#>  ..  ..$ unit     : chr [1:6] "nmol g-1" "nmol g-1" "nmol g-1" "nmol g-1" ...
#>  .. $ marker_map  :'data.frame': 3 obs. of  2 variables:
#>  ..  ..$ marker: chr [1:3] "M1" "M2" "M3"
#>  ..  ..$ group : chr [1:3] "bacteria" "fungi" "other"
#>  @ method    : chr "plfa"
#>  @ unit      : chr "nmol g-1"
#>  @ metadata  : List of 10
#>  .. $ package_version                 : chr "1.2.0"
#>  .. $ created                         : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                          : chr "biology_plfa"
#>  .. $ provenance_version              : int 1
#>  .. $ id_col                          : chr "sample_id"
#>  .. $ marker_map_source               : chr "user_supplied"
#>  .. $ no_builtin_biomarker_assignments: logi TRUE
#>  .. $ unmapped_policy                 : chr "keep"
#>  .. $ unmapped_markers                : chr "UNKNOWN"
#>  .. $ diversity_from_plfa_not_computed: logi TRUE

# soilhealth_diversity(): three descriptive specifications
ab <- data.frame(sample_id = rep(c("S1", "S2"), each = 4),
  taxon = rep(paste0("T", 1:4), 2), abundance = c(10,4,2,1, 5,5,5,5))
soilhealth_diversity(ab)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ taxon    : chr  "T1" "T2" "T3" "T4" ...
#>  .. $ abundance: num  10 4 2 1 5 5 5 5
#>  @ estimates : 'data.frame': 2 obs. of  8 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ sampling_depth   : num  17 20
#>  .. $ observed_features: int  4 4
#>  .. $ richness         : int  4 4
#>  .. $ shannon          : num  1.07 1.39
#>  .. $ simpson          : num  0.581 0.75
#>  .. $ inverse_simpson  : num  2.39 4
#>  .. $ pielou           : num  0.773 1
#>  @ components: List of 1
#>  .. $ processed_abundance:'data.frame':  8 obs. of  3 variables:
#>  ..  ..$ sample_id: chr [1:8] "S1" "S1" "S1" "S1" ...
#>  ..  ..$ taxon    : chr [1:8] "T1" "T2" "T3" "T4" ...
#>  ..  ..$ abundance: num [1:8] 10 4 2 1 5 5 5 5
#>  @ method    : chr "diversity"
#>  @ unit      : chr "dimensionless"
#>  @ metadata  : List of 11
#>  .. $ package_version          : chr "1.2.0"
#>  .. $ created                  : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                   : chr "biology_diversity"
#>  .. $ provenance_version       : int 1
#>  .. $ id_col                   : chr "sample_id"
#>  .. $ taxon_col                : chr "taxon"
#>  .. $ abundance_col            : chr "abundance"
#>  .. $ log_base                 : num 2.72
#>  .. $ rarefaction_performed    : logi FALSE
#>  .. $ unobserved_taxa_corrected: logi FALSE
#>  .. $ interpretation           : chr "descriptive_processed_abundance_only"
soilhealth_diversity(ab, measures = c("richness", "shannon"))
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ taxon    : chr  "T1" "T2" "T3" "T4" ...
#>  .. $ abundance: num  10 4 2 1 5 5 5 5
#>  @ estimates : 'data.frame': 2 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ sampling_depth   : num  17 20
#>  .. $ observed_features: int  4 4
#>  .. $ richness         : int  4 4
#>  .. $ shannon          : num  1.07 1.39
#>  @ components: List of 1
#>  .. $ processed_abundance:'data.frame':  8 obs. of  3 variables:
#>  ..  ..$ sample_id: chr [1:8] "S1" "S1" "S1" "S1" ...
#>  ..  ..$ taxon    : chr [1:8] "T1" "T2" "T3" "T4" ...
#>  ..  ..$ abundance: num [1:8] 10 4 2 1 5 5 5 5
#>  @ method    : chr "diversity"
#>  @ unit      : chr "dimensionless"
#>  @ metadata  : List of 11
#>  .. $ package_version          : chr "1.2.0"
#>  .. $ created                  : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                   : chr "biology_diversity"
#>  .. $ provenance_version       : int 1
#>  .. $ id_col                   : chr "sample_id"
#>  .. $ taxon_col                : chr "taxon"
#>  .. $ abundance_col            : chr "abundance"
#>  .. $ log_base                 : num 2.72
#>  .. $ rarefaction_performed    : logi FALSE
#>  .. $ unobserved_taxa_corrected: logi FALSE
#>  .. $ interpretation           : chr "descriptive_processed_abundance_only"
soilhealth_diversity(ab, measures = c("shannon", "pielou"), log_base = 2)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ taxon    : chr  "T1" "T2" "T3" "T4" ...
#>  .. $ abundance: num  10 4 2 1 5 5 5 5
#>  @ estimates : 'data.frame': 2 obs. of  5 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ sampling_depth   : num  17 20
#>  .. $ observed_features: int  4 4
#>  .. $ shannon          : num  1.55 2
#>  .. $ pielou           : num  0.773 1
#>  @ components: List of 1
#>  .. $ processed_abundance:'data.frame':  8 obs. of  3 variables:
#>  ..  ..$ sample_id: chr [1:8] "S1" "S1" "S1" "S1" ...
#>  ..  ..$ taxon    : chr [1:8] "T1" "T2" "T3" "T4" ...
#>  ..  ..$ abundance: num [1:8] 10 4 2 1 5 5 5 5
#>  @ method    : chr "diversity"
#>  @ unit      : chr "dimensionless"
#>  @ metadata  : List of 11
#>  .. $ package_version          : chr "1.2.0"
#>  .. $ created                  : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                   : chr "biology_diversity"
#>  .. $ provenance_version       : int 1
#>  .. $ id_col                   : chr "sample_id"
#>  .. $ taxon_col                : chr "taxon"
#>  .. $ abundance_col            : chr "abundance"
#>  .. $ log_base                 : num 2
#>  .. $ rarefaction_performed    : logi FALSE
#>  .. $ unobserved_taxa_corrected: logi FALSE
#>  .. $ interpretation           : chr "descriptive_processed_abundance_only"

# soilhealth_microbiome(): three processed-table summaries
soilhealth_microbiome(ab)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ taxon    : chr  "T1" "T2" "T3" "T4" ...
#>  .. $ abundance: num  10 4 2 1 5 5 5 5
#>  @ estimates : 'data.frame': 2 obs. of  8 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ sampling_depth   : num  17 20
#>  .. $ observed_features: int  4 4
#>  .. $ richness         : int  4 4
#>  .. $ shannon          : num  1.07 1.39
#>  .. $ simpson          : num  0.581 0.75
#>  .. $ inverse_simpson  : num  2.39 4
#>  .. $ pielou           : num  0.773 1
#>  @ components: List of 3
#>  .. $ community_matrix  : num [1:2, 1:4] 0.588 0.25 0.235 0.25 0.118 ...
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:2] "S1" "S2"
#>  ..  .. ..$ : chr [1:4] "T1" "T2" "T3" "T4"
#>  .. $ raw_sampling_depth: Named num [1:2] 17 20
#>  ..  ..- attr(*, "names")= chr [1:2] "S1" "S2"
#>  .. $ dissimilarity     :'data.frame':   1 obs. of  3 variables:
#>  ..  ..$ sample_a: chr "S1"
#>  ..  ..$ sample_b: chr "S2"
#>  ..  ..$ distance: num 0.338
#>  @ method    : chr "microbiome"
#>  @ unit      : chr "relative_abundance"
#>  @ metadata  : List of 13
#>  .. $ package_version        : chr "1.2.0"
#>  .. $ created                : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                 : chr "biology_microbiome"
#>  .. $ provenance_version     : int 1
#>  .. $ id_col                 : chr "sample_id"
#>  .. $ transform              : chr "relative"
#>  .. $ distance               : chr "bray_curtis"
#>  .. $ raw_sequence_processing: logi FALSE
#>  .. $ rarefaction_performed  : logi FALSE
#>  .. $ differential_abundance : logi FALSE
#>  .. $ compositional_inference: logi FALSE
#>  .. $ sampling_depth_ratio   : num 1.18
#>  .. $ unequal_depth_caution  : logi FALSE
soilhealth_microbiome(ab, transform = "none", distance = "none")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ taxon    : chr  "T1" "T2" "T3" "T4" ...
#>  .. $ abundance: num  10 4 2 1 5 5 5 5
#>  @ estimates : 'data.frame': 2 obs. of  8 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ sampling_depth   : num  17 20
#>  .. $ observed_features: int  4 4
#>  .. $ richness         : int  4 4
#>  .. $ shannon          : num  1.07 1.39
#>  .. $ simpson          : num  0.581 0.75
#>  .. $ inverse_simpson  : num  2.39 4
#>  .. $ pielou           : num  0.773 1
#>  @ components: List of 3
#>  .. $ community_matrix  : num [1:2, 1:4] 10 5 4 5 2 5 1 5
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:2] "S1" "S2"
#>  ..  .. ..$ : chr [1:4] "T1" "T2" "T3" "T4"
#>  .. $ raw_sampling_depth: Named num [1:2] 17 20
#>  ..  ..- attr(*, "names")= chr [1:2] "S1" "S2"
#>  .. $ dissimilarity     :'data.frame':   0 obs. of  3 variables:
#>  ..  ..$ sample_a: chr(0) 
#>  ..  ..$ sample_b: chr(0) 
#>  ..  ..$ distance: num(0) 
#>  @ method    : chr "microbiome"
#>  @ unit      : chr "processed_abundance"
#>  @ metadata  : List of 13
#>  .. $ package_version        : chr "1.2.0"
#>  .. $ created                : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                 : chr "biology_microbiome"
#>  .. $ provenance_version     : int 1
#>  .. $ id_col                 : chr "sample_id"
#>  .. $ transform              : chr "none"
#>  .. $ distance               : chr "none"
#>  .. $ raw_sequence_processing: logi FALSE
#>  .. $ rarefaction_performed  : logi FALSE
#>  .. $ differential_abundance : logi FALSE
#>  .. $ compositional_inference: logi FALSE
#>  .. $ sampling_depth_ratio   : num 1.18
#>  .. $ unequal_depth_caution  : logi FALSE
soilhealth_microbiome(ab, transform = "relative", distance = "jaccard")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 8 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S1" ...
#>  .. $ taxon    : chr  "T1" "T2" "T3" "T4" ...
#>  .. $ abundance: num  10 4 2 1 5 5 5 5
#>  @ estimates : 'data.frame': 2 obs. of  8 variables:
#>  .. $ sample_id        : chr  "S1" "S2"
#>  .. $ sampling_depth   : num  17 20
#>  .. $ observed_features: int  4 4
#>  .. $ richness         : int  4 4
#>  .. $ shannon          : num  1.07 1.39
#>  .. $ simpson          : num  0.581 0.75
#>  .. $ inverse_simpson  : num  2.39 4
#>  .. $ pielou           : num  0.773 1
#>  @ components: List of 3
#>  .. $ community_matrix  : num [1:2, 1:4] 0.588 0.25 0.235 0.25 0.118 ...
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:2] "S1" "S2"
#>  ..  .. ..$ : chr [1:4] "T1" "T2" "T3" "T4"
#>  .. $ raw_sampling_depth: Named num [1:2] 17 20
#>  ..  ..- attr(*, "names")= chr [1:2] "S1" "S2"
#>  .. $ dissimilarity     :'data.frame':   1 obs. of  3 variables:
#>  ..  ..$ sample_a: chr "S1"
#>  ..  ..$ sample_b: chr "S2"
#>  ..  ..$ distance: num 0
#>  @ method    : chr "microbiome"
#>  @ unit      : chr "relative_abundance"
#>  @ metadata  : List of 13
#>  .. $ package_version        : chr "1.2.0"
#>  .. $ created                : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                 : chr "biology_microbiome"
#>  .. $ provenance_version     : int 1
#>  .. $ id_col                 : chr "sample_id"
#>  .. $ transform              : chr "relative"
#>  .. $ distance               : chr "jaccard"
#>  .. $ raw_sequence_processing: logi FALSE
#>  .. $ rarefaction_performed  : logi FALSE
#>  .. $ differential_abundance : logi FALSE
#>  .. $ compositional_inference: logi FALSE
#>  .. $ sampling_depth_ratio   : num 1.18
#>  .. $ unequal_depth_caution  : logi FALSE

# soilhealth_biofunction(): three score mappings
sc <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
  indicator = rep(c("respiration", "microbial_biomass_c", "beta_glucosidase"), 2),
  score = c(.5,.6,.7,.7,.8,.9))
soilhealth_biofunction(sc)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 6 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S2" ...
#>  .. $ indicator: chr  "respiration" "microbial_biomass_c" "beta_glucosidase" "respiration" ...
#>  .. $ score    : num  0.5 0.6 0.7 0.7 0.8 0.9
#>  @ estimates : 'data.frame': 8 obs. of  6 variables:
#>  .. $ sample_id          : chr  "S1" "S1" "S1" "S1" ...
#>  .. $ biofunction        : chr  "microbial_activity" "carbon_cycling" "microbial_biomass" "carbon_acquisition" ...
#>  .. $ biofunction_score  : num  0.5 0.5 0.6 0.7 0.7 0.7 0.8 0.9
#>  .. $ n_indicators       : int  1 1 1 1 1 1 1 1
#>  .. $ expected_indicators: int  1 1 2 1 1 1 2 1
#>  .. $ completeness       : num  1 1 0.5 1 1 1 0.5 1
#>  @ components: List of 2
#>  .. $ mapping       :'data.frame':   15 obs. of  3 variables:
#>  ..  ..$ indicator  : chr [1:15] "respiration" "respiration" "microbial_biomass_c" "microbial_biomass_n" ...
#>  ..  ..$ biofunction: chr [1:15] "microbial_activity" "carbon_cycling" "microbial_biomass" "microbial_biomass" ...
#>  ..  ..$ weight     : num [1:15] 1 1 1 1 1 1 1 1 1 1 ...
#>  .. $ matched_scores:'data.frame':   8 obs. of  5 variables:
#>  ..  ..$ indicator  : chr [1:8] "respiration" "respiration" "respiration" "respiration" ...
#>  ..  ..$ sample_id  : chr [1:8] "S1" "S1" "S2" "S2" ...
#>  ..  ..$ score      : num [1:8] 0.5 0.5 0.7 0.7 0.6 0.8 0.7 0.9
#>  ..  ..$ biofunction: chr [1:8] "microbial_activity" "carbon_cycling" "microbial_activity" "carbon_cycling" ...
#>  ..  ..$ weight     : num [1:8] 1 1 1 1 1 1 1 1
#>  @ method    : chr "biofunction"
#>  @ unit      : chr "score_0_1"
#>  @ metadata  : List of 7
#>  .. $ package_version                : chr "1.2.0"
#>  .. $ created                        : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                         : chr "biology_biofunction"
#>  .. $ provenance_version             : int 1
#>  .. $ id_col                         : chr "sample_id"
#>  .. $ aggregation                    : chr "weighted_mean_of_pre_scored_indicators"
#>  .. $ raw_measurements_not_aggregated: logi TRUE
soilhealth_biofunction(sc, id_col = "sample_id")
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 6 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S1" "S2" ...
#>  .. $ indicator: chr  "respiration" "microbial_biomass_c" "beta_glucosidase" "respiration" ...
#>  .. $ score    : num  0.5 0.6 0.7 0.7 0.8 0.9
#>  @ estimates : 'data.frame': 8 obs. of  6 variables:
#>  .. $ sample_id          : chr  "S1" "S1" "S1" "S1" ...
#>  .. $ biofunction        : chr  "microbial_activity" "carbon_cycling" "microbial_biomass" "carbon_acquisition" ...
#>  .. $ biofunction_score  : num  0.5 0.5 0.6 0.7 0.7 0.7 0.8 0.9
#>  .. $ n_indicators       : int  1 1 1 1 1 1 1 1
#>  .. $ expected_indicators: int  1 1 2 1 1 1 2 1
#>  .. $ completeness       : num  1 1 0.5 1 1 1 0.5 1
#>  @ components: List of 2
#>  .. $ mapping       :'data.frame':   15 obs. of  3 variables:
#>  ..  ..$ indicator  : chr [1:15] "respiration" "respiration" "microbial_biomass_c" "microbial_biomass_n" ...
#>  ..  ..$ biofunction: chr [1:15] "microbial_activity" "carbon_cycling" "microbial_biomass" "microbial_biomass" ...
#>  ..  ..$ weight     : num [1:15] 1 1 1 1 1 1 1 1 1 1 ...
#>  .. $ matched_scores:'data.frame':   8 obs. of  5 variables:
#>  ..  ..$ indicator  : chr [1:8] "respiration" "respiration" "respiration" "respiration" ...
#>  ..  ..$ sample_id  : chr [1:8] "S1" "S1" "S2" "S2" ...
#>  ..  ..$ score      : num [1:8] 0.5 0.5 0.7 0.7 0.6 0.8 0.7 0.9
#>  ..  ..$ biofunction: chr [1:8] "microbial_activity" "carbon_cycling" "microbial_activity" "carbon_cycling" ...
#>  ..  ..$ weight     : num [1:8] 1 1 1 1 1 1 1 1
#>  @ method    : chr "biofunction"
#>  @ unit      : chr "score_0_1"
#>  @ metadata  : List of 7
#>  .. $ package_version                : chr "1.2.0"
#>  .. $ created                        : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                         : chr "biology_biofunction"
#>  .. $ provenance_version             : int 1
#>  .. $ id_col                         : chr "sample_id"
#>  .. $ aggregation                    : chr "weighted_mean_of_pre_scored_indicators"
#>  .. $ raw_measurements_not_aggregated: logi TRUE
bm <- data.frame(indicator = c("respiration", "microbial_biomass_c"),
  biofunction = c("activity", "biomass"), weight = c(1, 2))
soilhealth_biofunction(subset(sc, indicator != "beta_glucosidase"), mapping = bm)
#> <agriSoilHealth::SoilHealthBiology>
#>  @ data      : 'data.frame': 4 obs. of  3 variables:
#>  .. $ sample_id: chr  "S1" "S1" "S2" "S2"
#>  .. $ indicator: chr  "respiration" "microbial_biomass_c" "respiration" "microbial_biomass_c"
#>  .. $ score    : num  0.5 0.6 0.7 0.8
#>  @ estimates : 'data.frame': 4 obs. of  6 variables:
#>  .. $ sample_id          : chr  "S1" "S1" "S2" "S2"
#>  .. $ biofunction        : chr  "activity" "biomass" "activity" "biomass"
#>  .. $ biofunction_score  : num  0.5 0.6 0.7 0.8
#>  .. $ n_indicators       : int  1 1 1 1
#>  .. $ expected_indicators: int  1 1 1 1
#>  .. $ completeness       : num  1 1 1 1
#>  @ components: List of 2
#>  .. $ mapping       :'data.frame':   2 obs. of  3 variables:
#>  ..  ..$ indicator  : chr [1:2] "respiration" "microbial_biomass_c"
#>  ..  ..$ biofunction: chr [1:2] "activity" "biomass"
#>  ..  ..$ weight     : num [1:2] 1 2
#>  .. $ matched_scores:'data.frame':   4 obs. of  5 variables:
#>  ..  ..$ indicator  : chr [1:4] "respiration" "respiration" "microbial_biomass_c" "microbial_biomass_c"
#>  ..  ..$ sample_id  : chr [1:4] "S1" "S2" "S1" "S2"
#>  ..  ..$ score      : num [1:4] 0.5 0.7 0.6 0.8
#>  ..  ..$ biofunction: chr [1:4] "activity" "activity" "biomass" "biomass"
#>  ..  ..$ weight     : num [1:4] 1 1 2 2
#>  @ method    : chr "biofunction"
#>  @ unit      : chr "score_0_1"
#>  @ metadata  : List of 7
#>  .. $ package_version                : chr "1.2.0"
#>  .. $ created                        : chr "2026-12-23 03:22:03 UTC"
#>  .. $ source                         : chr "biology_biofunction"
#>  .. $ provenance_version             : int 1
#>  .. $ id_col                         : chr "sample_id"
#>  .. $ aggregation                    : chr "weighted_mean_of_pre_scored_indicators"
#>  .. $ raw_measurements_not_aggregated: logi TRUE
```
