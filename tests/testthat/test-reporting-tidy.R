test_that("interoperability extraction preserves diagnosis layers", {
  s <- data.frame(sample_id = rep("A", 2), indicator = c("soc", "respiration"), score = c(.8, .2))
  z <- soilhealth_diagnose(s)
  expect_equal(nrow(soilhealth_as_tidy(z)), 1)
  expect_equal(nrow(soilhealth_as_tidy(z, "components")), 2)
  expect_equal(nrow(soilhealth_table(z, "limitations")), 2)
  p <- soilhealth_provenance(z)
  expect_true(all(c("key", "value") %in% names(p)))
})
