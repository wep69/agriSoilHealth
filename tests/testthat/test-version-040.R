test_that("0.4.0 inference API remains available", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("0.4.0"))
  for (nm in c("SoilHealthModel", "soilhealth_model", "soilhealth_mixed", "soilhealth_repeated",
               "soilhealth_splitplot", "soilhealth_anova", "soilhealth_compare", "soilhealth_contrast",
               "soilhealth_effect", "soilhealth_model_diagnostics", "soilhealth_multivariate")) {
    expect_true(exists(nm, where = asNamespace("agriSoilHealth"), inherits = FALSE), info = nm)
  }
})

