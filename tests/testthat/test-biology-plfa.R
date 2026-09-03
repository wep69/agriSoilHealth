test_that("PLFA uses only explicit user marker assignments", {
  d <- data.frame(sample_id = rep(c("S1", "S2"), each = 3), marker = rep(c("M1", "M2", "M3"), 2),
                  abundance = c(2,1,.5, 3,1.2,.8))
  m <- data.frame(marker = c("M1", "M2", "M3"), group = c("bacteria", "fungi", "other"))
  z <- soilhealth_plfa(d, marker_map = m, unit = "nmol g-1")
  s1 <- z@estimates[z@estimates$sample_id == "S1", ]
  expect_equal(unique(s1$total_plfa), 3.5)
  expect_equal(unique(s1$fungal_bacterial_ratio), 0.5)
  expect_true(isTRUE(z@metadata$no_builtin_biomarker_assignments))
})

test_that("ambiguous or missing PLFA marker mappings are explicit", {
  d <- data.frame(sample_id = "S1", marker = "M1", abundance = 2)
  amb <- data.frame(marker = c("M1", "M1"), group = c("bacteria", "fungi"))
  expect_error(soilhealth_plfa(d, marker_map = amb, unit = "nmol g-1"), "one explicit group")
  miss <- data.frame(marker = "M2", group = "bacteria")
  expect_error(soilhealth_plfa(d, marker_map = miss, unit = "nmol g-1"), "Unmapped PLFA")
})

test_that("PLFA marker names cannot be missing", {
  d <- data.frame(sample_id = "S1", marker = NA_character_, abundance = 2)
  m <- data.frame(marker = "M1", group = "bacteria")
  expect_error(soilhealth_plfa(d, marker_map = m, unit = "nmol g-1"), "marker names")
})
