# Release status

Updated 2026-12-22. This file is process documentation for the
repository; it is excluded from the built tarball by `.Rbuildignore`.
Nothing here claims a published release or a live website.

## Current source snapshot

- Package: `agriSoilHealth`
- Version in `DESCRIPTION`: `1.2.0`, dated 2026-12-22. This is the final
  release source, ready to publish and awaiting the publication gate;
  nothing has been pushed, tagged or released yet.
- Public API: 135 exports (122 frozen at 1.0.0, +6 interpretation
  functions in Phase 2, +7 Bayesian functions in Phase 3), 12 vignettes,
  25 help topics. Every export has a help alias and is listed explicitly
  in the pkgdown reference index.
- Teaching data: 7 deterministic CSV files in `inst/extdata/` with the
  SHA-256 manifest `inst/extdata/DATASET_MANIFEST_SHA256.txt`.
- Reference notes ship inside the tarball as `inst/REFERENCE_NOTES.md`;
  the root `REFERENCE_NOTES.md` is only a pointer. `inst/CITATION`
  ships; `CITATION.cff` is repository-only (excluded from the tarball).
- Cheatsheets under `cheatsheet/` are repository-only, excluded from the
  tarball, and have no pkgdown navbar entry until a site source exists.

## Executed validation (2026-12-22)

Numbers below are from executed runs, not targets:

- Final tarball `agriSoilHealth_1.2.0.tar.gz` (1,253,781 bytes, 216
  entries, SHA-256
  `0b40bbfda9b8af65b627b1749d4198502b8e7591aa76b3bbafcce085591afba6`),
  built from this source; the same hash was verified on the VM and on
  the Windows PC.
- Test suite on the Linux VM, from the final tarball: PASS 890 / FAIL 0
  / ERROR 0 / SKIP 14 / WARN 0 (78 files; the skips are the optional
  spatial/brms backends not installed there).
- Test suite on the Windows PC with all Suggests installed (brms 2.24.1,
  emmeans 2.0.5, nlme 3.1.173, sf 1.1.4, terra 1.9.62, gstat 2.1.7,
  spdep 1.4.3), installed from the final tarball into a separate
  library: PASS 957 / FAIL 0 / ERROR 0 / SKIP 0 / WARN 5 (78 files; all
  five are the same package variogram non-convergence warning (gstat “No
  convergence after 200 iterations”, captured with context and recorded
  in metadata) on synthetic scenarios; not failures).
- `R CMD check --as-cran --no-manual` on the VM on the exact final
  tarball (`_R_CHECK_FORCE_SUGGESTS_=false`): 0 ERROR, 1 WARNING
  (environmental locale `en_US.UTF-8` unavailable), 2 NOTEs (CRAN
  incoming: new submission, GitHub URL not publicly reachable (404) and
  two non-canonical CRAN URLs in vignette v00; pandoc outside PATH).
  Examples (including `--run-donttest`), tests and rebuild of all 12
  vignettes pass.
- README examples (6 code blocks) executed against the installed 1.2.0:
  OK. The README was generated programmatically against this source; its
  validation figures are the final numbers above.
- Interval calibration from executed simulation: studentized bootstrap
  roughly 92-96% coverage at nominal 95%; Bayesian HDI at alpha = 0.5
  covered the difference in 88.0/94.2/96.8% and the group mean in
  80.1/90.3/94.2% at n = 4/6/10 per group (Beta(2,5), 2000 replicates, B
  = 999); two-sided `pd > 0.95` has a calibrated nominal rate of 10%
  under the null (5% per tail). These are declared in the help pages,
  vignettes and NEWS; no 95% promise is made at small n.

## Dependency floors and their justification

Imports are only `S7 (>= 0.2.2)` plus base `graphics`/`stats`/`utils`.
Everything else is Suggests and the package must work without it:

- `brms`: Suggests only, never an Import (GPL \>= 2; this package is
  MIT). No version floor is declared because no API newer than the
  long-stable `brm()`/draws interface is required; the end-to-end
  validation above ran brms 2.24.1.
- `emmeans (>= 2.0.4)`, `nlme (>= 3.1-170)`, `sf (>= 1.1-2)`,
  `terra (>= 1.9-46)`, `gstat (>= 2.1-6)`, `spdep (>= 1.4-2)`: floors
  are the CRAN versions current when each backend was implemented and
  verified (see `inst/REFERENCE_NOTES.md`); they are minimums, not pins.
- `testthat (>= 3.0.0)`: required for edition 3.
- `knitr`, `rmarkdown`: vignette/report rendering only, no floor needed.

## Historical artifacts (do not read as current state)

- `SOURCE_MANIFEST_SHA256.txt` (192 entries) and
  `inst/reproducibility/SOURCE_MANIFEST.sha256` freeze the 1.0.0 source
  snapshot. They do not describe the current tree and must not be cited
  as its manifest; a new manifest is a release-time decision. Both are
  repository-only historical records, excluded from the built tarball by
  `.Rbuildignore`.
- `VERSION_*.md`, `STATIC_VALIDATION.md`, `ARCHITECTURE.md`,
  `PACKAGE_PLAN.md` and `IMPLEMENTATION_ROADMAP.md` are dated historical
  records of the 0.2.0-1.0.0 construction. `LOCAL_VALIDATION.md` is the
  1.0.0 validation protocol (historical counts: 122 exports, 11
  vignettes); its procedure remains usable, its expected-state numbers
  do not.
- Any TAR.GZ created before `R CMD build` on the final source is a
  deterministic source archive, not a validated R-package tarball.

## Remaining gates before any release

- The README gate is closed: the approved README is in the package,
  generated against 1.2.0 with figures in `man/figures/`.
- Publication is the remaining gate and is NOT authorised by this file:
  push, tag `v1.2.0`, GitHub release with the tarball above, CI decision
  and infographics are separate gates, in that order. The public GitHub
  URL returned 404 on 2026-12-22 (repository private or not yet created;
  indistinguishable without login).

## Publication attempt 2026-12-22

Push of 1.2.0 with infographics approved by Walter. Not published yet:
the GitHub connector is not connected in this environment
(`auth_status: not_connected`), so repository existence/visibility,
head, published version and Actions state could not be verified and no
push was made. Snapshot prepared in `publish-1.2.0/snapshot/` (232
files, without `.github/workflows/`); text batches and binary list
alongside. No tag/release, no CRAN, CI untouched.
