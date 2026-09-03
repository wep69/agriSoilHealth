test_that("core unit conversions are numerically exact", {
  expect_equal(soilhealth_convert(1.3, "g cm-3", "Mg m-3", dimension = "bulk_density"), 1.3, tolerance = 1e-12)
  expect_equal(soilhealth_convert(1.5, "%", "g kg-1", dimension = "mass_fraction"), 15, tolerance = 1e-12)
  expect_equal(soilhealth_convert(10, "cmolc kg-1", "mmolc kg-1"), 100, tolerance = 1e-12)
  expect_equal(soilhealth_convert(1, "dS/m", "mS cm-1"), 1, tolerance = 1e-12)
  expect_equal(soilhealth_convert(10, "cm", "m", dimension = "length"), 0.1, tolerance = 1e-12)
})

test_that("incompatible unit dimensions fail", {
  expect_error(soilhealth_convert(1, "MPa", "g kg-1"), "compatible dimension")
  expect_error(soilhealth_convert(1, "unknown", "g kg-1"), "Unsupported source unit")
})
