# agriSoilHealth release checklist

Updated 2026-12-22. Repository process document; excluded from the
tarball. A release is GO only when every mandatory item is checked for
the same immutable source state. Items marked with a date were executed
on the development snapshot of that date and must be reconfirmed on the
exact release tarball; they are not a release decision.

## Source and metadata

- [ ] `DESCRIPTION` version is the release version assigned by the
      coordinator (final: 1.2.0, 2026-12-22, awaiting publication gate).
- [ ] `DESCRIPTION` parses as one valid DCF record; description carries
      no version history.
- [ ] Authors, maintainer, ORCID, license, encoding, R dependency,
      imports, and suggests are correct; Suggests floors justified in
      `RELEASE_STATUS.md`; `brms` is Suggests only, never an Import.
- [ ] NAMESPACE has no duplicate exports (135 exports, 2026-12-22).
- [ ] Every exported symbol exists, has a help alias, and is listed in
      the pkgdown reference index (verified 2026-12-22: 135/135).
- [ ] NEWS has a user-language entry for the release with breaking
      changes declared.
- [ ] README refers to the current scope (approved README generated
      against 1.2.0, figures in man/figures/, 2026-12-22) and all twelve vignettes
      refer to the current scope.

## Data and scientific semantics

- [ ] All teaching datasets are explicitly identified as simulated or
      processed teaching data.
- [ ] `inst/extdata/DATASET_MANIFEST_SHA256.txt` matches the seven
      frozen data files.
- [ ] Experimental-unit, repeated-measure, compositing, depth, unit,
      method, and CRS guardrails remain active.
- [ ] No default universal soil-health classification threshold has
      been introduced.
- [ ] Diagnostic contribution remains labelled non-causal.
- [ ] No raw microbiome bioinformatics has entered the core package.
- [ ] Interval/posterior calibration statements match the executed
      numbers (studentized ~92-96% at nominal 95%; Bayesian difference
      88.0/94.2/96.8% and mean 80.1/90.3/94.2% at n = 4/6/10; two-sided
      pd nominal 10% under the null).

## Tests and numerical controls

- [ ] All R files and test files parse; Rd files parse and `checkRd`
      is clean (2026-12-22).
- [ ] Rd usage signatures match code formals (script-checked
      2026-12-22: 131 usage signatures, 0 mismatches).
- [ ] Complete API stability test passes; cross-layer integration test
      passes; dataset freeze test passes.
- [ ] Full `testthat` suite passes. Executed 2026-12-22: VM
      890 PASS / 0 FAIL / 14 SKIP / 0 WARN; Windows PC with all
      Suggests 957 / 0 / 0 / 5 (gstat variogram warnings).
- [ ] `tools/numerical_smoke.R` passes against the installed package.
- [ ] Random-state preservation tests pass.
- [ ] Optional backends are exercised when installed (spatial and brms
      exercised on the PC, 2026-12-22).

## Documentation

- [ ] All twelve vignettes render from a clean session; no vignette
      uses unavailable local paths.
- [ ] Examples use only simulated package data or clearly synthetic
      inline data; orphan functions in uncertainty/reporting/monitoring
      (and Bayesian) topics have runnable examples (2026-12-22).
- [ ] Help pages carry `\seealso` and `\references` (25/25 topics,
      2026-12-22); reference notes ship in `inst/REFERENCE_NOTES.md`;
      `inst/CITATION` present; `CITATION.cff` present in the repository.
- [ ] Positioning against SQIpro/SMAF-CASH/aqp is declared with dated
      sources (overview vignette and reference notes).
- [ ] pkgdown navbar has no orphan page (cheatsheets are
      repository-only until a site source exists); no URL claims a
      live site.
- [ ] Markdown/HTML reports render; DOCX/PDF render when Pandoc (and
      LaTeX) are available; static dashboard renders; CSV bundle and
      RDS export are inspected.

## Build and check

- [ ] `R CMD build` completes; tarball contents inspected: process
      `.md` files, `cheatsheet/`, `tools/`, `data-raw/`, `_pkgdown.yml`
      and `CITATION.cff` excluded; `inst/CITATION` and
      `inst/REFERENCE_NOTES.md` included.
- [ ] `R CMD check --as-cran` completes on the exact tarball. Executed
      2026-12-22 on the development snapshot: PC 0 ERROR / 0 WARNING /
      2 NOTEs; VM 0 ERROR / 1 WARNING (environmental locale) / 3 NOTEs.
      Must be rerun on the release tarball.
- [ ] Check summary has 0 ERROR, 0 WARNING, and all NOTEs are reviewed
      and documented (Rd line-width NOTE addressed 2026-12-22;
      reconfirm).
- [ ] Tarball installs into a clean library; numerical smoke tests pass
      against that clean installation.
- [ ] Tarball SHA-256 is recorded; the archived/submitted tarball
      checksum matches the validated tarball checksum. (The
      `SOURCE_MANIFEST_SHA256.txt` in the repository freezes the 1.0.0
      snapshot, 192 entries; it is not the current manifest.)

## Recommended cross-platform matrix

- [ ] Windows, current R release (executed 2026-12-22).
- [ ] Debian/Ubuntu Linux, current R release (VM, 2026-12-22).
- [ ] macOS, current R release when available.
- [ ] R 4.3.x minimum-compatibility environment.
- [ ] R-devel as an early compatibility signal.

## Final decision

- [ ] GO: all mandatory gates satisfied on the same immutable source.
- [ ] NO-GO: any ERROR/WARNING, failed numerical control, mismatched
      hash, failed vignette, or unexplained check NOTE remains
      unresolved; or the README gate is still open.

## Frozen dataset regeneration gate

`tools/verify_datasets.R` regenerates all seven deterministic teaching
CSV files from the scripts in `data-raw/` inside an isolated temporary
directory and compares their scientific content with the frozen copies
in `inst/extdata/`, using exact categorical comparisons and a documented
numeric tolerance of `1e-6`. Exact file identity remains the
responsibility of the SHA-256 dataset manifest. A mismatch is a
release-blocking event until the generator, frozen data, and manifest
are reconciled deliberately.
