test_that("diagnosis exposes available weight mass and rejects empty profiles", {
  s <- data.frame(sample_id = c("A", "A", "B", "B"), indicator = c("a", "b", "a", "b"), score = c(.8, .4, .7, NA))
  d <- soilhealth_drivers(s)
  expect_true("available_weight_mass" %in% names(d))
  expect_equal(unique(d$available_weight_mass[d$sample_id == "B"]), .5)
  bad <- data.frame(sample_id = "A", indicator = "a", score = NA_real_)
  expect_error(soilhealth_diagnose(bad), "at least one finite component score")
})
