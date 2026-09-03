test_that("explicit index and uncertainty alignment cannot be ignored silently", {
  s <- data.frame(sample_id = rep(c("A", "B"), each = 2), indicator = rep(c("soc", "respiration"), 2), score = c(.8, .4, .6, .3))
  bad_index <- data.frame(sample_id = "A", soil_health_index = .6)
  expect_error(soilhealth_diagnose(s, index = bad_index), "missing diagnosis identifier")
  bad_unc <- data.frame(group = c("A", "B"), lower = c(.4, .3), upper = c(.8, .7))
  expect_error(soilhealth_diagnose(s, uncertainty = bad_unc), "does not contain the diagnosis identifier")
})
