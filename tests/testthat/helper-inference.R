make_cross_sectional <- function() {
  d <- expand.grid(block = paste0("B", 1:6), treatment = c("Control", "Cover", "Organic"), KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  d$plot <- paste(d$block, d$treatment, sep = "-")
  d$indicator <- "soc"
  d$unit <- "g kg-1"
  be <- rep(c(-0.4, -0.2, -0.05, 0.05, 0.2, 0.4), each = 3)
  te <- rep(c(0, 1.4, 2.2), 6)
  d$value <- 12.5 + be + te + seq_len(nrow(d)) * 0.003
  d
}
