test_that("trajectory returns descriptive unit slopes", {
  d <- make_monitoring_demo()
  tr <- soilhealth_trajectory(d, value_col = "soil_health_index", unit_col = "plot",
                              time_col = "year", group = "treatment")
  expect_equal(nrow(tr@estimates), 10)
  expect_true(all(tr@estimates$n_time == 4))
  expect_true(all(tr@estimates$status %in% c("ok", "perfect_linear_fit")))
  cover <- mean(tr@estimates$slope[tr@estimates$treatment == "Cover"])
  control <- mean(tr@estimates$slope[tr@estimates$treatment == "Control"])
  expect_gt(cover, control)
  expect_true(all(tr@estimates$r_squared > 0.95))
})
