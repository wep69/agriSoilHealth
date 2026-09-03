test_that("duplicate unit-time observations are rejected", {
  d <- make_monitoring_demo()
  d <- rbind(d, d[1, ])
  expect_error(
    soilhealth_monitor(d, value_col = "soil_health_index", unit_col = "plot", time_col = "year"),
    "monitoring-unit by time"
  )
})

test_that("unordered nonnumeric monitoring labels are rejected", {
  d <- data.frame(plot = rep(c("P1", "P2"), each = 2), time = rep(c("before", "after"), 2), value = 1:4)
  expect_error(
    soilhealth_change(d, value_col = "value", unit_col = "plot", time_col = "time"),
    "Monitoring time must be numeric"
  )
})

test_that("static monitoring groups cannot change within unit", {
  d <- make_monitoring_demo()
  d$treatment[d$plot == d$plot[1] & d$year == 2025] <- "Changed"
  expect_error(
    soilhealth_monitor(d, value_col = "soil_health_index", unit_col = "plot",
                       time_col = "year", group = "treatment"),
    "changes within"
  )
})

test_that("ordered factor occasions are supported when declared", {
  d <- make_monitoring_demo()
  d$occasion <- ordered(paste0("T", d$year - 2021), levels = paste0("T", 1:4))
  m <- soilhealth_monitor(d, value_col = "soil_health_index", unit_col = "plot",
                          time_col = "occasion", group = "treatment", time_unit = "occasion")
  expect_equal(nrow(m@estimates), 8)
  expect_equal(as.character(m@estimates$occasion[1:4]), paste0("T", 1:4))
})
