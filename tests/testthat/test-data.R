test_that("soilhealth_data constructs a typed object", {
  raw <- read_demo()
  x <- soilhealth_data(raw)
  expect_true(S7::S7_inherits(x, SoilHealthData))
  expect_equal(nrow(x@data), 144)
  expect_equal(length(unique(x@data$indicator)), 6)
  expect_equal(soilhealth_metadata(x)$n_samples, 24)
  expect_true(all(x@data$depth_unit == "cm"))
  expect_true(all(x@data$composite_id == x@data$sample_id))
})

test_that("required columns are enforced", {
  raw <- read_demo()
  expect_error(soilhealth_data(raw[, setdiff(names(raw), "unit")]), "Unknown required columns")
})

test_that("aliases are normalised when recognised", {
  d <- data.frame(sample_id = "A", indicator = "soil_organic_carbon", value = 15, unit = "g/kg")
  x <- soilhealth_data(d)
  expect_equal(x@data$indicator, "soc")
  expect_equal(x@data$unit, "g kg-1")
})

test_that("factor measurements are converted through labels rather than integer codes", {
  d <- data.frame(sample_id = c("A", "B"), indicator = c("ph", "ph"),
                  value = factor(c("5.5", "6.2")), unit = c("pH", "pH"))
  x <- soilhealth_data(d)
  expect_equal(x@data$value, c(5.5, 6.2))
})
