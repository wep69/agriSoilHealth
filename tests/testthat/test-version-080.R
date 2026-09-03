test_that("0.8.0 biological API is available", {
  api <- c("SoilHealthBiology", "soilhealth_biology", "soilhealth_respiration",
           "soilhealth_microbial_biomass", "soilhealth_enzymes", "soilhealth_plfa",
           "soilhealth_diversity", "soilhealth_microbiome", "soilhealth_biofunction")
  expect_true(all(vapply(api, exists, logical(1), mode = "function", inherits = TRUE)))
})
