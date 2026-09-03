test_that("harmonisation removes compatible mixed units", {
  x <- soilhealth_data(read_demo())
  y <- soilhealth_harmonize(x)
  soc_units <- unique(y@data$unit[y@data$indicator == "soc"])
  bd_units <- unique(y@data$unit[y@data$indicator == "bulk_density"])
  expect_equal(soc_units, "g kg-1")
  expect_equal(bd_units, "Mg m-3")
  audit <- soilhealth_validate(y, quiet = TRUE)
  expect_false(any(audit$code == "mixed_units" & audit$indicator %in% c("soc", "bulk_density")))
})

test_that("depth selection respects explicit depth units", {
  x <- soilhealth_data(read_demo())
  y <- soilhealth_depth(x, 0, 10, unit = "cm", mode = "exact")
  expect_equal(nrow(y@data), nrow(x@data))
  expect_equal(y@data$value, x@data$value)

  d <- data.frame(sample_id = c("A", "B"), indicator = c("ph", "ph"), value = c(6, 6.1),
                  unit = c("pH", "pH"), depth_top = c(0, 0), depth_bottom = c(0.1, 10),
                  depth_unit = c("m", "cm"))
  z <- soilhealth_depth(d, 0, 10, unit = "cm", mode = "exact")
  expect_equal(nrow(z), 2)
})

test_that("method provenance can be set without silent overwrite", {
  d <- data.frame(sample_id = "A", indicator = "ph", value = 6, unit = "pH", method = "old")
  y <- soilhealth_method(d, "ph", "new", overwrite = FALSE)
  expect_equal(y$method, "old")
  z <- soilhealth_method(d, "ph", "new", overwrite = TRUE)
  expect_equal(z$method, "new")
})
