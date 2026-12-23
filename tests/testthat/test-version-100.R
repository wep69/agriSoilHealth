test_that("package version is at least the stable 1.0.0 release", {
  expect_true(utils::packageVersion("agriSoilHealth") >= package_version("1.0.0"))
})
