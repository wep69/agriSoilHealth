test_that("pipeline propagation reruns complete deterministic estimands", {
  d <- data.frame(sample_id = paste0("S", 1:10), treatment = rep(c("A", "B"), each = 5), value = c(1:5, 6:10))
  pipe <- function(z) c(overall = mean(z$value), difference = mean(z$value[z$treatment == "B"]) - mean(z$value[z$treatment == "A"]))
  set.seed(55); before <- .Random.seed
  u <- soilhealth_propagate(d, pipe, unit_col = "sample_id", strata = "treatment", B = 20, seed = 12)
  expect_equal(.Random.seed, before)
  expect_true(S7::S7_inherits(u, SoilHealthUncertainty))
  expect_equal(sort(u@estimates$estimand), c("difference", "overall"))
  expect_equal(u@estimates$observed[u@estimates$estimand == "difference"], 5)
  expect_equal(length(unique(u@draws$replicate)), 20)
})

test_that("pipeline propagation enforces stable estimand names", {
  d <- data.frame(sample_id = paste0("S", 1:8), value = 1:8)
  bad <- function(z) {
    if (mean(z$value) > 4.5) c(a = mean(z$value), b = 1) else c(a = mean(z$value))
  }
  expect_error(soilhealth_propagate(d, bad, unit_col = "sample_id", B = 20, seed = 7, min_success = 0.5), "same estimand names")
})
