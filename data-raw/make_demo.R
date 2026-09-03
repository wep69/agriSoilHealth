# Rebuild inst/extdata/soilhealth_demo.csv deterministically.
# This script uses only base R and contains no random-number generation.

treatments <- data.frame(
  treatment = c("Conventional", "CoverCrop", "Compost"),
  code = c("CONV", "COVER", "COMP"),
  stringsAsFactors = FALSE
)
years <- c(2025, 2026)
indicators <- c("bulk_density", "soc", "aggregate_stability", "ph", "electrical_conductivity", "respiration")
methods <- c(
  bulk_density = "core method, oven dry",
  soc = "dry combustion",
  aggregate_stability = "wet sieving",
  ph = "1:2.5 soil:water",
  electrical_conductivity = "1:5 soil:water extract",
  respiration = "24 h laboratory incubation"
)

rows <- list()
k <- 0L
for (b in 1:4) {
  for (tt in seq_len(nrow(treatments))) {
    tcode <- treatments$code[tt]
    tname <- treatments$treatment[tt]
    plot <- paste0("B", b, "-", tcode)
    for (year in years) {
      yy <- year - 2025
      sample_id <- paste0(plot, "-", year)
      for (j in seq_along(indicators)) {
        indicator <- indicators[j]
        eps <- sin(b * 17 + tt * 11 + yy * 7 + (j - 1L) * 5) * 0.015
        if (indicator == "bulk_density") {
          base <- c(CONV = 1.48, COVER = 1.42, COMP = 1.38)[tcode]
          trend <- c(CONV = -0.005, COVER = -0.025, COMP = -0.020)[tcode]
          value <- base + trend * yy + (b - 2.5) * 0.008 + eps
          unit <- if ((b + yy) %% 2 == 0) "g cm-3" else "Mg m-3"
        } else if (indicator == "soc") {
          base <- c(CONV = 14.0, COVER = 17.0, COMP = 20.0)[tcode]
          trend <- c(CONV = 0.2, COVER = 1.1, COMP = 0.9)[tcode]
          gkg <- base + trend * yy + (b - 2.5) * 0.20 + eps * 10
          if ((b + yy) %% 2 == 0) {
            value <- gkg / 10
            unit <- "%"
          } else {
            value <- gkg
            unit <- "g kg-1"
          }
        } else if (indicator == "aggregate_stability") {
          base <- c(CONV = 45, COVER = 55, COMP = 62)[tcode]
          trend <- c(CONV = 0.4, COVER = 2.0, COMP = 1.6)[tcode]
          value <- base + trend * yy + (b - 2.5) * 0.7 + eps * 20
          unit <- "%"
        } else if (indicator == "ph") {
          base <- c(CONV = 5.50, COVER = 5.65, COMP = 6.05)[tcode]
          value <- base + 0.03 * yy + (b - 2.5) * 0.025 + eps
          unit <- "pH"
        } else if (indicator == "electrical_conductivity") {
          base <- c(CONV = 0.16, COVER = 0.18, COMP = 0.25)[tcode]
          value <- base + 0.01 * yy + (b - 2.5) * 0.004 + eps / 5
          unit <- "dS m-1"
        } else {
          base <- c(CONV = 40, COVER = 55, COMP = 65)[tcode]
          trend <- c(CONV = 0.5, COVER = 3.0, COMP = 2.5)[tcode]
          value <- base + trend * yy + (b - 2.5) * 1.2 + eps * 30
          unit <- "mg CO2-C kg-1 d-1"
        }
        k <- k + 1L
        rows[[k]] <- data.frame(
          sample_id = sample_id, composite_id = sample_id, subsample_id = NA_character_,
          indicator = indicator, value = round(value, 5), unit = unit,
          depth_top = 0, depth_bottom = 10, depth_unit = "cm", site = "SIM_SITE_A", field = "SIM_FIELD_1",
          plot = plot, block = paste0("B", b), treatment = tname, replicate = b,
          time = as.character(year), soil_class = "simulated_tropical_soil", texture = "clay_loam",
          crop = "maize", system = tname, method = methods[indicator], laboratory = "SIM_LAB",
          censored = FALSE, stringsAsFactors = FALSE
        )
      }
    }
  }
}
out <- do.call(rbind, rows)
utils::write.csv(out, file.path("inst", "extdata", "soilhealth_demo.csv"), row.names = FALSE, na = "")
