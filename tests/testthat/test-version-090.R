test_that("0.9.0 diagnosis and reporting API remains available", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("0.9.0"))
  api <- c("SoilHealthDiagnosis", "SoilHealthReport", "soilhealth_diagnose",
           "soilhealth_drivers", "soilhealth_limiting", "soilhealth_explain",
           "soilhealth_provenance", "soilhealth_as_tidy", "soilhealth_table",
           "soilhealth_plot", "soilhealth_report", "soilhealth_dashboard", "soilhealth_export")
  expect_true(all(vapply(api, exists, logical(1), mode = "function", inherits = TRUE)))
})

