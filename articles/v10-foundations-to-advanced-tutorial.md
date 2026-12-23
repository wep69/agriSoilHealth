# From soil-health data to an auditable diagnosis: a complete 1.0.0 tutorial

## Purpose

Version 1.0.0 consolidates the full public workflow developed from 0.1.0
through 0.9.0. This tutorial connects the core layers in one
reproducible analysis while preserving the package’s central rule: soil
health is a profile of measured and interpreted functions before it is
an optional integrated number.

All data used here are deterministic synthetic teaching data distributed
with the package. They are not experimental evidence and must not be
cited as field results.

## 1. Read and type the soil data

``` r

p <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
raw <- utils::read.csv(p, stringsAsFactors = FALSE)
x <- soilhealth_data(raw)
```

The data are long-format measurements from four blocks, three management
treatments, two times, and six indicators. The dataset intentionally
contains compatible mixed units for soil organic carbon and bulk density
so that harmonisation is visible rather than hidden.

``` r

dim(x@data)
#> [1] 144  23
with(x@data, table(indicator, unit))
#>                          unit
#> indicator                  % dS m-1 g cm-3 g kg-1 mg CO2-C kg-1 d-1 Mg m-3 pH
#>   aggregate_stability     24      0      0      0                 0      0  0
#>   bulk_density             0      0     12      0                 0     12  0
#>   electrical_conductivity  0     24      0      0                 0      0  0
#>   ph                       0      0      0      0                 0      0 24
#>   respiration              0      0      0      0                24      0  0
#>   soc                     12      0      0     12                 0      0  0
soilhealth_metadata(x)
#> $package_version
#> [1] "1.2.0"
#> 
#> $created
#> [1] "2026-12-23 03:03:08 UTC"
#> 
#> $source
#> [1] "user"
#> 
#> $provenance_version
#> [1] 1
#> 
#> $n_rows
#> [1] 144
#> 
#> $n_samples
#> [1] 24
#> 
#> $n_indicators
#> [1] 6
```

## 2. Declare the experimental and repeated-measures structure

The persistent plot, not an indicator row, is the experimental unit.
Each plot is measured at two times.

``` r

design <- soilhealth_design(
  x,
  treatment = "treatment",
  block = "block",
  plot = "plot",
  time = "time",
  sample_unit = "plot"
)
design@repeated
#> [1] TRUE
```

This declaration protects later inference and bootstrap analysis from
treating repeated rows, indicators, or sampling occasions as independent
replication.

## 3. Validate and harmonise compatible units

``` r

soilhealth_validate(x, design, quiet = TRUE)
#>   severity        code row    indicator
#> 1  warning mixed_units  NA bulk_density
#> 2  warning mixed_units  NA          soc
#>                                                                                           message
#> 1 Multiple units occur for this indicator: Mg m-3, g cm-3. Harmonise before comparative analysis.
#> 2      Multiple units occur for this indicator: g kg-1, %. Harmonise before comparative analysis.
xh <- soilhealth_harmonize(x)
soilhealth_validate(xh, design, quiet = TRUE)
#> [1] severity  code      row       indicator message  
#> <0 rows> (or 0-length row.names)
with(xh@data, table(indicator, unit))
#>                          unit
#> indicator                  % dS m-1 g kg-1 mg CO2-C kg-1 d-1 Mg m-3 pH
#>   aggregate_stability     24      0      0                 0      0  0
#>   bulk_density             0      0      0                 0     24  0
#>   electrical_conductivity  0     24      0                 0      0  0
#>   ph                       0      0      0                 0      0 24
#>   respiration              0      0      0                24      0  0
#>   soc                      0      0     24                 0      0  0
```

Unit conversion is only a dimensional transformation. It does not make
two laboratory methods equivalent.

## 4. Inspect context and define a reference population

``` r

soilhealth_context(xh)
#>       variable available n_missing proportion_missing n_unique
#> 1   soil_class      TRUE         0                  0        1
#> 2      texture      TRUE         0                  0        1
#> 3    depth_top      TRUE         0                  0        1
#> 4 depth_bottom      TRUE         0                  0        1
#> 5   depth_unit      TRUE         0                  0        1
#> 6         crop      TRUE         0                  0        1
#> 7       system      TRUE         0                  0        3
#> 8         site      TRUE         0                  0        1
#>                       values_preview
#> 1            simulated_tropical_soil
#> 2                          clay_loam
#> 3                                  0
#> 4                                 10
#> 5                                 cm
#> 6                              maize
#> 7 Conventional | CoverCrop | Compost
#> 8                         SIM_SITE_A
ref <- soilhealth_reference_group(
  xh,
  group = "treatment",
  reference = "Conventional"
)
soilhealth_benchmark(ref, eligible_only = TRUE)
#>                 indicator   texture depth_top depth_bottom depth_unit
#> 1            bulk_density clay_loam         0           10         cm
#> 2                     soc clay_loam         0           10         cm
#> 3     aggregate_stability clay_loam         0           10         cm
#> 4                      ph clay_loam         0           10         cm
#> 5 electrical_conductivity clay_loam         0           10         cm
#> 6             respiration clay_loam         0           10         cm
#>                unit n      mean          sd      min      max      q050
#> 1            Mg m-3 8  1.476485 0.010393545  1.45658  1.48876  1.461998
#> 2            g kg-1 8 14.117197 0.244299752 13.84999 14.51590 13.853703
#> 3                 % 8 45.239815 0.955402125 44.03891 46.74508 44.147816
#> 4                pH 8  5.514409 0.040638532  5.45002  5.57428  5.461538
#> 5            dS m-1 8  0.164535 0.007592671  0.15170  0.17458  0.154773
#> 6 mg CO2-C kg-1 d-1 8 40.228135 1.303245385 38.37817 41.91095 38.442804
#>        q250      q500      q750      q950 eligible
#> 1  1.472697  1.475215  1.485455  1.487724     TRUE
#> 2 13.943902 14.082000 14.226565 14.478835     TRUE
#> 3 44.541470 45.127200 45.789583 46.592109     TRUE
#> 4  5.487152  5.516080  5.538740  5.567007     TRUE
#> 5  0.160870  0.162970  0.170025  0.174314     TRUE
#> 6 39.451898 40.289980 41.156047 41.821462     TRUE
```

The reference group is a declared comparison population. It is not
automatically interpreted as a desirable or optimal condition.

## 5. Score indicators with explicit rules

For a stable tutorial, all six indicators receive explicit teaching
rules. These anchors are synthetic analysis settings for this vignette
and are not universal agronomic thresholds.

``` r

rules <- list(
  bulk_density = list(
    type = "less", low = 1.2, high = 1.7, unit = "Mg m-3"
  ),
  soc = list(
    type = "more", low = 10, high = 25, unit = "g kg-1"
  ),
  aggregate_stability = list(
    type = "more", low = 30, high = 70, unit = "%"
  ),
  ph = list(
    type = "range", outer_low = 4.0, ideal_low = 5.5,
    ideal_high = 6.5, outer_high = 8.0, unit = "pH"
  ),
  electrical_conductivity = list(
    type = "less", low = 0.1, high = 0.5, unit = "dS m-1"
  ),
  respiration = list(
    type = "more", low = 30, high = 80,
    unit = "mg CO2-C kg-1 d-1"
  )
)

scores <- soilhealth_score(xh, method = "rules", rules = rules)
table(scores@scores$score_status)
#> 
#>  ok 
#> 144
range(scores@scores$score, na.rm = TRUE)
#> [1] 0.1675634 1.0000000
```

The scoring object retains the original measurements and the rule-level
provenance. Reference-based percentile scoring remains available
separately when its assumptions are scientifically appropriate.

## 6. Examine redundancy and an optional minimum data set

``` r

red <- soilhealth_redundancy(scores, threshold = 0.80)
red$pairs
#>                 indicator1              indicator2 correlation abs_correlation
#> 4      aggregate_stability             respiration   0.9965217       0.9965217
#> 6  electrical_conductivity             respiration  -0.9913043       0.9913043
#> 2      aggregate_stability electrical_conductivity  -0.9904348       0.9904348
#> 7      aggregate_stability                     soc   0.9904348       0.9904348
#> 10             respiration                     soc   0.9878261       0.9878261
#> 9  electrical_conductivity                     soc  -0.9817391       0.9817391
#> 8             bulk_density                     soc   0.8704348       0.8704348
#> 1      aggregate_stability            bulk_density   0.8608696       0.8608696
#> 3             bulk_density electrical_conductivity  -0.8469565       0.8469565
#> 5             bulk_density             respiration   0.8365217       0.8365217
```

A minimum data set is optional. When dimension reduction is justified,
several methods can be compared rather than treating a single PCA as an
unquestioned truth.

``` r

mds_cluster <- soilhealth_mds_cluster(scores, corr_threshold = 0.80)
mds_cluster@selected
#>             indicator importance cluster
#> 1 aggregate_stability  0.9595652       1
#> 2                  ph  1.0000000       2
```

For a publication analysis, selection stability should also be evaluated
with a declared bootstrap seed and a sufficiently large number of
replicates. The small value below is used only to keep the vignette
fast.

``` r

mds_stability <- soilhealth_mds_stability(
  scores,
  B = 20,
  method = "cluster",
  seed = 290826,
  corr_threshold = 0.80
)
head(mds_stability)
#>                                       indicator selected_count
#> ph                                           ph             19
#> aggregate_stability         aggregate_stability             17
#> bulk_density                       bulk_density              3
#> respiration                         respiration              2
#> soc                                         soc              1
#> electrical_conductivity electrical_conductivity              0
#>                         successful_bootstraps inclusion_probability  B failures
#> ph                                         20                  0.95 20        0
#> aggregate_stability                        20                  0.85 20        0
#> bulk_density                               20                  0.15 20        0
#> respiration                                20                  0.10 20        0
#> soc                                        20                  0.05 20        0
#> electrical_conductivity                    20                  0.00 20        0
```

## 7. Calculate soil-function profiles

``` r

functions <- soilhealth_functions(scores)
head(functions@scores)
#>       sample_id       function_name function_score n_indicators
#> 15 B1-CONV-2025 biological_activity      0.1675634            1
#> 16 B1-CONV-2025           buffering      0.9187150            2
#> 17 B1-CONV-2025      carbon_cycling      0.2121147            2
#> 18 B1-CONV-2025    nutrient_cycling      0.9666800            1
#> 19 B1-CONV-2025             rooting      0.6633150            2
#> 20 B1-CONV-2025      soil_structure      0.3038194            2
#>                              indicators       site       field    plot block
#> 15                          respiration SIM_SITE_A SIM_FIELD_1 B1-CONV    B1
#> 16           electrical_conductivity;ph SIM_SITE_A SIM_FIELD_1 B1-CONV    B1
#> 17                      respiration;soc SIM_SITE_A SIM_FIELD_1 B1-CONV    B1
#> 18                                   ph SIM_SITE_A SIM_FIELD_1 B1-CONV    B1
#> 19 bulk_density;electrical_conductivity SIM_SITE_A SIM_FIELD_1 B1-CONV    B1
#> 20              aggregate_stability;soc SIM_SITE_A SIM_FIELD_1 B1-CONV    B1
#>       treatment replicate time              soil_class   texture  crop
#> 15 Conventional         1 2025 simulated_tropical_soil clay_loam maize
#> 16 Conventional         1 2025 simulated_tropical_soil clay_loam maize
#> 17 Conventional         1 2025 simulated_tropical_soil clay_loam maize
#> 18 Conventional         1 2025 simulated_tropical_soil clay_loam maize
#> 19 Conventional         1 2025 simulated_tropical_soil clay_loam maize
#> 20 Conventional         1 2025 simulated_tropical_soil clay_loam maize
#>          system depth_top depth_bottom depth_unit
#> 15 Conventional         0           10         cm
#> 16 Conventional         0           10         cm
#> 17 Conventional         0           10         cm
#> 18 Conventional         0           10         cm
#> 19 Conventional         0           10         cm
#> 20 Conventional         0           10         cm
profile <- soilhealth_function_profile(functions)
head(profile)
#>         function_name  n      mean          sd    median       min       max
#> 1 biological_activity 24 0.4871119 0.222527835 0.5385342 0.1675634 0.7938206
#> 2           buffering 24 0.8718328 0.049272370 0.8938812 0.7898000 0.9213250
#> 3      carbon_cycling 24 0.4892879 0.200427032 0.5243171 0.2121147 0.7697576
#> 4    nutrient_cycling 24 0.9978197 0.007174248 1.0000000 0.9666800 1.0000000
#> 5             rooting 24 0.6538871 0.028890128 0.6511250 0.6024700 0.7028100
#> 6      soil_structure 24 0.5539648 0.182480004 0.5781226 0.3038194 0.8022900
```

An indicator can inform more than one soil function. The mapping is
explicit and does not imply statistical independence among function
scores.

``` r

soilhealth_multifunction(functions, threshold = 0.70)
#>        sample_id n_functions mean_function_score multifunction_fraction
#> 1   B1-COMP-2025           7           0.7395206              0.4285714
#> 2   B1-COMP-2026           7           0.7662339              0.8571429
#> 3   B1-CONV-2025           7           0.5123877              0.2857143
#> 4   B1-CONV-2026           7           0.5227894              0.2857143
#> 5  B1-COVER-2025           7           0.6528573              0.2857143
#> 6  B1-COVER-2026           7           0.6906363              0.2857143
#> 7   B2-COMP-2025           7           0.7525778              0.5714286
#> 8   B2-COMP-2026           7           0.7785281              0.8571429
#> 9   B2-CONV-2025           7           0.5169098              0.2857143
#> 10  B2-CONV-2026           7           0.5249678              0.2857143
#> 11 B2-COVER-2025           7           0.6606346              0.2857143
#> 12 B2-COVER-2026           7           0.6937338              0.2857143
#> 13  B3-COMP-2025           7           0.7559186              0.7142857
#> 14  B3-COMP-2026           7           0.7865751              0.8571429
#> 15  B3-CONV-2025           7           0.5289220              0.2857143
#> 16  B3-CONV-2026           7           0.5298390              0.2857143
#> 17 B3-COVER-2025           7           0.6730597              0.2857143
#> 18 B3-COVER-2026           7           0.7067337              0.4285714
#> 19  B4-COMP-2025           7           0.7574263              0.8571429
#> 20  B4-COMP-2026           7           0.7862612              0.8571429
#> 21  B4-CONV-2025           7           0.5402393              0.2857143
#> 22  B4-CONV-2026           7           0.5430187              0.2857143
#> 23 B4-COVER-2025           7           0.6748498              0.2857143
#> 24 B4-COVER-2026           7           0.7128883              0.2857143
#>    threshold
#> 1        0.7
#> 2        0.7
#> 3        0.7
#> 4        0.7
#> 5        0.7
#> 6        0.7
#> 7        0.7
#> 8        0.7
#> 9        0.7
#> 10       0.7
#> 11       0.7
#> 12       0.7
#> 13       0.7
#> 14       0.7
#> 15       0.7
#> 16       0.7
#> 17       0.7
#> 18       0.7
#> 19       0.7
#> 20       0.7
#> 21       0.7
#> 22       0.7
#> 23       0.7
#> 24       0.7
```

## 8. Create an optional integrated index

The integrated index is calculated as a separate object. It never
replaces the score or function profile.

``` r

index <- soilhealth_index(
  scores,
  method = "weighted_mean",
  id_col = "sample_id"
)
head(index@index)
#>       sample_id soil_health_index n_features completeness       site
#> 1  B1-CONV-2025         0.5114187          6            1 SIM_SITE_A
#> 2  B1-CONV-2026         0.5217592          6            1 SIM_SITE_A
#> 3 B1-COVER-2025         0.6460043          6            1 SIM_SITE_A
#> 4 B1-COVER-2026         0.6835396          6            1 SIM_SITE_A
#> 5  B1-COMP-2025         0.7291206          6            1 SIM_SITE_A
#> 6  B1-COMP-2026         0.7536410          6            1 SIM_SITE_A
#>         field     plot block    treatment replicate time
#> 1 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2025
#> 2 SIM_FIELD_1  B1-CONV    B1 Conventional         1 2026
#> 3 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2025
#> 4 SIM_FIELD_1 B1-COVER    B1    CoverCrop         1 2026
#> 5 SIM_FIELD_1  B1-COMP    B1      Compost         1 2025
#> 6 SIM_FIELD_1  B1-COMP    B1      Compost         1 2026
#>                soil_class   texture  crop       system depth_top depth_bottom
#> 1 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 2 simulated_tropical_soil clay_loam maize Conventional         0           10
#> 3 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 4 simulated_tropical_soil clay_loam maize    CoverCrop         0           10
#> 5 simulated_tropical_soil clay_loam maize      Compost         0           10
#> 6 simulated_tropical_soil clay_loam maize      Compost         0           10
#>   depth_unit index_status
#> 1         cm           ok
#> 2         cm           ok
#> 3         cm           ok
#> 4         cm           ok
#> 5         cm           ok
#> 6         cm           ok
```

Equal weights are transparent but do not establish equal agronomic
importance. Data-driven PCA and entropy weights are descriptive
alternatives and must be interpreted accordingly.

## 9. Diagnose without inventing universal classes

``` r

diagnosis <- soilhealth_diagnose(scores, index = index)
head(diagnosis@diagnosis)
#>       sample_id n_components profile_completeness overall_score
#> 1  B1-CONV-2025            6                    1     0.5114187
#> 2  B1-CONV-2026            6                    1     0.5217592
#> 3 B1-COVER-2025            6                    1     0.6460043
#> 4 B1-COVER-2026            6                    1     0.6835396
#> 5  B1-COMP-2025            6                    1     0.7291206
#> 6  B1-COMP-2026            6                    1     0.7536410
#>   index_n_features index_completeness            overall_condition
#> 1                6                  1 not_classified_no_thresholds
#> 2                6                  1 not_classified_no_thresholds
#> 3                6                  1 not_classified_no_thresholds
#> 4                6                  1 not_classified_no_thresholds
#> 5                6                  1 not_classified_no_thresholds
#> 6                6                  1 not_classified_no_thresholds
#>            overall_basis
#> 1 explicit_weighted_mean
#> 2 explicit_weighted_mean
#> 3 explicit_weighted_mean
#> 4 explicit_weighted_mean
#> 5 explicit_weighted_mean
#> 6 explicit_weighted_mean
```

Because no classification thresholds were supplied, the overall
condition remains `not_classified_no_thresholds`. This is intentional.
`agriSoilHealth` does not ship universal critical/low/moderate/good
cutoffs.

``` r

head(soilhealth_drivers(scores))
#>      sample_id               component     score nominal_weight
#> 1 B1-CONV-2025            bulk_density 0.4558800      0.1666667
#> 2 B1-CONV-2025                     soc 0.2566660      0.1666667
#> 3 B1-CONV-2025     aggregate_stability 0.3509728      0.1666667
#> 4 B1-CONV-2025                      ph 0.9666800      0.1666667
#> 5 B1-CONV-2025 electrical_conductivity 0.8707500      0.1666667
#> 6 B1-CONV-2025             respiration 0.1675634      0.1666667
#>   available_weight_mass    weight attained_contribution limiting_pressure
#> 1                     1 0.1666667            0.07598000       0.090686667
#> 2                     1 0.1666667            0.04277767       0.123889000
#> 3                     1 0.1666667            0.05849546       0.108171208
#> 4                     1 0.1666667            0.16111333       0.005553333
#> 5                     1 0.1666667            0.14512500       0.021541667
#> 6                     1 0.1666667            0.02792723       0.138739433
#>   attained_rank limiting_rank                    interpretation
#> 1             3             4 diagnostic_attribution_not_causal
#> 2             5             2 diagnostic_attribution_not_causal
#> 3             4             3 diagnostic_attribution_not_causal
#> 4             1             6 diagnostic_attribution_not_causal
#> 5             2             5 diagnostic_attribution_not_causal
#> 6             6             1 diagnostic_attribution_not_causal
head(soilhealth_limiting(scores, threshold = 0.50, top_n = 2))
#>       sample_id   component     score nominal_weight available_weight_mass
#> 1  B1-CONV-2025 respiration 0.1675634      0.1666667                     1
#> 2  B1-CONV-2025         soc 0.2566660      0.1666667                     1
#> 3  B1-CONV-2026 respiration 0.1712568      0.1666667                     1
#> 4  B1-CONV-2026         soc 0.2674533      0.1666667                     1
#> 5 B1-COVER-2025         soc 0.4468440      0.1666667                     1
#> 6 B1-COVER-2025 respiration 0.4722802      0.1666667                     1
#>      weight attained_contribution limiting_pressure attained_rank limiting_rank
#> 1 0.1666667            0.02792723        0.13873943             6             1
#> 2 0.1666667            0.04277767        0.12388900             5             2
#> 3 0.1666667            0.02854280        0.13812387             6             1
#> 4 0.1666667            0.04457556        0.12209111             5             2
#> 5 0.1666667            0.07447400        0.09219267             6             1
#> 6 0.1666667            0.07871337        0.08795330             5             2
#>                      interpretation below_threshold
#> 1 diagnostic_attribution_not_causal            TRUE
#> 2 diagnostic_attribution_not_causal            TRUE
#> 3 diagnostic_attribution_not_causal            TRUE
#> 4 diagnostic_attribution_not_causal            TRUE
#> 5 diagnostic_attribution_not_causal            TRUE
#> 6 diagnostic_attribution_not_causal            TRUE
```

Diagnostic attribution and limiting pressure are descriptive
decompositions of the score profile. They are not causal effects of the
indicators on soil health.

## 10. Experimental inference remains design aware

The package can analyse individual indicators, function scores, or
integrated indices with a design-compatible model. Because this teaching
dataset observes persistent plots twice, a simple fixed-effect model at
plot level is not appropriate for the repeated observations. The
repeated-measures path is used when `nlme` is available.

``` r

fit_repeated <- soilhealth_repeated(
  index,
  design = design,
  response = "soil_health_index",
  subject = "plot",
  time = "time",
  correlation = "ar1"
)
soilhealth_anova(fit_repeated)
#>             term numDF denDF     F-value      p-value
#> 1    (Intercept)     1     9 67967.96745 0.000000e+00
#> 2      treatment     2     9   724.85112 1.138259e-10
#> 3           time     1     9   402.60171 8.823592e-09
#> 4 treatment:time     2     9    65.96167 4.204052e-06
```

The optional `emmeans` backend can then be used for model-based marginal
means and planned contrasts.

``` r

cmp <- soilhealth_compare(fit_repeated, specs = "treatment")
#> NOTE: Results may be misleading due to involvement in interactions
cmp$emmeans
#>  treatment       emmean          SE df  lower.CL  upper.CL
#>  Compost      0.7515416 0.004319093  9 0.7417711 0.7613121
#>  Conventional 0.5231983 0.004319093  9 0.5134278 0.5329687
#>  CoverCrop    0.6755778 0.004319093  9 0.6658073 0.6853482
#>  interaction_note                                                                                                                                                                                        
#>  Interaction term(s) treatment:time (p = 4.2e-06) have p < 0.05 in the model ANOVA; marginal means average over the interacting factor. Report conditional (by-time) comparisons alongside marginal ones.
#>  Interaction term(s) treatment:time (p = 4.2e-06) have p < 0.05 in the model ANOVA; marginal means average over the interacting factor. Report conditional (by-time) comparisons alongside marginal ones.
#>  Interaction term(s) treatment:time (p = 4.2e-06) have p < 0.05 in the model ANOVA; marginal means average over the interacting factor. Report conditional (by-time) comparisons alongside marginal ones.
#>  n_units
#>        4
#>        4
#>        4
#> 
#> Results are averaged over the levels of: time 
#> Degrees-of-freedom method: containment 
#> Confidence level used: 0.95
cmp$interaction_note
#> [1] "Interaction term(s) treatment:time (p = 4.2e-06) have p < 0.05 in the model ANOVA; marginal means average over the interacting factor. Report conditional (by-time) comparisons alongside marginal ones."
```

## 11. Propagate uncertainty rather than resampling rows

Independent resampling units must be declared explicitly. In this
longitudinal example, a publication analysis would resample persistent
plots or whole blocks according to the scientific design, never
individual indicator rows. Here rows within a plot are averaged before
resampling, so the summary is over plots; a time-specific analysis
should first filter one occasion or resample whole blocks through
[`soilhealth_propagate()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md).

``` r

unc <- soilhealth_uncertainty(
  index@index,
  value_col = "soil_health_index",
  unit_col = "plot",
  group = "treatment",
  B = 999,
  seed = 290826
)
unc@estimates
#>      treatment  observed bootstrap_mean bootstrap_sd n_units     lower
#> 1 Conventional 0.5231983      0.5234558  0.004137416       4 0.5124838
#> 2    CoverCrop 0.6755778      0.6756180  0.003870455       4 0.5404326
#> 3      Compost 0.7515416      0.7516245  0.002941948       4 0.6984399
#>       upper interval_type interval_truncated_to_support successful_bootstraps
#> 1 0.6131220   studentized                         FALSE                   999
#> 2 0.6950637   studentized                         FALSE                   999
#> 3 0.7576960   studentized                         FALSE                   999
#>     B status
#> 1 999     ok
#> 2 999     ok
#> 3 999     ok
```

MDS stability, reference scenarios, scoring scenarios, weight
perturbation, bootstrap confidence intervals, and spatial prediction
uncertainty are different quantities and should be reported separately.

## 12. Temporal monitoring

The longitudinal teaching dataset can be used to demonstrate baseline
and paired change.

``` r

p_long <- system.file("extdata", "soilhealth_longitudinal_demo.csv", package = "agriSoilHealth")
long <- utils::read.csv(p_long, stringsAsFactors = FALSE)
soc_long <- long[long$indicator == "soc", ]
change <- soilhealth_change(
  soc_long,
  value_col = "value",
  unit_col = "plot",
  time_col = "time",
  group = "treatment",
  time_unit = "year"
)
head(change@changes)
#>      plot    treatment baseline_time baseline_value followup_time
#> 1 B1-CONV Conventional          2024       12.65269          2027
#> 2  B1-COV    CoverCrop          2024       13.82942          2027
#> 3  B1-ORG      Organic          2024       14.67167          2027
#> 4 B2-CONV Conventional          2024       12.74195          2027
#> 5  B2-COV    CoverCrop          2024       13.92538          2027
#> 6  B2-ORG      Organic          2024       14.89970          2027
#>   followup_value change_absolute change_relative change_percent change_status
#> 1       12.81839         0.16570      0.01309603       1.309603            ok
#> 2       14.75378         0.92436      0.06684011       6.684011            ok
#> 3       16.20744         1.53577      0.10467588      10.467588            ok
#> 4       13.08167         0.33972      0.02666154       2.666154            ok
#> 5       14.89723         0.97185      0.06978984       6.978984            ok
#> 6       16.27600         1.37630      0.09237099       9.237099            ok
#>    change
#> 1 0.16570
#> 2 0.92436
#> 3 1.53577
#> 4 0.33972
#> 5 0.97185
#> 6 1.37630
```

The minimum detectable mean change workflow is a property of the paired
monitoring design, not a laboratory detection threshold.

## 13. Spatial analysis is a separate dependency-aware branch

The spatial teaching data are already in a projected CRS. The spatial
stack is optional so the core package remains lightweight.

``` r

p_sp <- system.file("extdata", "soilhealth_spatial_demo.csv", package = "agriSoilHealth")
sp_dat <- utils::read.csv(p_sp, stringsAsFactors = FALSE)
sp <- soilhealth_spatial(
  sp_dat,
  response = "soil_health_index",
  coordinates = c("x_m", "y_m"),
  crs = 31985
)
vg <- soilhealth_variogram(sp)
vg_fit <- soilhealth_spatial_model(vg, model = "Sph")
kr <- soilhealth_krige(vg_fit, cellsize = 20)
soilhealth_map(kr)
```

Prediction variance and standard error must accompany the prediction
surface. Interpolated cells do not create experimental replication. This
chunk is `eval=FALSE` because the spatial stack (`sf`, `terra`, `gstat`,
`spdep`) is an optional dependency branch; it is declared here rather
than silently skipped in the core flow.

## 14. Biological and microbiological integration

The biological layer retains assay-specific semantics rather than
averaging incompatible raw measurements.

``` r

p_bio <- system.file("extdata", "soilhealth_biology_demo.csv", package = "agriSoilHealth")
bio <- utils::read.csv(p_bio, stringsAsFactors = FALSE)
resp <- soilhealth_respiration(
  bio,
  co2_col = "co2_c_mg",
  soil_mass_col = "soil_mass_g",
  duration_col = "duration_h"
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

Fumigation-extraction coefficients are explicit user inputs because no
universal coefficient is imposed by the package.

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
```

PLFA marker assignments are user supplied, and microbiome functions
accept only processed abundance tables. Raw sequencing bioinformatics
remains outside package scope.

## 15. Explain, report, and export the auditable result

``` r

head(soilhealth_explain(diagnosis))
#>       sample_id
#> 1  B1-CONV-2025
#> 2  B1-CONV-2026
#> 3 B1-COVER-2025
#> 4 B1-COVER-2026
#> 5  B1-COMP-2025
#> 6  B1-COMP-2026
#>                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             explanation
#> 1             Explicit overall index = 0.511 (not_classified_no_thresholds). No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 0.967, attained contribution 0.161). Largest diagnostic limitation(s): respiration (score 0.168, limiting pressure 0.139). Component attributions are descriptive diagnostics and are not causal effects.
#> 2             Explicit overall index = 0.522 (not_classified_no_thresholds). No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 0.992, attained contribution 0.165). Largest diagnostic limitation(s): respiration (score 0.171, limiting pressure 0.138). Component attributions are descriptive diagnostics and are not causal effects.
#> 3                     Explicit overall index = 0.646 (not_classified_no_thresholds). No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 1.000, attained contribution 0.167). Largest diagnostic limitation(s): soc (score 0.447, limiting pressure 0.092). Component attributions are descriptive diagnostics and are not causal effects.
#> 4                     Explicit overall index = 0.684 (not_classified_no_thresholds). No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 1.000, attained contribution 0.167). Largest diagnostic limitation(s): soc (score 0.527, limiting pressure 0.079). Component attributions are descriptive diagnostics and are not causal effects.
#> 5 Explicit overall index = 0.729 (not_classified_no_thresholds). No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 1.000, attained contribution 0.167). Largest diagnostic limitation(s): electrical_conductivity (score 0.634, limiting pressure 0.061). Component attributions are descriptive diagnostics and are not causal effects.
#> 6 Explicit overall index = 0.754 (not_classified_no_thresholds). No classification thresholds were supplied, so no threshold distance is reported. No weight-sensitivity range was supplied for this unit. Component completeness = 1.000 (6 of 6 components present). Strongest attained component(s): ph (score 1.000, attained contribution 0.167). Largest diagnostic limitation(s): electrical_conductivity (score 0.608, limiting pressure 0.065). Component attributions are descriptive diagnostics and are not causal effects.
#>   overall_score            overall_condition nearest_threshold
#> 1     0.5114187 not_classified_no_thresholds                NA
#> 2     0.5217592 not_classified_no_thresholds                NA
#> 3     0.6460043 not_classified_no_thresholds                NA
#> 4     0.6835396 not_classified_no_thresholds                NA
#> 5     0.7291206 not_classified_no_thresholds                NA
#> 6     0.7536410 not_classified_no_thresholds                NA
#>   distance_to_threshold sensitivity_lower sensitivity_upper class_stable
#> 1                    NA                NA                NA           NA
#> 2                    NA                NA                NA           NA
#> 3                    NA                NA                NA           NA
#> 4                    NA                NA                NA           NA
#> 5                    NA                NA                NA           NA
#> 6                    NA                NA                NA           NA
#>   n_components_present n_components_expected completeness strongest_component
#> 1                    6                     6            1                  ph
#> 2                    6                     6            1                  ph
#> 3                    6                     6            1                  ph
#> 4                    6                     6            1                  ph
#> 5                    6                     6            1                  ph
#> 6                    6                     6            1                  ph
#>   strongest_component_score strongest_contribution      limiting_component
#> 1                 0.9666800              0.1611133             respiration
#> 2                 0.9923733              0.1653956             respiration
#> 3                 1.0000000              0.1666667                     soc
#> 4                 1.0000000              0.1666667                     soc
#> 5                 1.0000000              0.1666667 electrical_conductivity
#> 6                 1.0000000              0.1666667 electrical_conductivity
#>   limiting_component_score limiting_pressure
#> 1                0.1675634        0.13873943
#> 2                0.1712568        0.13812387
#> 3                0.4468440        0.09219267
#> 4                0.5267000        0.07888333
#> 5                0.6342000        0.06096667
#> 6                0.6075000        0.06541667
head(soilhealth_table(diagnosis, "diagnosis"))
#>       sample_id n_components profile_completeness overall_score
#> 1  B1-CONV-2025            6                    1     0.5114187
#> 2  B1-CONV-2026            6                    1     0.5217592
#> 3 B1-COVER-2025            6                    1     0.6460043
#> 4 B1-COVER-2026            6                    1     0.6835396
#> 5  B1-COMP-2025            6                    1     0.7291206
#> 6  B1-COMP-2026            6                    1     0.7536410
#>   index_n_features index_completeness            overall_condition
#> 1                6                  1 not_classified_no_thresholds
#> 2                6                  1 not_classified_no_thresholds
#> 3                6                  1 not_classified_no_thresholds
#> 4                6                  1 not_classified_no_thresholds
#> 5                6                  1 not_classified_no_thresholds
#> 6                6                  1 not_classified_no_thresholds
#>            overall_basis
#> 1 explicit_weighted_mean
#> 2 explicit_weighted_mean
#> 3 explicit_weighted_mean
#> 4 explicit_weighted_mean
#> 5 explicit_weighted_mean
#> 6 explicit_weighted_mean
soilhealth_provenance(diagnosis)
#>                                             key
#> 1                               package_version
#> 2                                       created
#> 3                                        source
#> 4                            provenance_version
#> 5                                        id_col
#> 6                                    thresholds
#> 7                                        labels
#> 8                              threshold_source
#> 9                               limit_threshold
#> 10                                        top_n
#> 11 overall_index_required_for_overall_condition
#> 12                        driver_interpretation
#> 13                          uncertainty_aligned
#>                                value
#> 1                              1.2.0
#> 2            2026-12-23 03:03:10 UTC
#> 3               integrated_diagnosis
#> 4                                  1
#> 5                          sample_id
#> 6                                   
#> 7                                   
#> 8   none_no_universal_classification
#> 9                                0.5
#> 10                                 3
#> 11                              TRUE
#> 12 diagnostic_attribution_not_causal
#> 13                             FALSE
```

[`soilhealth_explain()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_diagnosis.md)
also returns the numbers behind the text. Because no classification
thresholds were supplied in section 9, `nearest_threshold` and
`distance_to_threshold` are `NA` here by design; the strongest and
limiting components are still reported descriptively.

``` r

expl <- soilhealth_explain(diagnosis)
head(expl[, c("sample_id", "overall_score", "overall_condition",
              "nearest_threshold", "distance_to_threshold", "completeness",
              "strongest_component", "limiting_component")])
#>       sample_id overall_score            overall_condition nearest_threshold
#> 1  B1-CONV-2025     0.5114187 not_classified_no_thresholds                NA
#> 2  B1-CONV-2026     0.5217592 not_classified_no_thresholds                NA
#> 3 B1-COVER-2025     0.6460043 not_classified_no_thresholds                NA
#> 4 B1-COVER-2026     0.6835396 not_classified_no_thresholds                NA
#> 5  B1-COMP-2025     0.7291206 not_classified_no_thresholds                NA
#> 6  B1-COMP-2026     0.7536410 not_classified_no_thresholds                NA
#>   distance_to_threshold completeness strongest_component
#> 1                    NA            1                  ph
#> 2                    NA            1                  ph
#> 3                    NA            1                  ph
#> 4                    NA            1                  ph
#> 5                    NA            1                  ph
#> 6                    NA            1                  ph
#>        limiting_component
#> 1             respiration
#> 2             respiration
#> 3                     soc
#> 4                     soc
#> 5 electrical_conductivity
#> 6 electrical_conductivity
```

### Interpretation figures and table

The diagnosis profile for the first unit, its drivers and limitations,
and a heatmap of all 24 units by 6 components use fixed first-appearance
order and explicit `NA` slots. For `B1-CONV-2025` the overall index is
0.511, `ph` is the strongest component (score 0.967) and `respiration`
the limiting one (score 0.168). No threshold lines are drawn, because
none were declared; inventing universal cutoffs at the plotting stage
would contradict section 9.

``` r

first_id <- as.character(diagnosis@diagnosis$sample_id[1])
soilhealth_plot(diagnosis, "profile", id = first_id)
```

![](v10-foundations-to-advanced-tutorial_files/figure-html/diagnosis-figures-1.png)

``` r

soilhealth_plot(diagnosis, "drivers", id = first_id)
```

![](v10-foundations-to-advanced-tutorial_files/figure-html/diagnosis-figures-2.png)

``` r

soilhealth_plot(diagnosis, "limitations", id = first_id, top_n = 3)
```

![](v10-foundations-to-advanced-tutorial_files/figure-html/diagnosis-figures-3.png)

``` r

soilhealth_plot_heatmap(
  diagnosis,
  main = "Component scores by unit (teaching data)"
)
```

![](v10-foundations-to-advanced-tutorial_files/figure-html/diagnosis-figures-4.png)

The repeated-measures contrasts from section 10 can be read against a
declared practical threshold. With `delta = 0.05` index units declared
for teaching, Compost - Conventional = 0.228 \[0.215, 0.242\] and
Compost - CoverCrop = 0.076 \[0.062, 0.090\] both read as
`exceeds_delta`, while Conventional - CoverCrop = -0.152 \[-0.166,
-0.139\] reads as `below_minus_delta`.

``` r

if (exists("cmp")) {
  soilhealth_plot_forest(
    cmp, delta = 0.05,
    main = "Index contrasts averaged over time (teaching data)",
    xlab = "Index difference (score units)"
  )
  interp <- soilhealth_interpretation_table(cmp, delta = 0.05)
  interp[, c("label", "estimate", "lower", "upper", "delta", "reading")]
}
```

![](v10-foundations-to-advanced-tutorial_files/figure-html/forest-tutorial-1.png)

    #>                      label    estimate      lower       upper delta
    #> 1   Compost - Conventional  0.22834334  0.2145258  0.24216087  0.05
    #> 2      Compost - CoverCrop  0.07596383  0.0621463  0.08978136  0.05
    #> 3 Conventional - CoverCrop -0.15237951 -0.1661970 -0.13856198  0.05
    #>             reading
    #> 1     exceeds_delta
    #> 2     exceeds_delta
    #> 3 below_minus_delta

What to look at: the whole interval relative to the ROPE band, the
written contrast order, and the subtitle notes. What not to conclude:
the model contains a treatment-by-time interaction, so these marginal
contrasts average over time and must not be read as a constant effect at
each occasion; report conditional by-time comparisons alongside them.
The `exceeds_delta` reading also does not make 0.05 an agronomic
threshold, and the synthetic data are not field evidence.

A descriptive trajectory of the index by treatment and time, with t
intervals computed transparently from the 4 plots per treatment, closes
the visual audit. Change over time here is descriptive; it is not by
itself a treatment effect, which is the model-based question of section
10.

``` r

idx <- index@index
traj <- do.call(rbind, lapply(split(idx, list(idx$treatment, idx$time)), function(z) {
  m <- mean(z$soil_health_index)
  half <- stats::qt(0.975, nrow(z) - 1) *
    stats::sd(z$soil_health_index) / sqrt(nrow(z))
  data.frame(time = z$time[1], group = z$treatment[1], estimate = m,
             lower = m - half, upper = m + half, n_units = nrow(z),
             stringsAsFactors = FALSE)
}))
soilhealth_plot_trajectory(
  traj,
  main = "Index trajectory by treatment (teaching data)",
  xlab = "Year", ylab = "Soil-health index (score units)"
)
```

![](v10-foundations-to-advanced-tutorial_files/figure-html/trajectory-tutorial-1.png)

Markdown and self-contained HTML are core report formats and are
executed here into temporary files; DOCX/PDF remain optional rendering
targets. Displayed report numbers are rounded for reading, long tables
declare omitted rows, and `scenario_*` weight-sensitivity ranges, when
present, are labelled as such rather than as confidence intervals. The
CSV export stays complete and unformatted.

``` r

report_md <- tempfile("soil-health-report-", fileext = ".md")
report_html <- tempfile("soil-health-report-", fileext = ".html")
dashboard_file <- tempfile("soil-health-dashboard-", fileext = ".html")
export_dir <- tempfile("soil-health-export-")
export_rds <- tempfile("soil-health-diagnosis-", fileext = ".rds")
soilhealth_report(diagnosis, format = "markdown", file = report_md,
                  overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: List of 2
#>  .. $ diagnosis  :'data.frame':  24 obs. of  8 variables:
#>  ..  ..$ sample_id           : chr [1:24] "B1-CONV-2025" "B1-CONV-2026" "B1-COVER-2025" "B1-COVER-2026" ...
#>  ..  ..$ n_components        : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ profile_completeness: num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ overall_score       : num [1:24] 0.511 0.522 0.646 0.684 0.729 ...
#>  ..  ..$ index_n_features    : num [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ index_completeness  : num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ overall_condition   : chr [1:24] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  ..  ..$ overall_basis       : chr [1:24] "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean" ...
#>  .. $ explanation:'data.frame':  24 obs. of  18 variables:
#>  ..  ..$ sample_id                : chr [1:24] "B1-CONV-2025" "B1-CONV-2026" "B1-COVER-2025" "B1-COVER-2026" ...
#>  ..  ..$ explanation              : chr [1:24] "Explicit overall index = 0.511 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ "Explicit overall index = 0.522 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ "Explicit overall index = 0.646 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ "Explicit overall index = 0.684 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ ...
#>  ..  ..$ overall_score            : num [1:24] 0.511 0.522 0.646 0.684 0.729 ...
#>  ..  ..$ overall_condition        : chr [1:24] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  ..  ..$ nearest_threshold        : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ distance_to_threshold    : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ sensitivity_lower        : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ sensitivity_upper        : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ class_stable             : logi [1:24] NA NA NA NA NA NA ...
#>  ..  ..$ n_components_present     : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ n_components_expected    : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ completeness             : num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ strongest_component      : chr [1:24] "ph" "ph" "ph" "ph" ...
#>  ..  ..$ strongest_component_score: num [1:24] 0.967 0.992 1 1 1 ...
#>  ..  ..$ strongest_contribution   : num [1:24] 0.161 0.165 0.167 0.167 0.167 ...
#>  ..  ..$ limiting_component       : chr [1:24] "respiration" "respiration" "soc" "soc" ...
#>  ..  ..$ limiting_component_score : num [1:24] 0.168 0.171 0.447 0.527 0.634 ...
#>  ..  ..$ limiting_pressure        : num [1:24] 0.1387 0.1381 0.0922 0.0789 0.061 ...
#>  @ tables  : List of 4
#>  .. $ components :'data.frame':  144 obs. of  4 variables:
#>  ..  ..$ sample_id: chr [1:144] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" ...
#>  ..  ..$ component: chr [1:144] "bulk_density" "soc" "aggregate_stability" "ph" ...
#>  ..  ..$ score    : num [1:144] 0.456 0.257 0.351 0.967 0.871 ...
#>  ..  ..$ condition: chr [1:144] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  .. $ drivers    :'data.frame':  144 obs. of  11 variables:
#>  ..  ..$ sample_id            : chr [1:144] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" ...
#>  ..  ..$ component            : chr [1:144] "bulk_density" "soc" "aggregate_stability" "ph" ...
#>  ..  ..$ score                : num [1:144] 0.456 0.257 0.351 0.967 0.871 ...
#>  ..  ..$ nominal_weight       : num [1:144] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ available_weight_mass: num [1:144] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:144] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ attained_contribution: num [1:144] 0.076 0.0428 0.0585 0.1611 0.1451 ...
#>  ..  ..$ limiting_pressure    : num [1:144] 0.09069 0.12389 0.10817 0.00555 0.02154 ...
#>  ..  ..$ attained_rank        : int [1:144] 3 5 4 1 2 6 3 5 4 1 ...
#>  ..  ..$ limiting_rank        : int [1:144] 4 2 3 6 5 1 4 2 3 6 ...
#>  ..  ..$ interpretation       : chr [1:144] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  .. $ limitations:'data.frame':  72 obs. of  12 variables:
#>  ..  ..$ sample_id            : chr [1:72] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2026" ...
#>  ..  ..$ component            : chr [1:72] "respiration" "soc" "aggregate_stability" "respiration" ...
#>  ..  ..$ score                : num [1:72] 0.168 0.257 0.351 0.171 0.267 ...
#>  ..  ..$ nominal_weight       : num [1:72] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ available_weight_mass: num [1:72] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:72] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ attained_contribution: num [1:72] 0.0279 0.0428 0.0585 0.0285 0.0446 ...
#>  ..  ..$ limiting_pressure    : num [1:72] 0.139 0.124 0.108 0.138 0.122 ...
#>  ..  ..$ attained_rank        : int [1:72] 6 5 4 6 5 4 6 5 4 6 ...
#>  ..  ..$ limiting_rank        : int [1:72] 1 2 3 1 2 3 1 2 3 1 ...
#>  ..  ..$ interpretation       : chr [1:72] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  ..  ..$ below_threshold      : logi [1:72] TRUE TRUE TRUE TRUE TRUE TRUE ...
#>  .. $ uncertainty:'data.frame':  0 obs. of  0 variables
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/RtmpqQ4Q47/soil-health-report-25174d9a2e19.md"
#>  .. $ format: chr "markdown"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "markdown"
#>  @ metadata: List of 6
#>  .. $ package_version    : chr "1.2.0"
#>  .. $ created            : chr "2026-12-23 03:03:13 UTC"
#>  .. $ source             : chr "diagnostic_report"
#>  .. $ provenance_version : int 1
#>  .. $ title              : chr "agriSoilHealth diagnostic report"
#>  .. $ self_contained_html: logi FALSE
soilhealth_report(diagnosis, format = "html", file = report_html,
                  overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: List of 2
#>  .. $ diagnosis  :'data.frame':  24 obs. of  8 variables:
#>  ..  ..$ sample_id           : chr [1:24] "B1-CONV-2025" "B1-CONV-2026" "B1-COVER-2025" "B1-COVER-2026" ...
#>  ..  ..$ n_components        : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ profile_completeness: num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ overall_score       : num [1:24] 0.511 0.522 0.646 0.684 0.729 ...
#>  ..  ..$ index_n_features    : num [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ index_completeness  : num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ overall_condition   : chr [1:24] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  ..  ..$ overall_basis       : chr [1:24] "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean" ...
#>  .. $ explanation:'data.frame':  24 obs. of  18 variables:
#>  ..  ..$ sample_id                : chr [1:24] "B1-CONV-2025" "B1-CONV-2026" "B1-COVER-2025" "B1-COVER-2026" ...
#>  ..  ..$ explanation              : chr [1:24] "Explicit overall index = 0.511 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ "Explicit overall index = 0.522 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ "Explicit overall index = 0.646 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ "Explicit overall index = 0.684 (not_classified_no_thresholds). No classification thresholds were supplied, so n"| __truncated__ ...
#>  ..  ..$ overall_score            : num [1:24] 0.511 0.522 0.646 0.684 0.729 ...
#>  ..  ..$ overall_condition        : chr [1:24] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  ..  ..$ nearest_threshold        : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ distance_to_threshold    : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ sensitivity_lower        : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ sensitivity_upper        : num [1:24] NA NA NA NA NA NA NA NA NA NA ...
#>  ..  ..$ class_stable             : logi [1:24] NA NA NA NA NA NA ...
#>  ..  ..$ n_components_present     : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ n_components_expected    : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ completeness             : num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ strongest_component      : chr [1:24] "ph" "ph" "ph" "ph" ...
#>  ..  ..$ strongest_component_score: num [1:24] 0.967 0.992 1 1 1 ...
#>  ..  ..$ strongest_contribution   : num [1:24] 0.161 0.165 0.167 0.167 0.167 ...
#>  ..  ..$ limiting_component       : chr [1:24] "respiration" "respiration" "soc" "soc" ...
#>  ..  ..$ limiting_component_score : num [1:24] 0.168 0.171 0.447 0.527 0.634 ...
#>  ..  ..$ limiting_pressure        : num [1:24] 0.1387 0.1381 0.0922 0.0789 0.061 ...
#>  @ tables  : List of 4
#>  .. $ components :'data.frame':  144 obs. of  4 variables:
#>  ..  ..$ sample_id: chr [1:144] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" ...
#>  ..  ..$ component: chr [1:144] "bulk_density" "soc" "aggregate_stability" "ph" ...
#>  ..  ..$ score    : num [1:144] 0.456 0.257 0.351 0.967 0.871 ...
#>  ..  ..$ condition: chr [1:144] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  .. $ drivers    :'data.frame':  144 obs. of  11 variables:
#>  ..  ..$ sample_id            : chr [1:144] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" ...
#>  ..  ..$ component            : chr [1:144] "bulk_density" "soc" "aggregate_stability" "ph" ...
#>  ..  ..$ score                : num [1:144] 0.456 0.257 0.351 0.967 0.871 ...
#>  ..  ..$ nominal_weight       : num [1:144] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ available_weight_mass: num [1:144] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:144] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ attained_contribution: num [1:144] 0.076 0.0428 0.0585 0.1611 0.1451 ...
#>  ..  ..$ limiting_pressure    : num [1:144] 0.09069 0.12389 0.10817 0.00555 0.02154 ...
#>  ..  ..$ attained_rank        : int [1:144] 3 5 4 1 2 6 3 5 4 1 ...
#>  ..  ..$ limiting_rank        : int [1:144] 4 2 3 6 5 1 4 2 3 6 ...
#>  ..  ..$ interpretation       : chr [1:144] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  .. $ limitations:'data.frame':  72 obs. of  12 variables:
#>  ..  ..$ sample_id            : chr [1:72] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2026" ...
#>  ..  ..$ component            : chr [1:72] "respiration" "soc" "aggregate_stability" "respiration" ...
#>  ..  ..$ score                : num [1:72] 0.168 0.257 0.351 0.171 0.267 ...
#>  ..  ..$ nominal_weight       : num [1:72] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ available_weight_mass: num [1:72] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:72] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ attained_contribution: num [1:72] 0.0279 0.0428 0.0585 0.0285 0.0446 ...
#>  ..  ..$ limiting_pressure    : num [1:72] 0.139 0.124 0.108 0.138 0.122 ...
#>  ..  ..$ attained_rank        : int [1:72] 6 5 4 6 5 4 6 5 4 6 ...
#>  ..  ..$ limiting_rank        : int [1:72] 1 2 3 1 2 3 1 2 3 1 ...
#>  ..  ..$ interpretation       : chr [1:72] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  ..  ..$ below_threshold      : logi [1:72] TRUE TRUE TRUE TRUE TRUE TRUE ...
#>  .. $ uncertainty:'data.frame':  0 obs. of  0 variables
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/RtmpqQ4Q47/soil-health-report-25172c521df0.html"
#>  .. $ format: chr "html"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "html"
#>  @ metadata: List of 6
#>  .. $ package_version    : chr "1.2.0"
#>  .. $ created            : chr "2026-12-23 03:03:14 UTC"
#>  .. $ source             : chr "diagnostic_report"
#>  .. $ provenance_version : int 1
#>  .. $ title              : chr "agriSoilHealth diagnostic report"
#>  .. $ self_contained_html: logi TRUE
soilhealth_dashboard(diagnosis, file = dashboard_file, overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: List of 1
#>  .. $ diagnosis:'data.frame':    24 obs. of  8 variables:
#>  ..  ..$ sample_id           : chr [1:24] "B1-CONV-2025" "B1-CONV-2026" "B1-COVER-2025" "B1-COVER-2026" ...
#>  ..  ..$ n_components        : int [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ profile_completeness: num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ overall_score       : num [1:24] 0.511 0.522 0.646 0.684 0.729 ...
#>  ..  ..$ index_n_features    : num [1:24] 6 6 6 6 6 6 6 6 6 6 ...
#>  ..  ..$ index_completeness  : num [1:24] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ overall_condition   : chr [1:24] "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" "not_classified_no_thresholds" ...
#>  ..  ..$ overall_basis       : chr [1:24] "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean" "explicit_weighted_mean" ...
#>  @ tables  : List of 2
#>  .. $ drivers    :'data.frame':  144 obs. of  11 variables:
#>  ..  ..$ sample_id            : chr [1:144] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" ...
#>  ..  ..$ component            : chr [1:144] "bulk_density" "soc" "aggregate_stability" "ph" ...
#>  ..  ..$ score                : num [1:144] 0.456 0.257 0.351 0.967 0.871 ...
#>  ..  ..$ nominal_weight       : num [1:144] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ available_weight_mass: num [1:144] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:144] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ attained_contribution: num [1:144] 0.076 0.0428 0.0585 0.1611 0.1451 ...
#>  ..  ..$ limiting_pressure    : num [1:144] 0.09069 0.12389 0.10817 0.00555 0.02154 ...
#>  ..  ..$ attained_rank        : int [1:144] 3 5 4 1 2 6 3 5 4 1 ...
#>  ..  ..$ limiting_rank        : int [1:144] 4 2 3 6 5 1 4 2 3 6 ...
#>  ..  ..$ interpretation       : chr [1:144] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  .. $ limitations:'data.frame':  72 obs. of  12 variables:
#>  ..  ..$ sample_id            : chr [1:72] "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2025" "B1-CONV-2026" ...
#>  ..  ..$ component            : chr [1:72] "respiration" "soc" "aggregate_stability" "respiration" ...
#>  ..  ..$ score                : num [1:72] 0.168 0.257 0.351 0.171 0.267 ...
#>  ..  ..$ nominal_weight       : num [1:72] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ available_weight_mass: num [1:72] 1 1 1 1 1 1 1 1 1 1 ...
#>  ..  ..$ weight               : num [1:72] 0.167 0.167 0.167 0.167 0.167 ...
#>  ..  ..$ attained_contribution: num [1:72] 0.0279 0.0428 0.0585 0.0285 0.0446 ...
#>  ..  ..$ limiting_pressure    : num [1:72] 0.139 0.124 0.108 0.138 0.122 ...
#>  ..  ..$ attained_rank        : int [1:72] 6 5 4 6 5 4 6 5 4 6 ...
#>  ..  ..$ limiting_rank        : int [1:72] 1 2 3 1 2 3 1 2 3 1 ...
#>  ..  ..$ interpretation       : chr [1:72] "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" "diagnostic_attribution_not_causal" ...
#>  ..  ..$ below_threshold      : logi [1:72] TRUE TRUE TRUE TRUE TRUE TRUE ...
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/RtmpqQ4Q47/soil-health-dashboard-2517538c4132.html"
#>  .. $ format: chr "dashboard"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "dashboard"
#>  @ metadata: List of 7
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:03:14 UTC"
#>  .. $ source            : chr "diagnostic_dashboard"
#>  .. $ provenance_version: int 1
#>  .. $ title             : chr "agriSoilHealth diagnostic dashboard"
#>  .. $ interactive       : logi FALSE
#>  .. $ self_contained    : logi TRUE
soilhealth_export(diagnosis, export_dir, format = "csv_bundle",
                  overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: list()
#>  @ tables  : list()
#>  @ files   : 'data.frame':   6 obs. of  3 variables:
#>  .. $ path  : chr  "/tmp/RtmpqQ4Q47/soil-health-export-251756df3253/diagnosis.csv" "/tmp/RtmpqQ4Q47/soil-health-export-251756df3253/components.csv" "/tmp/RtmpqQ4Q47/soil-health-export-251756df3253/drivers.csv" "/tmp/RtmpqQ4Q47/soil-health-export-251756df3253/limitations.csv" ...
#>  .. $ format: chr  "csv" "csv" "csv" "csv" ...
#>  .. $ exists: logi  TRUE TRUE TRUE TRUE TRUE TRUE
#>  @ format  : chr "export_bundle"
#>  @ metadata: List of 5
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:03:14 UTC"
#>  .. $ source            : chr "interoperability_export"
#>  .. $ provenance_version: int 1
#>  .. $ export_format     : chr "csv_bundle"
soilhealth_export(diagnosis, export_rds, format = "rds", overwrite = TRUE)
#> <agriSoilHealth::SoilHealthReport>
#>  @ sections: list()
#>  @ tables  : list()
#>  @ files   : 'data.frame':   1 obs. of  3 variables:
#>  .. $ path  : chr "/tmp/RtmpqQ4Q47/soil-health-diagnosis-25174dc48187.rds"
#>  .. $ format: chr "rds"
#>  .. $ exists: logi TRUE
#>  @ format  : chr "export_bundle"
#>  @ metadata: List of 5
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:03:14 UTC"
#>  .. $ source            : chr "interoperability_export"
#>  .. $ provenance_version: int 1
#>  .. $ export_format     : chr "rds"
file.info(c(report_md, report_html, dashboard_file, export_rds))$size
#> [1] 49570 70757 59325  8932
sort(list.files(export_dir))
#> [1] "components.csv"      "diagnosis.csv"       "drivers.csv"        
#> [4] "EXPORT_MANIFEST.txt" "limitations.csv"     "provenance.csv"
```

## 16. Reproducible release information

A publication analysis should archive the final typed objects, scoring
rules, reference definitions, model specifications, seeds,
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html), and the
SHA-256 checksum of the validated package tarball.

``` r

utils::sessionInfo()
#> R version 4.6.2 (2026-10-29)
#> Platform: x86_64-pc-linux-gnu
#> Running under: Ubuntu 26.04.1 LTS
#> 
#> Matrix products: default
#> BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3 
#> LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.32.so;  LAPACK version 3.12.0
#> 
#> locale:
#>  [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8       
#>  [4] LC_COLLATE=C.UTF-8     LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8   
#>  [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C          
#> [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C   
#> 
#> time zone: UTC
#> tzcode source: system (glibc)
#> 
#> attached base packages:
#> [1] stats     graphics  grDevices utils     datasets  methods   base     
#> 
#> other attached packages:
#> [1] agriSoilHealth_1.2.0
#> 
#> loaded via a namespace (and not attached):
#>  [1] nlme_3.1-171       cli_3.6.6          knitr_1.52         rlang_1.3.0       
#>  [5] xfun_0.64          estimability_2.0.0 otel_0.3.0         S7_1.0.1          
#>  [9] textshaping_1.1.0  jsonlite_2.0.0     htmltools_0.5.9    ragg_1.6.0        
#> [13] sass_0.5.0         rmarkdown_2.32     grid_4.6.2         evaluate_1.0.5    
#> [17] jquerylib_0.1.4    fastmap_1.2.0      yaml_2.3.12        mvtnorm_1.5-0     
#> [21] lifecycle_1.0.5    compiler_4.6.2     fs_2.1.0           emmeans_2.0.5     
#> [25] coda_0.19-4.1      systemfonts_1.3.6  lattice_0.23-1     digest_0.6.39     
#> [29] R6_2.6.1           bslib_0.12.0       tools_4.6.2        pkgdown_2.2.1     
#> [33] cachem_1.1.0       desc_1.4.3
```

## Final workflow

The stable 1.0.0 workflow is therefore:

``` text
sampling and design
  -> data typing and QC
  -> unit, depth, and method harmonisation
  -> context and reference definition
  -> transparent indicator scoring
  -> optional redundancy/MDS assessment
  -> soil-function profiles
  -> optional integrated synthesis
  -> design-aware inference and uncertainty
  -> temporal, spatial, and biological branches as scientifically required
  -> auditable diagnosis
  -> reporting, provenance, and export
```

The order matters. A final index or report cannot repair an incorrect
sampling unit, incompatible laboratory methods, an inappropriate
reference population, or pseudoreplication introduced earlier in the
workflow.
