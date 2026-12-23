test_that("minimum detectable change is a paired group-level quantity", {
  d <- make_monitoring_demo()
  md <- soilhealth_mdc(d, value_col = "soil_health_index", unit_col = "plot",
                       time_col = "year", group = "treatment",
                       baseline_time = 2022, followup_time = 2025,
                       alpha = 0.05, power = 0.8)
  expect_true(S7::S7_inherits(md, SoilHealthMonitoring))
  expect_true(all(md@estimates$n_pairs == 5))
  expect_true(all(md@estimates$minimum_detectable_mean_change >= 0))
  expect_true(all(md@estimates$status == "ok"))

  ctrl_change <- md@changes$change_absolute[md@changes$treatment == "Control"]
  expected <- stats::power.t.test(
    n = length(ctrl_change), delta = NULL, sd = stats::sd(ctrl_change),
    sig.level = 0.05, power = 0.8, type = "paired", alternative = "two.sided"
  )$delta
  got <- md@estimates$minimum_detectable_mean_change[md@estimates$treatment == "Control"]
  expect_equal(got, abs(expected), tolerance = 1e-10)

  cl <- soilhealth_change_classify(md, direction = "higher_better")
  expect_true("change_classification" %in% names(cl@estimates))
  expect_true(all(cl@estimates$change_classification %in% c("improvement_exceeds_mdc", "improvement_below_mdc_ci_excludes_zero", "inconclusive_within_mdc", "degradation_below_mdc_ci_excludes_zero", "degradation_exceeds_mdc")))
})
