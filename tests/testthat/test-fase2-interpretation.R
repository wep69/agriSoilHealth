# Phase 2 interpretation layer: figures, interpretation table, numeric
# explain, and report/dashboard formatting. New functions are accessed
# through the namespace until the supervisor adds them to NAMESPACE, so
# this file also passes against an installed build.
.sh_fase2_fn <- function(name) {
  if (name %in% getNamespaceExports("agriSoilHealth")) {
    getExportedValue("agriSoilHealth", name)
  } else {
    getFromNamespace(name, "agriSoilHealth")
  }
}
soilhealth_plot_forest <- .sh_fase2_fn("soilhealth_plot_forest")
soilhealth_plot_profile <- .sh_fase2_fn("soilhealth_plot_profile")
soilhealth_plot_superiority <- .sh_fase2_fn("soilhealth_plot_superiority")
soilhealth_plot_heatmap <- .sh_fase2_fn("soilhealth_plot_heatmap")
soilhealth_plot_trajectory <- .sh_fase2_fn("soilhealth_plot_trajectory")
soilhealth_interpretation_table <- .sh_fase2_fn("soilhealth_interpretation_table")

with_null_device <- function(expr) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  withVisible(expr)
}

fase2_diagnosis <- function() {
  s <- data.frame(
    sample_id = "A",
    indicator = c("soc", "respiration", "electrical_conductivity", "ph"),
    score = c(0.2, 0.9, NA, 0.5))
  idx <- data.frame(sample_id = "A", soil_health_index = 0.511418691666667)
  unc <- data.frame(sample_id = "A", scenario_lower = 0.427892104812325,
                    scenario_upper = 0.598)
  soilhealth_diagnose(s, index = idx, uncertainty = unc,
                      thresholds = c(0.25, 0.5, 0.75),
                      labels = c("low", "moderate", "high", "very high"))
}

fase2_superiority <- function() {
  data.frame(
    group_a = c("Compost", "CoverCrop", "Compost"),
    group_b = c("Conventional", "Conventional", "CoverCrop"),
    observed_difference = c(0.239, 0.167, 0.072),
    lower = c(0.231, 0.158, 0.064), upper = c(0.249, 0.176, 0.080),
    interval_type = "studentized",
    probability_a_better = c(1, 1, 1),
    probability_a_better_mc_se = c(0, 0, 0),
    delta = 0.05,
    probability_a_better_by_delta = c(1, 1, 0.999),
    probability_a_better_by_delta_mc_se = c(0, 0, 0.001),
    probability_type = "bootstrap_frequency_not_posterior", B = 1999L,
    stringsAsFactors = FALSE)
}

test_that("soilhealth_plot keeps fixed component order and explicit NA", {
  z <- fase2_diagnosis()
  out <- with_null_device(soilhealth_plot(z, "profile", id = "A"))
  expect_false(out$visible)
  d <- out$value
  expect_equal(d$component,
               c("soc", "respiration", "electrical_conductivity", "ph"))
  expect_equal(d$plot_order, 1:4)
  expect_true(d$is_missing[d$component == "electrical_conductivity"])
  expect_true(is.na(d$value[d$component == "electrical_conductivity"]))
  expect_equal(d$band_type[1], "weight_sensitivity")
  expect_equal(d$band_lower[1], 0.427892104812325)
  expect_equal(attr(d, "thresholds_drawn"), c(0.25, 0.5, 0.75))
  # Subtitle may wrap across lines; check the joined text.
  expect_true(grepl("not a sampling confidence interval",
                    paste(attr(d, "subtitle"), collapse = " "),
                    fixed = TRUE))
})

test_that("soilhealth_plot draws threshold lines only when declared", {
  s <- data.frame(sample_id = "A", indicator = c("soc", "ph"),
                  score = c(0.8, 0.2))
  z <- soilhealth_diagnose(s)
  d <- with_null_device(soilhealth_plot(z, "profile"))$value
  expect_length(attr(d, "thresholds_drawn"), 0)
  d2 <- with_null_device(soilhealth_plot(z, "profile", threshold = 0.5))$value
  expect_equal(attr(d2, "thresholds_drawn"), 0.5)
})

test_that("drivers and limitations subtitles declare sums and omissions", {
  z <- fase2_diagnosis()
  drv <- with_null_device(soilhealth_plot(z, "drivers"))$value
  expect_true(grepl("Sum of attained contributions (all 3 present components) = 0.533",
                    paste(attr(drv, "subtitle"), collapse = " "),
                    fixed = TRUE))
  # Figure text must stay ASCII so it renders on the pdf device under a
  # C locale (R CMD check); a non-ASCII symbol breaks strwidth() there.
  expect_false(any(grepl("[^ -~]", attr(drv, "subtitle"))))
  lim <- with_null_device(soilhealth_plot(z, "limitations", top_n = 2))$value
  expect_equal(nrow(lim), 2)
  expect_equal(attr(lim, "omitted_n"), 1)
  expect_true(grepl("Showing top 2 of 3 limiting components; 1 omitted",
                    paste(attr(lim, "subtitle"), collapse = " "),
                    fixed = TRUE))
  expect_true(grepl("Sum of limiting pressure (all 3 present components) = 0.467",
                    paste(attr(lim, "subtitle"), collapse = " "),
                    fixed = TRUE))
  expect_false(any(grepl("[^ -~]", attr(lim, "subtitle"))))
  # Fixed order retained inside the top-2 selection (soc before ph).
  expect_equal(lim$component, c("soc", "ph"))
})

test_that("forest plot draws ROPE, n labels and readings invisibly", {
  sup <- fase2_superiority()
  sup$n_units_a <- 4L
  sup$n_units_b <- 4L
  out <- with_null_device(soilhealth_plot_forest(sup, delta = 0.05))
  expect_false(out$visible)
  d <- out$value
  expect_equal(d$estimate, sup$observed_difference)
  expect_equal(d$reading, rep("exceeds_delta", 3))
  expect_true(all(grepl("n = 4 vs 4 units", d$label_display, fixed = TRUE)))
  expect_true(all(grepl("0.239 [0.231, 0.249]", d$label_display[1],
                        fixed = TRUE)))
})

test_that("forest plot accepts compare contrasts and derives intervals from SE", {
  cmp <- list(
    contrasts = data.frame(contrast = "Compost - Conventional",
                           estimate = 0.229, SE = 0.006, df = 9,
                           p.value = 1e-9, stringsAsFactors = FALSE),
    adjust = "tukey", interaction_note = NA_character_)
  d <- with_null_device(soilhealth_plot_forest(cmp, delta = 0.05))$value
  expect_true(is.finite(d$lower) && d$lower < 0.229 && d$upper > 0.229)
  expect_equal(d$interval_type, "derived_from_se_95pct")
})

test_that("profile plot keeps component order and group symbols", {
  boot <- data.frame(
    treatment = rep(c("Compost", "Conventional"), each = 3),
    indicator = rep(c("soc", "ph", "respiration"), 2),
    observed = c(0.8, 0.7, 0.6, 0.5, 0.55, 0.4),
    lower = c(0.75, 0.65, 0.55, 0.45, 0.5, 0.35),
    upper = c(0.85, 0.75, 0.65, 0.55, 0.6, 0.45),
    n_units = 4L, interval_type = "studentized", status = "ok",
    stringsAsFactors = FALSE)
  out <- with_null_device(soilhealth_plot_profile(boot))
  expect_false(out$visible)
  d <- out$value
  expect_equal(unique(d$component), c("soc", "ph", "respiration"))
  expect_equal(d$estimate[d$group == "Compost"], c(0.8, 0.7, 0.6))
  sym <- unique(d[c("group", "symbol", "colour")])
  expect_equal(nrow(sym), 2)
  expect_true(sym$symbol[1] != sym$symbol[2])
  expect_true(sym$colour[1] != sym$colour[2])
})

test_that("superiority plot declares estimate vs histogram display", {
  sup <- fase2_superiority()
  out <- with_null_device(soilhealth_plot_superiority(sup))
  expect_false(out$visible)
  d <- out$value
  expect_equal(unique(d$display), "estimate_interval")
  expect_equal(d$probability, c(1, 1, 0.999))
  expect_equal(d$probability_mc_se, c(0, 0, 0.001))
  expect_true(all(grepl("P(diff > 0.050)", d$label_display, fixed = TRUE)))

  set.seed(1)
  sup1 <- sup[1, ]
  attr(sup1, "draws") <- stats::rnorm(999, 0.239, 0.005)
  hist_out <- with_null_device(soilhealth_plot_superiority(sup1))$value
  expect_equal(unique(hist_out$display), "histogram_of_draws")
  expect_equal(sum(hist_out$count), 999)
  expect_equal(hist_out$delta[1], 0.05)
})

test_that("heatmap marks NA cells explicitly", {
  z <- fase2_diagnosis()
  out <- with_null_device(soilhealth_plot_heatmap(z))
  expect_false(out$visible)
  d <- out$value
  na_row <- d[d$component == "electrical_conductivity", ]
  expect_true(na_row$is_missing)
  expect_true(is.na(na_row$score))
  expect_equal(d$score[d$component == "respiration"], 0.9)
})

test_that("heatmap omits cell values only when they cannot fit, declared", {
  small <- data.frame(
    sample_id = rep(c("U1", "U2"), each = 2),
    component = rep(c("soc", "ph"), 2),
    score = c(0.2, 0.9, NA, 0.5))
  out <- with_null_device(soilhealth_plot_heatmap(small))$value
  expect_true(attr(out, "cell_values_shown"))
  expect_false(any(grepl("omitted for legibility", attr(out, "subtitle"),
                         fixed = TRUE)))
  # Many units on the same device: values would be illegibly small, so
  # they are omitted and the subtitle declares it; NA stays in the data.
  many <- data.frame(
    sample_id = rep(sprintf("U%03d", 1:200), each = 2),
    component = rep(c("soc", "ph"), 200),
    score = 0.5)
  many$score[1] <- NA
  out_many <- with_null_device(soilhealth_plot_heatmap(many))$value
  expect_false(attr(out_many, "cell_values_shown"))
  expect_true(grepl("Cell values omitted for legibility; see returned data.",
                    paste(attr(out_many, "subtitle"), collapse = " "),
                    fixed = TRUE))
  expect_true(out_many$is_missing[1])
})

test_that("subtitle lines wrap inside the device, content preserved", {
  z <- fase2_diagnosis()
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  d <- soilhealth_plot(z, "profile", id = "A")
  lines <- attr(d, "subtitle")
  # mtext(cex = 0.8) is drawn at absolute expansion 0.8 starting at the
  # plot-region left edge, so each line must be narrower than the device
  # minus the left margin (at least 4.5 margin lines at cex 0.9).
  widths <- graphics::strwidth(lines, units = "inches", cex = 0.8)
  expect_true(all(widths <= graphics::par("din")[1] - 4.5 * 0.18 - 0.1))
  expect_true(grepl("weight-sensitivity range (not a sampling confidence interval) [0.428, 0.598]",
                    paste(lines, collapse = " "), fixed = TRUE))
})

test_that("trajectory plot annotates MDC and accepts monitoring objects", {
  traj <- data.frame(
    time = rep(2021:2024, 2),
    group = rep(c("Compost", "Conventional"), each = 4),
    estimate = c(0.50, 0.55, 0.60, 0.66, 0.50, 0.51, 0.50, 0.52),
    lower = c(0.46, 0.51, 0.56, 0.62, 0.47, 0.48, 0.47, 0.49),
    upper = c(0.54, 0.59, 0.64, 0.70, 0.53, 0.54, 0.53, 0.55),
    n_units = 4L, minimum_detectable_mean_change = 0.08)
  out <- with_null_device(soilhealth_plot_trajectory(traj))
  expect_false(out$visible)
  expect_equal(unique(out$value$minimum_detectable_mean_change), 0.08)
  expect_equal(length(unique(out$value$lty)), 2)

  mon_data <- data.frame(
    unit = rep(paste0("U", 1:4), each = 3),
    treatment = rep(c("Compost", "Compost", "Conventional", "Conventional"),
                    each = 3),
    year = rep(2022:2024, 4),
    score = c(0.5, 0.6, 0.7, 0.55, 0.62, 0.72, 0.5, 0.51, 0.52, 0.48, 0.5, 0.51))
  mon <- soilhealth_monitor(mon_data, value_col = "score", unit_col = "unit",
                            time_col = "year", group = "treatment")
  d <- with_null_device(soilhealth_plot_trajectory(mon))$value
  expect_equal(sort(unique(d$group)), c("Compost", "Conventional"))
  expect_true(all(is.finite(d$estimate)))

  mdc <- soilhealth_mdc(mon_data, value_col = "score", unit_col = "unit",
                        time_col = "year", group = "treatment")
  expect_error(soilhealth_plot_trajectory(mdc), "not a time trajectory")
  tab <- soilhealth_interpretation_table(mdc)
  expect_true(all(c("label", "estimate", "reading") %in% names(tab)))
})

test_that("plots restore par()", {
  z <- fase2_diagnosis()
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  before <- graphics::par("mar")
  soilhealth_plot(z, "profile")
  soilhealth_plot_forest(fase2_superiority(), delta = 0.05)
  soilhealth_plot_heatmap(z)
  expect_equal(graphics::par("mar"), before)
})

test_that("interpretation table applies the declared reading rule", {
  d <- data.frame(
    label = c("above", "below", "within", "crossing"),
    estimate = c(0.20, -0.20, 0.01, 0.04),
    lower = c(0.10, -0.30, -0.02, -0.01),
    upper = c(0.30, -0.10, 0.03, 0.09),
    n_units = 4L, stringsAsFactors = FALSE)
  tab <- soilhealth_interpretation_table(d, delta = 0.05)
  expect_equal(tab$reading,
               c("exceeds_delta", "below_minus_delta", "within_delta",
                 "inconclusive"))
  expect_true(all(tab$delta == 0.05))
  expect_true(all(grepl("not by itself causal evidence", tab$interpretation)))
  # Default delta is declared, never silent.
  tab0 <- soilhealth_interpretation_table(d)
  expect_true(all(tab0$delta == 0))
  expect_match(attr(tab0, "delta_source"), "delta = 0")
})

test_that("interpretation table only reports probabilities for the matching delta", {
  sup <- fase2_superiority()
  tab <- soilhealth_interpretation_table(sup)
  expect_equal(tab$probability, c(1, 1, 0.999))
  expect_equal(tab$probability_mc_se, c(0, 0, 0.001))
  expect_match(attr(tab, "delta_source"), "delta column")
  tab_other <- soilhealth_interpretation_table(sup, delta = 0.10)
  expect_true(all(is.na(tab_other$probability)))
  tab_zero <- soilhealth_interpretation_table(sup, delta = 0)
  expect_equal(tab_zero$probability, c(1, 1, 1))
})

test_that("interpretation table fills total n_units from per-group counts", {
  d <- data.frame(
    group_a = "Compost", group_b = "Conventional",
    observed_difference = 0.112, lower = 0.047, upper = 0.171,
    n_units_a = 12L, n_units_b = 12L, stringsAsFactors = FALSE)
  tab <- soilhealth_interpretation_table(d, delta = 0.05)
  expect_equal(tab$n_units, 24)
  expect_equal(tab$n_units_a, 12)
  expect_equal(tab$n_units_b, 12)
  # A supplied total is never overwritten by the per-group sum.
  d$n_units <- 20L
  expect_equal(soilhealth_interpretation_table(d, delta = 0.05)$n_units, 20)
})

test_that("explain exposes the numbers behind the text", {
  z <- fase2_diagnosis()
  e <- soilhealth_explain(z)
  expect_equal(names(e)[1:2], c("sample_id", "explanation"))
  expect_equal(e$overall_score, 0.511418691666667)
  expect_equal(e$nearest_threshold, 0.5)
  expect_equal(e$distance_to_threshold, 0.511418691666667 - 0.5)
  expect_equal(e$sensitivity_lower, 0.427892104812325)
  expect_equal(e$sensitivity_upper, 0.598)
  expect_false(e$class_stable)
  expect_equal(e$n_components_present, 3L)
  expect_equal(e$n_components_expected, 4L)
  expect_equal(e$completeness, 0.75)
  expect_equal(e$strongest_component, "respiration")
  expect_equal(e$strongest_component_score, 0.9)
  expect_equal(e$limiting_component, "soc")
  expect_equal(e$limiting_component_score, 0.2)
  expect_match(e$explanation, "0.511", fixed = TRUE)
  expect_match(e$explanation, "[0.428, 0.598]", fixed = TRUE)
  expect_match(e$explanation, "3 of 4 components present", fixed = TRUE)
  expect_match(e$explanation, "unstable under weight perturbation")
  expect_match(e$explanation, "not causal effects")
})

test_that("report formats numbers, declares truncation, labels sensitivity", {
  set.seed(2)
  ids <- sprintf("U%02d", 1:30)
  comps <- c("soc", "ph", "respiration", "bulk_density")
  s <- data.frame(sample_id = rep(ids, each = 4),
                  indicator = rep(comps, 30),
                  score = stats::runif(120, 0.2, 0.9))
  idx <- data.frame(sample_id = ids,
                    soil_health_index = stats::runif(30, 0.3, 0.7))
  idx$soil_health_index[1] <- 0.511418691666667
  unc <- data.frame(sample_id = ids,
                    scenario_lower = idx$soil_health_index - 0.12,
                    scenario_upper = idx$soil_health_index + 0.09)
  z <- soilhealth_diagnose(s, index = idx, uncertainty = unc,
                           thresholds = c(0.25, 0.5, 0.75),
                           labels = c("low", "moderate", "high", "very high"))
  f <- tempfile(fileext = ".md")
  on.exit(unlink(f), add = TRUE)
  soilhealth_report(z, "markdown", file = f)
  md <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_match(md, "Showing 100 of 120 rows; 20 omitted - full table in CSV export.", fixed = TRUE)
  expect_match(md, "full table in CSV export", fixed = TRUE)
  expect_false(grepl("[0-9]\\.[0-9]{6,}", md))
  expect_match(md, "weight_sensitivity_lower", fixed = TRUE)
  expect_false(grepl("scenario_lower", md, fixed = TRUE))
  expect_match(md, "weight-sensitivity range, not a sampling", fixed = TRUE)
  # No usable estimates in a bare sensitivity band: section omitted, no error.
  expect_false(grepl("## Interpretation table", md, fixed = TRUE))

  fh <- tempfile(fileext = ".html")
  on.exit(unlink(fh), add = TRUE)
  soilhealth_report(z, "html", file = fh)
  html <- paste(readLines(fh, warn = FALSE), collapse = "\n")
  expect_match(html, "Showing 100 of 120 rows; 20 omitted", fixed = TRUE)
  expect_false(grepl("[0-9]\\.[0-9]{6,}", html))

  # CSV export stays complete and unformatted.
  bundle <- tempfile("bundle")
  on.exit(unlink(bundle, recursive = TRUE), add = TRUE)
  soilhealth_export(z, path = bundle)
  comp <- utils::read.csv(file.path(bundle, "components.csv"))
  expect_equal(nrow(comp), 120)
  diag_csv <- paste(readLines(file.path(bundle, "diagnosis.csv"),
                              warn = FALSE), collapse = "\n")
  expect_match(diag_csv, "scenario_lower", fixed = TRUE)
  expect_match(diag_csv, "0.511418691666667", fixed = TRUE)
})

test_that("report and dashboard include interpretation table when usable", {
  ids <- c("A", "B")
  s <- data.frame(sample_id = rep(ids, each = 2),
                  indicator = rep(c("soc", "ph"), 2),
                  score = c(0.8, 0.6, 0.4, 0.5))
  idx <- data.frame(sample_id = ids, soil_health_index = c(0.7, 0.45))
  unc <- data.frame(sample_id = ids, observed = c(0.7, 0.45),
                    lower = c(0.64, 0.39), upper = c(0.76, 0.51),
                    interval_type = "studentized")
  z <- soilhealth_diagnose(s, index = idx, uncertainty = unc)
  f <- tempfile(fileext = ".md")
  on.exit(unlink(f), add = TRUE)
  soilhealth_report(z, "markdown", file = f)
  md <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_match(md, "## Interpretation table", fixed = TRUE)
  expect_match(md, "exceeds_delta", fixed = TRUE)
})

test_that("dashboard cards show the sensitivity band and instability", {
  z <- fase2_diagnosis()
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f), add = TRUE)
  soilhealth_dashboard(z, file = f)
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_match(html, "weight-sensitivity range (not a sampling confidence interval) [0.428, 0.598]",
               fixed = TRUE)
  expect_match(html, "class unstable under weight perturbation", fixed = TRUE)
  expect_match(html, "weight_sensitivity_lower", fixed = TRUE)
  expect_false(grepl("[0-9]\\.[0-9]{6,}", html))
})

test_that("superiority carries n per group into plot and interpretation table", {
  set.seed(3)
  d <- data.frame(
    unit = paste0("U", 1:11),
    trt = c(rep("A", 5), rep("B", 6)),
    y = c(stats::rnorm(5, 0.7, 0.03), stats::rnorm(6, 0.5, 0.03)))
  sup <- soilhealth_superiority(d, group = "trt", value_col = "y",
                                unit_col = "unit", B = 199, seed = 1,
                                delta = 0.05)
  expect_equal(sup$n_units_a, 5L)
  expect_equal(sup$n_units_b, 6L)
  plotted <- with_null_device(soilhealth_plot_superiority(sup))$value
  expect_equal(plotted$n_units_a, 5)
  expect_equal(plotted$n_units_b, 6)
  expect_true(grepl("n = 5 vs 6 units", plotted$label_display, fixed = TRUE))
  forest <- with_null_device(soilhealth_plot_forest(sup, delta = 0.05))$value
  expect_true(grepl("n = 5 vs 6 units", forest$label_display, fixed = TRUE))
  tab <- soilhealth_interpretation_table(sup)
  expect_equal(tab$n_units_a, 5)
  expect_equal(tab$n_units_b, 6)
  expect_true(grepl("n = 5 vs 6 units", tab$interpretation, fixed = TRUE))
})

test_that("compare contrasts carry unit counts for the forest plot", {
  skip_if_not_installed("nlme")
  skip_if_not_installed("emmeans")
  long <- utils::read.csv(
    system.file("extdata", "soilhealth_longitudinal_demo.csv",
                package = "agriSoilHealth"),
    stringsAsFactors = FALSE)
  soc <- long[long$indicator == "soc", ]
  fit <- soilhealth_repeated(soc, response = "value", subject = "plot",
                             time = "time", fixed = ~ treatment * time,
                             correlation = "ar1")
  cmp <- soilhealth_compare(fit, specs = "treatment")
  expect_true(all(cmp$emmeans$n_units == 6L))
  expect_true(all(cmp$contrasts$n_units_a == 6L))
  expect_true(all(cmp$contrasts$n_units_b == 6L))
  d <- with_null_device(soilhealth_plot_forest(cmp, delta = 0.05))$value
  expect_true(all(grepl("n = 6 vs 6 units", d$label_display, fixed = TRUE)))
  # Internal interval code stays in the data; the figure subtitle spells
  # it out instead of showing jargon.
  expect_true(all(d$interval_type == "derived_from_se_95pct"))
  subtitle <- paste(attr(d, "subtitle"), collapse = " ")
  expect_true(grepl("95% interval derived from standard errors", subtitle,
                    fixed = TRUE))
  expect_false(grepl("derived_from_se_95pct", subtitle, fixed = TRUE))
})

test_that("MC SE of P = 0/1 is declared as the 1/B upper bound", {
  sup <- fase2_superiority()
  sup$probability_a_better_by_delta_mc_se <- 1 / 1999
  sup$probability_a_better_by_delta_mc_se_type <- "upper_bound_1_over_B"
  d <- with_null_device(soilhealth_plot_superiority(sup))$value
  expect_true(all(grepl("MC SE <= 0.0005 (1/B bound)", d$label_display,
                        fixed = TRUE)))
  subtitle <- paste(attr(d, "subtitle"), collapse = " ")
  expect_true(grepl("upper bound, not an estimated SE", subtitle,
                    fixed = TRUE))
  tab <- soilhealth_interpretation_table(sup)
  expect_true(grepl("1/B upper bound", tab$interpretation[1], fixed = TRUE))
})

test_that("heatmap show_values is adaptive and overridable, height suggested", {
  many <- data.frame(
    sample_id = rep(sprintf("U%02d", 1:24), each = 3),
    component = rep(c("soc", "ph", "respiration"), 24),
    score = rep(c(0.3, 0.6, 0.9), 24))
  many$score[2] <- NA
  # Default pdf device (7 x 7 in): 24 rows fit values legibly.
  out <- with_null_device(soilhealth_plot_heatmap(many))$value
  expect_true(attr(out, "cell_values_shown"))
  expect_true(is.finite(attr(out, "suggested_height_in")))
  expect_true(attr(out, "suggested_height_in") > 4)
  forced_off <- with_null_device(
    soilhealth_plot_heatmap(many, show_values = FALSE))$value
  expect_false(attr(forced_off, "cell_values_shown"))
  expect_true(grepl("Cell values omitted for legibility",
                    paste(attr(forced_off, "subtitle"), collapse = " "),
                    fixed = TRUE))
  forced_on <- with_null_device(
    soilhealth_plot_heatmap(many, show_values = TRUE))$value
  expect_true(attr(forced_on, "cell_values_shown"))
  expect_error(soilhealth_plot_heatmap(many, show_values = "yes"),
               "show_values")
  # Eight units stay clean with values shown.
  eight <- many[many$sample_id %in% sprintf("U%02d", 1:8), ]
  out8 <- with_null_device(soilhealth_plot_heatmap(eight))$value
  expect_true(attr(out8, "cell_values_shown"))
  expect_true(out8$is_missing[out8$component == "ph"][1])
})

test_that("profile declares constant components and interval-edge points", {
  boot <- data.frame(
    treatment = rep(c("Compost", "Conventional"), each = 2),
    indicator = rep(c("ph", "soc"), 2),
    observed = c(1, 0.8, 1, 0.5),
    lower = c(1, 0.7, 1, 0.5),
    upper = c(1, 0.9, 1, 0.6),
    n_units = 4L,
    interval_type = c("percentile_fallback", "studentized",
                      "percentile_fallback", "studentized"),
    status = c("constant_values", "ok", "constant_values", "ok"),
    stringsAsFactors = FALSE)
  d <- with_null_device(soilhealth_plot_profile(boot))$value
  expect_true(all(d$constant[d$component == "ph"]))
  expect_true(d$interval_edge[d$group == "Conventional" &
                              d$component == "soc"])
  subtitle <- paste(attr(d, "subtitle"), collapse = " ")
  expect_true(grepl("Constant component(s) (ph)", subtitle, fixed = TRUE))
  expect_true(grepl("Point on an interval edge", subtitle, fixed = TRUE))
  expect_false(grepl("percentile_fallback", subtitle, fixed = TRUE))
})

test_that("trajectory uses full 0-1 axis for scores, occasion ticks", {
  traj <- data.frame(
    time = rep(c(2025, 2026), 2),
    group = rep(c("Compost", "Conventional"), each = 2),
    estimate = c(0.74, 0.77, 0.53, 0.53),
    lower = c(0.72, 0.75, 0.51, 0.51),
    upper = c(0.76, 0.79, 0.55, 0.55),
    n_units = 4L)
  d <- with_null_device(soilhealth_plot_trajectory(traj))$value
  expect_equal(attr(d, "y_axis"), "full_0_1_score_scale")
  subtitle <- paste(attr(d, "subtitle"), collapse = " ")
  expect_true(grepl("full 0-1 score scale (not truncated)", subtitle,
                    fixed = TRUE))
  # Non-score responses keep a zoomed axis, declared as such.
  traj2 <- traj
  traj2$estimate <- traj2$estimate * 40
  traj2$lower <- traj2$lower * 40
  traj2$upper <- traj2$upper * 40
  d2 <- with_null_device(soilhealth_plot_trajectory(traj2))$value
  expect_equal(attr(d2, "y_axis"), "data_range_zoomed")
  expect_true(grepl("not zero-based",
                    paste(attr(d2, "subtitle"), collapse = " "),
                    fixed = TRUE))
})
