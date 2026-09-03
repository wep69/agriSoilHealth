test_that("diagnostic explanations remain non-causal", {
  s <- data.frame(sample_id = rep("A", 2), indicator = c("soc", "respiration"), score = c(.8, .2))
  z <- soilhealth_diagnose(s)
  e <- soilhealth_explain(z)
  expect_match(e$explanation, "No integrated index was supplied")
  expect_match(e$explanation, "not causal effects")
})
