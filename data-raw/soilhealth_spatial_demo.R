# Deterministic teaching data for agriSoilHealth spatial examples.
# These values are simulated and are not experimental evidence.
g <- expand.grid(ix = 0:9, iy = 0:9)
g <- g[order(g$iy, g$ix), ]
g$sample_id <- sprintf("SP%03d", seq_len(nrow(g)))
g$site <- "SIM_SPATIAL_A"
g$x_m <- 200000 + 20 * g$ix
g$y_m <- 9230000 + 20 * g$iy
hotspot <- 0.18 * exp(-((g$ix - 6.5)^2 + (g$iy - 6.0)^2) / 7)
wave <- 0.018 * sin((g$ix + 1) * 0.9) + 0.012 * cos((g$iy + 1) * 0.7)
g$soil_health_index <- pmin(0.95, pmax(0.05, 0.36 + 0.022 * g$ix + 0.010 * g$iy + hotspot + wave))
g$soc_score <- pmin(1, pmax(0, 0.30 + 0.025 * g$ix + 0.012 * g$iy +
  0.10 * exp(-((g$ix - 4)^2 + (g$iy - 7)^2) / 10) + 0.01 * sin(g$ix + g$iy)))
g$structure_score <- pmin(1, pmax(0, 0.42 + 0.015 * g$ix + 0.015 * g$iy +
  0.08 * exp(-((g$ix - 7)^2 + (g$iy - 3)^2) / 8) + 0.008 * cos(g$ix - g$iy)))
g$crs_epsg <- "31985"
g$simulated <- TRUE
g$ix <- NULL
g$iy <- NULL
utils::write.csv(g, "inst/extdata/soilhealth_spatial_demo.csv", row.names = FALSE, quote = TRUE)
