test_that("1.0.0 core workflow integrates data through diagnosis", {
  raw <- read_demo()
  x <- soilhealth_data(raw)
  design <- soilhealth_design(
    x,
    treatment = "treatment",
    block = "block",
    plot = "plot",
    time = "time",
    sample_unit = "plot"
  )
  expect_true(design@repeated)

  xh <- soilhealth_harmonize(x)
  expect_silent(soilhealth_validate(xh, design, quiet = TRUE))

  rules <- list(
    bulk_density = list(type = "less", low = 1.2, high = 1.7, unit = "Mg m-3"),
    soc = list(type = "more", low = 10, high = 25, unit = "g kg-1"),
    aggregate_stability = list(type = "more", low = 30, high = 70, unit = "%"),
    ph = list(type = "range", outer_low = 4.0, ideal_low = 5.5, ideal_high = 6.5, outer_high = 8.0, unit = "pH"),
    electrical_conductivity = list(type = "less", low = 0.1, high = 0.5, unit = "dS m-1"),
    respiration = list(type = "more", low = 30, high = 80, unit = "mg CO2-C kg-1 d-1")
  )
  sc <- soilhealth_score(xh, method = "rules", rules = rules)
  expect_true(all(sc@scores$score_status == "ok"))
  expect_true(all(sc@scores$score >= 0 & sc@scores$score <= 1))

  fun <- soilhealth_functions(sc)
  expect_s3_class(fun@scores, "data.frame")
  expect_true(nrow(fun@scores) > 0)

  idx <- soilhealth_index(sc, method = "weighted_mean", id_col = "sample_id")
  expect_equal(nrow(idx@index), 24L)
  expect_true(all(idx@index$soil_health_index >= 0 & idx@index$soil_health_index <= 1))

  dx <- soilhealth_diagnose(sc, index = idx)
  expect_equal(nrow(dx@diagnosis), 24L)
  expect_true(all(dx@diagnosis$overall_condition == "not_classified_no_thresholds"))
  expect_equal(dx@diagnosis$overall_score, idx@index$soil_health_index)
  expect_true(all(dx@metadata$driver_interpretation == "diagnostic_attribution_not_causal"))

  tab <- soilhealth_as_tidy(dx, "diagnosis")
  expect_s3_class(tab, "data.frame")
  expect_equal(nrow(tab), 24L)
})

test_that("1.0.0 profile-only diagnosis never manufactures an overall index", {
  sc <- data.frame(
    sample_id = rep(c("A", "B"), each = 3),
    indicator = rep(c("soc", "aggregate_stability", "respiration"), 2),
    score = c(0.8, 0.7, 0.6, 0.4, 0.5, 0.3)
  )
  dx <- soilhealth_diagnose(sc)
  expect_true(all(is.na(dx@diagnosis$overall_score)))
  expect_true(all(dx@diagnosis$overall_condition == "profile_only_no_integrated_index"))
})
