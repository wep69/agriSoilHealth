test_that("empirical percentiles are bounded and row aligned", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_local(x)
  p <- soilhealth_percentile(x, ref)
  expect_equal(nrow(p), nrow(x@data))
  expect_true(all(p$percentile[p$status == "ok"] >= 0 & p$percentile[p$status == "ok"] <= 1))
  expect_true(all(p$reference_n[p$status == "ok"] == 24))
})

test_that("reference scoring respects more and less directions", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_local(x)
  z <- soilhealth_score_reference(x, ref)
  soc <- z[z$indicator == "soc", ]
  bd <- z[z$indicator == "bulk_density", ]
  expect_true(all(soc$score >= 0 & soc$score <= 1))
  expect_true(all(bd$score >= 0 & bd$score <= 1))
  expect_true(all(soc$direction == "more"))
  expect_true(all(bd$direction == "less"))
})

test_that("reference distributions do not manufacture optima", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_local(x)
  z <- soilhealth_score_reference(x, ref)
  ph <- z[z$indicator == "ph", ]
  expect_true(all(is.na(ph$score)))
  expect_true(all(ph$score_status == "direction_requires_explicit_rule"))
})

test_that("central percentile scorer stores provenance", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_group(x, group = "treatment", reference = "Conventional")
  z <- soilhealth_score(x, reference = ref)
  expect_true(S7::S7_inherits(z, SoilHealthScores))
  expect_equal(z@scoring, "percentile")
  expect_equal(z@reference$type, "group")
  expect_equal(z@metadata$n_total, 144)
})

test_that("study values can be converted to a harmonised reference unit during percentile scoring", {
  raw <- soilhealth_data(read_demo())
  ref <- soilhealth_reference_local(soilhealth_harmonize(raw))
  p <- soilhealth_percentile(raw, ref)
  soc <- raw@data$indicator == "soc"
  bd <- raw@data$indicator == "bulk_density"
  expect_true(all(p$status[soc | bd] == "ok"))
  expect_true(all(!is.na(p$percentile[soc | bd])))
})

test_that("invalid empirical direction overrides are rejected", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_local(x)
  expect_error(soilhealth_score_reference(x, ref, direction = "optimum"), "must be `more` or `less`")
})
