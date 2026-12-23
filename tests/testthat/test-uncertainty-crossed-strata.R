# Regression: explicit strata crossing the summary groups must not permute
# bootstrap means/intervals between groups. Root cause was cross-frame
# matching by first-appearance group codes (.sh_safe_key) instead of group
# values: resampled frames start with whichever group was drawn first, so
# observed/draws/guard/jackknife/support keys disagreed whenever group
# order differed between frames.

crossed_data <- function() {
  # Declared synthetic data: 2 sites x 3 treatments x 6 plots.
  set.seed(42)
  d <- expand.grid(plot = 1:6,
                   treatment = c("Conventional", "Cover", "Compost"),
                   site = c("North", "South"), stringsAsFactors = FALSE)
  base <- c(Conventional = 0.50, Cover = 0.58, Compost = 0.65)
  d$score <- base[d$treatment] + ifelse(d$site == "South", 0.03, 0) +
    rnorm(nrow(d), 0, 0.04)
  d$unit_id <- paste(d$site, d$treatment, d$plot, sep = "-")
  d
}

test_that("crossed strata keep bootstrap mean and interval with their group", {
  d <- crossed_data()
  for (iv in c("studentized", "percentile", "bca")) {
    u <- soilhealth_bootstrap(d, value_col = "score", unit_col = "unit_id",
                              group = "treatment", strata = "site",
                              B = 999, seed = 7, interval = iv)
    e <- u@estimates
    # Bootstrap mean tracks its own group's observed mean (the bug swapped
    # Conventional and Compost, a gap of about 0.14).
    expect_lt(max(abs(e$bootstrap_mean - e$observed)), 0.01)
    expect_true(all(e$lower <= e$observed & e$observed <= e$upper))
    # Summary agrees with the draws grouped by value.
    draw_mean <- tapply(u@draws$estimate, u@draws$treatment, mean)
    expect_equal(e$bootstrap_mean,
                 as.numeric(draw_mean[e$treatment]), tolerance = 1e-12)
    expect_true(all(e$interval_type == iv))
  }
})

test_that("crossed strata with a multi-column group stay aligned", {
  d <- crossed_data()
  u <- soilhealth_bootstrap(d, value_col = "score", unit_col = "unit_id",
                            group = c("treatment", "site"), strata = "site",
                            B = 499, seed = 7)
  e <- u@estimates
  expect_lt(max(abs(e$bootstrap_mean - e$observed)), 0.01)
  expect_true(all(e$lower <= e$observed & e$observed <= e$upper))
})

test_that("guard status follows its group under crossed strata", {
  d <- crossed_data()
  d$score[d$treatment == "Compost"] <- 0.65
  expect_warning(
    u <- soilhealth_bootstrap(d, value_col = "score", unit_col = "unit_id",
                              group = "treatment", strata = "site",
                              B = 499, seed = 7),
    "constant")
  e <- u@estimates
  expect_equal(e$status[e$treatment == "Compost"], "constant_values")
  expect_true(all(e$status[e$treatment != "Compost"] != "constant_values"))
})

test_that("shuffled input rows keep results with their group", {
  d <- crossed_data()
  shuf <- d[rev(seq_len(nrow(d))), ]
  u1 <- soilhealth_bootstrap(d, value_col = "score", unit_col = "unit_id",
                             group = "treatment", strata = "site",
                             B = 999, seed = 7)
  u2 <- soilhealth_bootstrap(shuf, value_col = "score", unit_col = "unit_id",
                             group = "treatment", strata = "site",
                             B = 999, seed = 7)
  e1 <- u1@estimates; e2 <- u2@estimates
  m <- match(e1$treatment, e2$treatment)
  # Assignment is by group value: observed identical, bootstrap means agree
  # within Monte Carlo error. (Bit-identical draws under row shuffling are
  # not claimed: the resampling stream follows input unit/stratum order,
  # as before this fix.)
  expect_equal(e2$observed[m], e1$observed, tolerance = 1e-12)
  expect_lt(max(abs(e2$bootstrap_mean[m] - e1$bootstrap_mean)), 0.01)
  expect_true(all(e2$lower <= e2$observed & e2$observed <= e2$upper))
})

test_that("default strata case is unchanged (pre-fix snapshot)", {
  # Snapshot recorded before the crossed-strata fix, same seed: the fix
  # must not move numbers in the case that already worked.
  d <- crossed_data()
  u <- soilhealth_bootstrap(d, value_col = "score", unit_col = "unit_id",
                            group = "treatment", B = 999, seed = 7)
  e <- u@estimates[order(u@estimates$treatment), ]
  expect_equal(e$treatment, c("Compost", "Conventional", "Cover"))
  expect_equal(e$observed,
               c(0.65256227434227743, 0.51478283943869219,
                 0.61576160653780421), tolerance = 1e-12)
  expect_equal(e$bootstrap_mean,
               c(0.65146603025514194, 0.51463352304484189,
                 0.61597378798831204), tolerance = 1e-12)
  expect_equal(e$bootstrap_sd,
               c(0.014515397436097808, 0.012302668289886022,
                 0.011738215819446739), tolerance = 1e-12)
  expect_equal(e$lower,
               c(0.61696602769459874, 0.48474008430320159,
                 0.58967729174338157), tolerance = 1e-12)
  expect_equal(e$upper,
               c(0.68449899844783813, 0.54267431904903352,
                 0.642669846905356), tolerance = 1e-12)
})

test_that("value key is order-stable and separator-safe across frames", {
  a <- data.frame(g = c("x-1", "x", "1-y", "NA", NA), stringsAsFactors = FALSE)
  b <- a[rev(seq_len(nrow(a))), , drop = FALSE]
  ka <- agriSoilHealth:::.sh_value_key(a, "g")
  kb <- agriSoilHealth:::.sh_value_key(b, "g")
  expect_equal(length(unique(ka)), 5L)
  expect_equal(sort(ka), sort(kb))
  expect_equal(ka, kb[match(a$g, b$g)])
})

test_that("propagate/rank/bayes keep estimands with their group when order varies", {
  d <- crossed_data()
  pipe <- function(z) {
    m <- tapply(z$score, z$treatment, mean)
    if (any(grepl("__b", z$unit_id))) m <- rev(m)
    m
  }
  p <- soilhealth_propagate(d, pipe, unit_col = "unit_id", strata = "site",
                            B = 499, seed = 7)
  expect_lt(max(abs(p@estimates$bootstrap_mean - p@estimates$observed)), 0.01)
  expect_true(all(p@estimates$lower <= p@estimates$observed &
                    p@estimates$observed <= p@estimates$upper))

  shuf <- d[rev(seq_len(nrow(d))), ]
  r <- soilhealth_rank_stability(shuf, group = "treatment",
                                 value_col = "score", unit_col = "unit_id",
                                 B = 499, seed = 7)
  expect_lt(max(abs(r@estimates$bootstrap_mean -
                      r@estimates$observed_mean)), 0.01)
  bb <- soilhealth_bayes_bootstrap(shuf, value_col = "score",
                                   unit_col = "unit_id", group = "treatment",
                                   B = 4999, seed = 7)
  gm <- bb@estimates[bb@estimates$kind == "group_mean", ]
  expect_lt(max(abs(gm$posterior_mean - gm$observed)), 0.01)
  expect_true(all(gm$lower <= gm$observed & gm$observed <= gm$upper))
})
