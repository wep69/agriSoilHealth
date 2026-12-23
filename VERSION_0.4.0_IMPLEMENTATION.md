# agriSoilHealth 0.4.0 implementation specification

> **Historical record (marked 2026-12-22).** This document describes the
> construction of that version as it stood then. Counts, versions and
> validation claims below are not the current state of the package (135
> exports, 12 vignettes, development version in `DESCRIPTION`); see
> `RELEASE_STATUS.md` for the executed current numbers. Kept for
> provenance; excluded from the built tarball.

## Release objective

Version 0.4.0 adds experimental inference without changing the
scientific meaning of the data, scoring, MDS, soil-function, or index
layers implemented previously. The main rule is that inferential models
must operate on a declared experimental or observational unit and must
not convert subsamples, depth layers, or repeated measurements into
independent replication.

## New S7 class

### `SoilHealthModel`

Stores:

- the fitted model object;
- the exact analysis data used by the model;
- response name or response names;
- model engine;
- fixed formula;
- random-effects formula when applicable;
- residual correlation structure;
- inferential table;
- design and provenance metadata.

Supported engines in 0.4.0 are `lm`, `nlme`, `repeated`, `splitplot`,
and `manova`.

## New public API

### `soilhealth_model()`

Purpose: Gaussian fixed-effect model for a single indicator, indicator
score, soil-function score, or integrated index.

Key safeguards:

- requires a single response level;
- requires a single indicator or soil function when long data contain
  several;
- rejects duplicated analysis units;
- rejects repeated observations of one experimental unit when time is
  present;
- uses treatment and block from `SoilHealthDesign` when a fixed formula
  is not supplied.

### `soilhealth_mixed()`

Purpose: Gaussian mixed model through
[`nlme::lme()`](https://rdrr.io/pkg/nlme/man/lme.html).

Key safeguards:

- random structure is explicit;
- when random is omitted for cross-sectional data, a declared block may
  be used as a random intercept;
- repeated observations never receive a silent block-only default random
  structure;
- analysis-unit and unit-by-time duplication are checked;
- residual correlation is never added silently.

### `soilhealth_repeated()`

Purpose: longitudinal Gaussian model with subject random intercept and
explicit within-subject residual correlation.

Available correlation structures:

- AR(1);
- compound symmetry;
- conditional residual independence.

Time may enter the fixed model as a factor while a separate ordered
numeric time index is retained for AR(1).

### `soilhealth_splitplot()`

Purpose: split-plot analysis with whole plot nested in block.

Key safeguards:

- each whole plot must receive exactly one whole-plot treatment;
- subplot responses must be unique for the analysed outcome;
- the whole-plot random structure is stored in the model provenance.

### `soilhealth_anova()`

Purpose: engine-aware inferential table.

- fixed models: sequential ANOVA or marginal
  [`drop1()`](https://rdrr.io/r/stats/add1.html) F tests;
- `nlme` models: sequential or marginal tests supported by
  `anova.lme()`;
- MANOVA: Pillai, Wilks, Hotelling-Lawley, or Roy statistics.

No model is selected automatically from p-values.

### `soilhealth_compare()`

Purpose: estimated marginal means and optional pairwise comparisons
using `emmeans`.

Multiplicity adjustment is explicit and stored in the returned object.

### `soilhealth_contrast()`

Purpose: planned model-based contrasts, including named user-specified
contrast coefficients.

### `soilhealth_effect()`

Purpose: standardized contrasts based on estimated marginal means.

The residual scale and effective degrees of freedom used for
standardization are returned explicitly.

### `soilhealth_model_diagnostics()`

Purpose: descriptive residual and influence diagnostics.

The function does not create automatic pass/fail labels. For linear
models it returns residuals, standardized residuals, leverage, Cook
distance, RMSE, and related summaries. For `nlme` models it returns
normalized residual diagnostics without pretending that ordinary
linear-model leverage formulas apply.

### `soilhealth_multivariate()`

Purpose: classical fixed-effect MANOVA for multiple indicators measured
on the same analysis unit.

Scope limits:

- at least two indicators are required;
- duplicate unit-indicator combinations are rejected unless explicit
  aggregation is requested;
- this function does not represent repeated, nested, or spatial
  dependence;
- Pillai trace is the default multivariate statistic.

## New teaching dataset

`inst/extdata/soilhealth_longitudinal_demo.csv`

The dataset is deterministic and synthetic. It contains:

- 6 blocks;
- 3 management treatments;
- 18 persistent plots;
- 4 annual measurements;
- 72 sample occasions;
- 6 soil-health indicators;
- 432 long-format observations.

The data-generation specification is included in
`data-raw/soilhealth_longitudinal_demo.R`.

## Optional dependencies

- `nlme >= 3.1-170` for mixed, repeated, and split-plot models;
- `emmeans >= 2.0.4` for marginal means, contrasts, and standardized
  marginal-mean effects.

Both remain in `Suggests` so the core data, scoring, MDS, soil-function,
index, and fixed-effect functionality remains lightweight.

## Scientific boundaries

Version 0.4.0 does not yet provide:

- full bootstrap propagation from reference selection through the fitted
  treatment model;
- ranking uncertainty;
- minimum detectable temporal change;
- spatial covariance or geostatistics;
- generalized mixed models for non-Gaussian responses;
- Bayesian treatment models;
- automated model selection.

Those capabilities remain assigned to later milestones.
