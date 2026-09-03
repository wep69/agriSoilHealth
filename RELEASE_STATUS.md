# Release status

## Current source snapshot

- Package: `agriSoilHealth`
- Version: `1.0.0`
- Stage: stable-source consolidation complete; executable R validation
  still required locally
- Public API: 122 exports frozen by a dedicated stability test
- Source structure: 24 R files, 72 test files plus 5 test helpers, and
  11 progressive vignettes
- Frozen teaching data: 7 CSV files with exact SHA-256 manifest plus
  semantic regeneration gate
- Static consolidation: 999 checks pass before source-manifest freeze
- Final source tree target: 189 files covered by
  `SOURCE_MANIFEST_SHA256.txt`, plus the manifest itself
- Runtime validation in this build environment: unavailable because
  R/Rscript is not installed and external repository installation is
  blocked
- Required final gate: execute `LOCAL_VALIDATION.md` on the immutable
  source, build with `R CMD build`, run `R CMD check --as-cran` on that
  exact tarball, install the checked tarball into a clean library, rerun
  numerical smoke controls, and record its SHA-256

Any TAR.GZ created in the present environment before `R CMD build` is a
deterministic source archive, not the final validated R-package tarball.

## Stable 1.0.0 scientific release conditions

The release must preserve all scientific contracts developed in 0.1.0
through 0.9.0 and additionally demonstrate that:

- every historical exported API symbol remains available;
- the complete public API is frozen and regression tested;
- deterministic teaching datasets match their SHA-256 manifest;
- end-to-end scoring, function aggregation, optional synthesis, and
  diagnosis integrate correctly;
- all 11 vignettes render from clean sessions;
- no integrated index or universal categorical threshold is manufactured
  implicitly;
- diagnostic attribution remains explicitly non-causal;
- optional mixed, spatial, and reporting backends are exercised when
  available;
- numerical smoke controls pass against the installed artifact;
- the tarball checked with `R CMD check --as-cran` is byte-identical to
  the tarball archived or submitted.
