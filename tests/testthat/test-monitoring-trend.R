test_that("independent cross-sectional trend uses lm", {
  d <- make_cross_time_demo()
  tr <- soilhealth_trend(d, value_col = "soil_health_index", unit_col = "sample_id",
                         time_col = "year", method = "auto")
  expect_equal(tr@metadata$engine, "lm")
  expect_true(any(tr@estimates$term == ".sh_monitor_time"))
  expect_gt(tr@estimates$estimate[tr@estimates$term == ".sh_monitor_time"], 0)
})

test_that("ordinary lm rejects repeatedly observed units", {
  d <- make_monitoring_demo()
  expect_error(
    soilhealth_trend(d, value_col = "soil_health_index", unit_col = "plot",
                     time_col = "year", method = "lm"),
    "Repeated monitoring units"
  )
})

test_that("mixed longitudinal trend retains treatment by time interaction", {
  skip_if_not_installed("nlme")
  d <- make_monitoring_demo()
  tr <- soilhealth_trend(d, value_col = "soil_health_index", unit_col = "plot",
                         time_col = "year", group = "treatment",
                         method = "mixed", correlation = "independent")
  expect_equal(tr@metadata$engine, "mixed")
  expect_true(any(grepl("treatment.*sh_monitor_time|sh_monitor_time.*treatment", tr@estimates$term)))
})
