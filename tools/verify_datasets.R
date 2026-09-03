#!/usr/bin/env Rscript

# Regenerate every deterministic teaching dataset in an isolated directory and
# compare the regenerated scientific content with the frozen release files.
# Exact byte identity of the distributed files is checked separately by
# DATASET_MANIFEST_SHA256.txt. This regeneration check intentionally tolerates
# harmless CSV formatting and floating-point serialization differences.

args <- commandArgs(trailingOnly = TRUE)
root <- if (length(args)) normalizePath(args[[1L]], mustWork = TRUE) else normalizePath(".", mustWork = TRUE)

tolerance <- 1e-6
required_scripts <- c(
  "make_demo.R",
  "soilhealth_longitudinal_demo.R",
  "soilhealth_spatial_demo.R",
  "soilhealth_biology_demo.R"
)
expected_csv <- c(
  "soilhealth_demo.csv",
  "soilhealth_longitudinal_demo.csv",
  "soilhealth_spatial_demo.csv",
  "soilhealth_biology_demo.csv",
  "soilhealth_plfa_demo.csv",
  "soilhealth_plfa_marker_map.csv",
  "soilhealth_microbiome_demo.csv"
)

scripts <- file.path(root, "data-raw", required_scripts)
missing_scripts <- required_scripts[!file.exists(scripts)]
if (length(missing_scripts)) {
  stop("Missing data-generation scripts: ", paste(missing_scripts, collapse = ", "), call. = FALSE)
}

frozen_dir <- file.path(root, "inst", "extdata")
frozen <- file.path(frozen_dir, expected_csv)
missing_frozen <- expected_csv[!file.exists(frozen)]
if (length(missing_frozen)) {
  stop("Missing frozen teaching datasets: ", paste(missing_frozen, collapse = ", "), call. = FALSE)
}

tmp <- tempfile("agriSoilHealth-datasets-")
dir.create(file.path(tmp, "inst", "extdata"), recursive = TRUE, showWarnings = FALSE)
on.exit(unlink(tmp, recursive = TRUE, force = TRUE), add = TRUE)
old <- getwd()
on.exit(setwd(old), add = TRUE)
setwd(tmp)

for (script in scripts) {
  env <- new.env(parent = baseenv())
  sys.source(script, envir = env, chdir = FALSE)
}

generated_dir <- file.path(tmp, "inst", "extdata")
generated_csv <- sort(list.files(generated_dir, pattern = "[.]csv$", full.names = FALSE))
if (!identical(generated_csv, sort(expected_csv))) {
  stop(
    "Regeneration produced an unexpected CSV set. Expected: ",
    paste(sort(expected_csv), collapse = ", "),
    "; generated: ", paste(generated_csv, collapse = ", "),
    call. = FALSE
  )
}

read_table <- function(path) {
  utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

same_column <- function(a, b, tolerance) {
  if (length(a) != length(b)) return(FALSE)
  if (is.numeric(a) && is.numeric(b)) {
    if (!identical(is.na(a), is.na(b))) return(FALSE)
    ok <- !is.na(a)
    if (!any(ok)) return(TRUE)
    return(max(abs(as.numeric(a[ok]) - as.numeric(b[ok]))) <= tolerance)
  }
  aa <- as.character(a); bb <- as.character(b)
  aa[is.na(aa) | aa == ""] <- "<MISSING>"
  bb[is.na(bb) | bb == ""] <- "<MISSING>"
  identical(aa, bb)
}

failures <- character()
for (nm in expected_csv) {
  ref <- read_table(file.path(frozen_dir, nm))
  gen <- read_table(file.path(generated_dir, nm))
  reason <- character()
  if (!identical(names(ref), names(gen))) reason <- c(reason, "column names differ")
  if (nrow(ref) != nrow(gen)) reason <- c(reason, "row counts differ")
  if (!length(reason)) {
    bad <- names(ref)[!vapply(names(ref), function(col) same_column(ref[[col]], gen[[col]], tolerance), logical(1))]
    if (length(bad)) reason <- c(reason, paste0("content differs in: ", paste(bad, collapse = ", ")))
  }
  if (length(reason)) failures <- c(failures, paste0(nm, " [", paste(reason, collapse = "; "), "]"))
}

if (length(failures)) {
  stop(
    "Regenerated data differ scientifically from frozen release files: ",
    paste(failures, collapse = " | "),
    ". Review the generator and frozen dataset before release.",
    call. = FALSE
  )
}

cat("DATASET REGENERATION VERIFIED\n")
cat("files:", length(expected_csv), "\n")
cat("numeric tolerance:", format(tolerance, scientific = TRUE), "\n")
cat("source root:", root, "\n")
