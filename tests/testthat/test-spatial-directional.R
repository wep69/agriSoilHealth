test_that("directional variograms remain diagnostics until one direction is declared", {
  skip_if_not_installed("sf")
  skip_if_not_installed("gstat")
  x <- make_spatial_object()
  expect_error(
    soilhealth_variogram(x, tol_hor = 22.5),
    "meaningful only when `alpha` is supplied"
  )
  v <- soilhealth_variogram(x, alpha = c(0, 90), tol_hor = 22.5)
  expect_true("dir.hor" %in% names(v@variogram))
  expect_true(length(unique(v@variogram$dir.hor)) > 1L)
  expect_error(
    soilhealth_spatial_model(v, model = "Exp"),
    "multi-direction empirical variogram"
  )
})
