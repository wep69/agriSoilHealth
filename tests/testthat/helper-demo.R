read_demo <- function() {
  p <- system.file("extdata", "soilhealth_demo.csv", package = "agriSoilHealth")
  if (!nzchar(p)) {
    p <- testthat::test_path("..", "..", "inst", "extdata", "soilhealth_demo.csv")
  }
  utils::read.csv(p, stringsAsFactors = FALSE)
}
