test_that("long-format spatial data require an explicit indicator filter when locations repeat across indicators", {
  skip_if_not_installed("sf")
  base <- make_spatial_demo()[1:12, ]
  a <- data.frame(sample_id = base$sample_id, indicator = "soc", value = base$soc_score,
                  x_m = base$x_m, y_m = base$y_m)
  b <- data.frame(sample_id = base$sample_id, indicator = "structure", value = base$structure_score,
                  x_m = base$x_m, y_m = base$y_m)
  d <- rbind(a, b)
  expect_error(soilhealth_spatial(d, response = "value", coordinates = c("x_m", "y_m"), crs = 31985), "one response observation per coordinate pair")
  x <- soilhealth_spatial(d, response = "value", coordinates = c("x_m", "y_m"), crs = 31985, indicator = "soc")
  expect_equal(nrow(x@data), 12)
  expect_equal(x@metadata$indicator, "soc")
})
