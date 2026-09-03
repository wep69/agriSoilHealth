test_that("biological functions aggregate only pre-scored indicators", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3),
                  indicator = rep(c("respiration", "microbial_biomass_c", "beta_glucosidase"), 2),
                  score = c(.5,.6,.7, .7,.8,.9))
  z <- soilhealth_biofunction(d)
  expect_true(all(z@estimates$biofunction_score >= 0 & z@estimates$biofunction_score <= 1))
  expect_true(isTRUE(z@metadata$raw_measurements_not_aggregated))
})

test_that("biological function layer rejects raw or out-of-range values", {
  d <- data.frame(sample_id = "S1", indicator = "respiration", score = 240)
  expect_error(soilhealth_biofunction(d), "scores in \\[0, 1\\]")
})
