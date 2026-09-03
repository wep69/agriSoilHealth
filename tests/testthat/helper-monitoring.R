make_monitoring_demo <- function() {
  blocks <- paste0("B", 1:5)
  treatments <- c("Control", "Cover")
  units <- expand.grid(block = blocks, treatment = treatments,
                       KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  units$plot <- paste(units$block, units$treatment, sep = "-")
  d <- merge(units, data.frame(year = 2022:2025), all = TRUE)
  d <- d[order(d$plot, d$year), , drop = FALSE]
  be <- c(B1 = -0.006, B2 = -0.003, B3 = 0, B4 = 0.004, B5 = 0.007)
  slope_adjust <- c(B1 = -0.002, B2 = -0.001, B3 = 0, B4 = 0.001, B5 = 0.002)
  t <- d$year - 2022
  base <- 0.43 + unname(be[d$block]) + ifelse(d$treatment == "Cover", 0.015, 0)
  slope <- ifelse(d$treatment == "Cover", 0.040, 0.010) + unname(slope_adjust[d$block])
  d$soil_health_index <- base + slope * t
  rownames(d) <- NULL
  d
}

make_cross_time_demo <- function() {
  d <- expand.grid(year = 2022:2025, replicate = 1:8,
                   KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  d$sample_id <- paste0("S", seq_len(nrow(d)))
  d$soil_health_index <- 0.40 + 0.025 * (d$year - 2022) + 0.001 * d$replicate
  d
}
