test_that("analysis plan recognises longitudinal experimental structure", {
  x <- soilhealth_data(read_demo())
  d <- soilhealth_design(x, treatment = "treatment", block = "block", plot = "plot",
                         time = "time", sample_unit = "plot")
  p <- soilhealth_plan(x, d)
  expect_true(S7::S7_inherits(p, SoilHealthPlan))
  expect_true(p@design_summary$repeated)
  expect_true(any(grepl("soilhealth_repeated|repeated", p@recommendations, ignore.case = TRUE)))
  expect_true(any(grepl("reference population", p@recommendations, fixed = TRUE)))
})

test_that("inferred design is disclosed", {
  p <- soilhealth_plan(soilhealth_data(read_demo()))
  expect_true(p@design_summary$inferred)
  expect_true(any(grepl("inferred", p@warnings, ignore.case = TRUE)))
})
