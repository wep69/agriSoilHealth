# Regenerate the deterministic teaching dataset distributed with version 0.4.0.
# This is synthetic teaching data and must not be presented as empirical evidence.

trts <- c("Conventional", "CoverCrop", "Organic")
years <- 2024:2027
indicators <- data.frame(
  indicator = c("bulk_density", "soc", "aggregate_stability", "ph", "poxc", "respiration"),
  unit = c("Mg m-3", "g kg-1", "%", "pH", "mg kg-1", "mg CO2-C kg-1 d-1"),
  method = c("core method, oven dry", "dry combustion", "wet sieving",
             "1:2.5 soil:water", "permanganate oxidation", "24 h laboratory incubation"),
  stringsAsFactors = FALSE
)
block_eff <- c(-0.35, -0.18, -0.05, 0.08, 0.20, 0.32)
rows <- list(); k <- 0L
for (b in seq_len(6L)) {
  for (ti in seq_along(trts)) {
    plot <- paste0("B", b, "-", c("CONV", "COV", "ORG")[ti])
    for (yi in seq_along(years)) {
      year <- years[yi]
      sid <- paste0(plot, "-", year)
      be <- block_eff[b]
      e <- 0.08 * sin((b * 7 + ti * 11 + (yi - 1) * 5) * 0.7)
      values <- c(
        bulk_density = 1.47 + be * 0.015 + c(0, -0.045, -0.075)[ti] +
          (yi - 1) * c(0.001, -0.010, -0.014)[ti] + e * 0.02,
        soc = 13.0 + be + c(0, 1.1, 2.0)[ti] +
          (yi - 1) * c(0.08, 0.35, 0.50)[ti] + e,
        aggregate_stability = 43.0 + be * 1.5 + c(0, 5.0, 8.0)[ti] +
          (yi - 1) * c(0.2, 1.1, 1.45)[ti] + e * 2,
        ph = 5.45 + be * 0.03 + c(0, 0.10, 0.18)[ti] +
          (yi - 1) * c(0.01, 0.015, 0.02)[ti] + e * 0.03,
        poxc = 310 + be * 7 + c(0, 55, 90)[ti] +
          (yi - 1) * c(3, 18, 25)[ti] + e * 15,
        respiration = 38 + be * 1.8 + c(0, 8, 13)[ti] +
          (yi - 1) * c(0.5, 2.2, 3.0)[ti] + e * 3
      )
      for (j in seq_len(nrow(indicators))) {
        k <- k + 1L
        nm <- indicators$indicator[j]
        rows[[k]] <- data.frame(
          sample_id = sid, composite_id = sid, subsample_id = "",
          indicator = nm, value = unname(values[nm]), unit = indicators$unit[j],
          depth_top = 0, depth_bottom = 10, depth_unit = "cm",
          site = "SIM_LONG_A", field = "SIM_FIELD_LONG_1", plot = plot,
          block = paste0("B", b), treatment = trts[ti], replicate = b,
          time = year, soil_class = "simulated_tropical_soil",
          texture = "clay_loam", crop = "maize", system = trts[ti],
          method = indicators$method[j], laboratory = "SIM_LAB", censored = FALSE,
          stringsAsFactors = FALSE
        )
      }
    }
  }
}
out <- do.call(rbind, rows)
out$value <- round(out$value, 5)
utils::write.csv(out, file.path("inst", "extdata", "soilhealth_longitudinal_demo.csv"), row.names = FALSE)
