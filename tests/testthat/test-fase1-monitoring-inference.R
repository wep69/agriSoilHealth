# Phase 1 monitoring/inference regression tests (1.0.1.9001).

test_that("trajectory flags perfect and constant fits without leaking warnings", {
  tr <- data.frame(plot = rep(c("p1", "p2", "p3"), each = 3), time = rep(1:3, 3),
                   y = c(1, 2, 3, 2, 2, 2, 1, 3, 2))
  expect_no_warning(
    out <- soilhealth_trajectory(tr, value_col = "y", unit_col = "plot", time_col = "time")
  )
  est <- out@estimates
  expect_equal(est$status[est$plot == "p1"], "perfect_linear_fit")
  expect_equal(est$status[est$plot == "p2"], "constant_values")
  expect_equal(est$slope[est$plot == "p1"], 1)
})

test_that("MDC declares its basis and zero variance is not an MDC of zero", {
  set.seed(1)
  d <- data.frame(
    plot = rep(paste0("p", 1:8), 2), time = rep(c(2024, 2025), each = 8),
    trt = rep(rep(c("A", "B"), each = 4), 2),
    y = c(rnorm(8, 10, 1), rnorm(8, 10.4, 1))
  )
  md <- soilhealth_mdc(d, value_col = "y", unit_col = "plot", time_col = "time", group = "trt")
  expect_true(all(md@estimates$mdc_basis == "posthoc_observed_sd"))
  md2 <- soilhealth_mdc(d, value_col = "y", unit_col = "plot", time_col = "time",
                        group = "trt", planning_sd = 1)
  expect_true(all(md2@estimates$mdc_basis == "planning_sd"))
  expect_error(
    soilhealth_mdc(d, value_col = "y", unit_col = "plot", time_col = "time", planning_sd = 0),
    "planning_sd"
  )
  flat <- data.frame(plot = rep(paste0("p", 1:6), 2), time = rep(c(2024, 2025), each = 6),
                     y = c(rep(10, 6), rep(11, 6)))
  expect_warning(
    md3 <- soilhealth_mdc(flat, value_col = "y", unit_col = "plot", time_col = "time"),
    "zero variance"
  )
  expect_equal(md3@estimates$status, "zero_variance")
  expect_true(is.na(md3@estimates$minimum_detectable_mean_change))
})

test_that("change classification is three-way and does not hide positive evidence", {
  # Small consistent increase: CI excludes zero but change is below a large
  # planning MDC.
  base <- c(10, 11, 9, 10.5, 9.5, 10.2, 9.8, 10.1)
  d <- data.frame(plot = rep(paste0("p", 1:8), 2), time = rep(c(2024, 2025), each = 8),
                  y = c(base, base + 0.30 + c(-0.02, 0.01, 0, 0.02, -0.01, 0, 0.01, -0.01)))
  md <- soilhealth_mdc(d, value_col = "y", unit_col = "plot", time_col = "time",
                       planning_sd = 2)
  cl <- soilhealth_change_classify(md, direction = "higher_better")
  expect_equal(cl@estimates$change_classification, "improvement_below_mdc_ci_excludes_zero")
  # No change with noise: inconclusive.
  d2 <- data.frame(plot = rep(paste0("p", 1:8), 2), time = rep(c(2024, 2025), each = 8),
                   y = c(base, base + c(0.4, -0.3, 0.2, -0.4, 0.3, -0.2, 0.1, -0.1)))
  cl2 <- soilhealth_change_classify(
    soilhealth_mdc(d2, value_col = "y", unit_col = "plot", time_col = "time"),
    direction = "higher_better"
  )
  expect_equal(cl2@estimates$change_classification, "inconclusive_within_mdc")
})

test_that("compare/effect/contrast work on the repeated-measures demo model", {
  skip_if_not_installed("nlme")
  skip_if_not_installed("emmeans")
  long <- utils::read.csv(
    system.file("extdata", "soilhealth_longitudinal_demo.csv", package = "agriSoilHealth"),
    stringsAsFactors = FALSE
  )
  soc <- long[long$indicator == "soc", ]
  fit <- soilhealth_repeated(soc, response = "value", subject = "plot", time = "time",
                             fixed = ~ treatment * time, correlation = "ar1")
  cmp <- soilhealth_compare(fit, specs = "treatment")
  expect_true(nrow(cmp$emmeans) == 3L)
  expect_true(nrow(cmp$contrasts) == 3L)
  # Treatment-by-time interaction is overwhelming in the demo and must be
  # flagged on the marginal-means output, not lost.
  expect_true(is.finite(cmp$interaction_note) || nzchar(cmp$interaction_note))
  expect_true(all(nzchar(cmp$emmeans$interaction_note)))
  eff <- soilhealth_effect(fit, specs = "treatment")
  expect_true(nrow(eff) == 3L)
  expect_true(all(nzchar(eff$interaction_note)))
  con <- soilhealth_contrast(fit, specs = "treatment", method = "pairwise")
  expect_true(nrow(con) == 3L)
})
