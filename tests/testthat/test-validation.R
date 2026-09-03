test_that("demo data report mixed-unit warnings but no structural errors", {
  x <- soilhealth_data(read_demo())
  audit <- soilhealth_validate(x, quiet = TRUE)
  expect_true(any(audit$code == "mixed_units"))
  expect_false(any(audit$severity == "error"))
})

test_that("invalid depth and pH are detected", {
  d <- data.frame(
    sample_id = c("A", "B"), indicator = c("ph", "ph"), value = c(6, 15), unit = "pH",
    depth_top = c(10, 0), depth_bottom = c(5, 10), depth_unit = c("cm", "cm"),
    stringsAsFactors = FALSE
  )
  audit <- soilhealth_qc(d)
  expect_true(any(audit$code == "invalid_depth"))
  expect_true(any(audit$code == "built_in_qc_range"))
})

test_that("depth boundaries require explicit units", {
  d <- data.frame(sample_id = "A", indicator = "ph", value = 6, unit = "pH", depth_top = 0, depth_bottom = 10)
  audit <- soilhealth_validate(d, quiet = TRUE)
  expect_true(any(audit$code == "missing_depth_unit"))
})

test_that("subsample hierarchy is auditable", {
  d <- data.frame(sample_id = "A", subsample_id = "A-1", indicator = "ph", value = 6, unit = "pH")
  audit <- soilhealth_validate(d, quiet = TRUE)
  expect_true(any(audit$code == "subsample_without_composite"))
})

test_that("duplicate measurement keys are reported", {
  d <- data.frame(sample_id = c("A", "A"), indicator = c("ph", "ph"), value = c(6, 6.1), unit = c("pH", "pH"))
  audit <- soilhealth_validate(d, quiet = TRUE)
  expect_true(any(audit$code == "duplicate_measurement_key"))
})

test_that("qc returns structural audit for non-numeric raw data instead of comparing strings", {
  d <- data.frame(sample_id = "A", indicator = "ph", value = "not_numeric", unit = "pH")
  audit <- soilhealth_qc(d)
  expect_true(any(audit$code == "value_not_numeric"))
})
