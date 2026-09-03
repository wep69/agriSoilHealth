test_that("baseline and paired change preserve monitoring units", {
  d <- make_monitoring_demo()
  b <- soilhealth_baseline(d, value_col = "soil_health_index", unit_col = "plot",
                           time_col = "year", group = c("treatment", "block"), baseline_time = 2022)
  expect_true(S7::S7_inherits(b, SoilHealthMonitoring))
  expect_equal(nrow(b@baseline), 10)
  expect_true(all(b@baseline$baseline_time == 2022))

  ch <- soilhealth_change(d, value_col = "soil_health_index", unit_col = "plot",
                          time_col = "year", group = "treatment",
                          baseline_time = 2022, followup_time = 2025)
  expect_equal(nrow(ch@changes), 10)
  expect_equal(ch@changes$change_absolute, ch@changes$followup_value - ch@changes$baseline_value)
  expect_true(all(ch@changes$followup_time == 2025))
})

test_that("relative change is explicit when baseline equals zero", {
  d <- data.frame(plot = c("P1", "P1", "P2", "P2"), year = c(1,2,1,2), value = c(0,1,2,3))
  ch <- soilhealth_change(d, value_col = "value", unit_col = "plot", time_col = "year")
  expect_true(is.na(ch@changes$change_relative[ch@changes$plot == "P1"]))
  expect_equal(ch@changes$change_status[ch@changes$plot == "P1"], "baseline_zero_relative_undefined")
})
