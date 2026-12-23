# Design-Aware Experimental Inference for Soil Health Outcomes

Fits experimental models to individual soil health indicators, scored
indicators, soil-function scores, or integrated indices while preserving
the declared experimental unit. The layer separates fixed-effect, mixed,
longitudinal, split-plot, and classical multivariate workflows rather
than silently treating them as interchangeable analyses.

## Usage

``` r
soilhealth_model(x, design = NULL, response = NULL, indicator = NULL,
  function_name = NULL, fixed = NULL, sample_unit = NULL,
  interaction_time = TRUE, include_block = TRUE, include_site = FALSE,
  require_ok = TRUE, na_action = stats::na.exclude, ...)

soilhealth_mixed(x, design = NULL, response = NULL, indicator = NULL,
  function_name = NULL, fixed = NULL, random = NULL, sample_unit = NULL,
  method = c("REML", "ML"), correlation = NULL, weights = NULL,
  require_ok = TRUE, ...)

soilhealth_repeated(x, design = NULL, response = NULL, indicator = NULL,
  function_name = NULL, fixed = NULL, subject = NULL, time = NULL,
  correlation = c("ar1", "compound_symmetry", "independent"),
  method = c("REML", "ML"), time_as_factor = TRUE, require_ok = TRUE, ...)

soilhealth_splitplot(x, response = NULL, indicator = NULL,
  function_name = NULL, block, whole_plot, whole_treatment, subplot,
  subplot_treatment, fixed = NULL, method = c("REML", "ML"),
  require_ok = TRUE, ...)

soilhealth_anova(model, type = c("sequential", "marginal"),
  test = c("Pillai", "Wilks", "Hotelling-Lawley", "Roy"))

soilhealth_compare(model, specs, by = NULL, pairwise = TRUE,
  adjust = "tukey", data = NULL, ...)

soilhealth_contrast(model, specs, method, by = NULL, adjust = "none",
  data = NULL, ...)

soilhealth_effect(model, specs, method = "pairwise", sigma = NULL,
  edf = NULL, by = NULL, data = NULL, ...)

soilhealth_model_diagnostics(model)

soilhealth_multivariate(x, indicators = NULL, value_col = NULL,
  id_col = "sample_id", fixed, duplicate = c("error", "mean", "median"),
  require_ok = TRUE, ...)
```

## Arguments

- x:

  Soil health measurements, scores, function scores, integrated indices,
  or a compatible data frame.

- design:

  Optional `SoilHealthDesign` object.

- response:

  Numeric response column. Defaults according to the input class.

- indicator:

  Optional single indicator to analyse.

- function_name:

  Optional single soil function to analyse.

- fixed:

  One-sided or two-sided fixed-effect formula.

- sample_unit:

  Column identifying the independent analysis unit.

- interaction_time:

  Include treatment-by-time interaction in an automatically constructed
  fixed formula.

- include_block:

  Include declared block as a fixed effect in an automatic linear model.

- include_site:

  Include declared site as a fixed effect in an automatic linear model.

- require_ok:

  For scored input, retain only rows with successful scores.

- na_action:

  Missing-value action for
  [`stats::lm()`](https://rdrr.io/r/stats/lm.html).

- random:

  Random-effects formula accepted by
  [`nlme::lme()`](https://rdrr.io/pkg/nlme/man/lme.html).

- method:

  Model-estimation method or contrast method, according to the function.

- correlation:

  Within-unit correlation specification.

- weights:

  Optional `nlme` variance-function object.

- subject:

  Repeatedly measured experimental-unit column.

- time:

  Measurement-occasion column.

- time_as_factor:

  Treat time as a categorical fixed effect.

- block:

  Split-plot block column.

- whole_plot:

  Whole-plot identifier nested within block.

- whole_treatment:

  Whole-plot treatment factor.

- subplot:

  Subplot identifier.

- subplot_treatment:

  Subplot treatment factor.

- model:

  A `SoilHealthModel` object.

- type:

  Sequential or marginal term tests.

- test:

  Multivariate test statistic for MANOVA.

- specs:

  Factors or formula defining estimated marginal means.

- by:

  Optional conditioning factors.

- pairwise:

  Return pairwise comparisons in addition to estimated marginal means.

- adjust:

  Multiplicity adjustment passed to `emmeans`.

- data:

  Data used to reconstruct the emmeans reference grid in
  `soilhealth_compare()`, `soilhealth_contrast()`, and
  `soilhealth_effect()`. Defaults to the analysis data stored in the
  model object, which repeated-measures (nlme) fits require. Outputs
  carry an `interaction_note` when a model interaction term is
  significant, because marginal means average over the interacting
  factor. For a single `specs` factor, means carry `n_units` and
  pairwise contrasts/effects carry `n_units_a`/`n_units_b`: distinct
  experimental units per level in the analysis data (the
  repeated-measures subject when declared); rows are never counted as
  units.

- sigma:

  Residual scale used to standardize effects.

- edf:

  Effective residual degrees of freedom used in standardized effects.

- indicators:

  Indicators included in classical MANOVA.

- value_col:

  Numeric long-format response used to construct the MANOVA matrix.

- id_col:

  Identifier defining one multivariate observation.

- duplicate:

  Handling of duplicate identifier-indicator combinations before MANOVA.

- ...:

  Additional engine-specific arguments.

## Value

Model-fitting functions return a `SoilHealthModel`. Inferential
summaries return data frames or, for `soilhealth_compare()` and
diagnostics, named lists containing the requested estimates and audit
information.

## Details

`soilhealth_model()` rejects repeated observations of the declared
analysis unit. Longitudinal data should normally use
`soilhealth_repeated()`, which represents subject-level dependence
explicitly. For repeated data, `soilhealth_mixed()` also requires an
explicit random structure and will not fall back silently to a
block-only random intercept. `soilhealth_splitplot()` checks whole-plot
treatment consistency before fitting the nested random structure.

`soilhealth_compare()`, `soilhealth_contrast()`, and
`soilhealth_effect()` require the optional emmeans package. Mixed,
repeated, and split-plot models require the optional nlme package. The
package does not select models based only on p-values and does not
automatically label model assumptions as passed or failed.

## References

Framework and method sources (SMAF, Cornell CASH, composite-indicator
uncertainty analysis, and the positioning comparison with SQIpro and
aqp) are documented with URLs in the shipped reference notes.

Method notes and the full reference list ship with the package in
`inst/REFERENCE_NOTES.md`
(`system.file("REFERENCE_NOTES.md", package = "agriSoilHealth")`).

## See also

[soilhealth_design](https://wep69.github.io/agriSoilHealth/reference/soilhealth_design.md),
[soilhealth_uncertainty](https://wep69.github.io/agriSoilHealth/reference/soilhealth_uncertainty.md),
[soilhealth_interpretation](https://wep69.github.io/agriSoilHealth/reference/soilhealth_interpretation.md)

## Examples

``` r
d <- data.frame(plot = paste0("P", 1:12), block = rep(LETTERS[1:4], each = 3),
  treatment = rep(c("Control", "Cover", "Organic"), 4),
  indicator = "soc", value = c(12.1, 14.0, 15.2, 11.8, 13.7, 15.4,
  12.5, 14.2, 15.8, 12.0, 13.9, 15.5), unit = "g kg-1")
design <- soilhealth_design(d, treatment = "treatment", block = "block",
  plot = "plot", sample_unit = "plot")
m <- soilhealth_model(d, design = design, indicator = "soc")
soilhealth_anova(m)
#>        term Df     Sum Sq     Mean Sq    F value       Pr(>F)
#> 1 treatment  2 22.8516667 11.42583333 632.815385 1.050439e-07
#> 2     block  3  0.4691667  0.15638889   8.661538 1.338312e-02
#> 3 Residuals  6  0.1083333  0.01805556         NA           NA
soilhealth_model_diagnostics(m)
#> $metrics
#>    n residual_mean residual_sd       rmse max_abs_standardized_residual
#> 1 12  6.944541e-18  0.09923953 0.09501462                      2.104939
#>   max_leverage max_cooks_distance
#> 1          0.5          0.7384615
#> 
#> $observations
#>      fitted      residual standardized_residual leverage cooks_distance
#> 1  12.02500  7.500000e-02             0.7893522      0.5   1.038462e-01
#> 2  13.87500  1.250000e-01             1.3155870      0.5   2.884615e-01
#> 3  15.40000 -2.000000e-01            -2.1049392      0.5   7.384615e-01
#> 4  11.89167 -9.166667e-02            -0.9647638      0.5   1.551282e-01
#> 5  13.74167 -4.166667e-02            -0.4385290      0.5   3.205128e-02
#> 6  15.26667  1.333333e-01             1.4032928      0.5   3.282051e-01
#> 7  12.42500  7.500000e-02             0.7893522      0.5   1.038462e-01
#> 8  14.27500 -7.500000e-02            -0.7893522      0.5   1.038462e-01
#> 9  15.80000  1.474581e-15             0.0000000      0.5   4.014258e-29
#> 10 12.05833 -5.833333e-02            -0.6139406      0.5   6.282051e-02
#> 11 13.90833 -8.333333e-03            -0.0877058      0.5   1.282051e-03
#> 12 15.43333  6.666667e-02             0.7016464      0.5   8.205128e-02
#> 
#> $notes
#> [1] "No automatic assumption decision is made from these summaries."                                           
#> [2] "Inspect residual patterns together with the experimental design and the scientific scale of the response."
#> 

m2 <- soilhealth_model(d, response = "value", indicator = "soc",
  fixed = ~ treatment + block, sample_unit = "plot")
soilhealth_anova(m2, type = "marginal")
#>        term Df  Sum of Sq        RSS       AIC    F value       Pr(>F)
#> 1    <none> NA         NA  0.1083333 -44.48939         NA           NA
#> 2 treatment  2 22.8516667 22.9600000  15.78616 632.815385 1.050439e-07
#> 3     block  3  0.4691667  0.5775000 -30.40744   8.661538 1.338312e-02

if (requireNamespace("emmeans", quietly = TRUE)) {
  soilhealth_compare(m, specs = "treatment")
  soilhealth_contrast(m, specs = "treatment", method = "trt.vs.ctrl")
  soilhealth_effect(m, specs = "treatment")
}
#>  contrast          effect.size       SE df  lower.CL  upper.CL
#>  Control - Cover     -13.76786 4.036849  6 -23.64567 -3.890041
#>  Control - Organic   -25.11703 7.285061  6 -42.94294 -7.291131
#>  Cover - Organic     -11.34918 3.351664  6 -19.55041 -3.147951
#>  sigma_standardization edf_standardization interaction_note n_units_a n_units_b
#>               0.134371                   6 NA                       4         4
#>               0.134371                   6 NA                       4         4
#>               0.134371                   6 NA                       4         4
#> 
#> Results are averaged over the levels of: block 
#> sigma used for effect sizes: 0.1344 
#> Confidence level used: 0.95 

if (requireNamespace("nlme", quietly = TRUE)) {
  long <- expand.grid(plot = paste0("P", 1:12), time = 1:3)
  long$block <- rep(rep(LETTERS[1:4], each = 3), 3)
  long$treatment <- rep(rep(c("Control", "Cover", "Organic"), 4), 3)
  long$indicator <- "soc"
  long$unit <- "g kg-1"
  long$value <- 12 + as.numeric(factor(long$treatment)) + 0.4 * long$time +
    rep(seq(-0.3, 0.3, length.out = 12), 3) +
    0.04 * sin(seq_len(nrow(long)) * 1.3)
  dl <- soilhealth_design(long, treatment = "treatment", block = "block",
    plot = "plot", time = "time", sample_unit = "plot")
  soilhealth_repeated(long, design = dl, indicator = "soc",
    subject = "plot", time = "time")

  sp <- expand.grid(block = LETTERS[1:4], whole_plot = 1:2, subplot = 1:3)
  sp$whole_trt <- ifelse(sp$whole_plot == 1, "A", "B")
  sp$sub_trt <- c("S1", "S2", "S3")[sp$subplot]
  sp$indicator <- "soc"; sp$unit <- "g kg-1"
  sp$value <- 10 + as.numeric(factor(sp$whole_trt)) +
    0.4 * as.numeric(factor(sp$sub_trt)) + rep(c(-0.2, 0.2, -0.1, 0.1), each = 6) +
    0.03 * sin(seq_len(nrow(sp)) * 1.7)
  soilhealth_splitplot(sp, indicator = "soc", block = "block",
    whole_plot = "whole_plot", whole_treatment = "whole_trt",
    subplot = "subplot", subplot_treatment = "sub_trt")
}
#> <agriSoilHealth::SoilHealthModel>
#>  @ fit          :List of 18
#>  .. $ modelStruct :List of 1
#>  ..  ..$ reStruct:List of 2
#>  ..  .. ..$ whole_plot:'pdLogChol' with matrix num [1, 1] 3.38e-10
#>  ..  .. .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. .. ..$ : chr "(Intercept)"
#>  ..  .. .. .. ..$ : chr "(Intercept)"
#>  ..  .. ..$ block     :'pdLogChol' with matrix num [1, 1] 0.349
#>  ..  .. .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. .. ..$ : chr "(Intercept)"
#>  ..  .. .. .. ..$ : chr "(Intercept)"
#>  ..  .. ..- attr(*, "settings")= int [1:5] 1 1 0 4 4
#>  ..  .. ..- attr(*, "class")= chr "reStruct"
#>  ..  .. ..- attr(*, "plen")= Named int [1:2] 1 1
#>  ..  .. .. ..- attr(*, "names")= chr [1:2] "whole_plot" "block"
#>  ..  ..- attr(*, "settings")= num [1:5] 1 0 1 4 4
#>  ..  ..- attr(*, "class")= chr [1:3] "lmeStructInt" "lmeStruct" "modelStruct"
#>  ..  ..- attr(*, "pmap")= logi [1:2, 1] TRUE TRUE
#>  ..  .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. ..$ : NULL
#>  ..  .. .. ..$ : chr "reStruct"
#>  ..  ..- attr(*, "fixedSigma")= logi FALSE
#>  .. $ dims        :List of 5
#>  ..  ..$ N    : int 24
#>  ..  ..$ Q    : int 2
#>  ..  ..$ qvec : Named num [1:4] 1 1 0 0
#>  ..  .. ..- attr(*, "names")= chr [1:4] "whole_plot" "block" "" ""
#>  ..  ..$ ngrps: Named int [1:4] 8 4 1 1
#>  ..  .. ..- attr(*, "names")= chr [1:4] "whole_plot" "block" "X" "y"
#>  ..  ..$ ncol : Named num [1:4] 1 1 6 1
#>  ..  .. ..- attr(*, "names")= chr [1:4] "whole_plot" "block" "" ""
#>  .. $ contrasts   :List of 2
#>  ..  ..$ whole_trt: num [1:2, 1] 0 1
#>  ..  .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. ..$ : chr [1:2] "A" "B"
#>  ..  .. .. ..$ : chr "B"
#>  ..  ..$ sub_trt  : num [1:3, 1:2] 0 1 0 0 0 1
#>  ..  .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. ..$ : chr [1:3] "S1" "S2" "S3"
#>  ..  .. .. ..$ : chr [1:2] "S2" "S3"
#>  .. $ coefficients:List of 2
#>  ..  ..$ fixed : Named num [1:6] 11.202 1.2 0.8 0.998 -0.501 ...
#>  ..  .. ..- attr(*, "names")= chr [1:6] "(Intercept)" "whole_trtB" "sub_trtS2" "sub_trtS3" ...
#>  ..  ..$ random:List of 2
#>  ..  .. ..$ block     : num [1:4, 1] -0.0326 -0.0478 0.0345 0.0459
#>  ..  .. .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. .. ..$ : chr [1:4] "A" "B" "C" "D"
#>  ..  .. .. .. ..$ : chr "(Intercept)"
#>  ..  .. ..$ whole_plot: num [1:8, 1] 5.95e-12 -3.75e-11 -6.49e-12 -3.98e-11 -5.72e-12 ...
#>  ..  .. .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. .. ..$ : chr [1:8] "A/1" "A/2" "B/1" "B/2" ...
#>  ..  .. .. .. ..$ : chr "(Intercept)"
#>  .. $ varFix      : num [1:6, 1:6] 0.00317 -0.00235 -0.00235 -0.00235 0.00235 ...
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:6] "(Intercept)" "whole_trtB" "sub_trtS2" "sub_trtS3" ...
#>  ..  .. ..$ : chr [1:6] "(Intercept)" "whole_trtB" "sub_trtS2" "sub_trtS3" ...
#>  .. $ sigma       : num 0.0969
#>  .. $ apVar       : num [1:3, 1:3] 1.00e+05 1.69 1.95e-01 1.69 3.72e-01 ...
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:3] "reStruct.whole_plot" "reStruct.block" "lSigma"
#>  ..  .. ..$ : chr [1:3] "reStruct.whole_plot" "reStruct.block" "lSigma"
#>  ..  ..- attr(*, "Pars")= Named num [1:3] -13.24 -2.86 -2.33
#>  ..  .. ..- attr(*, "names")= chr [1:3] "reStruct.whole_plot" "reStruct.block" "lSigma"
#>  ..  ..- attr(*, "natural")= logi TRUE
#>  .. $ logLik      : num 10.6
#>  .. $ numIter     : NULL
#>  .. $ groups      :'data.frame': 24 obs. of  2 variables:
#>  ..  ..$ block     : Factor w/ 4 levels "A","B","C","D": 1 2 3 4 1 2 3 4 1 2 ...
#>  ..  ..$ whole_plot: Factor w/ 8 levels "A/1","A/2","B/1",..: 1 3 5 7 2 4 6 8 1 3 ...
#>  .. $ call        : language lme.formula(fixed = fm, data = d, random = random, method = method, na.action = stats::na.exclude)
#>  .. $ terms       :Classes 'terms', 'formula'  language value ~ whole_trt * sub_trt
#>  ..  .. ..- attr(*, "variables")= language list(value, whole_trt, sub_trt)
#>  ..  .. ..- attr(*, "factors")= int [1:3, 1:3] 0 1 0 0 0 1 0 1 1
#>  ..  .. .. ..- attr(*, "dimnames")=List of 2
#>  ..  .. .. .. ..$ : chr [1:3] "value" "whole_trt" "sub_trt"
#>  ..  .. .. .. ..$ : chr [1:3] "whole_trt" "sub_trt" "whole_trt:sub_trt"
#>  ..  .. ..- attr(*, "term.labels")= chr [1:3] "whole_trt" "sub_trt" "whole_trt:sub_trt"
#>  ..  .. ..- attr(*, "order")= int [1:3] 1 1 2
#>  ..  .. ..- attr(*, "intercept")= int 1
#>  ..  .. ..- attr(*, "response")= int 1
#>  ..  .. ..- attr(*, ".Environment")=<environment: 0x560cb419c320> 
#>  ..  .. ..- attr(*, "predvars")= language list(value, whole_trt, sub_trt)
#>  ..  .. ..- attr(*, "dataClasses")= Named chr [1:3] "numeric" "factor" "factor"
#>  ..  .. .. ..- attr(*, "names")= chr [1:3] "value" "whole_trt" "sub_trt"
#>  .. $ method      : chr "REML"
#>  .. $ fitted      : num [1:24, 1:3] 11.2 11.2 11.2 11.2 12.4 ...
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:24] "1" "2" "3" "4" ...
#>  ..  .. ..$ : chr [1:3] "fixed" "block" "whole_plot"
#>  .. $ residuals   : num [1:24, 1:3] 0.02747 -0.00995 -0.03006 0.01254 -0.17859 ...
#>  ..  ..- attr(*, "dimnames")=List of 2
#>  ..  .. ..$ : chr [1:24] "1" "2" "3" "4" ...
#>  ..  .. ..$ : chr [1:3] "fixed" "block" "whole_plot"
#>  ..  ..- attr(*, "std")= num [1:24] 0.0969 0.0969 0.0969 0.0969 0.0969 ...
#>  .. $ fixDF       :List of 2
#>  ..  ..$ X    : Named num [1:6] 12 3 12 12 12 12
#>  ..  .. ..- attr(*, "names")= chr [1:6] "(Intercept)" "whole_trtB" "sub_trtS2" "sub_trtS3" ...
#>  ..  ..$ terms: Named num [1:4] 12 3 12 12
#>  ..  .. ..- attr(*, "names")= chr [1:4] "(Intercept)" "whole_trt" "sub_trt" "whole_trt:sub_trt"
#>  ..  ..- attr(*, "assign")=List of 4
#>  ..  .. ..$ (Intercept)      : int 1
#>  ..  .. ..$ whole_trt        : int 2
#>  ..  .. ..$ sub_trt          : int [1:2] 3 4
#>  ..  .. ..$ whole_trt:sub_trt: int [1:2] 5 6
#>  ..  ..- attr(*, "varFixFact")= num [1:6, 1:6] -0.0348 -0.0198 -0.014 -0.0242 -0.014 ...
#>  .. $ na.action   : NULL
#>  .. $ data        :'data.frame': 24 obs. of  8 variables:
#>  ..  ..$ block     : Factor w/ 4 levels "A","B","C","D": 1 2 3 4 1 2 3 4 1 2 ...
#>  ..  ..$ whole_plot: int [1:24] 1 1 1 1 2 2 2 2 1 1 ...
#>  ..  ..$ subplot   : int [1:24] 1 1 1 1 1 1 1 1 2 2 ...
#>  ..  ..$ whole_trt : Factor w/ 2 levels "A","B": 1 1 1 1 2 2 2 2 1 1 ...
#>  ..  ..$ sub_trt   : Factor w/ 3 levels "S1","S2","S3": 1 1 1 1 1 1 1 1 2 2 ...
#>  ..  ..$ indicator : chr [1:24] "soc" "soc" "soc" "soc" ...
#>  ..  ..$ unit      : chr [1:24] "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  ..  ..$ value     : num [1:24] 11.2 11.2 11.2 11.2 12.2 ...
#>  ..  ..- attr(*, "out.attrs")=List of 2
#>  ..  .. ..$ dim     : Named int [1:3] 4 2 3
#>  ..  .. .. ..- attr(*, "names")= chr [1:3] "block" "whole_plot" "subplot"
#>  ..  .. ..$ dimnames:List of 3
#>  ..  .. .. ..$ block     : chr [1:4] "block=A" "block=B" "block=C" "block=D"
#>  ..  .. .. ..$ whole_plot: chr [1:2] "whole_plot=1" "whole_plot=2"
#>  ..  .. .. ..$ subplot   : chr [1:3] "subplot=1" "subplot=2" "subplot=3"
#>  .. - attr(*, "class")= chr "lme"
#>  @ analysis_data: 'data.frame':  24 obs. of  8 variables:
#>  .. $ block     : Factor w/ 4 levels "A","B","C","D": 1 2 3 4 1 2 3 4 1 2 ...
#>  .. $ whole_plot: int  1 1 1 1 2 2 2 2 1 1 ...
#>  .. $ subplot   : int  1 1 1 1 1 1 1 1 2 2 ...
#>  .. $ whole_trt : Factor w/ 2 levels "A","B": 1 1 1 1 2 2 2 2 1 1 ...
#>  .. $ sub_trt   : Factor w/ 3 levels "S1","S2","S3": 1 1 1 1 1 1 1 1 2 2 ...
#>  .. $ indicator : chr  "soc" "soc" "soc" "soc" ...
#>  .. $ unit      : chr  "g kg-1" "g kg-1" "g kg-1" "g kg-1" ...
#>  .. $ value     : num  11.2 11.2 11.2 11.2 12.2 ...
#>  .. - attr(*, "out.attrs")=List of 2
#>  ..  ..$ dim     : Named int [1:3] 4 2 3
#>  ..  .. ..- attr(*, "names")= chr [1:3] "block" "whole_plot" "subplot"
#>  ..  ..$ dimnames:List of 3
#>  ..  .. ..$ block     : chr [1:4] "block=A" "block=B" "block=C" "block=D"
#>  ..  .. ..$ whole_plot: chr [1:2] "whole_plot=1" "whole_plot=2"
#>  ..  .. ..$ subplot   : chr [1:3] "subplot=1" "subplot=2" "subplot=3"
#>  @ response     : chr "value"
#>  @ engine       : chr "splitplot"
#>  @ formula      : chr "value ~ whole_trt * sub_trt"
#>  @ random       : chr "~1 | block/whole_plot"
#>  @ correlation  : chr "nested_whole_plot"
#>  @ anova        : 'data.frame':  4 obs. of  5 variables:
#>  .. $ term   : chr  "(Intercept)" "whole_trt" "sub_trt" "whole_trt:sub_trt"
#>  .. $ numDF  : int  1 1 2 2
#>  .. $ denDF  : num  12 3 12 12
#>  .. $ F-value: num  124971.4 637.7 192.5 14.9
#>  .. $ p-value: num  0.00 1.36e-04 7.64e-10 5.53e-04
#>  @ metadata     : List of 12
#>  .. $ package_version   : chr "1.2.0"
#>  .. $ created           : chr "2026-12-23 03:01:54 UTC"
#>  .. $ source            : chr "splitplot_model"
#>  .. $ provenance_version: int 1
#>  .. $ design            : list()
#>  .. $ input_kind        : chr "data"
#>  .. $ block             : chr "block"
#>  .. $ whole_plot        : chr "whole_plot"
#>  .. $ whole_treatment   : chr "whole_trt"
#>  .. $ subplot           : chr "subplot"
#>  .. $ subplot_treatment : chr "sub_trt"
#>  .. $ method            : chr "REML"

mv <- data.frame(sample_id = rep(paste0("S", 1:12), each = 2),
  indicator = rep(c("soc", "aggregate_stability"), 12),
  value = c(rbind(seq(10, 15, length.out = 12) + 0.05 * sin(seq_len(12) * 1.1),
    seq(35, 60, length.out = 12) + 0.17 * cos(seq_len(12) * 0.8))),
  treatment = rep(rep(c("Control", "Cover", "Organic"), 4), each = 2),
  block = rep(rep(LETTERS[1:4], each = 3), each = 2))
mm <- soilhealth_multivariate(mv, id_col = "sample_id", fixed = ~ treatment + block)
soilhealth_anova(mm, test = "Pillai")
#>        term Df   Pillai approx F num Df den Df     Pr(>F)
#> 1 treatment  2 1.001414 3.008493      4     12 0.06203748
#> 2     block  3 1.167026 2.802073      6     12 0.06081104
#> 3 Residuals  6       NA       NA     NA     NA         NA
soilhealth_anova(mm, test = "Wilks")
#>        term Df        Wilks  approx F num Df den Df       Pr(>F)
#> 1 treatment  2 1.333802e-03  65.95328      4     10 3.779699e-07
#> 2     block  3 6.470684e-05 205.52566      6     10 6.978357e-10
#> 3 Residuals  6           NA        NA     NA     NA           NA
soilhealth_anova(mm, test = "Roy")
#>        term Df        Roy  approx F num Df den Df       Pr(>F)
#> 1 treatment  2   746.6737  2240.021      2      6 2.392565e-09
#> 2     block  3 12870.8373 25741.675      3      6 1.025684e-12
#> 3 Residuals  6         NA        NA     NA     NA           NA
```
