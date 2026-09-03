test_that("rank stability recognizes a clearly superior management", {
  d <- data.frame(sample_id = paste0("S", 1:18), treatment = rep(c("A", "B", "C"), each = 6),
                  value = c(seq(0.30, 0.35, length.out = 6), seq(0.50, 0.55, length.out = 6), seq(0.80, 0.85, length.out = 6)))
  u <- soilhealth_rank_stability(d, group = "treatment", value_col = "value", unit_col = "sample_id", B = 20, seed = 2)
  expect_equal(u@estimates$observed_rank[u@estimates$group == "C"], 1)
  expect_equal(u@estimates$probability_best[u@estimates$group == "C"], 1)
})

test_that("block bootstrap preserves paired treatment structure", {
  d <- expand.grid(block = paste0("B", 1:6), treatment = c("Control", "Cover"), KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  d$plot <- paste(d$block, d$treatment, sep = "-")
  d$value <- ifelse(d$treatment == "Cover", 0.75, 0.45) + rep(seq(-0.02, 0.02, length.out = 6), 2)
  u <- soilhealth_rank_stability(d, group = "treatment", value_col = "value", unit_col = "plot", block = "block", B = 20, seed = 4)
  expect_equal(u@method, "block_rank_bootstrap")
  expect_equal(u@estimates$probability_best[u@estimates$group == "Cover"], 1)
  sup <- soilhealth_superiority(d, group = "treatment", value_col = "value", unit_col = "plot", block = "block", reference_group = "Control", B = 20, seed = 4)
  expect_equal(sup$group_a, "Cover")
  expect_equal(sup$probability_a_better, 1)
  expect_true(sup$lower > 0)
})

test_that("ranking rejects multiple outcomes per analysis unit", {
  d <- expand.grid(sample_id = paste0("S", 1:6), indicator = c("soc", "bulk_density"), KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  d$treatment <- rep(c("A", "A", "A", "B", "B", "B"), 2)
  d$value <- seq_len(nrow(d)) / nrow(d)
  expect_error(soilhealth_rank_stability(d, group = "treatment", value_col = "value", unit_col = "sample_id", B = 20), "one outcome per analysis unit")
})
