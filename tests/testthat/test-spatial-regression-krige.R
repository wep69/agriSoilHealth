test_that("regression kriging requires prediction covariates on newdata", {
  skip_if_not_installed("sf")
  skip_if_not_installed("gstat")
  x <- make_spatial_object()
  v <- soilhealth_variogram(x, formula = soil_health_index ~ soc_score)
  m <- soilhealth_spatial_model(v, model = "Exp")
  g <- soilhealth_spatial_grid(m, cellsize = 20)
  expect_false("soc_score" %in% names(g))
  expect_error(
    soilhealth_krige(m, newdata = g, formula = soil_health_index ~ soc_score),
    "lacks kriging predictor column"
  )
  g$soc_score <- mean(x@data$soc_score)
  k <- soilhealth_krige(m, newdata = g, formula = soil_health_index ~ soc_score)
  expect_true(all(c("prediction", "prediction_variance", "prediction_se") %in% names(k@predictions)))
})
