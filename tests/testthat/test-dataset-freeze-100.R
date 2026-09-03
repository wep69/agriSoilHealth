test_that("1.0.0 frozen teaching datasets keep their documented structure", {
  read_ext <- function(name) {
    p <- system.file("extdata", name, package = "agriSoilHealth")
    expect_true(nzchar(p), info = name)
    utils::read.csv(p, stringsAsFactors = FALSE, check.names = FALSE)
  }

  d <- read_ext("soilhealth_demo.csv")
  expect_equal(nrow(d), 144L)
  expect_equal(length(unique(d$sample_id)), 24L)
  expect_equal(length(unique(d$indicator)), 6L)
  expect_true(all(d$site == "SIM_SITE_A"))

  z <- read_ext("soilhealth_longitudinal_demo.csv")
  expect_equal(nrow(z), 432L)
  expect_equal(length(unique(z$plot)), 18L)
  expect_equal(length(unique(z$time)), 4L)
  expect_true(all(z$site == "SIM_LONG_A"))

  s <- read_ext("soilhealth_spatial_demo.csv")
  expect_equal(nrow(s), 100L)
  expect_equal(length(unique(paste(s$x_m, s$y_m))), 100L)
  expect_true(all(s$simulated))

  b <- read_ext("soilhealth_biology_demo.csv")
  expect_equal(nrow(b), 12L)
  expect_equal(length(unique(b$sample_id)), 12L)
  expect_true(all(b$simulated))

  p <- read_ext("soilhealth_plfa_demo.csv")
  expect_equal(nrow(p), 96L)
  expect_equal(anyDuplicated(paste(p$sample_id, p$marker)), 0L)

  m <- read_ext("soilhealth_microbiome_demo.csv")
  expect_equal(nrow(m), 240L)
  expect_equal(anyDuplicated(paste(m$sample_id, m$taxon)), 0L)
  expect_true(all(m$simulated & m$processed_table))

  manifest <- system.file("extdata", "DATASET_MANIFEST_SHA256.txt", package = "agriSoilHealth")
  expect_true(nzchar(manifest))
  expect_equal(length(readLines(manifest, warn = FALSE)), 7L)
})
