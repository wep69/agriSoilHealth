# Deterministic synthetic biological and microbiological teaching data.
# These files are for examples and tests only. They are not empirical evidence.

trt <- c("Conventional", "Cover", "Compost")
base <- expand.grid(treatment_index = 0:2, block_num = 1:4, KEEP.OUT.ATTRS = FALSE)
base$treatment <- trt[base$treatment_index + 1L]
base$site <- "SIM_BIO_A"
base$sample_id <- sprintf("BIO_B%02d_%s", base$block_num, toupper(substr(base$treatment, 1, 3)))
base$block <- paste0("B", base$block_num)
base$soil_mass_g <- 50
base$duration_h <- 24
base$co2_c_mg <- 11.5 + c(0, 2.8, 4.7)[base$treatment_index + 1L] + 0.55 * base$block_num + 0.18 * base$treatment_index * base$block_num
base$c_nonfumigated_mgkg <- 58 + 2 * base$block_num + 2.5 * base$treatment_index
base$c_fumigated_mgkg <- base$c_nonfumigated_mgkg + 120 + 15 * base$treatment_index + 3 * base$block_num
base$n_nonfumigated_mgkg <- 9.5 + 0.35 * base$block_num + 0.6 * base$treatment_index
base$n_fumigated_mgkg <- base$n_nonfumigated_mgkg + 22 + 2.8 * base$treatment_index + 0.5 * base$block_num
base$beta_glucosidase <- 0.75 + 0.09 * base$block_num + 0.22 * base$treatment_index
base$nag <- 0.42 + 0.05 * base$block_num + 0.13 * base$treatment_index
base$phosphatase <- 1.05 + 0.07 * base$block_num + 0.16 * base$treatment_index
base$arylsulfatase <- 0.31 + 0.035 * base$block_num + 0.08 * base$treatment_index
base$enzyme_unit <- "umol pNP g-1 h-1"
base$simulated <- TRUE
bio <- base[c("site", "sample_id", "block", "treatment", "soil_mass_g", "duration_h", "co2_c_mg",
              "c_fumigated_mgkg", "c_nonfumigated_mgkg", "n_fumigated_mgkg", "n_nonfumigated_mgkg",
              "beta_glucosidase", "nag", "phosphatase", "arylsulfatase", "enzyme_unit", "simulated")]
utils::write.csv(bio, "inst/extdata/soilhealth_biology_demo.csv", row.names = FALSE, quote = TRUE)

marker_map <- data.frame(
  marker = sprintf("plfa_%02d", 1:8),
  group = c("bacteria", "bacteria", "bacteria", "fungi", "fungi", "actinomycetes", "amf", "other"),
  simulated = TRUE,
  stringsAsFactors = FALSE
)
utils::write.csv(marker_map, "inst/extdata/soilhealth_plfa_marker_map.csv", row.names = FALSE, quote = TRUE)

plfa <- do.call(rbind, lapply(seq_len(nrow(base)), function(i) {
  j <- 1:8
  g <- marker_map$group
  ti <- base$treatment_index[i]
  b <- base$block_num[i]
  val <- 1.2 + 0.23 * j + 0.08 * b +
    ifelse(g == "bacteria", 0.15 * ti, 0) +
    ifelse(g == "fungi", 0.32 * ti, 0) +
    ifelse(g == "amf", 0.20 * ti, 0) + 0.015 * j * b
  data.frame(site = base$site[i], sample_id = base$sample_id[i], block = base$block[i],
             treatment = base$treatment[i], marker = marker_map$marker, abundance = val,
             unit = "nmol g-1", simulated = TRUE, stringsAsFactors = FALSE)
}))
utils::write.csv(plfa, "inst/extdata/soilhealth_plfa_demo.csv", row.names = FALSE, quote = TRUE)

micro <- do.call(rbind, lapply(seq_len(nrow(base)), function(i) {
  j <- 1:20
  ti <- base$treatment_index[i]
  b <- base$block_num[i]
  val <- 35 + ((j * 7 + b * 5) %% 29) + ti * (3 + (j %% 5)) + (b * j) %% 7
  if (ti == 1L) val[j %in% c(3, 7, 11, 15)] <- val[j %in% c(3, 7, 11, 15)] + 18
  if (ti == 2L) val[j %in% c(2, 4, 8, 12, 16)] <- val[j %in% c(2, 4, 8, 12, 16)] + 25
  data.frame(site = base$site[i], sample_id = base$sample_id[i], block = base$block[i],
             treatment = base$treatment[i], taxon = sprintf("ASV_%03d", j), abundance = as.integer(val),
             processed_table = TRUE, simulated = TRUE, stringsAsFactors = FALSE)
}))
utils::write.csv(micro, "inst/extdata/soilhealth_microbiome_demo.csv", row.names = FALSE, quote = TRUE)
