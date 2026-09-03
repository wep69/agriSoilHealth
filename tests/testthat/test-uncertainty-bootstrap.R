test_that("cluster bootstrap returns bounded intervals and preserves RNG", {
  d <- data.frame(sample_id = paste0("S", 1:12), treatment = rep(c("Control", "Cover"), each = 6),
                  value = c(1:6, 11:16))
  set.seed(123); before <- .Random.seed
  u <- soilhealth_bootstrap(d, value_col = "value", unit_col = "sample_id", group = "treatment", B = 20, seed = 99)
  expect_true(S7::S7_inherits(u, SoilHealthUncertainty))
  expect_equal(.Random.seed, before)
  expect_equal(nrow(u@draws), 40)
  expect_equal(sort(u@estimates$observed), c(3.5, 13.5))
  expect_true(all(u@estimates$lower <= u@estimates$upper))
})

test_that("bootstrap rejects a unit that belongs to multiple strata", {
  d <- data.frame(sample_id = c("S1", "S1", "S2"), stratum = c("A", "B", "A"), value = 1:3)
  expect_error(soilhealth_bootstrap(d, value_col = "value", unit_col = "sample_id", strata = "stratum", B = 20), "exactly one stratum")
})

test_that("uncertainty is a semantic bootstrap front end", {
  d <- data.frame(sample_id = paste0("S", 1:8), value = 1:8)
  u <- soilhealth_uncertainty(d, value_col = "value", unit_col = "sample_id", B = 20, seed = 3)
  expect_equal(u@method, "cluster_bootstrap_mean")
  expect_equal(u@estimates$observed, 4.5)
})

test_that("score bootstrap preserves indicator level by default", {
  sc <- make_index_scores()
  u <- soilhealth_bootstrap(sc, unit_col = "sample_id", B = 20, seed = 8)
  expect_true("indicator" %in% names(u@estimates))
  expect_equal(sort(unique(u@estimates$indicator)), c("bulk_density", "soc"))
})
