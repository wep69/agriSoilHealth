test_that("geostatistical validation distinguishes LOOCV from supplied folds", {
  skip_if_not_installed("sf")
  skip_if_not_installed("gstat")
  m <- make_fitted_spatial_object()
  cv <- soilhealth_spatial_cv(m)
  expect_equal(cv@method, "cross_validation")
  expect_equal(cv@metadata$folding, "leave_one_out_not_spatially_blocked")
  expect_true(all(c("rmse", "mae", "mean_error", "prediction_r2", "mean_zscore",
                    "rms_zscore", "coverage_95", "n_validated") %in% cv@diagnostics$metric))
  folds <- rep(1:5, length.out = nrow(m@data))
  cv2 <- soilhealth_spatial_cv(m, folds = folds)
  expect_equal(cv2@metadata$folding, "user_supplied_folds")
})
