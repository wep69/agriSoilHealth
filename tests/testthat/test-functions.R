test_that("registry mapping expands indicators to multiple soil functions", {
  d <- data.frame(
    sample_id = rep(c("S1", "S2"), each = 3),
    indicator = rep(c("soc", "aggregate_stability", "respiration"), 2),
    score = c(0.8, 0.7, 0.6, 0.9, 0.8, 0.7),
    score_status = "ok", treatment = rep(c("A", "B"), each = 3), stringsAsFactors = FALSE
  )
  f <- soilhealth_functions(d)
  expect_true(S7::S7_inherits(f, SoilHealthFunctions))
  expect_true("carbon_cycling" %in% f@scores$function_name)
  expect_true("soil_structure" %in% f@scores$function_name)
  expect_equal(anyDuplicated(paste(f@scores$sample_id, f@scores$function_name)), 0L)
})

test_that("custom function mappings and multifunctionality work", {
  d <- data.frame(
    sample_id = rep(c("S1", "S2"), each = 3),
    indicator = rep(c("i1", "i2", "i3"), 2),
    score = c(0.9, 0.8, 0.7, 0.6, 0.5, 0.4), stringsAsFactors = FALSE
  )
  m <- rbind(
    soilhealth_function("structure", c("i1", "i2"), c(2, 1)),
    soilhealth_function("biology", c("i2", "i3"))
  )
  f <- soilhealth_function_score(d, mapping = m)
  expect_equal(nrow(f@scores), 4)
  mf <- soilhealth_multifunction(f, threshold = 0.6)
  expect_equal(nrow(mf), 2)
  expect_true(all(mf$multifunction_fraction >= 0 & mf$multifunction_fraction <= 1))
  pr <- soilhealth_function_profile(f)
  expect_true(all(c("mean", "sd", "median") %in% names(pr)))
})

test_that("MDS can restrict soil-function aggregation", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3), indicator = rep(c("soc", "aggregate_stability", "respiration"), 2), score = runif(6), stringsAsFactors = FALSE)
  mds <- SoilHealthMDS(
    selected = data.frame(indicator = c("soc", "respiration")),
    candidates = data.frame(indicator = c("soc", "aggregate_stability", "respiration")),
    method = "cluster", stability = data.frame(), diagnostics = list(), metadata = list()
  )
  f <- soilhealth_functions(d, mds = mds)
  expect_false(any(grepl("aggregate_stability", f@scores$indicators, fixed = TRUE)))
})

test_that("function aggregation rejects duplicate identifier-indicator rows", {
  d <- data.frame(sample_id = c("S1", "S1", "S1"), indicator = c("soc", "soc", "respiration"), score = c(0.5, 0.6, 0.7))
  expect_error(soilhealth_functions(d), "one score per identifier-indicator")
})

test_that("function weights give an exact weighted mean", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 2), indicator = rep(c("a", "b"), 2), score = c(0.2, 0.8, 0.6, 1.0))
  m <- soilhealth_function("f1", c("a", "b"), weights = c(3, 1))
  f <- soilhealth_function_score(d, mapping = m)
  expect_equal(f@scores$function_score, c(0.35, 0.70), tolerance = 1e-12)
})

test_that("geometric function aggregation preserves a zero limiting score", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 2), indicator = rep(c("a", "b"), 2), score = c(0, 0.8, 0.6, 1.0))
  m <- soilhealth_function("f1", c("a", "b"))
  f <- soilhealth_function_score(d, mapping = m, method = "geometric")
  expect_equal(f@scores$function_score[1], 0)
})
