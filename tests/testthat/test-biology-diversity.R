test_that("alpha diversity is descriptive and numerically correct", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 4), taxon = rep(paste0("T", 1:4), 2),
                  abundance = c(10,4,2,1, 5,5,5,5))
  z <- soilhealth_diversity(d)
  s2 <- z@estimates[z@estimates$sample_id == "S2", ]
  expect_equal(s2$richness, 4)
  expect_equal(s2$shannon, log(4), tolerance = 1e-10)
  expect_equal(s2$simpson, 0.75, tolerance = 1e-10)
  expect_equal(s2$inverse_simpson, 4, tolerance = 1e-10)
  expect_equal(s2$pielou, 1, tolerance = 1e-10)
  expect_false(z@metadata$rarefaction_performed)
})

test_that("diversity rejects duplicate features and negative abundances", {
  d <- data.frame(sample_id = c("S1", "S1"), taxon = c("T1", "T1"), abundance = c(2, 3))
  expect_error(soilhealth_diversity(d), "one abundance")
  d <- data.frame(sample_id = c("S1", "S1"), taxon = c("T1", "T2"), abundance = c(2, -1))
  expect_error(soilhealth_diversity(d), "non-negative")
})

test_that("diversity requires explicit nonempty feature names", {
  d <- data.frame(sample_id = c("S1", "S1"), taxon = c("T1", ""), abundance = c(2, 3))
  expect_error(soilhealth_diversity(d), "Feature or taxon names")
})
