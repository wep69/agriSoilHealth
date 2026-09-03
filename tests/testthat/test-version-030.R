test_that("0.3.0 synthesis layer remains available in 0.4.0", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("0.4.0"))
  expect_true(exists("soilhealth_mds", where = asNamespace("agriSoilHealth"), inherits = FALSE))
  expect_true(exists("soilhealth_functions", where = asNamespace("agriSoilHealth"), inherits = FALSE))
  expect_true(exists("soilhealth_index", where = asNamespace("agriSoilHealth"), inherits = FALSE))
})

