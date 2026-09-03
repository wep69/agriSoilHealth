test_that("0.6.0 monitoring API remains available", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("0.6.0"))
  api <- c("SoilHealthMonitoring", "soilhealth_baseline", "soilhealth_change",
           "soilhealth_trajectory", "soilhealth_trend", "soilhealth_mdc",
           "soilhealth_change_classify", "soilhealth_monitor")
  expect_true(all(vapply(api, exists, logical(1), mode = "function", inherits = TRUE)))
})

