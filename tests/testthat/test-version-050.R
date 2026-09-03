test_that("0.5.0 uncertainty API remains available", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("0.5.0"))
  api <- c("SoilHealthUncertainty", "soilhealth_bootstrap", "soilhealth_uncertainty", "soilhealth_propagate",
           "soilhealth_sensitivity", "soilhealth_weight_sensitivity", "soilhealth_reference_sensitivity",
           "soilhealth_scoring_sensitivity", "soilhealth_rank_stability", "soilhealth_superiority")
  expect_true(all(vapply(api, exists, logical(1), mode = "function", inherits = TRUE)))
})

