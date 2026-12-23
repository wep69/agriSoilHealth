# Phase 3: Bayesian layer (Dirichlet core + optional brms tier).

fase3_data <- function() {
  data.frame(
    unit = rep(paste0("u", 1:12), each = 2),
    trt = rep(c("A", "B"), each = 12),
    score = c(rep(c(0.80, 0.70, 0.75, 0.65, 0.72, 0.68), each = 2),
              rep(c(0.45, 0.50, 0.40, 0.55, 0.48, 0.42), each = 2)),
    stringsAsFactors = FALSE)
}

fase3_scores <- function() {
  data.frame(
    sample_id = rep(paste0("s", 1:8), 3),
    indicator = rep(c("soc", "ph", "agg"), each = 8),
    score = c(seq(0.3, 0.8, length.out = 8),
              seq(0.8, 0.4, length.out = 8),
              rep(c(0.5, 0.6), 4)),
    trt = rep(rep(c("A", "B"), each = 4), 3),
    stringsAsFactors = FALSE)
}

test_that("HDI matches the known normal interval and shortest-interval rule", {
  z <- qnorm(ppoints(20000))
  h <- soilhealth_hdi(z, 0.95)
  expect_equal(unname(h), qnorm(c(0.025, 0.975)), tolerance = 0.01)
  # Skewed draws: HDI is no wider than the equal-tail interval.
  set.seed(1); e <- rexp(20000)
  h2 <- soilhealth_hdi(e, 0.95)
  expect_lte(diff(h2), diff(quantile(e, c(0.025, 0.975), names = FALSE)) + 1e-9)
  expect_warning(soilhealth_hdi(c(1, 2, NA, Inf)), "non-finite")
  expect_error(soilhealth_hdi(numeric()), "non-empty")
  expect_error(soilhealth_hdi(1:10, cred = 1), "cred")
})

test_that("Bayesian bootstrap: unit estimand, posterior labels, ROPE three ways", {
  d <- fase3_data()
  bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                   group = "trt", delta = 0.05, B = 4999,
                                   seed = 3)
  est <- bb@estimates
  expect_equal(est$kind, c("group_mean", "group_mean", "difference"))
  # Observed means are over units (subsample rows averaged first).
  expect_equal(est$observed[1], mean(c(0.80, 0.70, 0.75, 0.65, 0.72, 0.68)))
  expect_equal(est$n_units_a[3], 6L)
  expect_equal(est$n_units_b[3], 6L)
  expect_true(all(est$probability_type ==
                    "posterior_dirichlet_bayes_bootstrap"))
  expect_true(all(grepl("posterior_hdi", est$interval_type)))
  dif <- est[3, ]
  expect_gt(dif$pd, 0.99)
  expect_gt(dif$prob_gt_delta, 0.95)
  # Three-way ROPE partition sums to one.
  expect_equal(dif$prob_gt_delta + dif$prob_rope +
                 dif$prob_lt_minus_delta, 1, tolerance = 1e-9)
  expect_true(is.finite(dif$prob_gt_delta_mc_se))
  expect_equal(nrow(bb@draws), 3L * 4999L)
  # Reproducible under the same seed; caller RNG restored.
  set.seed(42); before <- .Random.seed
  bb2 <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                    group = "trt", delta = 0.05, B = 4999,
                                    seed = 3)
  expect_identical(.Random.seed, before)
  expect_equal(bb2@estimates$lower, est$lower)
})

test_that("Bayesian bootstrap guardrails mirror Phase 1", {
  d <- fase3_data()
  one <- d[d$unit %in% c("u1", "u7", "u8"), ]
  expect_error(soilhealth_bayes_bootstrap(one, value_col = "score",
                                          unit_col = "unit", group = "trt"),
               "At least two")
  bad <- d; bad$score[1] <- Inf
  expect_error(soilhealth_bayes_bootstrap(bad, value_col = "score",
                                          unit_col = "unit", group = "trt"),
               "infinite")
  const <- d; const$score[const$trt == "B"] <- 0.5
  expect_warning(
    bb <- soilhealth_bayes_bootstrap(const, value_col = "score",
                                     unit_col = "unit", group = "trt",
                                     B = 999),
    "constant")
  expect_equal(bb@estimates$status[2], "constant_values")
  expect_equal(bb@estimates$lower[2], bb@estimates$upper[2])
})

test_that("Dirichlet weights: two concentrations, rank interval, guide", {
  sc <- fase3_scores()
  bw <- soilhealth_bayes_weights(sc, concentration = c(10, 50), B = 1999,
                                 seed = 2)
  est <- bw@estimates
  expect_setequal(unique(est$concentration), c(10, 50))
  expect_equal(nrow(est), 16L)
  expect_true(all(est$rank_lower <= est$rank_median &
                    est$rank_median <= est$rank_upper))
  expect_true(all(est$probability_type == "posterior_dirichlet_weights"))
  # More diffuse prior => wider index posterior on average.
  sd10 <- mean(est$posterior_sd[est$concentration == 10])
  sd50 <- mean(est$posterior_sd[est$concentration == 50])
  expect_gt(sd10, sd50)
  guide <- bw@metadata$concentration_guide
  expect_equal(nrow(guide), 2L)
  expect_true(all(diff(guide$approx_weight_sd_equal_weights) < 0))
  expect_error(soilhealth_bayes_weights(sc, concentration = -1),
               "concentration")
})

test_that("Beta proportion posterior is exact and prior is declared", {
  p <- soilhealth_bayes_proportion(7, 10)
  expect_equal(p$posterior_alpha, 8)
  expect_equal(p$posterior_beta, 4)
  expect_equal(p$posterior_mean, 8 / 12)
  expect_equal(pbeta(p$upper, 8, 4) - pbeta(p$lower, 8, 4), 0.95,
               tolerance = 1e-6)
  p2 <- soilhealth_bayes_proportion(7, 10, prior = c(2, 2))
  expect_equal(p2$posterior_mean, 9 / 14)
  expect_error(soilhealth_bayes_proportion(11, 10), "success")
})

test_that("Reference percentile posterior widens with small reference n", {
  skip_if_not_installed("S7")
  ref_data <- data.frame(
    indicator = "soc", value = seq(1, 20, length.out = 20),
    unit = "g/kg", stringsAsFactors = FALSE)
  ref <- soilhealth_reference(ref_data, type = "local", min_n = 5, strata = character(0))
  study <- data.frame(indicator = "soc", value = 15, unit = "g/kg",
                      stringsAsFactors = FALSE)
  bp <- soilhealth_bayes_percentile(study, ref, B = 4999, seed = 1)
  expect_equal(bp$status, "ok")
  expect_equal(bp$reference_n, 20L)
  expect_true(bp$lower < bp$observed_percentile &&
                bp$observed_percentile < bp$upper)
  expect_gt(bp$upper - bp$lower, 0.1)  # finite reference => real width
  expect_equal(bp$probability_type, "posterior_dirichlet_reference")
})

test_that("Uncertainty sources decompose variance and honour switches", {
  sc <- fase3_scores()
  us <- soilhealth_uncertainty_sources(sc, group_col = "trt", B = 999,
                                       seed = 4)
  est <- us@estimates
  expect_true(all(c("measurement", "reference", "scoring", "weights",
                    "units", "interaction_residual", "all_sources") %in%
                    est$source))
  singles <- est[!est$source %in% c("all_sources", "interaction_residual"), ]
  expect_equal(sum(singles$share_of_single_source_variance), 1,
               tolerance = 1e-9)
  total <- est$variance[est$source == "all_sources"]
  resid <- est$variance[est$source == "interaction_residual"]
  expect_equal(sum(singles$variance) + resid, total, tolerance = 1e-12)
  expect_true(all(c("rank_median", "rank_lower", "rank_upper") %in%
                    names(us@metadata$rank_interval)))
  expect_length(us@metadata$source_assumptions, 5L)
  # Switching a source off removes its row and is declared.
  us2 <- soilhealth_uncertainty_sources(
    sc, group_col = "trt", B = 499, seed = 4,
    sources = c(reference = FALSE, scoring = FALSE))
  expect_false(any(c("reference", "scoring") %in% us2@estimates$source))
  expect_setequal(us2@metadata$inactive_sources, c("reference", "scoring"))
  expect_error(soilhealth_uncertainty_sources(sc, sources = c(bogus = TRUE)),
               "sources")
  expect_error(soilhealth_uncertainty_sources(
    sc, sources = c(measurement = FALSE, reference = FALSE,
                    scoring = FALSE, weights = FALSE, units = FALSE)),
    "At least one")
})

test_that("Interpretation table and forest accept Bayesian results labelled", {
  d <- fase3_data()
  bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                   group = "trt", delta = 0.05, B = 4999,
                                   seed = 3)
  tab <- soilhealth_interpretation_table(bb)
  dif <- tab[tab$label == "A - B", ]
  expect_equal(dif$probability_type, "posterior_dirichlet_bayes_bootstrap")
  expect_true(is.finite(dif$pd))
  expect_match(dif$interpretation, "Posterior probability")
  expect_false(grepl("bootstrap frequency", dif$interpretation))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  plotted <- soilhealth_plot_forest(bb@estimates[bb@estimates$kind == "difference", ],
                                    delta = 0.05)
  expect_true(any(grepl("posterior HDI", attr(plotted, "subtitle"))))
})

test_that("brms tier: instructive error without brms; pure logic tested", {
  if (!requireNamespace("brms", quietly = TRUE)) {
    expect_error(
      soilhealth_bayes(score ~ trt,
                       data.frame(score = c(0.4, 0.6), trt = c("A", "B"))),
      "optional Suggests package 'brms'")
  }
  # Prior table declares both scales and the family parameter.
  pt <- agriSoilHealth:::.sh_bayes_prior_table(c(1, 2.5), "beta")
  expect_setequal(unique(pt$prior_scale), c(1, 2.5))
  expect_true(any(grepl("phi", pt$parameter_class)))
  # Draw summary on fabricated draws.
  set.seed(1)
  draws <- list(b_trtB = rnorm(4000, 0.3, 0.1),
                Intercept = rnorm(4000, -0.2, 0.2))
  s <- agriSoilHealth:::.sh_bayes_draw_summary(draws, delta = 0.05)
  expect_equal(nrow(s), 2L)
  expect_gt(s$pd[s$parameter == "b_trtB"], 0.99)
  expect_equal(s$prob_gt_delta + s$prob_rope + s$prob_lt_minus_delta,
               c(1, 1), tolerance = 1e-9)
  expect_true(all(s$probability_type == "posterior_brms_stan"))
  # Diagnostics flags.
  dg <- agriSoilHealth:::.sh_bayes_diagnostics_table(
    c("a", "b", "c"), rhat = c(1.0, 1.05, 1.0),
    ess_bulk = c(2000, 2000, 100), divergences = 3L)
  expect_equal(dg$diagnostic_flag,
               c("ok", "rhat_above_1.01", "ess_bulk_below_400"))
  expect_true(all(dg$divergences == 3L))
})

test_that("brms integration fits a beta model with diagnostics", {
  skip_if_not_installed("brms")
  set.seed(1)
  d <- data.frame(score = c(rbeta(12, 5, 3), rbeta(12, 3, 5), 0, 1),
                  trt = rep(c("A", "B"), each = 13))
  fit <- soilhealth_bayes(score ~ trt, d, prior_scale = c(1, 2.5),
                          delta = 0.05, chains = 2, iter = 1000,
                          warmup = 500, seed = 1)
  expect_setequal(unique(fit@estimates$prior_scale), c(1, 2.5))
  expect_equal(fit@metadata$squeezed_boundary_values, 2L)
  expect_true(all(c("rhat", "ess_bulk", "divergences") %in%
                    names(fit@metadata$diagnostics)))
  expect_equal(fit@metadata$bayes_factor, "not_computed_by_default")
})

test_that("alpha: Jeffreys default declared, alpha = 1 canonical, validated", {
  d <- fase3_data()
  bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                   group = "trt", delta = 0.05, B = 4999,
                                   seed = 3)
  expect_true(all(bb@estimates$alpha == 0.5))
  expect_equal(bb@metadata$alpha, 0.5)
  expect_match(bb@metadata$prior, "alpha = 0.5.*Jeffreys")
  # alpha = 1 reproduces the canonical Rubin posterior: variance of the
  # group-mean draws matches SS / (n (n + 1)) in theory.
  bb1 <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                    group = "trt", delta = 0.05, B = 99999,
                                    seed = 3, alpha = 1)
  expect_true(all(bb1@estimates$alpha == 1))
  expect_match(bb1@metadata$prior, "canonical Rubin")
  z <- c(0.80, 0.70, 0.75, 0.65, 0.72, 0.68); n <- length(z)
  theory_var <- sum((z - mean(z))^2) / (n * (n + 1))
  draws_a <- bb1@draws$estimate[bb1@draws$estimand == "A"]
  expect_equal(var(draws_a), theory_var, tolerance = 0.05)
  expect_equal(mean(draws_a), mean(z), tolerance = 0.01)
  # Jeffreys default is wider than canonical at the same seed/B.
  expect_gt(bb@estimates$posterior_sd[3],
            soilhealth_bayes_bootstrap(d, value_col = "score",
                                       unit_col = "unit", group = "trt",
                                       delta = 0.05, B = 4999, seed = 3,
                                       alpha = 1)@estimates$posterior_sd[3])
  expect_error(soilhealth_bayes_bootstrap(d, value_col = "score",
                                          unit_col = "unit", alpha = 0),
               "alpha")
  expect_error(soilhealth_bayes_bootstrap(d, value_col = "score",
                                          unit_col = "unit", alpha = -1),
               "alpha")
  expect_error(soilhealth_uncertainty_sources(fase3_scores(), alpha = NA),
               "alpha")
  us <- soilhealth_uncertainty_sources(fase3_scores(), group_col = "trt",
                                       B = 499, seed = 4)
  expect_equal(us@metadata$alpha, 0.5)
  expect_match(us@metadata$source_assumptions[["units"]], "alpha = 0.5")
})

test_that("delta reading restricted to differences in table and forest", {
  d <- fase3_data()
  bb <- soilhealth_bayes_bootstrap(d, value_col = "score", unit_col = "unit",
                                   group = "trt", delta = 0.05, B = 4999,
                                   seed = 3)
  tab <- soilhealth_interpretation_table(bb)
  means <- tab[tab$kind == "estimate", ]
  expect_equal(nrow(means), 2L)
  expect_true(all(means$reading == "not_a_difference"))
  expect_true(all(is.na(means$probability)))
  expect_true(all(is.na(means$pd)))
  expect_true(all(grepl("not a difference", means$interpretation)))
  dif <- tab[tab$kind == "difference", ]
  expect_equal(dif$reading, "exceeds_delta")
  expect_true(is.finite(dif$probability))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  plotted <- soilhealth_plot_forest(bb, delta = 0.05)
  expect_true(all(plotted$reading[plotted$kind == "estimate"] ==
                    "not_a_difference"))
  expect_equal(plotted$reading[plotted$kind == "difference"],
               "exceeds_delta")
})
