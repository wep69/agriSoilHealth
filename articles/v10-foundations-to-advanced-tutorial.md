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
#> [1] "1.0.0"
#> 
#> $created
#> [1] "2026-09-03 02:32:21 UTC"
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
#>   depth_unit
#> 1         cm
#> 2         cm
#> 3         cm
#> 4         cm
#> 5         cm
#> 6         cm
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
  correlation = "AR1"
)
soilhealth_anova(fit_repeated)
```

The optional `emmeans` backend can then be used for model-based marginal
means and planned contrasts.

``` r

soilhealth_compare(fit_repeated, specs = "treatment")
```

## 11. Propagate uncertainty rather than resampling rows

Independent resampling units must be declared explicitly. In this
longitudinal example, a publication analysis would resample persistent
plots or whole blocks according to the scientific design, never
individual indicator rows.

``` r

unc <- soilhealth_uncertainty(
  index@index,
  value_col = "soil_health_index",
  unit_col = "plot",
  group = "treatment",
  B = 2000,
  seed = 290826
)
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
surface. Interpolated cells do not create experimental replication.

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
#>                                                                                                                                                                                                                                     explanation
#> 1             Explicit overall index = 0.511 (not_classified_no_thresholds). Strongest attained component(s): ph. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
#> 2             Explicit overall index = 0.522 (not_classified_no_thresholds). Strongest attained component(s): ph. Largest diagnostic limitation(s): respiration. Component attributions are descriptive diagnostics and are not causal effects.
#> 3                     Explicit overall index = 0.646 (not_classified_no_thresholds). Strongest attained component(s): ph. Largest diagnostic limitation(s): soc. Component attributions are descriptive diagnostics and are not causal effects.
#> 4                     Explicit overall index = 0.684 (not_classified_no_thresholds). Strongest attained component(s): ph. Largest diagnostic limitation(s): soc. Component attributions are descriptive diagnostics and are not causal effects.
#> 5 Explicit overall index = 0.729 (not_classified_no_thresholds). Strongest attained component(s): ph. Largest diagnostic limitation(s): electrical_conductivity. Component attributions are descriptive diagnostics and are not causal effects.
#> 6 Explicit overall index = 0.754 (not_classified_no_thresholds). Strongest attained component(s): ph. Largest diagnostic limitation(s): electrical_conductivity. Component attributions are descriptive diagnostics and are not causal effects.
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
#> 1                              1.0.0
#> 2            2026-09-03 02:32:22 UTC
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

Markdown and self-contained HTML are core report formats. DOCX/PDF are
optional rendering targets.

``` r

soilhealth_report(diagnosis, format = "markdown", file = "soil-health-report.md")
soilhealth_report(diagnosis, format = "html", file = "soil-health-report.html")
soilhealth_dashboard(diagnosis, file = "soil-health-dashboard.html")
soilhealth_export(diagnosis, "soil-health-export", format = "csv_bundle")
soilhealth_export(diagnosis, "soil-health-diagnosis.rds", format = "rds")
```

## 16. Reproducible release information

A publication analysis should archive the final typed objects, scoring
rules, reference definitions, model specifications, seeds,
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html), and the
SHA-256 checksum of the validated package tarball.

``` r

utils::sessionInfo()
#> R version 4.6.1 (2026-06-24)
#> Platform: x86_64-pc-linux-gnu
#> Running under: Ubuntu 24.04.4 LTS
#> 
#> Matrix products: default
#> BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3 
#> LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.26.so;  LAPACK version 3.12.0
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
#> [1] agriSoilHealth_1.0.0
#> 
#> loaded via a namespace (and not attached):
#>  [1] digest_0.6.39     desc_1.4.3        R6_2.6.1          fastmap_1.2.0    
#>  [5] xfun_0.60         cachem_1.1.0      knitr_1.51        htmltools_0.5.9  
#>  [9] rmarkdown_2.32    lifecycle_1.0.5   cli_3.6.6         S7_0.2.2         
#> [13] sass_0.4.10       pkgdown_2.2.1     textshaping_1.0.5 jquerylib_0.1.4  
#> [17] systemfonts_1.3.2 compiler_4.6.1    tools_4.6.1       ragg_1.5.2       
#> [21] bslib_0.12.0      evaluate_1.0.5    yaml_2.3.12       otel_0.2.0       
#> [25] jsonlite_2.0.0    rlang_1.3.0       fs_2.1.0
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
