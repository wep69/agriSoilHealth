# Static validation report for agriSoilHealth 1.0.0

> **Historical record (marked 2026-12-22).** This document describes the
> static validation of the 1.0.0 snapshot (999 checks, 122 exports, 11
> vignettes; R was unavailable in that build environment) as it stood
> then. Counts, versions and validation claims below are not the current
> state of the package (135 exports, 12 vignettes, development version
> in `DESCRIPTION`); see `RELEASE_STATUS.md` for the executed current
> numbers. Kept for provenance; excluded from the built tarball.

The consolidated 1.0.0 source snapshot was checked with
`tools/validate_static.py` after the 0.1.0 through 0.9.0 APIs were
merged into the stable release surface and after the 1.0.0
release-engineering gates were added.

``` text
STATIC VALIDATION PASSED
checks: 999 exports: 122 R files: 24 tests: 72 vignettes: 11
```

The test count above refers to `test-*.R` files. Five additional helper
R files are present under `tests/testthat/` and are also included in
delimiter and string-escape checks. The sealed tree is expected to
contain 190 files: 189 covered by the internal source manifest plus the
manifest itself.

## Coverage

The 999 static checks cover:

- `DESCRIPTION` version, R minimum, dependencies, maintainer metadata,
  and stable release declarations;
- exact stable API size, uniqueness of exports, definition of every
  export, and documentation aliases;
- at least three usage exemplars for every exported function across Rd
  documentation, vignettes, and tests;
- lexical delimiter balance for every R file in the source tree,
  including package code, tests, data generators, and release tools;
- suspicious R string escapes and unresolved internal `.sh_` helper
  calls;
- structural invariants of the foundation, longitudinal, spatial,
  biological, PLFA, and processed microbiome teaching datasets;
- exact SHA-256 identity of the seven frozen teaching CSV files;
- presence of the semantic dataset-regeneration gate and its documented
  numeric tolerance;
- retained public APIs and scientific guardrails from versions 0.1.0
  through 0.9.0;
- S7 class contracts and the consolidated 1.0.0 internal package
  version;
- pseudoreplication, repeated-measure, unit, depth, method, reference,
  scoring, MDS, index, uncertainty, monitoring, spatial, biological, and
  diagnostic guardrails;
- no implicit global soil-health index and no universal categorical
  threshold defaults;
- non-causal diagnostic attribution and explicit
  missingness/completeness handling;
- API stability, version, integration, and dataset-freeze release tests;
- 24 package R files, 72 test files, 11 progressive vignettes, and
  required 1.0.0 validation assets;
- absence of provisional markers and forbidden em dashes in checked
  R/Rd/Markdown/Rmd source files.

## Additional source review

The deterministic dataset generators in `data-raw/` were reconciled with
the frozen teaching datasets. The foundation generator had a
one-position indicator-phase offset in its deterministic perturbation
term; this was corrected before the 1.0.0 freeze. Exact distributed-file
identity remains controlled by SHA-256. Local R validation additionally
regenerates all seven datasets in an isolated temporary directory and
compares their scientific content with the frozen files, using exact
categorical comparison and a numeric tolerance of `1e-6`.

The complete tutorial was also corrected to use the actual
`soil_health_index` response column in the projected spatial teaching
dataset.

## Limitation

Static validation is not executable R validation. The present
construction environment does not provide `R` or `Rscript`, and external
repository installation is unavailable. Therefore this report does not
claim successful R parsing, package installation, `testthat`, vignette
execution, model fitting, spatial backends, report rendering,
`R CMD build`, or `R CMD check --as-cran`.

Those are mandatory release gates. `LOCAL_VALIDATION.md` defines the
complete Windows and Debian/Ubuntu procedure, including clean libraries,
deterministic data regeneration, numerical known-answer controls,
build/check on the exact tarball, clean reinstall of that tarball, and
final SHA-256 registration.
