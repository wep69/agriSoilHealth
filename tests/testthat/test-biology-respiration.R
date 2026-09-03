test_that("respiration conversion respects carbon basis mass and time", {
  d <- data.frame(sample_id = c("S1", "S2"), co2 = c(12, 15), mass = 50, hours = 24, mbc = c(300, 375))
  z <- soilhealth_respiration(d, co2_col = "co2", soil_mass_col = "mass", duration_col = "hours", biomass_c_col = "mbc")
  expect_equal(z@estimates$respiration, c(240, 300), tolerance = 1e-10)
  expect_equal(z@estimates$qco2, c(0.8, 0.8), tolerance = 1e-10)
  mol <- transform(d, co2 = co2 * 44/12)
  z2 <- soilhealth_respiration(mol, co2_col = "co2", soil_mass_col = "mass", duration_col = "hours", co2_basis = "CO2")
  expect_equal(z2@estimates$respiration, c(240, 300), tolerance = 1e-10)
})

test_that("respiration rejects nonpositive incubation support", {
  d <- data.frame(sample_id = "S1", co2 = 12, mass = 0, hours = 24)
  expect_error(soilhealth_respiration(d, co2_col = "co2", soil_mass_col = "mass", duration_col = "hours"), "mass")
})
