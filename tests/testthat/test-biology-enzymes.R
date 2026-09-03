test_that("enzyme profiles map processes without cross-unit aggregation", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 4),
                  enzyme = rep(c("beta_glucosidase", "nag", "phosphatase", "arylsulfatase"), 2),
                  activity = c(.9,.5,1.2,.3, 1.1,.6,1.4,.4))
  z <- soilhealth_enzymes(d, unit = "umol pNP g-1 h-1")
  expect_true(all(c("carbon_acquisition", "nitrogen_acquisition", "phosphorus_acquisition", "sulfur_acquisition") %in% z@estimates$process))
  expect_true(isTRUE(z@metadata$no_cross_unit_aggregation))
})

test_that("enzyme process aggregation requires compatible units", {
  d <- data.frame(sample_id = c("S1", "S1"), enzyme = c("E1", "E2"), activity = c(1, 2), unit = c("U1", "U2"))
  m <- data.frame(enzyme = c("E1", "E2"), process = c("C", "C"))
  expect_error(soilhealth_enzymes(d, unit_col = "unit", method = "assay_A", mapping = m, aggregate_process = TRUE), "units differ")
  d$unit <- "U1"
  z <- soilhealth_enzymes(d, unit_col = "unit", method = "assay_A", mapping = m, aggregate_process = TRUE)
  expect_equal(z@estimates$activity, 3)
})

test_that("enzyme aggregation requires analytical method provenance", {
  d <- data.frame(sample_id = c("S1", "S1"), enzyme = c("E1", "E2"), activity = c(1, 2))
  m <- data.frame(enzyme = c("E1", "E2"), process = c("C", "C"))
  expect_error(soilhealth_enzymes(d, unit = "U1", mapping = m, aggregate_process = TRUE), "Declare `method_col` or scalar `method`")
})
