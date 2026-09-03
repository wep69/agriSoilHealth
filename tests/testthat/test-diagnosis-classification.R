test_that("diagnosis has no universal categorical thresholds", {
  s <- data.frame(sample_id = "A", indicator = "soc", score = .62)
  z <- soilhealth_diagnose(s)
  expect_equal(z@components$condition, "not_classified_no_thresholds")
  expect_equal(z@metadata$threshold_source, "none_no_universal_classification")
  z2 <- soilhealth_diagnose(s, thresholds = c(.5, .8), labels = c("low", "moderate", "high"))
  expect_equal(z2@components$condition, "moderate")
  expect_equal(z2@metadata$threshold_source, "user_supplied")
})
