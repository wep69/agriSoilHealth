# Phase 1 blocking-correction regression tests (1.0.1.9001).

test_that("singleton stratum is retained, never replaced by other strata", {
  d <- data.frame(
    unit = paste0("u", 1:11),
    stratum = c(rep("a", 5), "rare", rep("b", 5)),
    y = c(1:5, 100, 2:6)
  )
  expect_warning(
    u <- soilhealth_bootstrap(d, value_col = "y", unit_col = "unit",
                              strata = "stratum", B = 99, seed = 1),
    "single unit"
  )
  # The rare unit (y = 100) must appear in every replicate: bootstrap means
  # stay near the observed mean instead of collapsing toward other strata.
  expect_true(all(u@draws$estimate > 5))
  expect_equal(u@estimates$successful_bootstraps, 99L)
})

test_that("propagate keeps singleton-stratum units in every replicate", {
  d <- data.frame(
    unit = paste0("u", 1:11),
    stratum = c(rep("a", 5), "rare", rep("b", 5)),
    y = c(1:5, 100, 2:6)
  )
  expect_warning(
    p <- soilhealth_propagate(d, pipeline = function(z) c(m = mean(z$y)),
                              unit_col = "unit", strata = "stratum",
                              B = 99, seed = 1),
    "single unit"
  )
  expect_true(p@estimates$bootstrap_mean > 5)
  expect_equal(p@estimates$successful_bootstraps, 99L)
})

test_that("dotted group labels never merge distinct groups", {
  d <- data.frame(
    unit = paste0("u", 1:8),
    g1 = c(rep("a.b", 4), rep("a", 4)),
    g2 = c(rep("c", 4), rep("b.c", 4)),
    y = c(rep(0, 4) + c(-0.01, 0, 0.01, 0.02), rep(1, 4) + c(-0.01, 0, 0.01, 0.02))
  )
  u <- soilhealth_bootstrap(d, value_col = "y", unit_col = "unit",
                            group = c("g1", "g2"), B = 99, seed = 1)
  expect_equal(nrow(u@estimates), 2L)
  expect_equal(sort(round(u@estimates$observed, 3)), c(0.005, 1.005))
})

test_that("bootstrap stratifies by group by default and aggregates within units", {
  d <- rbind(
    data.frame(unit = "big", trt = "A", y = rep(0, 100)),
    data.frame(unit = paste0("a", 1:5), trt = "A", y = 1),
    data.frame(unit = paste0("b", 1:6), trt = "B", y = c(0.4, 0.5, 0.6, 0.45, 0.55, 0.5))
  )
  u <- soilhealth_bootstrap(d, value_col = "y", unit_col = "unit",
                            group = "trt", B = 199, seed = 1)
  expect_identical(u@metadata$strata, "trt")
  expect_true(u@metadata$strata_defaulted_from_group)
  # Unit-level estimand: A = (0 + 5 * 1) / 6, not the row mean 5/105.
  expect_equal(u@estimates$observed[u@estimates$trt == "A"], 5 / 6)
  expect_equal(u@estimates$n_units, c(6L, 6L))
  expect_true(all(u@estimates$interval_type == "studentized"))
})

test_that("guardrails error or flag instead of manufacturing certainty", {
  one <- data.frame(unit = c("u1", "u2", "u3"), trt = c("A", "B", "B"), y = c(1, 2, 3))
  expect_error(
    suppressWarnings(soilhealth_bootstrap(one, value_col = "y", unit_col = "unit", group = "trt", B = 99)),
    "At least two experimental units"
  )
  all_na <- data.frame(unit = paste0("u", 1:4), trt = rep(c("A", "B"), each = 2), y = NA_real_)
  expect_error(
    soilhealth_bootstrap(all_na, value_col = "y", unit_col = "unit", group = "trt", B = 99),
    "No finite"
  )
  inf <- data.frame(unit = paste0("u", 1:4), trt = rep(c("A", "B"), each = 2), y = c(1, Inf, 2, 3))
  expect_error(
    soilhealth_bootstrap(inf, value_col = "y", unit_col = "unit", group = "trt", B = 99),
    "cannot be infinite"
  )
  const <- data.frame(unit = paste0("u", 1:8), trt = rep(c("A", "B"), each = 4),
                      y = c(rep(0.5, 4), c(0.4, 0.5, 0.6, 0.5)))
  expect_warning(
    u <- soilhealth_bootstrap(const, value_col = "y", unit_col = "unit", group = "trt", B = 99, seed = 1),
    "constant"
  )
  expect_equal(u@estimates$status[u@estimates$trt == "A"], "constant_values")
})

test_that("interval types are available and labelled", {
  d <- data.frame(unit = paste0("u", 1:12), trt = rep(c("A", "B"), each = 6),
                  y = c(0.38, 0.42, 0.40, 0.44, 0.39, 0.41,
                        0.58, 0.62, 0.60, 0.64, 0.59, 0.61))
  for (iv in c("studentized", "percentile", "bca")) {
    u <- soilhealth_bootstrap(d, value_col = "y", unit_col = "unit", group = "trt",
                              B = 499, seed = 1, interval = iv)
    expect_true(all(u@estimates$interval_type == iv))
    expect_true(all(u@estimates$lower < u@estimates$observed &
                    u@estimates$observed < u@estimates$upper))
  }
  expect_error(
    soilhealth_bootstrap(d, value_col = "y", unit_col = "unit", group = "trt",
                         statistic = "median", interval = "studentized", B = 99),
    "studentized"
  )
})

test_that("probabilities carry delta, Monte Carlo error, and an honest label", {
  d <- data.frame(unit = paste0("u", 1:12), trt = rep(c("A", "B"), each = 6),
                  y = c(0.38, 0.42, 0.40, 0.44, 0.39, 0.41,
                        0.58, 0.62, 0.60, 0.64, 0.59, 0.61))
  sup <- soilhealth_superiority(d, group = "trt", value_col = "y", unit_col = "unit",
                                B = 999, seed = 1, delta = 0.05)
  expect_equal(sup$probability_a_better, 0)
  expect_equal(sup$probability_a_better_by_delta, 0)
  expect_true(is.finite(sup$probability_a_better_mc_se))
  expect_identical(sup$probability_type, "bootstrap_frequency_not_posterior")
  expect_error(
    soilhealth_superiority(d, group = "trt", value_col = "y", unit_col = "unit", delta = -1),
    "delta"
  )
  rk <- soilhealth_rank_stability(d, group = "trt", value_col = "y", unit_col = "unit",
                                  B = 499, seed = 1)
  expect_equal(sum(rk@estimates$probability_best), 1)
  expect_true(all(is.finite(rk@estimates$probability_best_mc_se)))
})

test_that("tied groups share probability_best credit", {
  d <- data.frame(unit = paste0("u", 1:8), trt = rep(c("A", "B"), each = 4),
                  y = rep(c(0.4, 0.5, 0.6, 0.5), 2))
  rk <- soilhealth_rank_stability(d, group = "trt", value_col = "y", unit_col = "unit",
                                  B = 499, seed = 3)
  expect_equal(sum(rk@estimates$probability_best), 1, tolerance = 1e-9)
  expect_true(all(rk@estimates$probability_best < 1))
})

test_that("ranking aggregates subsamples and rejects singleton groups", {
  d <- rbind(
    data.frame(unit = "big", trt = "A", y = rep(0, 50)),
    data.frame(unit = paste0("a", 1:5), trt = "A", y = 1),
    data.frame(unit = paste0("b", 1:6), trt = "B", y = 0.5 + c(-0.05, 0, 0.05, -0.02, 0.02, 0))
  )
  rk <- soilhealth_rank_stability(d, group = "trt", value_col = "y", unit_col = "unit",
                                  B = 199, seed = 1)
  expect_equal(rk@estimates$observed_mean[rk@estimates$group == "A"], 5 / 6)
  one <- data.frame(unit = c("u1", "u2", "u3"), trt = c("A", "B", "B"), y = c(1, 2, 3))
  expect_error(
    soilhealth_rank_stability(one, group = "trt", value_col = "y", unit_col = "unit", B = 99),
    "At least two experimental units"
  )
})

test_that("index zero available weight is NA with status; unknown weights error", {
  sc <- data.frame(sample_id = rep(c("s1", "s2"), each = 2),
                   indicator = rep(c("soc", "ph"), 2),
                   score = c(0.5, NA, 0.6, 0.7))
  expect_warning(
    idx <- soilhealth_index(sc, weights = c(soc = 0, ph = 1), min_features = 1),
    "zero-weight"
  )
  expect_true(is.na(idx@index$soil_health_index[1]))
  expect_false(is.nan(idx@index$soil_health_index[1]))
  expect_equal(idx@index$index_status[1], "zero_available_weight")
  expect_error(
    soilhealth_index(sc, weights = c(soc = 1, ph = 1, zzz = 1)),
    "unknown features"
  )
})

test_that("score intervals are truncated to [0, 1] and truncation is declared", {
  # Highly skewed scores near 1: the studentized endpoint exceeds 1.
  d <- data.frame(unit = paste0("u", 1:12), trt = rep(c("A", "B"), each = 6),
                  y = c(0.99, 0.98, 0.99, 0.97, 0.99, 0.60,
                        0.40, 0.42, 0.41, 0.43, 0.40, 0.42))
  u <- soilhealth_bootstrap(d, value_col = "y", unit_col = "unit", group = "trt",
                            B = 999, seed = 1)
  expect_true(all(u@estimates$lower >= 0 & u@estimates$upper <= 1))
  a <- u@estimates[u@estimates$trt == "A", ]
  expect_true(a$interval_truncated_to_support)
  expect_true(grepl("interval_truncated_to_support", a$status))
  # Non-score responses are never truncated.
  d2 <- d; d2$y <- d2$y * 100
  u2 <- soilhealth_bootstrap(d2, value_col = "y", unit_col = "unit", group = "trt",
                             B = 499, seed = 1)
  expect_true(all(!u2@estimates$interval_truncated_to_support))
  expect_true(u2@estimates$upper[u2@estimates$trt == "A"] > 90)
})

test_that("probability 0 or 1 reports an upper-bound MC-SE, never silent zero", {
  d <- data.frame(unit = paste0("u", 1:12), trt = rep(c("A", "B"), each = 6),
                  y = c(0.38, 0.42, 0.40, 0.44, 0.39, 0.41,
                        0.58, 0.62, 0.60, 0.64, 0.59, 0.61))
  sup <- soilhealth_superiority(d, group = "trt", value_col = "y", unit_col = "unit",
                                B = 999, seed = 1, delta = 0.05)
  expect_equal(sup$probability_a_better, 0)
  expect_equal(sup$probability_a_better_mc_se, 1 / 999)
  expect_identical(sup$probability_a_better_mc_se_type, "upper_bound_1_over_B")
  expect_equal(sup$probability_a_better_by_delta_mc_se, 1 / 999)
  rk <- soilhealth_rank_stability(d, group = "trt", value_col = "y", unit_col = "unit",
                                  B = 499, seed = 1)
  expect_true(all(rk@estimates$probability_best_mc_se > 0))
  expect_true(all(rk@estimates$probability_best_mc_se_type == "upper_bound_1_over_B"))
  expect_equal(rk@estimates$probability_best_mc_se, rep(1 / 499, 2))
})

test_that("median percentile interval warns about expected undercoverage", {
  d <- data.frame(unit = paste0("u", 1:12), trt = rep(c("A", "B"), each = 6),
                  y = c(0.38, 0.42, 0.40, 0.44, 0.39, 0.41,
                        0.58, 0.62, 0.60, 0.64, 0.59, 0.61))
  expect_warning(
    u <- soilhealth_bootstrap(d, value_col = "y", unit_col = "unit", group = "trt",
                              statistic = "median", B = 499, seed = 1),
    "undercover"
  )
  expect_true(all(u@estimates$interval_type == "percentile"))
})
