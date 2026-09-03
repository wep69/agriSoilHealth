test_that("diagnostic drivers decompose attained score and deficit without causal claims", {
  s <- data.frame(sample_id = rep("A", 2), indicator = c("soc", "respiration"), score = c(.8, .2))
  d <- soilhealth_drivers(s, weights = c(soc = .75, respiration = .25))
  expect_equal(sum(d$weight), 1)
  expect_equal(sum(d$attained_contribution), .65)
  expect_equal(sum(d$limiting_pressure), .35)
  expect_true(all(d$interpretation == "diagnostic_attribution_not_causal"))
})
