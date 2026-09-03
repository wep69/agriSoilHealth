# Biological and Microbiological Soil Health

## Scope

Version 0.8.0 adds an auditable layer for biological and microbiological
soil-health measurements. The layer is deliberately narrower than a raw
bioinformatics workflow. It accepts laboratory measurements and already
processed abundance tables, retains method provenance, and avoids
automatic biological interpretations that are not defensible across
protocols.

The main sequence is:

1.  validate biological observations;
2.  calculate method-specific quantities only when required inputs are
    explicit;
3.  retain laboratory units and method metadata;
4.  score indicators using the context-aware scoring layer when a
    defensible reference or rule exists;
5.  aggregate only those scores into biological functions.

## Synthetic teaching data

All datasets in this vignette are deterministic simulations and are not
empirical evidence.

``` r

bio <- utils::read.csv(system.file("extdata", "soilhealth_biology_demo.csv",
                                   package = "agriSoilHealth"), stringsAsFactors = FALSE)
plfa <- utils::read.csv(system.file("extdata", "soilhealth_plfa_demo.csv",
                                    package = "agriSoilHealth"), stringsAsFactors = FALSE)
plfa_map <- utils::read.csv(system.file("extdata", "soilhealth_plfa_marker_map.csv",
                                        package = "agriSoilHealth"), stringsAsFactors = FALSE)
micro <- utils::read.csv(system.file("extdata", "soilhealth_microbiome_demo.csv",
                                     package = "agriSoilHealth"), stringsAsFactors = FALSE)
```

## Incubation respiration

The respiration calculator needs cumulative gas production, dry soil
mass, incubation duration, and an explicit statement of whether the gas
value is CO2-C or molecular CO2.

``` r

resp <- soilhealth_respiration(
  bio,
  co2_col = "co2_c_mg",
  soil_mass_col = "soil_mass_g",
  duration_col = "duration_h",
  co2_basis = "CO2-C"
)
head(resp@estimates)
#>     sample_id respiration              unit
#> 1 BIO_B01_CON       241.0 mg CO2-C kg-1 d-1
#> 2 BIO_B01_COV       300.6 mg CO2-C kg-1 d-1
#> 3 BIO_B01_COM       342.2 mg CO2-C kg-1 d-1
#> 4 BIO_B02_CON       252.0 mg CO2-C kg-1 d-1
#> 5 BIO_B02_COV       315.2 mg CO2-C kg-1 d-1
#> 6 BIO_B02_COM       360.4 mg CO2-C kg-1 d-1
```

The standardized output is mg CO2-C kg-1 dry soil d-1. If microbial
biomass C is supplied in mg C kg-1, the same function can report qCO2.
qCO2 remains context dependent and is not automatically treated as
lower-is-better.

## Microbial biomass by fumigation-extraction

No universal extraction coefficient is inserted automatically. The
analyst must supply the coefficient that corresponds to the analytical
protocol.

``` r

mbc <- soilhealth_microbial_biomass(
  bio,
  fumigated_col = "c_fumigated_mgkg",
  nonfumigated_col = "c_nonfumigated_mgkg",
  k = 0.45,
  element = "C"
)
head(mbc@estimates)
#>     sample_id extraction_flush microbial_biomass           indicator      unit
#> 1 BIO_B01_CON              123          273.3333 microbial_biomass_c mg C kg-1
#> 2 BIO_B01_COV              138          306.6667 microbial_biomass_c mg C kg-1
#> 3 BIO_B01_COM              153          340.0000 microbial_biomass_c mg C kg-1
#> 4 BIO_B02_CON              126          280.0000 microbial_biomass_c mg C kg-1
#> 5 BIO_B02_COV              141          313.3333 microbial_biomass_c mg C kg-1
#> 6 BIO_B02_COM              156          346.6667 microbial_biomass_c mg C kg-1
#>   status
#> 1     ok
#> 2     ok
#> 3     ok
#> 4     ok
#> 5     ok
#> 6     ok

mbn <- soilhealth_microbial_biomass(
  bio,
  fumigated_col = "n_fumigated_mgkg",
  nonfumigated_col = "n_nonfumigated_mgkg",
  k = 0.54,
  element = "N"
)
```

The coefficients above are examples supplied explicitly for the
synthetic exercise. They are not package defaults.

## Extracellular enzymes

Enzyme activities are kept separate by default. Aggregation across
enzymes is allowed only when the user declares a process mapping and the
activities use compatible units and analytical methods.

``` r

enz_long <- rbind(
  data.frame(sample_id = bio$sample_id, enzyme = "beta_glucosidase", activity = bio$beta_glucosidase),
  data.frame(sample_id = bio$sample_id, enzyme = "nag", activity = bio$nag),
  data.frame(sample_id = bio$sample_id, enzyme = "phosphatase", activity = bio$phosphatase),
  data.frame(sample_id = bio$sample_id, enzyme = "arylsulfatase", activity = bio$arylsulfatase)
)
enz <- soilhealth_enzymes(enz_long, unit = "umol pNP g-1 h-1")
head(enz@estimates)
#>     sample_id           enzyme            process activity             unit
#> 1 BIO_B01_CON beta_glucosidase carbon_acquisition     0.84 umol pNP g-1 h-1
#> 2 BIO_B01_COV beta_glucosidase carbon_acquisition     1.06 umol pNP g-1 h-1
#> 3 BIO_B01_COM beta_glucosidase carbon_acquisition     1.28 umol pNP g-1 h-1
#> 4 BIO_B02_CON beta_glucosidase carbon_acquisition     0.93 umol pNP g-1 h-1
#> 5 BIO_B02_COV beta_glucosidase carbon_acquisition     1.15 umol pNP g-1 h-1
#> 6 BIO_B02_COM beta_glucosidase carbon_acquisition     1.37 umol pNP g-1 h-1
#>   analytical_method
#> 1              <NA>
#> 2              <NA>
#> 3              <NA>
#> 4              <NA>
#> 5              <NA>
#> 6              <NA>
```

The package does not calculate ecological enzyme stoichiometric vectors
automatically because interpretation depends on assay chemistry,
substrate definitions, and environmental context.

## PLFA profiles

PLFA marker assignments are user supplied. The package contains no
universal marker-to-group dictionary.

``` r

plfa_summary <- soilhealth_plfa(
  plfa,
  marker_map = plfa_map[, c("marker", "group")],
  unit_col = "unit"
)
head(plfa_summary@estimates)
#>     sample_id     unit         group group_abundance total_plfa
#> 1 BIO_B01_COM nmol g-1 actinomycetes           2.750      21.64
#> 2 BIO_B01_COM nmol g-1           amf           3.395      21.64
#> 3 BIO_B01_COM nmol g-1      bacteria           6.210      21.64
#> 4 BIO_B01_COM nmol g-1         fungi           6.045      21.64
#> 5 BIO_B01_COM nmol g-1         other           3.240      21.64
#> 6 BIO_B01_CON nmol g-1 actinomycetes           2.750      19.06
#>   group_proportion fungal_bacterial_ratio
#> 1        0.1270795              0.9734300
#> 2        0.1568854              0.9734300
#> 3        0.2869686              0.9734300
#> 4        0.2793438              0.9734300
#> 5        0.1497227              0.9734300
#> 6        0.1442812              0.8973635
```

The synthetic marker labels are intentionally generic. They demonstrate
the workflow without implying that a particular real phospholipid fatty
acid is universally specific to one microbial group.

## Processed microbiome abundances

[`soilhealth_microbiome()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_biology.md)
starts from an already processed feature table. It does not perform
demultiplexing, quality filtering, denoising, ASV or OTU inference,
taxonomy assignment, or differential-abundance analysis.

``` r

mic <- soilhealth_microbiome(
  micro,
  taxon_col = "taxon",
  abundance_col = "abundance",
  transform = "relative",
  distance = "bray_curtis"
)
head(mic@estimates)
#>     sample_id sampling_depth observed_features richness  shannon   simpson
#> 1 BIO_B01_COM           1353                20       20 2.984673 0.9488941
#> 2 BIO_B01_CON           1028                20       20 2.983305 0.9487710
#> 3 BIO_B01_COV           1200                20       20 2.970806 0.9474000
#> 4 BIO_B02_COM           1366                20       20 2.977390 0.9481906
#> 5 BIO_B02_CON           1041                20       20 2.980759 0.9485319
#> 6 BIO_B02_COV           1213                20       20 2.985509 0.9489448
#>   inverse_simpson    pielou
#> 1        19.56720 0.9963082
#> 2        19.52019 0.9958516
#> 3        19.01141 0.9916793
#> 4        19.30153 0.9938771
#> 5        19.42951 0.9950019
#> 6        19.58665 0.9965875
head(mic@components$dissimilarity)
#>      sample_a    sample_b   distance
#> 1 BIO_B01_CON BIO_B01_COV 0.04070039
#> 2 BIO_B01_CON BIO_B01_COM 0.08135977
#> 3 BIO_B01_CON BIO_B02_CON 0.07143591
#> 4 BIO_B01_CON BIO_B02_COV 0.03767711
#> 5 BIO_B01_CON BIO_B02_COM 0.10466812
#> 6 BIO_B01_CON BIO_B03_CON 0.11499642
```

Alpha-diversity values are descriptive summaries of observed processed
abundances. The function does not rarefy the input or estimate
unobserved taxa. Sampling depth is retained to make this limitation
visible.

## From biological indicators to biological functions

Raw laboratory quantities must not be averaged merely because they are
biological. They first need scientifically defensible scoring rules or
reference distributions.

``` r

sc <- data.frame(
  sample_id = rep(bio$sample_id, each = 3),
  indicator = rep(c("respiration", "microbial_biomass_c", "beta_glucosidase"), times = nrow(bio)),
  score = rep(c(0.65, 0.72, 0.68), times = nrow(bio))
)
bf <- soilhealth_biofunction(sc)
head(bf@estimates)
#>     sample_id        biofunction biofunction_score n_indicators
#> 1 BIO_B01_COM carbon_acquisition              0.68            1
#> 2 BIO_B01_COM     carbon_cycling              0.65            1
#> 3 BIO_B01_COM microbial_activity              0.65            1
#> 4 BIO_B01_COM  microbial_biomass              0.72            1
#> 5 BIO_B01_CON carbon_acquisition              0.68            1
#> 6 BIO_B01_CON     carbon_cycling              0.65            1
#>   expected_indicators completeness
#> 1                   1          1.0
#> 2                   1          1.0
#> 3                   1          1.0
#> 4                   2          0.5
#> 5                   1          1.0
#> 6                   1          1.0
```

The resulting biological-function profile remains separate from the
optional integrated soil-health index. This preserves the distinction
between measured processes, scoring assumptions, biological-function
summaries, and whole-system synthesis.

## Interpretation boundaries

Biological soil measurements are strongly affected by sampling time,
moisture, temperature, storage, extraction, incubation, and assay
method. Enzyme activity is informative about potential nutrient
transformations but should not be interpreted in isolation from soil
physicochemical context. Similarly, microbial community composition is
not equivalent to process rate, and the presence or relative abundance
of a taxon or gene does not by itself demonstrate functional activity.
