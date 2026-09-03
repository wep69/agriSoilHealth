test_that("microbiome integration retains processed matrix and descriptive distances", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3), taxon = rep(c("T1", "T2", "T3"), 2),
                  abundance = c(10,5,0, 0,5,10))
  z <- soilhealth_microbiome(d, transform = "relative", distance = "bray_curtis")
  expect_true(S7::S7_inherits(z, SoilHealthBiology))
  expect_equal(rowSums(z@components$community_matrix), c(S1 = 1, S2 = 1), tolerance = 1e-10)
  expect_equal(nrow(z@components$dissimilarity), 1)
  expect_false(z@metadata$raw_sequence_processing)
  expect_false(z@metadata$rarefaction_performed)
})

test_that("microbiome Jaccard uses observed presence absence only", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3), taxon = rep(c("T1", "T2", "T3"), 2),
                  abundance = c(1,1,0, 0,1,1))
  z <- soilhealth_microbiome(d, distance = "jaccard")
  expect_equal(z@components$dissimilarity$distance, 2/3, tolerance = 1e-10)
})
