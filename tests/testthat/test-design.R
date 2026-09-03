test_that("repeated plots are identified across time", {
  x <- soilhealth_data(read_demo())
  design <- soilhealth_design(x, treatment = "treatment", block = "block", plot = "plot",
                              time = "time", sample_unit = "plot")
  expect_true(S7::S7_inherits(design, SoilHealthDesign))
  expect_true(design@repeated)
  expect_equal(design@metadata$n_sample_units, 12)
  expect_equal(design@metadata$n_treatments, 3)
})

test_that("unknown design columns fail early", {
  x <- soilhealth_data(read_demo())
  expect_error(soilhealth_design(x, block = "not_a_column"), "Unknown design columns")
})
