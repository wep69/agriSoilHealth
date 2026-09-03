#!/usr/bin/env Rscript

suppressPackageStartupMessages(library(agriSoilHealth))
expected_version <- Sys.getenv("AGRISOILHEALTH_EXPECT_VERSION", "1.0.0")
stopifnot(as.character(utils::packageVersion("agriSoilHealth")) == expected_version)

near <- function(x, y, tol = 1e-10) {
  isTRUE(all.equal(as.numeric(x), as.numeric(y), tolerance = tol, check.attributes = FALSE))
}

# Unit conversion identities
stopifnot(near(soilhealth_convert(1.3, "g cm-3", "Mg m-3", "bulk_density"), 1.3, 1e-12))
stopifnot(near(soilhealth_convert(1.5, "%", "g kg-1", "mass_fraction"), 15, 1e-12))
stopifnot(near(soilhealth_convert(10, "cmolc kg-1", "mmolc kg-1", "exchange_charge_mass"), 100, 1e-10))

# Scoring identities
stopifnot(near(soilhealth_score_more(c(0, 5, 10), 0, 10), c(0, 0.5, 1), 1e-12))
stopifnot(near(soilhealth_score_less(c(0, 5, 10), 0, 10), c(1, 0.5, 0), 1e-12))
stopifnot(near(soilhealth_score_range(c(0, 2, 4, 6, 8), 0, 2, 6, 8), c(0, 1, 1, 1, 0), 1e-12))

# Integrated index identity
score_table <- data.frame(
  sample_id = rep(c("A", "B"), each = 2),
  indicator = rep(c("i1", "i2"), 2),
  score = c(0.2, 0.8, 0.6, 1.0),
  stringsAsFactors = FALSE
)
idx <- soilhealth_index(score_table, method = "weighted_mean", id_col = "sample_id")
ix <- idx@index[match(c("A", "B"), idx@index$sample_id), "soil_health_index"]
stopifnot(near(ix, c(0.5, 0.8), 1e-12))

# Diagnosis must preserve explicit index and avoid universal classification by default.
dx <- soilhealth_diagnose(score_table, index = idx)
stopifnot(near(dx@diagnosis$overall_score[match(c("A", "B"), dx@diagnosis$sample_id)], c(0.5, 0.8), 1e-12))
stopifnot(all(dx@diagnosis$overall_condition == "not_classified_no_thresholds"))

# Fumigation-extraction identity
mb_dat <- data.frame(sample_id = c("S1", "S2"), fum = c(140, 180), non = c(50, 60))
mb <- soilhealth_microbial_biomass(mb_dat, fumigated_col = "fum", nonfumigated_col = "non", k = 0.5, element = "C")
stopifnot(near(mb@estimates$microbial_biomass, c(180, 240), 1e-12))

# Equal-abundance diversity identity
div_dat <- data.frame(sample_id = rep("D1", 4), taxon = paste0("t", 1:4), abundance = rep(10, 4))
div <- soilhealth_diversity(div_dat)
stopifnot(near(div@estimates$shannon, log(4), 1e-10))
stopifnot(near(div@estimates$pielou, 1, 1e-10))

# Fixed-effect model with analytical coefficients.
model_dat <- data.frame(unit = paste0("U", 1:6), treatment = factor(rep(c("A", "B"), each = 3)), response = c(1, 2, 3, 4, 5, 6))
design <- soilhealth_design(model_dat, treatment = "treatment", sample_unit = "unit")
fit <- soilhealth_model(model_dat, design = design, response = "response")
cf <- stats::coef(fit@fit)
stopifnot(near(unname(cf[1]), 2, 1e-10))
stopifnot(near(unname(cf[2]), 3, 1e-10))

# Monitoring arithmetic identity.
mon_dat <- data.frame(unit = rep(c("U1", "U2"), each = 2), time = rep(c(0, 1), 2), value = c(10, 13, 20, 18))
chg <- soilhealth_change(mon_dat, value_col = "value", unit_col = "unit", time_col = "time", baseline_time = 0, followup_time = 1)
chg_vals <- chg@changes$change_absolute[match(c("U1", "U2"), chg@changes$unit)]
stopifnot(near(chg_vals, c(3, -2), 1e-12))

# Frozen dataset availability and structure.
demo_path <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
stopifnot(nzchar(demo_path), file.exists(demo_path))
demo <- utils::read.csv(demo_path, stringsAsFactors = FALSE)
stopifnot(nrow(demo) == 144L, length(unique(demo$sample_id)) == 24L, length(unique(demo$indicator)) == 6L)

# Markdown reporting smoke test.
out <- tempfile(fileext = ".md")
soilhealth_report(dx, format = "markdown", file = out, overwrite = TRUE)
stopifnot(file.exists(out), file.info(out)$size > 0)
txt <- paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
stopifnot(grepl("soil", txt, ignore.case = TRUE), grepl("A", txt, fixed = TRUE))
unlink(out)

cat("agriSoilHealth", expected_version, "numerical smoke tests: PASS\n")
