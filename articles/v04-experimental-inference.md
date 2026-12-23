# Experimental Inference for Soil Health Outcomes

Version 0.4.0 adds inferential models after the package has established
data semantics, reference construction, scoring, minimum-data-set
selection, soil functions, and optional integrated synthesis. The
inferential layer is deliberately separate because an index-construction
decision and an experimental-design decision answer different scientific
questions.

## Longitudinal teaching data

The package includes a deterministic synthetic dataset specifically for
this vignette. It represents six blocks, three management treatments,
eighteen persistent plots, four annual measurements, and six indicators.

``` r

p <- system.file("extdata", "soilhealth_longitudinal_demo.csv", package = "agriSoilHealth")
raw <- utils::read.csv(p, stringsAsFactors = FALSE)
str(raw[c("sample_id", "plot", "block", "treatment", "time", "indicator", "value", "unit")])
#> 'data.frame':    432 obs. of  8 variables:
#>  $ sample_id: chr  "B1-CONV-2024" "B1-CONV-2024" "B1-CONV-2024" "B1-CONV-2024" ...
#>  $ plot     : chr  "B1-CONV" "B1-CONV" "B1-CONV" "B1-CONV" ...
#>  $ block    : chr  "B1" "B1" "B1" "B1" ...
#>  $ treatment: chr  "Conventional" "Conventional" "Conventional" "Conventional" ...
#>  $ time     : int  2024 2024 2024 2024 2024 2024 2025 2025 2025 2025 ...
#>  $ indicator: chr  "bulk_density" "soc" "aggregate_stability" "ph" ...
#>  $ value    : num  1.46 12.65 42.48 5.44 307.59 ...
#>  $ unit     : chr  "Mg m-3" "g kg-1" "%" "pH" ...
```

These data are teaching data. They are not experimental evidence and
should not be cited as measured treatment responses.

## Declare the experimental design

``` r

x <- soilhealth_data(raw)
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

The persistent plot is the experimental unit and is measured repeatedly
through time. The 72 sample occasions are therefore not 72 independent
plot replicates.

## Cross-sectional fixed-effect model

A single year can be analysed as a randomized-block comparison when the
scientific question is explicitly cross-sectional.

``` r

soc_2027 <- raw[raw$indicator == "soc" & raw$time == 2027, ]
fit_2027 <- soilhealth_model(
  soc_2027,
  indicator = "soc",
  fixed = ~ treatment + block,
  sample_unit = "plot"
)
fit_2027@anova
#>        term Df      Sum Sq      Mean Sq    F value       Pr(>F)
#> 1 treatment  2 32.57868938 16.289344688 3741.61675 4.233053e-15
#> 2     block  5  0.96272807  0.192545615   44.22719 1.682921e-06
#> 3 Residuals 10  0.04353558  0.004353558         NA           NA
```

The block term is fixed in this example. This is a modelling choice, not
a universal rule. If blocks represent a sampled population of
environments and the scientific target requires random-block
generalisation, a mixed model can be more appropriate.

``` r

soilhealth_anova(fit_2027, type = "marginal")
#>        term Df  Sum of Sq         RSS       AIC    F value       Pr(>F)
#> 1    <none> NA         NA  0.04353558 -92.44187         NA           NA
#> 2 treatment  2 32.5786894 32.62222495  22.70320 3741.61675 4.233053e-15
#> 3     block  5  0.9627281  1.00626365 -45.91430   44.22719 1.682921e-06
```

Sequential and marginal tests answer different questions in unbalanced
or interaction-rich models. The package exposes both rather than
silently switching among sums-of-squares conventions.

## Diagnostics without automatic pass/fail labels

``` r

diag <- soilhealth_model_diagnostics(fit_2027)
diag$metrics
#>    n residual_mean residual_sd      rmse max_abs_standardized_residual
#> 1 18 -2.657801e-19   0.0506055 0.0491797                      1.963739
#>   max_leverage max_cooks_distance
#> 1    0.4444444          0.3856272
tail(diag$observations)
#>      fitted     residual standardized_residual  leverage cooks_distance
#> 13 13.43827 -0.074957778           -1.52416084 0.4444444   0.2323066265
#> 14 15.34666  0.014070556            0.28610493 0.4444444   0.0081856031
#> 15 16.71909  0.060887222            1.23805591 0.4444444   0.1532782435
#> 16 13.52054  0.002792222            0.05677591 0.4444444   0.0003223504
#> 17 15.42893 -0.034819444           -0.70800436 0.4444444   0.0501270177
#> 18 16.80136  0.032027222            0.65122846 0.4444444   0.0424098502
```

The package reports residual and influence information but does not
convert one diagnostic threshold or normality p-value into an automatic
decision. Interpretation must consider design, response scale, residual
patterns, and scientific consequences.

## Estimated marginal means and planned contrasts

``` r

if (requireNamespace("emmeans", quietly = TRUE)) {
  cmp <- soilhealth_compare(fit_2027, specs = "treatment")
  cmp$emmeans
  cmp$contrasts
}
#>  contrast                  estimate         SE df t.ratio p.value
#>  Conventional - CoverCrop -1.908392 0.03809443 10 -50.096 <0.0001
#>  Conventional - Organic   -3.280825 0.03809443 10 -86.123 <0.0001
#>  CoverCrop - Organic      -1.372433 0.03809443 10 -36.027 <0.0001
#>  interaction_note n_units_a n_units_b
#>  NA                       6         6
#>  NA                       6         6
#>  NA                       6         6
#> 
#> Results are averaged over the levels of: block 
#> P value adjustment: tukey method for comparing a family of 3 estimates
```

Pairwise comparison is not the only relevant treatment question. A
pre-specified contrast can encode a more direct hypothesis.

``` r

if (requireNamespace("emmeans", quietly = TRUE)) {
  soilhealth_contrast(
    fit_2027,
    specs = "treatment",
    method = list(
      managed_vs_conventional = c(-1, 0.5, 0.5)
    )
  )
}
#>  contrast                estimate         SE df t.ratio p.value
#>  managed_vs_conventional 2.594608 0.03299075 10  78.647 <0.0001
#>  interaction_note n_units_a n_units_b
#>  NA                      NA        NA
#> 
#> Results are averaged over the levels of: block
```

Standardized effects retain the residual scale used in standardization.

``` r

if (requireNamespace("emmeans", quietly = TRUE)) {
  eff <- soilhealth_effect(fit_2027, specs = "treatment")
  eff
}
#>  contrast                 effect.size        SE df  lower.CL  upper.CL
#>  Conventional - CoverCrop   -28.92313  6.493129 10 -43.39073 -14.45554
#>  Conventional - Organic     -49.72341 11.133473 10 -74.53033 -24.91649
#>  CoverCrop - Organic        -20.80028  4.686780 10 -31.24307 -10.35748
#>  sigma_standardization edf_standardization interaction_note n_units_a n_units_b
#>              0.0659815                  10 NA                       6         6
#>              0.0659815                  10 NA                       6         6
#>              0.0659815                  10 NA                       6         6
#> 
#> Results are averaged over the levels of: block 
#> sigma used for effect sizes: 0.06598 
#> Confidence level used: 0.95
```

Statistical significance and agronomic relevance remain separate
interpretations.

### Reading the contrasts: forest plot and interpretation table

The same `cmp` object can be read against a declared practical
threshold. Suppose, purely as a teaching declaration for this synthetic
SOC example, that a difference smaller than `delta = 0.5` g kg-1 would
not change a management decision. That value is an analyst choice, not a
package default and not an agronomic recommendation. The forest plot
draws each contrast and its interval against zero and the shaded ROPE
band `[-0.5, 0.5]`; the interpretation table applies the declared rule
to the whole interval.

``` r

if (requireNamespace("emmeans", quietly = TRUE) && exists("cmp")) {
  soilhealth_plot_forest(
    cmp, delta = 0.5,
    main = "SOC contrasts in 2027 (teaching data)",
    xlab = "SOC difference (g kg-1)"
  )
}
```

![](v04-experimental-inference_files/figure-html/forest-contrasts-1.png)

``` r

if (requireNamespace("emmeans", quietly = TRUE) && exists("cmp")) {
  interp <- soilhealth_interpretation_table(cmp, delta = 0.5)
  interp[, c("label", "estimate", "lower", "upper", "delta", "reading")]
}
#>                      label  estimate     lower     upper delta
#> 1 Conventional - CoverCrop -1.908392 -1.993271 -1.823512   0.5
#> 2   Conventional - Organic -3.280825 -3.365705 -3.195945   0.5
#> 3      CoverCrop - Organic -1.372433 -1.457313 -1.287554   0.5
#>             reading
#> 1 below_minus_delta
#> 2 below_minus_delta
#> 3 below_minus_delta
```

What to look at: the sign follows the contrast order as written, so
Conventional - CoverCrop = -1.908 g kg-1 with interval \[-1.993,
-1.824\] means CoverCrop is higher by about 1.9 g kg-1 in these teaching
data. All three intervals lie entirely below -0.5, so every reading is
`below_minus_delta`: the differences exceed the declared 0.5 g kg-1
practical threshold in the negative direction of each written contrast.
The subtitle records the Tukey multiplicity adjustment carried by `cmp`;
intervals derived from the supplied standard errors are declared as
such.

What not to conclude: a `below_minus_delta` reading is not proof of
agronomic importance, because `delta` was declared for teaching and the
data are synthetic. It is also not, by itself, causal evidence: that
depends on the experimental design and on whether the fitted model
matches it. Do not read the ROPE band as a confidence interval, and do
not replace the estimate and interval with the one-word reading.

## Mixed block model

When the inferential target treats blocks as a random sample from a
broader population, the random structure can be represented explicitly.

``` r

if (requireNamespace("nlme", quietly = TRUE)) {
  mixed_2027 <- soilhealth_mixed(
    soc_2027,
    indicator = "soc",
    fixed = ~ treatment,
    random = ~ 1 | block,
    sample_unit = "plot"
  )
  soilhealth_anova(mixed_2027)
}
#>          term numDF denDF   F-value      p-value
#> 1 (Intercept)     1    10 20923.294 0.000000e+00
#> 2   treatment     2    10  3741.617 4.218847e-15
```

The package does not decide whether block should be fixed or random
solely from a test statistic. That decision follows the design and the
population to which inference is intended to generalise.

## Repeated measures

The full SOC series contains four observations from each persistent
plot.
[`soilhealth_model()`](https://wep69.github.io/agriSoilHealth/reference/soilhealth_inference.md)
intentionally rejects this structure because a simple linear model would
treat repeated plot measurements as independent.

``` r

soilhealth_model(
  raw[raw$indicator == "soc", ],
  indicator = "soc",
  fixed = ~ treatment * time + block,
  sample_unit = "plot"
)
#> Error:
#> ! Repeated observations of the analysis unit are present. Use soilhealth_repeated() or an explicitly justified mixed model rather than treating times as independent replicates.
```

The repeated-measures workflow declares subject, time, and residual
correlation explicitly.

``` r

if (requireNamespace("nlme", quietly = TRUE)) {
  repeated_ar1 <- soilhealth_repeated(
    raw,
    design = design,
    indicator = "soc",
    subject = "plot",
    time = "time",
    correlation = "ar1"
  )
  soilhealth_anova(repeated_ar1, type = "marginal")
}
#>             term numDF denDF     F-value      p-value
#> 1    (Intercept)     1    45 15637.81642 0.000000e+00
#> 2      treatment     2    15    94.32511 3.191889e-09
#> 3           time     3    45   155.98051 0.000000e+00
#> 4 treatment:time     6    45  1098.64273 0.000000e+00
```

AR(1) is not automatically better than compound symmetry. The selected
covariance structure should be justified from measurement spacing,
biological expectations, diagnostics, and model comparison rather than
from one p-value.

``` r

if (requireNamespace("nlme", quietly = TRUE)) {
  repeated_cs <- soilhealth_repeated(
    raw,
    design = design,
    indicator = "soc",
    subject = "plot",
    time = "time",
    correlation = "compound_symmetry"
  )
  c(AR1 = stats::AIC(repeated_ar1@fit), CS = stats::AIC(repeated_cs@fit))
}
#>       AR1        CS 
#> -89.91468 -41.18704
```

Information criteria can support covariance-structure comparison, but
the scientific plausibility of the structure remains part of the
decision.

## Split-plot experiments

Version 0.4.0 includes an explicit split-plot wrapper because assigning
whole-plot and subplot treatments creates two experimental error strata.

``` r

if (requireNamespace("nlme", quietly = TRUE)) {
  sp <- expand.grid(
    block = paste0("B", 1:5),
    whole_plot = 1:2,
    subplot = 1:3,
    KEEP.OUT.ATTRS = FALSE,
    stringsAsFactors = FALSE
  )
  sp$whole_trt <- ifelse(sp$whole_plot == 1, "Conventional", "Cover")
  sp$sub_trt <- paste0("N", sp$subplot)
  sp$indicator <- "soc"
  sp$unit <- "g kg-1"
  sp$value <- 11 + as.numeric(factor(sp$whole_trt)) +
    0.25 * as.numeric(factor(sp$sub_trt)) +
    as.numeric(factor(sp$block)) * 0.05 +
    0.03 * sin(seq_len(nrow(sp)) * 1.7)

  split_fit <- soilhealth_splitplot(
    sp,
    indicator = "soc",
    block = "block",
    whole_plot = "whole_plot",
    whole_treatment = "whole_trt",
    subplot = "subplot",
    subplot_treatment = "sub_trt"
  )
  soilhealth_anova(split_fit)
}
#>                term numDF denDF      F-value      p-value
#> 1       (Intercept)     1    16 1.386606e+05 0.000000e+00
#> 2         whole_trt     1     4 1.171450e+04 4.369753e-08
#> 3           sub_trt     2    16 9.667288e+02 0.000000e+00
#> 4 whole_trt:sub_trt     2    16 5.607630e-01 5.815943e-01
```

The function first verifies that each whole plot receives one whole-plot
treatment. It then fits the nested whole-plot random structure rather
than analysing all subplots as independent treatment replicates.

## Classical multivariate treatment response

Multiple indicators can be tested jointly when they are observed on the
same independent units and a classical fixed-effect MANOVA is
appropriate.

``` r

mv_2027 <- raw[raw$time == 2027 & raw$indicator %in% c("soc", "ph"), ]
mv_fit <- soilhealth_multivariate(
  mv_2027,
  indicators = c("soc", "ph"),
  id_col = "plot",
  fixed = ~ treatment + block
)
soilhealth_anova(mv_fit, test = "Pillai")
#>        term Df   Pillai  approx F num Df den Df       Pr(>F)
#> 1 treatment  2 1.818059 49.963002      4     20 3.916513e-10
#> 2     block  5 1.385696  4.511433     10     20 2.034808e-03
#> 3 Residuals 10       NA        NA     NA     NA           NA
```

MANOVA does not remove the need for indicator-level interpretation. It
also does not model repeated measurements, nested plots, or spatial
dependence. Those structures require the corresponding univariate or
later multivariate hierarchical workflows.

## Where inference belongs in the full soil-health workflow

A typical research workflow now has two linked but distinguishable
layers:

``` text
measurements -> context -> scoring -> MDS -> soil functions -> optional index
                                                          |
                                                          v
                                              experimental inference
```

Treatment inference can be applied to a scientifically defensible
individual indicator, a scored indicator, a soil-function score, or an
integrated index. The choice of response should follow the scientific
question. A convenient global index should not replace a more
interpretable function or indicator when the latter is the actual
experimental endpoint.
