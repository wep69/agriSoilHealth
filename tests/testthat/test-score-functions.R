test_that("monotone score functions recover anchors", {
  expect_equal(soilhealth_score_more(c(0, 5, 10), 0, 10), c(0, 0.5, 1))
  expect_equal(soilhealth_score_less(c(0, 5, 10), 0, 10), c(1, 0.5, 0))
  expect_true(soilhealth_score_more(8, 0, 10, curve = "logistic") > soilhealth_score_more(2, 0, 10, curve = "logistic"))
})

test_that("optimum, range and fuzzy scoring have explicit geometry", {
  expect_equal(soilhealth_score_optimum(c(5, 6, 7), optimum = 6, tolerance = 1), c(0, 1, 0))
  expect_equal(soilhealth_score_range(c(3, 5, 6, 8), 3, 5, 7, 9), c(0, 1, 1, 0.5))
  expect_equal(soilhealth_score_fuzzy(c(0, 1, 2, 3, 4), 0, 1, 3, 4), c(0, 1, 1, 1, 0))
})

test_that("custom scoring is length checked and clamped", {
  f <- function(x, divisor) x / divisor
  expect_equal(soilhealth_score_custom(c(0, 5, 20), f, divisor = 10), c(0, 0.5, 1))
  expect_error(soilhealth_score_custom(c(1, 2), function(x) 1), "one numeric score")
})

test_that("rule-based scoring leaves unspecified indicators unscored", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  rules <- list(
    soc = list(type = "more", low = 10, high = 25),
    bulk_density = list(type = "less", low = 1.2, high = 1.7),
    ph = list(type = "range", outer_low = 4, ideal_low = 5.5, ideal_high = 6.5, outer_high = 8)
  )
  z <- soilhealth_score(x, method = "rules", rules = rules)
  expect_true(all(z@scores$score_status[z@scores$indicator %in% names(rules)] == "ok"))
  expect_true(all(is.na(z@scores$score[z@scores$indicator == "respiration"])))
})

test_that("rule scoring does not mix units silently", {
  x <- soilhealth_data(read_demo())
  expect_error(
    soilhealth_score(x, method = "rules", rules = list(soc = list(type = "more", low = 10, high = 25))),
    "multiple units"
  )
  z <- soilhealth_score(
    x,
    method = "rules",
    rules = list(soc = list(type = "more", low = 10, high = 25, unit = "g kg-1"))
  )
  expect_true(all(z@scores$score_rule_unit[z@scores$indicator == "soc"] == "g kg-1"))
})

test_that("unknown scoring rule types are rejected", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  expect_error(
    soilhealth_score(x, method = "rules", rules = list(soc = list(type = "mystery", low = 0, high = 1))),
    "Unsupported scoring rule type"
  )
})
