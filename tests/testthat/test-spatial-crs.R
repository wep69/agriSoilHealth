test_that("distance methods reject unprojected geographic coordinates", {
  skip_if_not_installed("sf")
  skip_if_not_installed("gstat")
  d <- data.frame(id = paste0("P", 1:6), lon = -35.70 + (0:5) * 0.001,
                  lat = -6.97 + c(0, 1, 0, 1, 0, 1) * 0.001,
                  z = c(1, 2, 1.4, 2.2, 1.8, 2.6))
  x <- soilhealth_spatial(d, response = "z", coordinates = c("lon", "lat"), crs = 4326)
  expect_error(soilhealth_variogram(x), "projected CRS")
})
