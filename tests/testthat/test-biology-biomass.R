test_that("fumigation extraction requires explicit coefficient and preserves flush", {
  d <- data.frame(sample_id = c("S1", "S2"), fum = c(190, 220), unf = c(60, 70))
  z <- soilhealth_microbial_biomass(d, fumigated_col = "fum", nonfumigated_col = "unf", k = 0.45, element = "C")
  expect_equal(z@estimates$extraction_flush, c(130, 150))
  expect_equal(z@estimates$microbial_biomass, c(130, 150) / 0.45)
  expect_equal(z@metadata$extraction_coefficient, 0.45)
  expect_equal(z@unit, "mg C kg-1")
})

test_that("negative fumigation flush is never silently absolutized", {
  d <- data.frame(sample_id = "S1", fum = 50, unf = 60)
  expect_error(soilhealth_microbial_biomass(d, fumigated_col = "fum", nonfumigated_col = "unf", k = 0.45), "Negative fumigation flush")
  z <- soilhealth_microbial_biomass(d, fumigated_col = "fum", nonfumigated_col = "unf", k = 0.45, negative = "na")
  expect_true(is.na(z@estimates$microbial_biomass))
})
