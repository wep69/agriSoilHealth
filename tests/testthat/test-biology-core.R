test_that("biological long data preserve explicit sample indicator semantics", {
  d <- data.frame(sample_id = c("S1", "S1", "S2", "S2"),
                  indicator = rep(c("respiration", "microbial_biomass_c"), 2),
                  value = c(100, 300, 120, 340),
                  unit = rep(c("mg CO2-C kg-1 d-1", "mg kg-1"), 2),
                  method = "declared")
  z <- soilhealth_biology(d, strict_registry = TRUE)
  expect_true(S7::S7_inherits(z, SoilHealthBiology))
  expect_equal(nrow(z@estimates), 4)
  expect_true(all(!is.na(z@estimates$canonical_indicator)))
})

test_that("biological duplicates require an explicit replicate key", {
  d <- data.frame(sample_id = c("S1", "S1"), indicator = c("respiration", "respiration"),
                  value = c(100, 101), unit = "mg CO2-C kg-1 d-1")
  expect_error(soilhealth_biology(d), "replicate_col")
  d$replicate <- 1:2
  expect_silent(soilhealth_biology(d, replicate_col = "replicate"))
})


test_that("biological layer rejects registered non-biological indicators", {
  d <- data.frame(sample_id = "S1", indicator = "soc", value = 12, unit = "g kg-1")
  expect_error(soilhealth_biology(d), "non-biological")
})
