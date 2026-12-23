# Numerical validation controls for agriSoilHealth

Updated 2026-12-22. Repository process document; excluded from the
tarball. A release must be checked against deterministic numerical
identities in addition to unit tests. The deterministic controls below
originate in the 1.0.0 consolidation and remain in force; the executed
calibration controls after them were added in the development cycle.

## Core conversion controls

| Operation | Expected result | Tolerance |
|----|---:|---:|
| `soilhealth_convert(1.3, "g cm-3", "Mg m-3", "bulk_density")` | 1.3 | 1e-12 |
| `soilhealth_convert(1.5, "%", "g kg-1", "mass_fraction")` | 15 | 1e-12 |
| `soilhealth_convert(10, "cmolc kg-1", "mmolc kg-1", "charge_per_mass")` | 100 | 1e-10 |

## Scoring controls

For linear scoring:

- `soilhealth_score_more(c(0, 5, 10), 0, 10)` must equal `c(0, 0.5, 1)`.
- `soilhealth_score_less(c(0, 5, 10), 0, 10)` must equal `c(1, 0.5, 0)`.
- `soilhealth_score_range(c(0, 2, 4, 6, 8), 0, 2, 6, 8)` must equal
  `c(0, 1, 1, 1, 0)`.

## Integrated-index controls

For two units with score matrix

    A: 0.2, 0.8
    B: 0.6, 1.0

and equal weights, the weighted-mean index must be `0.5` for A and `0.8`
for B within `1e-12`.

## Biological controls

For fumigation-extraction biomass, the function must obey

`biomass = (fumigated - nonfumigated) / k`.

The numerical smoke script checks a deterministic C example and verifies
that a negative fumigation flush is not silently converted to a positive
biomass estimate.

## Diversity controls

For equal abundances across four observed taxa, Shannon diversity must
equal `log(4)` and Pielou evenness must equal `1` within `1e-10`.

## Experimental-model control

A deterministic linear example with known coefficients is fitted using
the core fixed-effect path. Coefficients are compared with the
analytical values at `1e-10` tolerance.

## Monitoring control

Paired baseline/change helpers must preserve unit identity and produce
exact arithmetic differences for a deterministic two-time example.

## Reporting control

Markdown reporting must produce a non-empty UTF-8 file containing the
package/report title and the supplied diagnostic identifiers. HTML
rendering is additionally checked when the required renderer is
available.

## Spatial optional controls

When `sf`, `gstat`, `spdep`, and `terra` are installed, local validation
must additionally verify:

- CRS is retained;
- geographic CRS is rejected for metric distance workflows until
  projected;
- fitted variogram model has finite parameters or an explicitly reported
  singular state;
- kriging returns prediction, variance, and standard error;
- cross-validation returns finite diagnostics for valid deterministic
  examples;
- estimate, variance, and standard-error maps share the same geometry.

These spatial checks are structural and numerical checks of
implementation behavior. They are not a claim that one variogram model
is scientifically optimal for every dataset.

## Frozen dataset regeneration gate

`tools/verify_datasets.R` regenerates all seven deterministic teaching
CSV files from the scripts in `data-raw/` inside an isolated temporary
directory and compares their scientific content with the frozen copies
in `inst/extdata/`, using exact categorical comparisons and a documented
numeric tolerance of `1e-6`. Exact file identity remains the
responsibility of the SHA-256 dataset manifest. A mismatch is a
release-blocking event until the generator, frozen data, and manifest
are reconciled deliberately.

## Executed calibration controls (development cycle, 2026-12-22)

These are simulation results with known truth, declared in the help
pages, vignettes and NEWS. They are controls on honesty of labelling,
not promises:

- Studentized bootstrap interval: roughly 92-96% coverage at nominal 95%
  across Beta/Normal scenarios at 4-10 units per group; percentile
  intervals undercovered (about 80-90%).
- Bayesian HDI at alpha = 0.5 (2000 replicates, B = 999, Beta(2,5)):
  difference coverage 88.0/94.2/96.8% and group-mean coverage
  80.1/90.3/94.2% at n = 4/6/10 per group.
- Two-sided `pd > 0.95` under the null: calibrated nominal rate 10% (5%
  per tail); observed about 15.8-15.9% (n = 4), 8.8-10.3% (n = 6),
  5.8-6.3% (n = 10).
- Executed suites: VM PASS 886/FAIL 0/SKIP 14/WARN 0; Windows PC with
  all Suggests PASS 953/FAIL 0/SKIP 0/WARN 5 (gstat variogram
  non-convergence warnings on synthetic scenarios).
