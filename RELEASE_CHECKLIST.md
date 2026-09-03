# agriSoilHealth 1.0.0 release checklist

A release is GO only when every mandatory item is checked for the same immutable source state.

## Source and metadata

- [ ] `DESCRIPTION` version is 1.0.0.
- [ ] `DESCRIPTION` parses as one valid DCF record.
- [ ] Authors, maintainer, ORCID, license, encoding, R dependency, imports, and suggests are correct.
- [ ] NAMESPACE has no duplicate exports.
- [ ] Every exported symbol exists and is documented.
- [ ] NEWS has a 1.0.0 entry.
- [ ] README and all eleven vignettes refer to the stable 1.0.0 scope correctly.

## Data and scientific semantics

- [ ] All teaching datasets are explicitly identified as simulated or processed teaching data.
- [ ] `inst/extdata/DATASET_MANIFEST_SHA256.txt` matches the seven frozen data files.
- [ ] Experimental-unit, repeated-measure, compositing, depth, unit, method, and CRS guardrails remain active.
- [ ] No default universal soil-health classification threshold has been introduced.
- [ ] Diagnostic contribution remains labelled non-causal.
- [ ] No raw microbiome bioinformatics has entered the core package.

## Tests and numerical controls

- [ ] All R files parse.
- [ ] All test files parse.
- [ ] Static validator passes.
- [ ] Complete 1.0.0 API stability test passes.
- [ ] Cross-layer integration test passes.
- [ ] Dataset freeze test passes.
- [ ] Full `testthat` suite passes.
- [ ] `tools/numerical_smoke.R` passes against the installed package.
- [ ] Random-state preservation tests pass.
- [ ] Optional backends are exercised when installed.

## Documentation

- [ ] All eleven vignettes render from a clean session.
- [ ] No vignette uses unavailable local paths.
- [ ] Examples use only simulated package data or clearly synthetic inline data.
- [ ] Markdown report renders.
- [ ] Self-contained HTML report renders.
- [ ] DOCX report renders when Pandoc is available.
- [ ] PDF report renders when Pandoc and LaTeX are available.
- [ ] Static dashboard renders.
- [ ] CSV bundle and RDS export are inspected.

## Build and check

- [ ] Source manifest is frozen before build.
- [ ] `R CMD build` completes.
- [ ] Tarball name is `agriSoilHealth_1.0.0.tar.gz`.
- [ ] `R CMD check --as-cran agriSoilHealth_1.0.0.tar.gz` completes on the exact tarball.
- [ ] Check summary has 0 ERROR, 0 WARNING, and all NOTEs are reviewed and documented.
- [ ] Tarball installs into a clean library.
- [ ] Numerical smoke tests pass against that clean installation.
- [ ] Tarball SHA-256 is recorded.
- [ ] The archived/submitted tarball checksum matches the validated tarball checksum.

## Recommended cross-platform matrix

- [ ] Windows, current R release.
- [ ] Debian/Ubuntu Linux, current R release.
- [ ] macOS, current R release when available.
- [ ] R 4.3.x minimum-compatibility environment.
- [ ] R-devel as an early compatibility signal.

## Final decision

- [ ] GO: all mandatory gates satisfied.
- [ ] NO-GO: any ERROR/WARNING, failed numerical control, mismatched hash, failed vignette, or unexplained check NOTE remains unresolved.


## Frozen dataset regeneration gate

`tools/verify_datasets.R` regenerates all seven deterministic teaching CSV files from the scripts in `data-raw/` inside an isolated temporary directory and compares their scientific content with the frozen copies in `inst/extdata/`, using exact categorical comparisons and a documented numeric tolerance of `1e-6`. Exact file identity remains the responsibility of the SHA-256 dataset manifest. A mismatch is a release-blocking event until the generator, frozen data, and manifest are reconciled deliberately.
