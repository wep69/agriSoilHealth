test_that("0.7.0 spatial API remains available", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("0.7.0"))
  api <- c("SoilHealthSpatial", "soilhealth_spatial", "soilhealth_spatial_autocorrelation",
           "soilhealth_variogram", "soilhealth_spatial_model", "soilhealth_spatial_grid",
           "soilhealth_krige", "soilhealth_spatial_cv", "soilhealth_hotspots", "soilhealth_map")
  expect_true(all(vapply(api, exists, logical(1), mode = "function", inherits = TRUE)))
})

