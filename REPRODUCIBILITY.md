# Reproducibility policy for agriSoilHealth

Updated 2026-12-22. Repository process document; excluded from the
tarball.

## Deterministic teaching data

Files in `inst/extdata/` are synthetic teaching data. Their SHA-256
hashes are frozen in `inst/extdata/DATASET_MANIFEST_SHA256.txt`. The
data must not be cited as experimental evidence.

## Randomness

Bootstrap, MDS stability, weight sensitivity, and other stochastic
workflows must receive an explicit seed in reproducible analyses.
Package functions that temporarily set a seed are required to preserve
the caller’s random-number state when documented to do so.

## Provenance

For an analysis intended for publication or audit, archive at minimum:

1.  raw source data or a persistent reference to them;
2.  data dictionary and laboratory-method metadata;
3.  sampling and experimental-design declaration;
4.  contextual reference definition;
5.  scoring rules and units;
6.  MDS method and tuning values when used;
7.  function mapping and index weights when used;
8.  model specification and contrast definitions;
9.  uncertainty settings and random seeds;
10. CRS and variogram/kriging settings for spatial analyses;
11. biological assay parameters such as incubation basis or extraction
    coefficients;
12. final typed R objects as RDS;
13. [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html) or
    [`sessioninfo::session_info()`](https://sessioninfo.r-lib.org/reference/session_info.html)
    output;
14. package version and SHA-256 of the validated release tarball.

## Artifact identity

`SOURCE_MANIFEST_SHA256.txt` (192 entries) froze the 1.0.0 source
snapshot; it does not describe the current development tree. The final
release tarball must receive its own SHA-256 checksum after
`R CMD build`; that checksum is the artifact identifier for validation
and archival purposes.

## Frozen dataset regeneration gate

`tools/verify_datasets.R` regenerates all seven deterministic teaching
CSV files from the scripts in `data-raw/` inside an isolated temporary
directory and compares their scientific content with the frozen copies
in `inst/extdata/`, using exact categorical comparisons and a documented
numeric tolerance of `1e-6`. Exact file identity remains the
responsibility of the SHA-256 dataset manifest. A mismatch is a
release-blocking event until the generator, frozen data, and manifest
are reconciled deliberately.
