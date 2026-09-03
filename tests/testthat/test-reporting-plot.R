test_that("diagnostic plotting returns the displayed data invisibly", {
  s <- data.frame(sample_id = rep("A", 2), indicator = c("soc", "respiration"), score = c(.8, .2))
  z <- soilhealth_diagnose(s)
  f <- tempfile(fileext = ".pdf")
  grDevices::pdf(f)
  on.exit({grDevices::dev.off(); unlink(f)}, add = TRUE)
  d <- soilhealth_plot(z, "profile", id = "A")
  expect_equal(nrow(d), 2)
})
