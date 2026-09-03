test_that("stable release reports version 1.0.0", {
  expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "1.0.0")
})
