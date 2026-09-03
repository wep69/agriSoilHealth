test_that("monitor produces time summaries and paired changes", {
  d <- make_monitoring_demo()
  m <- soilhealth_monitor(d, value_col = "soil_health_index", unit_col = "plot",
                          time_col = "year", group = "treatment",
                          baseline_time = 2022, followup_time = 2025)
  expect_true(S7::S7_inherits(m, SoilHealthMonitoring))
  expect_equal(nrow(m@estimates), 8)
  expect_true(all(m@estimates$n_units == 5))
  expect_equal(nrow(m@changes), 10)
  expect_equal(length(unique(m@estimates$year)), 4)
})
