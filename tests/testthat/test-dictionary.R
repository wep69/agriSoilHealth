test_that("data dictionary declares the four required columns", {
  d <- soilhealth_dictionary()
  expect_equal(d$column[d$required], c("sample_id", "indicator", "value", "unit"))
  expect_true(all(c("composite_id", "subsample_id", "depth_unit") %in% d$column))
  expect_equal(d$type[d$column == "depth_unit"], "character")
})
