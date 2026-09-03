test_that("fixed-effect models preserve the declared analysis unit", {
  d <- make_cross_sectional()
  des <- soilhealth_design(d, treatment = "treatment", block = "block", plot = "plot", sample_unit = "plot")
  m <- soilhealth_model(d, design = des, indicator = "soc")
  expect_true(S7::S7_inherits(m, SoilHealthModel))
  expect_equal(m@engine, "lm")
  expect_match(m@formula, "treatment")
  expect_match(m@formula, "block")
  expect_equal(nrow(m@analysis_data), 18)
  expect_true(all(c("term", "Df") %in% names(m@anova)))
})

test_that("fixed-effect inference rejects silent repeated observations", {
  d <- make_cross_sectional()
  d2 <- rbind(d, d[1, ])
  des <- soilhealth_design(d2, treatment = "treatment", block = "block", plot = "plot", sample_unit = "plot")
  expect_error(soilhealth_model(d2, design = des, indicator = "soc"), "More than one response")

  long <- rbind(transform(d, time = 1), transform(d, time = 2, value = value + 0.4))
  des2 <- soilhealth_design(long, treatment = "treatment", block = "block", plot = "plot", time = "time", sample_unit = "plot")
  expect_true(des2@repeated)
  expect_error(soilhealth_model(long, design = des2, indicator = "soc"), "Repeated observations")
})

test_that("model source requires one indicator or one function", {
  d <- make_cross_sectional()
  d2 <- rbind(d, transform(d, indicator = "respiration", value = value * 3, unit = "mg CO2-C kg-1 d-1"))
  expect_error(soilhealth_model(d2, fixed = ~ treatment + block, sample_unit = "plot"), "More than one indicator")
  expect_silent(soilhealth_model(d2, indicator = "soc", fixed = ~ treatment + block, sample_unit = "plot"))
})

test_that("sequential, marginal, and descriptive diagnostics are available", {
  d <- make_cross_sectional()
  m <- soilhealth_model(d, indicator = "soc", fixed = ~ treatment + block, sample_unit = "plot")
  a1 <- soilhealth_anova(m, type = "sequential")
  a2 <- soilhealth_anova(m, type = "marginal")
  dg <- soilhealth_model_diagnostics(m)
  expect_true(nrow(a1) >= 2)
  expect_true(nrow(a2) >= 2)
  expect_true(all(c("metrics", "observations", "notes") %in% names(dg)))
  expect_equal(nrow(dg$observations), nrow(d))
  expect_false(any(grepl("pass|fail", tolower(dg$notes))))
})

test_that("scores, functions, and indices can be modelled without losing their level", {
  d <- make_cross_sectional()
  scdf <- transform(d, score = pmin(1, pmax(0, (value - 10) / 6)), score_status = "ok")
  sc <- SoilHealthScores(scores = scdf, scoring = "test", reference = list(), metadata = list())
  ms <- soilhealth_model(sc, indicator = "soc", fixed = ~ treatment + block, sample_unit = "plot")
  expect_equal(ms@response, "score")

  fs <- data.frame(sample_id = d$plot, function_name = "carbon_cycling", function_score = scdf$score,
                   treatment = d$treatment, block = d$block, stringsAsFactors = FALSE)
  fm <- data.frame(function_name = "carbon_cycling", indicator = "soc", weight = 1, stringsAsFactors = FALSE)
  fo <- SoilHealthFunctions(scores = fs, mapping = fm, method = "weighted_mean", metadata = list())
  mf <- soilhealth_model(fo, fixed = ~ treatment + block, sample_unit = "sample_id")
  expect_equal(mf@response, "function_score")

  ix <- data.frame(sample_id = d$plot, soil_health_index = scdf$score, n_features = 3L,
                   completeness = 1, treatment = d$treatment, block = d$block, stringsAsFactors = FALSE)
  io <- SoilHealthIndex(index = ix, method = "weighted_mean", weights = data.frame(), metadata = list())
  mi <- soilhealth_model(io, fixed = ~ treatment + block, sample_unit = "sample_id")
  expect_equal(mi@response, "soil_health_index")
})


test_that("automatic formulas omit design terms without estimable information", {
  d <- transform(make_cross_sectional(), time = 2027)
  des <- soilhealth_design(d, treatment = "treatment", block = "block", plot = "plot",
                           time = "time", sample_unit = "plot", repeated = FALSE)
  m <- soilhealth_model(d, design = des, indicator = "soc")
  expect_match(m@formula, "treatment")
  expect_match(m@formula, "block")
  expect_false(grepl("time", m@formula, fixed = TRUE))
})

test_that("factorial fixed-effect specifications preserve interactions", {
  d <- expand.grid(block = paste0("B", 1:6), management = c("Conventional", "Cover"),
                   amendment = c("None", "Compost"), KEEP.OUT.ATTRS = FALSE,
                   stringsAsFactors = FALSE)
  d$plot <- paste(d$block, d$management, d$amendment, sep = "-")
  d$indicator <- "soc"
  d$unit <- "g kg-1"
  d$value <- 11 + 0.7 * (d$management == "Cover") + 0.5 * (d$amendment == "Compost") +
    0.35 * (d$management == "Cover" & d$amendment == "Compost") +
    as.numeric(factor(d$block)) * 0.04 + 0.02 * sin(seq_len(nrow(d)) * 1.2)
  m <- soilhealth_model(d, indicator = "soc", fixed = ~ management * amendment + block,
                        sample_unit = "plot")
  expect_match(m@formula, "management \\* amendment")
  expect_true(any(grepl("management:amendment", m@anova$term, fixed = TRUE)))
})
