make_longitudinal <- function() {
  d <- expand.grid(plot = paste0("P", 1:18), time = 1:4, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  base <- data.frame(plot = paste0("P", 1:18), block = rep(paste0("B", 1:6), each = 3),
                     treatment = rep(c("Control", "Cover", "Organic"), 6), stringsAsFactors = FALSE)
  d <- merge(d, base, by = "plot", sort = FALSE)
  d$indicator <- "soc"; d$unit <- "g kg-1"
  te <- c(Control = 0, Cover = 1.1, Organic = 1.8)[d$treatment]
  slope <- c(Control = 0.05, Cover = 0.30, Organic = 0.45)[d$treatment]
  d$value <- 12.5 + te + slope * d$time + as.numeric(factor(d$block)) * 0.07 + seq_len(nrow(d)) * 0.0005
  d
}

test_that("mixed models use explicit random effects", {
  skip_if_not_installed("nlme")
  d <- make_cross_sectional()
  des <- soilhealth_design(d, treatment = "treatment", block = "block", plot = "plot", sample_unit = "plot")
  m <- soilhealth_mixed(d, design = des, indicator = "soc")
  expect_true(S7::S7_inherits(m, SoilHealthModel))
  expect_equal(m@engine, "nlme")
  expect_match(m@random, "block")
  expect_equal(m@metadata$analysis_unit, "plot")
})

test_that("mixed models do not default to block-only random effects for repeated units", {
  skip_if_not_installed("nlme")
  d <- make_longitudinal()
  des <- soilhealth_design(d, treatment = "treatment", block = "block", plot = "plot",
                           time = "time", sample_unit = "plot")
  expect_error(soilhealth_mixed(d, design = des, indicator = "soc"),
               "Repeated observations require an explicit")
  expect_silent(soilhealth_mixed(d, design = des, indicator = "soc", random = ~ 1 | plot))
})

test_that("repeated models require unique subject-time observations", {
  skip_if_not_installed("nlme")
  d <- make_longitudinal()
  des <- soilhealth_design(d, treatment = "treatment", block = "block", plot = "plot", time = "time", sample_unit = "plot")
  m <- soilhealth_repeated(d, design = des, indicator = "soc", subject = "plot", time = "time", correlation = "ar1")
  expect_true(S7::S7_inherits(m, SoilHealthModel))
  expect_equal(m@engine, "repeated")
  expect_equal(m@correlation, "ar1")
  expect_match(m@formula, "treatment")
  expect_match(m@formula, "time")

  bad <- rbind(d, d[1, ])
  expect_error(soilhealth_repeated(bad, design = des, indicator = "soc", subject = "plot", time = "time"), "unit by time")
})

test_that("split-plot models verify treatment assignment", {
  skip_if_not_installed("nlme")
  d <- expand.grid(block = paste0("B", 1:5), whole_plot = 1:2, subplot = 1:3, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  d$whole_trt <- ifelse(d$whole_plot == 1, "Conventional", "Cover")
  d$sub_trt <- paste0("N", d$subplot)
  d$indicator <- "soc"; d$unit <- "g kg-1"
  d$value <- 11 + as.numeric(factor(d$whole_trt)) + 0.25 * as.numeric(factor(d$sub_trt)) +
    as.numeric(factor(d$block)) * 0.05 + 0.03 * sin(seq_len(nrow(d)) * 1.7)
  m <- soilhealth_splitplot(d, indicator = "soc", block = "block", whole_plot = "whole_plot",
                            whole_treatment = "whole_trt", subplot = "subplot", subplot_treatment = "sub_trt")
  expect_equal(m@engine, "splitplot")
  expect_match(m@random, "whole_plot")

  bad <- d
  bad$whole_trt[2] <- "Other"
  expect_error(soilhealth_splitplot(bad, indicator = "soc", block = "block", whole_plot = "whole_plot",
                                    whole_treatment = "whole_trt", subplot = "subplot", subplot_treatment = "sub_trt"),
               "exactly one whole-plot treatment")
})

test_that("emmeans interfaces expose estimates contrasts and standardized effects", {
  skip_if_not_installed("emmeans")
  d <- make_cross_sectional()
  m <- soilhealth_model(d, indicator = "soc", fixed = ~ treatment + block, sample_unit = "plot")
  cmp <- soilhealth_compare(m, specs = "treatment")
  ct <- soilhealth_contrast(m, specs = "treatment", method = "trt.vs.ctrl")
  ef <- soilhealth_effect(m, specs = "treatment")
  expect_true(nrow(cmp$emmeans) == 3)
  expect_true(nrow(cmp$contrasts) >= 3)
  expect_true(nrow(ct) >= 2)
  expect_true(all(c("sigma_standardization", "edf_standardization") %in% names(ef)))
})
