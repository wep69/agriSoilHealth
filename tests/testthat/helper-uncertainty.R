make_index_scores <- function() {
  d <- expand.grid(sample_id = paste0("S", 1:12), indicator = c("soc", "bulk_density"), KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  d$treatment <- rep(rep(c("Control", "Cover"), each = 6), 2)
  d$block <- rep(rep(paste0("B", 1:6), 2), 2)
  d$value <- ifelse(d$indicator == "soc", rep(c(seq(10, 11, length.out = 6), seq(14, 15, length.out = 6)), 2), rep(c(seq(1.45, 1.40, length.out = 6), seq(1.25, 1.20, length.out = 6)), 2))
  d$unit <- ifelse(d$indicator == "soc", "g kg-1", "Mg m-3")
  d$score <- ifelse(d$indicator == "soc", (d$value - 9) / 7, (1.55 - d$value) / 0.45)
  d$score <- pmin(1, pmax(0, d$score))
  d$score_status <- "ok"
  SoilHealthScores(scores = d, scoring = "rules", reference = list(), metadata = list())
}
