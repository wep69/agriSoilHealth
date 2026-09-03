test_that("default registry covers all foundation domains", {
  reg <- soilhealth_indicators()
  expect_true(all(c("physical", "chemical", "carbon", "biological", "microbiological", "inherent") %in% unique(reg$domain)))
  expect_true(all(c("name", "preferred_unit", "unit_dimension", "direction", "functions", "context") %in% names(reg)))
})

test_that("custom indicators can be session-registered", {
  z <- soilhealth_indicator(
    name = "custom_lab_marker", domain = "biological", functions = "biological_activity",
    unit = "custom_unit", unit_dimension = "custom_dimension", direction = "more",
    description = "A user-defined laboratory marker."
  )
  soilhealth_register(z)
  expect_true("custom_lab_marker" %in% soilhealth_indicators(names_only = TRUE))
})

test_that("function map is long and traceable", {
  fm <- soilhealth_function_map()
  expect_true(nrow(fm) > nrow(soilhealth_indicators()))
  expect_true(all(c("indicator", "domain", "function_name") %in% names(fm)))
})
