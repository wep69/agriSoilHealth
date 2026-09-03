test_that("screening and redundancy diagnostics are deterministic", {
  set.seed(11)
  n <- 30
  a <- seq(0.1, 0.9, length.out = n)
  b <- pmin(1, pmax(0, a + rnorm(n, 0, 0.01)))
  c <- runif(n)
  d <- data.frame(
    sample_id = rep(paste0("S", seq_len(n)), 3),
    indicator = rep(c("soc", "som", "respiration"), each = n),
    score = c(a, b, c), stringsAsFactors = FALSE
  )
  scr <- soilhealth_screen(d, value_col = "score")
  expect_true(all(scr$eligible))
  red <- soilhealth_redundancy(d, value_col = "score", threshold = 0.9)
  expect_true(any(red$pairs$indicator1 %in% c("soc", "som") & red$pairs$indicator2 %in% c("soc", "som")))
})

test_that("PCA and cluster MDS return typed selections", {
  set.seed(12)
  n <- 40
  z1 <- rnorm(n); z2 <- rnorm(n)
  vals <- list(
    soc = z1 + rnorm(n, 0, 0.1),
    som = z1 + rnorm(n, 0, 0.1),
    aggregate_stability = z2 + rnorm(n, 0, 0.1),
    respiration = 0.5 * z1 + 0.7 * z2 + rnorm(n, 0, 0.2)
  )
  d <- do.call(rbind, lapply(names(vals), function(nm) data.frame(sample_id = paste0("S", seq_len(n)), indicator = nm, score = vals[[nm]], stringsAsFactors = FALSE)))
  p <- soilhealth_mds_pca(d, value_col = "score", corr_threshold = 0.85)
  h <- soilhealth_mds_cluster(d, value_col = "score", corr_threshold = 0.85)
  expect_true(S7::S7_inherits(p, SoilHealthMDS))
  expect_true(S7::S7_inherits(h, SoilHealthMDS))
  expect_gt(nrow(p@selected), 0)
  expect_gt(nrow(h@selected), 0)
  cmp <- soilhealth_mds_compare(pca = p, cluster = h)
  expect_true(cmp$pairwise$jaccard >= 0 && cmp$pairwise$jaccard <= 1)
})

test_that("MDS stability returns inclusion probabilities", {
  set.seed(13)
  n <- 24
  d <- do.call(rbind, lapply(c("soc", "aggregate_stability", "respiration"), function(nm) {
    data.frame(sample_id = paste0("S", seq_len(n)), indicator = nm, score = runif(n), stringsAsFactors = FALSE)
  }))
  st <- soilhealth_mds_stability(d, B = 20, method = "cluster", value_col = "score", seed = 123, corr_threshold = 0.75)
  expect_equal(st$B[1], 20)
  expect_true(all(st$inclusion_probability >= 0 & st$inclusion_probability <= 1))
})

test_that("duplicate sampling-unit/indicator combinations are never silent", {
  d <- data.frame(sample_id = c("S1", "S1", "S2", "S2"), indicator = c("soc", "soc", "soc", "respiration"), score = 1:4 / 4)
  expect_error(soilhealth_redundancy(d, value_col = "score"), "More than one observation")
})

test_that("MDS stability restores the caller RNG state", {
  n <- 20
  d <- do.call(rbind, lapply(c("soc", "aggregate_stability", "respiration"), function(nm) {
    data.frame(sample_id = paste0("S", seq_len(n)), indicator = nm,
      score = seq(0.1, 0.9, length.out = n) + match(nm, c("soc", "aggregate_stability", "respiration")) / 100,
      stringsAsFactors = FALSE)
  }))
  set.seed(999)
  expected <- runif(1)
  set.seed(999)
  invisible(soilhealth_mds_stability(d, B = 20, method = "cluster", value_col = "score", seed = 3, corr_threshold = 0.7))
  observed <- runif(1)
  expect_equal(observed, expected)
})

test_that("factor MDS returns loadings and selected indicators", {
  set.seed(21)
  n <- 80
  latent <- rnorm(n)
  vals <- list(
    soc = 0.9 * latent + rnorm(n, 0, 0.3),
    som = 0.85 * latent + rnorm(n, 0, 0.3),
    aggregate_stability = 0.7 * latent + rnorm(n, 0, 0.5),
    respiration = 0.65 * latent + rnorm(n, 0, 0.5)
  )
  d <- do.call(rbind, lapply(names(vals), function(nm) data.frame(sample_id = paste0("S", seq_len(n)), indicator = nm, score = vals[[nm]], stringsAsFactors = FALSE)))
  f <- soilhealth_mds_factor(d, value_col = "score", factors = 1, corr_threshold = 0.9)
  expect_true(S7::S7_inherits(f, SoilHealthMDS))
  expect_equal(f@method, "factor")
  expect_gt(nrow(f@selected), 0)
  expect_true(is.matrix(f@diagnostics$loadings))
})
