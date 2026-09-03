test_that("one-at-a-time sensitivity records deterministic scenarios", {
  s <- soilhealth_sensitivity(2, "multiplier", c(0.5, 1, 1.5), function(x, value) c(result = x * value))
  expect_equal(s@method, "one_at_a_time")
  expect_equal(s@estimates$scenario_range, 2)
  expect_false(s@metadata$stochastic)
})

test_that("weight sensitivity keeps sampled weights normalized and indices bounded", {
  sc <- make_index_scores()
  u <- soilhealth_weight_sensitivity(sc, method = "weighted_mean", id_col = "sample_id", B = 20, concentration = 40, seed = 5)
  wd <- u@metadata$weight_draws
  sums <- tapply(wd$weight, wd$replicate, sum)
  expect_equal(as.numeric(sums), rep(1, 20), tolerance = 1e-12)
  expect_true(all(u@draws$soil_health_index >= 0 & u@draws$soil_health_index <= 1))
  expect_equal(length(unique(u@draws$replicate)), 20)
  expect_true(all(c("scenario_lower", "scenario_upper", "scenario_range") %in% names(u@estimates)))
  expect_false(any(c("lower", "upper") %in% names(u@estimates)))
  expect_identical(u@metadata$interval_type, "sensitivity_quantile_not_confidence")
})

test_that("scoring-rule sensitivity preserves scenario identity", {
  d <- data.frame(sample_id = paste0("S", 1:6), indicator = "soc", value = 10:15, unit = "g kg-1")
  rulesets <- list(
    conservative = list(soc = list(type = "more", low = 10, high = 20, unit = "g kg-1")),
    permissive = list(soc = list(type = "more", low = 8, high = 16, unit = "g kg-1"))
  )
  u <- soilhealth_scoring_sensitivity(d, rulesets)
  expect_equal(sort(unique(u@draws$scenario)), c("conservative", "permissive"))
  expect_true(all(u@estimates$n_scenarios == 2))
  expect_true(any(u@estimates$scenario_range > 0))
})

test_that("reference sensitivity distinguishes empirical reference scenarios", {
  d <- data.frame(sample_id = paste0("S", 1:12), treatment = rep(c("Control", "Cover"), each = 6),
                  indicator = "soc", value = c(10:15, 14:19), unit = "g kg-1")
  r1 <- soilhealth_reference_group(d, group = "treatment", reference = "Control", strata = NULL, min_n = 3)
  r2 <- soilhealth_reference_group(d, group = "treatment", reference = "Cover", strata = NULL, min_n = 3)
  u <- soilhealth_reference_sensitivity(d, list(control = r1, cover = r2))
  expect_equal(sort(unique(u@draws$scenario)), c("control", "cover"))
  expect_true(all(u@estimates$n_scenarios == 2))
  expect_false(u@metadata$stochastic)
})
