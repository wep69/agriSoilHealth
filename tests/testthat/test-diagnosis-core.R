test_that("diagnosis remains profile-only without explicit index", {
  s <- data.frame(sample_id = rep(c("A", "B"), each = 3),
                  indicator = rep(c("soc", "respiration", "aggregate_stability"), 2),
                  score = c(.8, .4, .7, .6, .3, .5))
  z <- soilhealth_diagnose(s)
  expect_s3_class(z@diagnosis, "data.frame")
  expect_true(all(is.na(z@diagnosis$overall_score)))
  expect_true(all(z@diagnosis$overall_condition == "profile_only_no_integrated_index"))
  expect_equal(z@metadata$driver_interpretation, "diagnostic_attribution_not_causal")
})
