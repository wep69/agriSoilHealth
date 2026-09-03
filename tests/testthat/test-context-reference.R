test_that("context audit reports canonical interpretation fields", {
  x <- soilhealth_data(read_demo())
  z <- soilhealth_context(x)
  expect_true(all(c("texture", "depth_unit", "soil_class") %in% z$variable))
  expect_true(all(z$available[z$variable %in% c("texture", "depth_unit", "soil_class")]))
  expect_error(soilhealth_context(x, require = "not_present"), "Required context")
})

test_that("local reference requires explicit unit harmonisation when needed", {
  x <- soilhealth_data(read_demo())
  expect_error(soilhealth_reference_local(x), "one compatible unit")
  y <- soilhealth_harmonize(x)
  ref <- soilhealth_reference_local(y)
  expect_true(S7::S7_inherits(ref, SoilHealthReference))
  expect_true(all(ref@summary$eligible))
  expect_true(all(ref@summary$n == 24))
})

test_that("group reference selects only the declared reference management", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_group(x, group = "treatment", reference = "Conventional")
  expect_equal(ref@metadata$n_reference_samples, 8)
  expect_true(all(ref@summary$n == 8))
  expect_equal(ref@type, "group")
})

test_that("benchmark filters indicator and context", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_local(x)
  b <- soilhealth_benchmark(ref, indicator = "soc", context = list(texture = "clay_loam"))
  expect_equal(nrow(b), 1)
  expect_equal(b$indicator, "soc")
  expect_true(b$eligible)
})

test_that("external reference types preserve their declared provenance", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ext <- x@data[x@data$treatment == "Conventional", , drop = FALSE]
  for (tp in c("paired", "historical", "user")) {
    ref <- soilhealth_reference(x, type = tp, reference_data = ext)
    expect_equal(ref@type, tp)
    expect_equal(ref@metadata$type, tp)
    expect_equal(ref@metadata$n_reference_samples, 8)
  }
})

test_that("reference strata below min_n remain visible but ineligible", {
  x <- soilhealth_harmonize(soilhealth_data(read_demo()))
  ref <- soilhealth_reference_local(x, min_n = 100)
  expect_true(all(!ref@summary$eligible))
  p <- soilhealth_percentile(x, ref)
  expect_true(all(is.na(p$percentile)))
  expect_true(all(p$status == "insufficient_reference"))
})
