# agriSoilHealth 1.0.0 API stability policy

## Stable public surface

Version 1.0.0 marks the first stable API. The complete set of exported
classes and functions is frozen by
`tests/testthat/test-api-stability-100.R` and the package `NAMESPACE`.

### Compatibility rule

A public symbol must not be removed or renamed in a maintenance release.
A future breaking change requires a documented deprecation period, an
entry in `NEWS.md`, migration guidance, and a major-version decision
when appropriate.

### Object compatibility

The public S7 classes are part of the stable interface. Their scientific
meaning is stable, but internal metadata may gain new named elements in
backward-compatible releases. Downstream code should access documented
properties and must not depend on undocumented list ordering inside
metadata.

### Reproducibility rule

All analytical objects record package provenance. Analyses used in
publications should save the final typed object as RDS together with
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html), the package
tarball checksum, the scoring/reference definitions, and random seeds
when stochastic methods are used.
