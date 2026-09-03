#' Validate soil health data and design semantics
#'
#' Validation in version 0.4.0 is intentionally conservative. It checks data
#' integrity, units, depths, duplicate measurement keys, known indicator
#' metadata, analytical provenance, and design consistency. It does not impose
#' agronomic sufficiency thresholds.
#'
#' @param x A data frame or `SoilHealthData` object.
#' @param design Optional `SoilHealthDesign` object.
#' @param quiet Suppress the summary message.
#' @return An audit data frame. Empty output means no issues were found by the
#'   implemented checks.
#' @export
soilhealth_validate <- function(x, design = NULL, quiet = FALSE) {
  d <- .sh_df(x)
  issues <- .sh_empty_audit()
  required <- c("sample_id", "indicator", "value", "unit")
  missing <- setdiff(required, names(d))
  if (length(missing)) {
    issues <- .sh_bind_issues(issues, .sh_issue("error", "missing_required_columns",
      paste0("Missing required column(s): ", paste(missing, collapse = ", "), ".")))
    if (!quiet) message(nrow(issues), " validation issue(s).")
    return(issues)
  }

  if (!is.numeric(d$value)) {
    issues <- .sh_bind_issues(issues, .sh_issue("error", "value_not_numeric", "The `value` column must be numeric."))
  } else {
    bad <- which(!is.finite(d$value) & !is.na(d$value))
    if (length(bad)) {
      issues <- .sh_bind_issues(issues, do.call(rbind, lapply(bad, function(i)
        .sh_issue("error", "non_finite_value", "Measurement is not finite.", i, d$indicator[i]))))
    }
  }

  empty_id <- which(is.na(d$sample_id) | !nzchar(as.character(d$sample_id)))
  if (length(empty_id)) {
    issues <- .sh_bind_issues(issues, do.call(rbind, lapply(empty_id, function(i)
      .sh_issue("error", "missing_sample_id", "Sample identifier is missing.", i, d$indicator[i]))))
  }
  empty_ind <- which(is.na(d$indicator) | !nzchar(as.character(d$indicator)))
  if (length(empty_ind)) {
    issues <- .sh_bind_issues(issues, do.call(rbind, lapply(empty_ind, function(i)
      .sh_issue("error", "missing_indicator", "Indicator name is missing.", i))))
  }
  empty_unit <- which(is.na(d$unit) | !nzchar(as.character(d$unit)))
  if (length(empty_unit)) {
    issues <- .sh_bind_issues(issues, do.call(rbind, lapply(empty_unit, function(i)
      .sh_issue("error", "missing_unit", "Measurement unit is missing.", i, d$indicator[i]))))
  }

  reg <- soilhealth_indicators()
  known <- .sh_match_indicator(d$indicator, reg)
  unknown_i <- which(is.na(known) & !is.na(d$indicator) & nzchar(d$indicator))
  if (length(unknown_i)) {
    u <- unique(d$indicator[unknown_i])
    issues <- .sh_bind_issues(issues, do.call(rbind, lapply(u, function(z)
      .sh_issue("warning", "unknown_indicator", "Indicator is not in the current registry; interpretation metadata are unavailable.", indicator = z))))
  }

  units <- soilhealth_units()
  for (i in seq_len(nrow(d))) {
    if (is.na(d$unit[i]) || !nzchar(d$unit[i])) next
    unit_i <- .sh_normalize_unit(d$unit[i])
    if (is.na(known[i])) {
      if (!unit_i %in% units$unit) {
        issues <- .sh_bind_issues(issues, .sh_issue("warning", "unknown_unit",
          "Unit is not in the conservative unit registry.", i, d$indicator[i]))
      }
      next
    }
    rr <- reg[reg$name == known[i], , drop = FALSE][1, ]
    compatible <- units$unit == unit_i & units$dimension == rr$unit_dimension
    exact_custom <- identical(unit_i, .sh_normalize_unit(rr$preferred_unit))
    if (!any(compatible) && !exact_custom) {
      issues <- .sh_bind_issues(issues, .sh_issue("warning", "unit_dimension_mismatch",
        paste0("Unit `", unit_i, "` is not registered for dimension `", rr$unit_dimension, "` and does not match the indicator preferred unit."), i, known[i]))
    }
  }

  if (all(c("depth_top", "depth_bottom") %in% names(d))) {
    bad_depth <- which(!is.na(d$depth_top) & !is.na(d$depth_bottom) &
      (d$depth_top < 0 | d$depth_bottom <= d$depth_top))
    if (length(bad_depth)) {
      issues <- .sh_bind_issues(issues, do.call(rbind, lapply(bad_depth, function(i)
        .sh_issue("error", "invalid_depth", "Depth interval must satisfy 0 <= top < bottom.", i, d$indicator[i]))))
    }
    if (!"depth_unit" %in% names(d)) {
      issues <- .sh_bind_issues(issues, .sh_issue("warning", "missing_depth_unit",
        "Depth boundaries are present but `depth_unit` is absent; cross-study depth interpretation is unsafe."))
    } else {
      du <- .sh_normalize_unit(d$depth_unit)
      bad_du <- which(is.na(du) | !nzchar(du) | !du %in% c("m", "cm", "mm"))
      if (length(bad_du)) {
        issues <- .sh_bind_issues(issues, .sh_issue("error", "invalid_depth_unit",
          "Depth units must be non-missing and use m, cm, or mm when depth boundaries are supplied."))
      }
    }
  } else if (xor("depth_top" %in% names(d), "depth_bottom" %in% names(d))) {
    issues <- .sh_bind_issues(issues, .sh_issue("warning", "partial_depth_metadata",
      "Only one depth boundary is present; both depth_top and depth_bottom are recommended."))
  }

  if ("subsample_id" %in% names(d) && !"composite_id" %in% names(d)) {
    issues <- .sh_bind_issues(issues, .sh_issue("warning", "subsample_without_composite",
      "`subsample_id` is present without `composite_id`; confirm whether subsamples are nested within a composite or primary sample."))
  }

  key_cols <- c("sample_id", "indicator")
  for (z in c("composite_id", "subsample_id", "depth_top", "depth_bottom", "depth_unit", "time", "date")) if (z %in% names(d)) key_cols <- c(key_cols, z)
  key <- do.call(paste, c(lapply(d[key_cols], function(z) ifelse(is.na(z), "<NA>", as.character(z))), sep = "\r"))
  dup <- which(duplicated(key) | duplicated(key, fromLast = TRUE))
  if (length(dup)) {
    issues <- .sh_bind_issues(issues, .sh_issue("warning", "duplicate_measurement_key",
      paste0(length(unique(key[dup])), " duplicate measurement key(s) detected. Verify technical replicates and compositing before inference.")))
  }

  by_ind <- split(seq_len(nrow(d)), d$indicator)
  for (nm in names(by_ind)) {
    idx <- by_ind[[nm]]
    uu <- unique(d$unit[idx][!is.na(d$unit[idx])])
    if (length(uu) > 1L) {
      issues <- .sh_bind_issues(issues, .sh_issue("warning", "mixed_units",
        paste0("Multiple units occur for this indicator: ", paste(uu, collapse = ", "), ". Harmonise before comparative analysis."), indicator = nm))
    }
    if ("method" %in% names(d)) {
      mm <- unique(d$method[idx][!is.na(d$method[idx]) & nzchar(d$method[idx])])
      if (length(mm) > 1L) {
        issues <- .sh_bind_issues(issues, .sh_issue("warning", "mixed_methods",
          "Multiple analytical method labels occur for this indicator; method equivalence must not be assumed.", indicator = nm))
      }
    }
  }

  if (!is.null(design)) {
    if (!.sh_is_design(design)) stop("`design` must be a SoilHealthDesign object.", call. = FALSE)
    cols <- c(design@treatment, design@block, design@plot, design@replicate, design@time, design@site, design@sample_unit, design@coordinates)
    miss <- setdiff(cols[nzchar(cols)], names(d))
    if (length(miss)) {
      issues <- .sh_bind_issues(issues, .sh_issue("error", "design_columns_missing",
        paste0("Design column(s) absent from data: ", paste(miss, collapse = ", "), ".")))
    }
    if (length(design@time) && isTRUE(design@repeated) && design@sample_unit == "sample_id") {
      units_per_time <- table(d[[design@sample_unit]], d[[design@time]])
      if (all(rowSums(units_per_time > 0) <= 1L)) {
        issues <- .sh_bind_issues(issues, .sh_issue("warning", "repeated_unit_not_observed",
          "The declared repeated design is not evident for `sample_unit`; consider identifying the persistent plot or subject unit."))
      }
    }
  }

  if (!quiet) {
    if (!nrow(issues)) message("No issues found by agriSoilHealth 0.4.0 validation checks.")
    else message(nrow(issues), " validation issue(s): ",
      sum(issues$severity == "error"), " error(s), ", sum(issues$severity == "warning"), " warning(s).")
  }
  rownames(issues) <- NULL
  issues
}

#' Conservative quality-control checks
#'
#' @param x A data frame or `SoilHealthData` object.
#' @param rules Optional named list. Each entry is an indicator name and a
#'   numeric vector `c(min, max)`. These are user-supplied QC limits, not package
#'   agronomic sufficiency thresholds.
#' @return An audit data frame.
#' @export
soilhealth_qc <- function(x, rules = NULL) {
  d <- .sh_df(x)
  out <- soilhealth_validate(d, quiet = TRUE)
  if (!is.numeric(d$value)) {
    return(out)
  }
  built <- list(
    ph = c(0, 14),
    total_porosity = c(0, 100),
    aggregate_stability = c(0, 100),
    base_saturation = c(0, 100),
    al_saturation = c(0, 100),
    clay = c(0, 100), silt = c(0, 100), sand = c(0, 100),
    bulk_density = c(0, Inf), infiltration_rate = c(0, Inf),
    penetration_resistance = c(0, Inf), electrical_conductivity = c(0, Inf)
  )
  apply_rules <- function(rule_list, source) {
    ans <- .sh_empty_audit()
    if (is.null(rule_list)) return(ans)
    if (is.null(names(rule_list)) || any(!nzchar(names(rule_list)))) stop("QC `rules` must be a named list.", call. = FALSE)
    for (nm in names(rule_list)) {
      lim <- rule_list[[nm]]
      if (!is.numeric(lim) || length(lim) != 2L || any(is.na(lim)) || lim[1] > lim[2]) {
        stop(sprintf("QC rule for `%s` must be c(min, max).", nm), call. = FALSE)
      }
      idx <- which(d$indicator == nm & !is.na(d$value) & (d$value < lim[1] | d$value > lim[2]))
      if (length(idx)) {
        ans <- .sh_bind_issues(ans, do.call(rbind, lapply(idx, function(i)
          .sh_issue(if (source == "built_in") "error" else "warning",
            paste0(source, "_qc_range"),
            paste0("Value lies outside ", source, " QC range [", lim[1], ", ", lim[2], "]."), i, nm))))
      }
    }
    ans
  }
  out <- .sh_bind_issues(out, apply_rules(built, "built_in"), apply_rules(rules, "user"))
  rownames(out) <- NULL
  out
}
