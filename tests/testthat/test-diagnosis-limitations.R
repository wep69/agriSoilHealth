test_that("limiting components are ranked by weighted deficit", {
  s <- data.frame(sample_id = rep("A", 3), indicator = c("a", "b", "c"), score = c(.9, .2, .4))
  z <- soilhealth_limiting(s, top_n = 2, threshold = .5)
  expect_equal(nrow(z), 2)
  expect_equal(z$component[1], "b")
  expect_true(all(z$below_threshold))
})

test_that("diagnosis rejects duplicated identifier-component scores", {
  s <- data.frame(sample_id = c("A", "A"), indicator = c("soc", "soc"), score = c(.7, .8))
  expect_error(soilhealth_diagnose(s), "one score per identifier-component")
})
