make_spatial_demo <- function() {
  path <- system.file("extdata", "soilhealth_spatial_demo.csv", package = "agriSoilHealth")
  utils::read.csv(path, stringsAsFactors = FALSE)
}

make_spatial_object <- function() {
  skip_if_not_installed("sf")
  d <- make_spatial_demo()
  soilhealth_spatial(d, response = "soil_health_index", coordinates = c("x_m", "y_m"), crs = 31985)
}

make_fitted_spatial_object <- function() {
  skip_if_not_installed("sf")
  skip_if_not_installed("gstat")
  x <- make_spatial_object()
  v <- soilhealth_variogram(x)
  soilhealth_spatial_model(v, model = "Exp")
}
