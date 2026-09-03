#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = FALSE)
file_arg <- sub("^--file=", "", args[grepl("^--file=", args)])
root <- if (length(file_arg)) normalizePath(file.path(dirname(file_arg[1]), ".."), mustWork = TRUE) else normalizePath(".", mustWork = TRUE)

fail <- character()
pass <- character()
note <- character()
check <- function(label, condition, detail = NULL) {
  if (isTRUE(condition)) pass <<- c(pass, label) else fail <<- c(fail, if (is.null(detail)) label else paste0(label, ": ", detail))
}

cat("agriSoilHealth 1.0.0 local preflight\n")
cat("Source root:", root, "\n")
cat("R:", R.version.string, "\n\n")

# DESCRIPTION as one DCF record
D <- tryCatch(read.dcf(file.path(root, "DESCRIPTION")), error = function(e) e)
check("DESCRIPTION parses", !inherits(D, "error"), if (inherits(D, "error")) conditionMessage(D) else NULL)
if (!inherits(D, "error")) {
  check("DESCRIPTION has one record", nrow(D) == 1L, paste("records =", nrow(D)))
  check("Version is 1.0.0", identical(unname(D[1, "Version"]), "1.0.0"))
  check("R minimum is declared", grepl("R \\(>= 4\\.3\\.0\\)", D[1, "Depends"]))
}
check("Running R satisfies package minimum", getRversion() >= "4.3.0")

# Parse R source and tests
parse_files <- function(files, label) {
  for (f in files) {
    z <- tryCatch(parse(f, keep.source = TRUE), error = function(e) e)
    check(paste(label, basename(f)), !inherits(z, "error"), if (inherits(z, "error")) conditionMessage(z) else NULL)
  }
}
r_source_files <- sort(list.files(file.path(root, "R"), pattern = "\\.R$", full.names = TRUE))
test_r_files <- sort(list.files(file.path(root, "tests", "testthat"), pattern = "\\.R$", full.names = TRUE))
test_files <- test_r_files[grepl("^test-.*[.]R$", basename(test_r_files))]
helper_files <- setdiff(test_r_files, test_files)
parse_files(r_source_files, "parse R/")
parse_files(test_r_files, "parse tests/")
check("Stable source has 24 R files", length(r_source_files) == 24L, paste("n =", length(r_source_files)))
check("Stable source has 72 test files", length(test_files) == 72L, paste("n =", length(test_files)))
check("Stable source has 5 test helpers", length(helper_files) == 5L, paste("n =", length(helper_files)))

# Parse R chunks in vignettes, including eval=FALSE chunks for syntax.
extract_chunks <- function(path) {
  x <- readLines(path, warn = FALSE, encoding = "UTF-8")
  inside <- FALSE; out <- list(); buf <- character(); header <- ""
  for (ln in x) {
    if (!inside && grepl("^```\\{r", ln)) {
      inside <- TRUE; buf <- character(); header <- ln; next
    }
    if (inside && identical(trimws(ln), "```")) {
      out[[length(out) + 1L]] <- list(header = header, code = paste(buf, collapse = "\n")); inside <- FALSE; next
    }
    if (inside) buf <- c(buf, ln)
  }
  out
}
vignette_files <- sort(list.files(file.path(root, "vignettes"), pattern = "\\.Rmd$", full.names = TRUE))
check("Stable source has 11 vignettes", length(vignette_files) == 11L, paste("n =", length(vignette_files)))
for (vf in vignette_files) {
  chunks <- extract_chunks(vf)
  for (i in seq_along(chunks)) {
    code <- chunks[[i]]$code
    if (!nzchar(trimws(code))) next
    z <- tryCatch(parse(text = code, keep.source = TRUE), error = function(e) e)
    check(sprintf("parse vignette %s chunk %d", basename(vf), i), !inherits(z, "error"), if (inherits(z, "error")) conditionMessage(z) else NULL)
  }
}

# NAMESPACE consistency
ns <- readLines(file.path(root, "NAMESPACE"), warn = FALSE)
exports <- sub("^export\\((.*)\\)$", "\\1", grep("^export\\(", ns, value = TRUE))
check("NAMESPACE exports are unique", length(exports) == length(unique(exports)), paste("n =", length(exports)))
check("Stable API has 122 exports", length(exports) == 122L, paste("n =", length(exports)))

# Dataset shape controls
read_csv <- function(name) utils::read.csv(file.path(root, "inst", "extdata", name), stringsAsFactors = FALSE, check.names = FALSE)
demo <- read_csv("soilhealth_demo.csv")
check("foundation dataset rows", nrow(demo) == 144L, nrow(demo))
check("foundation dataset sample IDs", length(unique(demo$sample_id)) == 24L)
long <- read_csv("soilhealth_longitudinal_demo.csv")
check("longitudinal dataset rows", nrow(long) == 432L, nrow(long))
check("longitudinal persistent plots", length(unique(long$plot)) == 18L)
sp <- read_csv("soilhealth_spatial_demo.csv")
check("spatial dataset locations", nrow(sp) == 100L && length(unique(paste(sp$x_m, sp$y_m))) == 100L)
bio <- read_csv("soilhealth_biology_demo.csv")
check("biology dataset samples", nrow(bio) == 12L && length(unique(bio$sample_id)) == 12L)
plfa <- read_csv("soilhealth_plfa_demo.csv")
check("PLFA sample-marker keys", !anyDuplicated(paste(plfa$sample_id, plfa$marker)))
micro <- read_csv("soilhealth_microbiome_demo.csv")
check("microbiome sample-taxon keys", !anyDuplicated(paste(micro$sample_id, micro$taxon)))

# SHA-256 helper without adding an R package dependency.
sha256_file <- function(path) {
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  if (nzchar(Sys.which("sha256sum"))) {
    z <- system2("sha256sum", shQuote(path), stdout = TRUE, stderr = TRUE)
    return(strsplit(z[1], "[[:space:]]+")[[1]][1])
  }
  if (nzchar(Sys.which("openssl"))) {
    z <- system2("openssl", c("dgst", "-sha256", shQuote(path)), stdout = TRUE, stderr = TRUE)
    return(sub("^.*= ", "", z[1]))
  }
  if (.Platform$OS.type == "windows" && nzchar(Sys.which("certutil"))) {
    z <- system2("certutil", c("-hashfile", shQuote(path), "SHA256"), stdout = TRUE, stderr = TRUE)
    z <- trimws(z)
    hit <- grep("^[0-9A-Fa-f ]{64,}$", z, value = TRUE)
    if (length(hit)) return(tolower(gsub(" ", "", hit[1])))
  }
  NA_character_
}
verify_manifest <- function(manifest, base) {
  lines <- readLines(manifest, warn = FALSE)
  lines <- lines[nzchar(trimws(lines))]
  for (ln in lines) {
    m <- regexec("^([0-9a-fA-F]{64})[[:space:]]+\\*?(.+)$", ln)
    g <- regmatches(ln, m)[[1]]
    if (length(g) != 3L) { fail <<- c(fail, paste("Malformed manifest line:", ln)); next }
    expected <- tolower(g[2]); rel <- g[3]; path <- file.path(base, rel)
    check(paste("manifest file exists", rel), file.exists(path))
    if (!file.exists(path)) next
    actual <- sha256_file(path)
    if (is.na(actual)) {
      note <<- c(note, paste("SHA-256 utility unavailable; hash not checked for", rel))
    } else check(paste("SHA-256", rel), identical(tolower(actual), expected), paste(actual, "!=", expected))
  }
}
verify_manifest(file.path(root, "inst", "extdata", "DATASET_MANIFEST_SHA256.txt"), file.path(root, "inst", "extdata"))
verify_script <- file.path(root, "tools", "verify_datasets.R")
if (file.exists(verify_script)) {
  rscript <- file.path(R.home("bin"), "Rscript")
  z <- system2(rscript, c(shQuote(verify_script), shQuote(root)), stdout = TRUE, stderr = TRUE)
  status <- attr(z, "status"); if (is.null(status)) status <- 0L
  check("Frozen datasets regenerate semantically", identical(as.integer(status), 0L), paste(z, collapse = " | "))
} else {
  check("Dataset regeneration script exists", FALSE, "tools/verify_datasets.R is missing")
}
if (file.exists(file.path(root, "SOURCE_MANIFEST_SHA256.txt"))) verify_manifest(file.path(root, "SOURCE_MANIFEST_SHA256.txt"), root)

# Dependencies
required <- c("S7", "testthat", "knitr")
optional <- c("nlme", "emmeans", "sf", "terra", "gstat", "spdep", "rmarkdown")
for (pkg in required) check(paste("required validation package", pkg), requireNamespace(pkg, quietly = TRUE))
for (pkg in optional) {
  if (!requireNamespace(pkg, quietly = TRUE)) note <- c(note, paste("Optional backend not installed:", pkg))
  else pass <- c(pass, paste("optional backend available", pkg))
}

# Python static validator when Python is present.
py <- Sys.which(c("python3", "python")); py <- py[nzchar(py)]
# On Windows, python3 may be a broken WindowsApps alias – try each candidate until one works
if (length(py)) {
  ok <- FALSE; last_z <- NULL
  for (p in py) {
    z <- system2(p, file.path(root, "tools", "validate_static.py"), stdout = TRUE, stderr = TRUE)
    status <- attr(z, "status"); if (is.null(status)) status <- 0L
    last_z <- z
    if (identical(as.integer(status), 0L)) { ok <- TRUE; break }
    # fallback: if message indicates Windows Store alias, try next python
    hit <- tryCatch(any(grepl("9009", z, fixed = TRUE)), error = function(e) TRUE, warning = function(w) TRUE); if (isTRUE(hit)) next
  }
  if (ok) {
    check("Python static validator", TRUE)
  } else {
    check("Python static validator", FALSE, paste(last_z, collapse = " | "))
  }
} else note <- c(note, "Python unavailable; tools/validate_static.py was not executed by this R preflight.")

cat("\nPASS:", length(pass), "\n")
if (length(note)) {
  cat("\nNOTES:\n")
  cat(paste0("- ", unique(note), "\n"), sep = "")
}
if (length(fail)) {
  cat("\nFAILURES:\n")
  cat(paste0("- ", fail, "\n"), sep = "")
  quit(status = 1L)
}
cat("\nPreflight completed without failures.\n")




