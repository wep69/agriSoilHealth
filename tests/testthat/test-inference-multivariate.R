test_that("classical multivariate analysis constructs one row per analysis unit", {
  id <- paste0("S", 1:18)
  trt <- rep(c("Control", "Cover", "Organic"), 6)
  block <- rep(paste0("B", 1:6), each = 3)
  d <- do.call(rbind, lapply(seq_along(id), function(i) {
    data.frame(sample_id = id[i], indicator = c("soc", "aggregate_stability", "respiration"),
      value = c(12 + i * 0.08 + match(trt[i], c("Control", "Cover", "Organic")) + 0.09 * sin(i * 1.3),
                40 + i * 0.2 + 3 * match(trt[i], c("Control", "Cover", "Organic")) + 0.21 * cos(i * 0.9),
                35 + i * 0.3 + 5 * match(trt[i], c("Control", "Cover", "Organic")) + 0.17 * sin(i * 2.1)),
      treatment = trt[i], block = block[i], stringsAsFactors = FALSE)
  }))
  m <- soilhealth_multivariate(d, id_col = "sample_id", fixed = ~ treatment + block)
  expect_true(S7::S7_inherits(m, SoilHealthModel))
  expect_equal(m@engine, "manova")
  expect_equal(length(m@response), 3)
  expect_equal(nrow(m@analysis_data), 18)
  expect_true(nrow(soilhealth_anova(m, test = "Pillai")) >= 2)
  expect_true(nrow(soilhealth_anova(m, test = "Wilks")) >= 2)
})

test_that("MANOVA duplicate handling is explicit", {
  ii <- seq_len(8)
  d <- data.frame(sample_id = rep(paste0("S", ii), each = 2), indicator = rep(c("a", "b"), 8),
                  value = c(rbind(ii + 0.1 * sin(ii), 1.5 * ii + 0.2 * cos(ii))),
                  treatment = rep(rep(c("A", "B"), 4), each = 2), stringsAsFactors = FALSE)
  bad <- rbind(d, d[1, ])
  expect_error(soilhealth_multivariate(bad, id_col = "sample_id", fixed = ~ treatment), "More than one observation")
  expect_silent(soilhealth_multivariate(bad, id_col = "sample_id", fixed = ~ treatment, duplicate = "mean"))
})

test_that("MANOVA diagnostics do not collapse multivariate residual structure", {
  ii <- seq_len(10)
  d <- data.frame(sample_id = rep(paste0("S", ii), each = 2), indicator = rep(c("a", "b"), 10),
                  value = c(rbind(seq(1, 2, length.out = 10) + 0.03 * sin(ii),
                                  seq(2, 4, length.out = 10) + 0.08 * cos(ii))),
                  treatment = rep(rep(c("A", "B"), each = 5), each = 2), stringsAsFactors = FALSE)
  m <- soilhealth_multivariate(d, id_col = "sample_id", fixed = ~ treatment)
  expect_error(soilhealth_model_diagnostics(m), "response-specific residual diagnostics")
})
