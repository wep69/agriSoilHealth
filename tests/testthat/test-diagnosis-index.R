test_that("diagnosis uses only an explicitly supplied integrated index", {
  s <- data.frame(sample_id = rep(c("A", "B"), each = 2), indicator = rep(c("soc", "respiration"), 2),
                  score = c(.8, .6, .5, .3))
  idx <- soilhealth_index(s, method = "weighted_mean", id_col = "sample_id")
  z <- soilhealth_diagnose(s, index = idx)
  expect_equal(z@diagnosis$overall_score, idx@index$soil_health_index)
  expect_true(all(grepl("^explicit_", z@diagnosis$overall_basis)))
  expect_true(all(z@diagnosis$index_completeness == 1))
})
