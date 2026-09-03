make_index_scores <- function() {
  data.frame(
    sample_id = rep(paste0("S", 1:8), each = 3),
    indicator = rep(c("soc", "aggregate_stability", "respiration"), 8),
    score = c(rbind(seq(0.2, 0.9, length.out = 8), seq(0.3, 0.85, length.out = 8), seq(0.25, 0.95, length.out = 8))),
    stringsAsFactors = FALSE
  )
}

test_that("equal and explicit weighted indices are bounded", {
  d <- make_index_scores()
  z <- soilhealth_index_linear(d)
  expect_true(S7::S7_inherits(z, SoilHealthIndex))
  expect_true(all(z@index$soil_health_index >= 0 & z@index$soil_health_index <= 1))
  w <- c(soc = 0.5, aggregate_stability = 0.3, respiration = 0.2)
  zw <- soilhealth_index_linear(d, weights = w)
  expect_false(isTRUE(all.equal(z@index$soil_health_index, zw@index$soil_health_index)))
})

test_that("data-driven weights sum to one", {
  d <- make_index_scores()
  we <- soilhealth_weights(d, method = "entropy")
  wp <- soilhealth_weights(d, method = "pca")
  expect_equal(sum(we$weight), 1, tolerance = 1e-10)
  expect_equal(sum(wp$weight), 1, tolerance = 1e-10)
  expect_true(all(we$weight >= 0))
  expect_true(all(wp$weight >= 0))
})

test_that("PCA, entropy, fuzzy and TOPSIS synthesis return typed indices", {
  d <- make_index_scores()
  a <- soilhealth_index_pca(d)
  b <- soilhealth_index_entropy(d)
  c <- soilhealth_index_fuzzy(d)
  t <- soilhealth_index_topsis(d)
  expect_true(all(vapply(list(a, b, c, t), function(z) S7::S7_inherits(z, SoilHealthIndex), logical(1))))
  cmp <- soilhealth_index_compare(pca = a, entropy = b, topsis = t)
  expect_equal(nrow(cmp$pairwise), 3)
})

test_that("custom index output must remain a bounded score", {
  d <- make_index_scores()
  z <- soilhealth_index_custom(d, function(x) mean(x))
  expect_true(all(z@index$soil_health_index >= 0 & z@index$soil_health_index <= 1))
  expect_error(soilhealth_index_custom(d, function(x) 2), "finite value in \\[0, 1\\]")
})

test_that("linear synthesis reproduces exact arithmetic means", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 2), indicator = rep(c("a", "b"), 2), score = c(0.2, 0.8, 0.6, 1.0))
  z <- soilhealth_index_linear(d)
  expect_equal(z@index$soil_health_index, c(0.5, 0.8), tolerance = 1e-12)
})

test_that("TOPSIS identifies simple ideal and anti-ideal alternatives", {
  d <- data.frame(sample_id = rep(c("best", "worst"), each = 2), indicator = rep(c("a", "b"), 2), score = c(1, 1, 0, 0))
  z <- soilhealth_index_topsis(d)
  expect_equal(z@index$soil_health_index, c(1, 0), tolerance = 1e-12)
})

test_that("entropy assigns no information weight to a constant feature", {
  d <- data.frame(sample_id = rep(paste0("S", 1:5), each = 2), indicator = rep(c("constant", "variable"), 5), score = c(rbind(rep(0, 5), seq(0, 1, length.out = 5))))
  w <- soilhealth_weights(d, method = "entropy")
  expect_lt(w$weight[w$feature == "constant"], 1e-8)
  expect_gt(w$weight[w$feature == "variable"], 1 - 1e-8)
})

test_that("integrated synthesis rejects duplicate unit-feature rows", {
  d <- data.frame(sample_id = c("S1", "S1", "S1"), indicator = c("a", "a", "b"), score = c(0.2, 0.3, 0.8))
  expect_error(soilhealth_index_linear(d), "one score per sampling-unit/feature")
})

test_that("geometric integrated index preserves exact zero", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 2), indicator = rep(c("a", "b"), 2), score = c(0, 0.8, 0.6, 1.0))
  z <- soilhealth_index(d, method = "geometric")
  expect_equal(z@index$soil_health_index[1], 0)
})
