.sh_object_metadata <- function(x) {
  if (.sh_is_data(x) || .sh_is_design(x) || .sh_is_plan(x) || .sh_is_reference(x) || .sh_is_scores(x) || .sh_is_mds(x) ||
      .sh_is_functions(x) || .sh_is_index(x) || .sh_is_model(x) || .sh_is_uncertainty(x) ||
      .sh_is_monitoring(x) || .sh_is_spatial(x) || .sh_is_biology(x) || .sh_is_diagnosis(x) ||
      .sh_is_report(x)) return(x@metadata)
  if (.sh_is_indicator(x)) return(list(package_version = .sh_package_version, source = "indicator_definition", indicator = x@name, domain = x@domain, unit = x@unit, direction = x@direction))
  list(package_version = .sh_package_version, source = "plain_object")
}

.sh_flatten_metadata <- function(x, prefix = "") {
  if (!is.list(x)) return(data.frame(key = sub("\\.$", "", prefix), value = paste(as.character(x), collapse = "; "), stringsAsFactors = FALSE))
  rows <- list()
  for (nm in names(x)) {
    key <- if (nzchar(prefix)) paste0(prefix, ".", nm) else nm
    val <- x[[nm]]
    if (is.list(val) && length(val) && !is.data.frame(val)) rows[[length(rows) + 1L]] <- .sh_flatten_metadata(val, key)
    else rows[[length(rows) + 1L]] <- data.frame(key = key, value = paste(as.character(val), collapse = "; "), stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(data.frame(key = character(), value = character(), stringsAsFactors = FALSE))
  do.call(rbind, rows)
}

#' Extract package-object provenance
#'
#' @param x An agriSoilHealth object.
#' @return A two-column data frame of provenance keys and values.
#' @export
soilhealth_provenance <- function(x) {
  out <- .sh_flatten_metadata(.sh_object_metadata(x))
  rownames(out) <- NULL
  out
}

#' Convert agriSoilHealth objects to interoperable data frames
#'
#' @param x An agriSoilHealth object.
#' @param part Object component to extract. `auto` returns the principal table.
#' @return A plain data frame suitable for downstream packages.
#' @export
soilhealth_as_tidy <- function(x, part = c("auto", "data", "summary", "scores", "selected", "index",
                                           "estimates", "diagnosis", "components", "drivers", "limitations",
                                           "uncertainty", "files")) {
  part <- match.arg(part)
  pick <- function(auto, choices) {
    target <- if (part == "auto") auto else part
    if (!target %in% names(choices)) stop(paste0("Part `", target, "` is not available for this object."), call. = FALSE)
    as.data.frame(choices[[target]], stringsAsFactors = FALSE)
  }
  if (.sh_is_data(x)) return(pick("data", list(data = x@data)))
  if (.sh_is_reference(x)) return(pick("summary", list(data = x@data, summary = x@summary)))
  if (.sh_is_scores(x)) return(pick("scores", list(scores = x@scores)))
  if (.sh_is_mds(x)) return(pick("selected", list(selected = x@selected, summary = x@candidates)))
  if (.sh_is_functions(x)) return(pick("scores", list(scores = x@scores)))
  if (.sh_is_index(x)) return(pick("index", list(index = x@index)))
  if (.sh_is_model(x)) return(pick("data", list(data = x@analysis_data)))
  if (.sh_is_uncertainty(x)) return(pick("estimates", list(estimates = x@estimates, data = x@draws)))
  if (.sh_is_monitoring(x)) return(pick("estimates", list(estimates = x@estimates, data = x@observations, summary = x@changes)))
  if (.sh_is_spatial(x)) {
    choices <- list(data = as.data.frame(x@data), estimates = if (is.null(x@predictions)) data.frame() else as.data.frame(x@predictions), summary = x@diagnostics)
    return(pick("data", choices))
  }
  if (.sh_is_biology(x)) return(pick("estimates", list(estimates = x@estimates, data = x@data)))
  if (.sh_is_diagnosis(x)) return(pick("diagnosis", list(diagnosis = x@diagnosis, components = x@components,
    drivers = x@drivers, limitations = x@limitations, uncertainty = x@uncertainty)))
  if (.sh_is_report(x)) return(pick("files", list(files = x@files)))
  if (is.data.frame(x)) return(as.data.frame(x, stringsAsFactors = FALSE))
  stop("Unsupported object for `soilhealth_as_tidy()`.", call. = FALSE)
}

#' Extract a standard table from a diagnosis or package object
#'
#' @param x An agriSoilHealth object.
#' @param type Requested table.
#' @return A plain data frame.
#' @export
soilhealth_table <- function(x, type = c("auto", "diagnosis", "components", "drivers", "limitations", "uncertainty", "provenance")) {
  type <- match.arg(type)
  if (type == "provenance") return(soilhealth_provenance(x))
  if (.sh_is_diagnosis(x)) {
    if (type == "auto") type <- "diagnosis"
    return(soilhealth_as_tidy(x, part = type))
  }
  if (type != "auto") stop("Named diagnosis tables require a SoilHealthDiagnosis object.", call. = FALSE)
  soilhealth_as_tidy(x, part = "auto")
}

.sh_plot_one_id <- function(x, id) {
  id_col <- x@metadata$id_col
  if (is.null(id)) id <- as.character(x@diagnosis[[id_col]][1L])
  id <- as.character(id)[1L]
  if (!id %in% as.character(x@diagnosis[[id_col]])) stop("Unknown diagnosis identifier for plotting.", call. = FALSE)
  list(id_col = id_col, id = id)
}

#' Plot diagnostic soil-health profiles
#'
#' Horizontal bar displays for one diagnosis unit. Component order is
#' fixed by first appearance in the diagnosis object and is never sorted
#' by value, so profiles stay comparable across units. Missing scores are
#' drawn as empty dotted slots labelled "NA". Threshold lines are drawn
#' only when `threshold` is supplied or classification thresholds are
#' stored in the diagnosis metadata, and only on the profile (score)
#' scale. When the unit carries an aligned uncertainty band, the profile
#' draws it as a shaded range around the overall index: a
#' `scenario_lower`/`scenario_upper` range is labelled as a
#' weight-sensitivity range, not a sampling confidence interval. Driver
#' and limitation subtitles state the attained/limiting sums and their
#' relation to the overall index when the same weights define it, and the
#' limitations display announces how many components are omitted.
#' Attributions are descriptive diagnostics, not causal effects.
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param type `profile`, `drivers`, or `limitations`.
#' @param id Identifier to display. Defaults to the first diagnosis unit.
#' @param threshold Optional classification threshold(s) on the score
#'   scale. Defaults to the thresholds stored in the diagnosis metadata.
#' @param top_n For `drivers`/`limitations`, show only the `top_n`
#'   largest attributions (still in fixed component order) and announce
#'   the omitted count. Defaults to all drivers, or the limitations
#'   retained in the object.
#' @param ... Graphical overrides honoured for `main`, `xlab` and `col`;
#'   other `barplot()` arguments that would break the declared layout are
#'   ignored with a warning.
#' @return The plotted data, invisibly, including `plot_order`,
#'   `is_missing`, `value`, and the unit band (`band_lower`, `band_upper`,
#'   `band_type`).
#' @export
soilhealth_plot <- function(x, type = c("profile", "drivers", "limitations"),
                            id = NULL, threshold = NULL, top_n = NULL, ...) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  type <- match.arg(type)
  key <- .sh_plot_one_id(x, id)
  id_col <- key$id_col
  id <- key$id
  dots <- list(...)
  reserved <- intersect(names(dots), c("horiz", "names.arg", "xlim", "ylim",
                                       "las", "axes", "axisnames", "height"))
  if (length(reserved)) {
    warning("Ignoring graphical argument(s) that would break the declared layout: ",
            paste(reserved, collapse = ", "), ".", call. = FALSE)
    dots[reserved] <- NULL
  }
  if (!is.null(top_n)) {
    if (!is.numeric(top_n) || length(top_n) != 1L || is.na(top_n) ||
        top_n < 1 || top_n %% 1 != 0) {
      stop("`top_n` must be one positive integer.", call. = FALSE)
    }
    top_n <- as.integer(top_n)
    if (type == "profile") {
      warning("`top_n` does not apply to the profile display; all components are shown.",
              call. = FALSE)
      top_n <- NULL
    }
  }
  thresholds <- if (!is.null(threshold)) {
    if (!is.numeric(threshold) || !length(threshold) ||
        any(!is.finite(threshold))) {
      stop("`threshold` must contain finite numeric threshold(s) on the score scale.",
           call. = FALSE)
    }
    as.numeric(threshold)
  } else {
    as.numeric(x@metadata$thresholds)
  }
  component_order <- unique(as.character(x@components$component))
  comp <- x@components[as.character(x@components[[id_col]]) == id, , drop = FALSE]
  drv <- x@drivers[as.character(x@drivers[[id_col]]) == id, , drop = FALSE]
  diag_row <- x@diagnosis[as.character(x@diagnosis[[id_col]]) == id, ,
                          drop = FALSE][1L, , drop = FALSE]
  overall_score <- if ("overall_score" %in% names(diag_row)) {
    as.numeric(diag_row$overall_score)
  } else {
    NA_real_
  }
  band <- .sh_band_info(x, id)
  # Full component grid in fixed order; absent/NA scores stay explicit.
  grid <- data.frame(component = component_order, stringsAsFactors = FALSE)
  grid$score <- comp$score[match(component_order, as.character(comp$component))]
  grid$condition <- if ("condition" %in% names(comp)) {
    as.character(comp$condition)[match(component_order,
                                        as.character(comp$component))]
  } else {
    NA_character_
  }
  m <- match(component_order, as.character(drv$component))
  grid$weight <- if ("weight" %in% names(drv)) drv$weight[m] else NA_real_
  grid$attained_contribution <- drv$attained_contribution[m]
  grid$limiting_pressure <- drv$limiting_pressure[m]
  grid$attained_rank <- if ("attained_rank" %in% names(drv)) drv$attained_rank[m] else NA_real_
  grid$limiting_rank <- if ("limiting_rank" %in% names(drv)) drv$limiting_rank[m] else NA_real_
  grid$plot_order <- seq_along(component_order)
  present <- is.finite(grid$score)
  sum_attained <- sum(grid$attained_contribution[present])
  sum_limiting <- sum(grid$limiting_pressure[present])
  index_matches <- is.finite(overall_score) &&
    abs(sum_attained - overall_score) < 1e-6
  band_text <- if (is.finite(band$lower)) {
    sprintf("Overall index %s; %s [%s, %s].", .sh_fmt3(overall_score),
            band$label, .sh_fmt3(band$lower), .sh_fmt3(band$upper))
  } else if (is.finite(overall_score)) {
    sprintf("Overall index %s; no uncertainty band supplied for this unit.",
            .sh_fmt3(overall_score))
  } else {
    "No integrated index supplied; profile only."
  }
  omitted_n <- 0L
  if (type == "profile") {
    d <- grid
    d$value <- d$score
    main <- paste("Soil-health profile:", id)
    xlab <- "Component score (0-1)"
    bar_col <- "#0072B2"
    xlim <- c(0, 1.14)
    subtitle <- c(
      "Component order is fixed as first supplied in the diagnosis object (not sorted by value).",
      band_text,
      if (length(thresholds)) {
        sprintf("Dashed line(s): classification threshold(s) %s (analyst-supplied).",
                paste(.sh_fmt3(thresholds), collapse = ", "))
      },
      "Scores are descriptive diagnostics, not causal effects."
    )
  } else if (type == "drivers") {
    d <- grid
    if (!is.null(top_n) && sum(present) > top_n) {
      keep <- order(-ifelse(present, d$attained_contribution, -Inf),
                    d$plot_order)[seq_len(top_n)]
      omitted_n <- sum(present) - top_n
      d <- d[sort(keep), , drop = FALSE]
    }
    d$value <- d$attained_contribution
    main <- paste("Diagnostic contributions:", id)
    xlab <- "Weighted attained contribution"
    bar_col <- "#009E73"
    xmax <- max(c(d$value[is.finite(d$value)], 0.01))
    xlim <- c(0, xmax * 1.22)
    subtitle <- c(
      sprintf("Sum of attained contributions (all %d present components) = %s%s.",
              sum(present), .sh_fmt3(sum_attained),
              if (index_matches) {
                " = overall index (same weights)"
              } else if (is.finite(overall_score)) {
                sprintf("; overall index = %s (equality holds only when the same weights define both)",
                        .sh_fmt3(overall_score))
              } else {
                ""
              }),
      if (omitted_n > 0L) {
        sprintf("Showing top %d of %d attained contributions; %d omitted (fixed component order retained).",
                nrow(d), sum(present), omitted_n)
      } else {
        "Component order is fixed as first supplied (not sorted by value)."
      },
      band_text,
      "Diagnostic attribution is descriptive and not causal."
    )
  } else {
    lim <- x@limitations[as.character(x@limitations[[id_col]]) == id, ,
                         drop = FALSE]
    if (!is.null(top_n)) {
      keep <- order(-ifelse(present, grid$limiting_pressure, -Inf),
                    grid$plot_order)[seq_len(min(top_n, sum(present)))]
      d <- grid[sort(keep), , drop = FALSE]
    } else {
      d <- grid[grid$component %in% as.character(lim$component), , drop = FALSE]
      if (!nrow(d)) d <- grid[present, , drop = FALSE]
    }
    shown_present <- sum(is.finite(d$score))
    omitted_n <- max(0L, sum(present) - shown_present)
    d$value <- d$limiting_pressure
    main <- paste("Diagnostic limitations:", id)
    xlab <- "Weighted limiting pressure"
    bar_col <- "#D55E00"
    xmax <- max(c(d$value[is.finite(d$value)], 0.01))
    xlim <- c(0, xmax * 1.22)
    limit_threshold <- x@metadata$limit_threshold
    subtitle <- c(
      sprintf("Showing top %d of %d limiting components; %d omitted (fixed component order retained).",
              shown_present, sum(present), omitted_n),
      sprintf("Sum of limiting pressure (all %d present components) = %s%s.",
              sum(present), .sh_fmt3(sum_limiting),
              if (index_matches) {
                sprintf(" = 1 - overall index (%s)", .sh_fmt3(1 - overall_score))
              } else if (is.finite(overall_score)) {
                sprintf("; 1 - overall index = %s (equality holds only when the same weights define both)",
                        .sh_fmt3(1 - overall_score))
              } else {
                ""
              }),
      if (!is.null(limit_threshold) && length(limit_threshold) == 1L &&
          is.finite(limit_threshold)) {
        sprintf("below_threshold flag in the limitations table uses score < %s.",
                .sh_fmt3(limit_threshold))
      },
      band_text,
      "Diagnostic attribution is descriptive and not causal."
    )
  }
  subtitle <- subtitle[nzchar(subtitle)]
  if (!is.null(dots$main)) main <- dots$main
  if (!is.null(dots$xlab)) xlab <- dots$xlab
  if (!is.null(dots$col)) bar_col <- dots$col
  d$is_missing <- !is.finite(d$value)
  n <- nrow(d)
  y <- rev(seq_len(n))
  legend_entries <- c(
    switch(type, profile = "component score",
           drivers = "attained contribution",
           limitations = "limiting pressure"),
    if (any(d$is_missing)) "NA (missing score)",
    if (type == "profile" && length(thresholds)) {
      sprintf("threshold(s) = %s", paste(.sh_fmt3(thresholds), collapse = ", "))
    },
    if (type == "profile" && is.finite(band$lower)) {
      if (identical(band$type, "weight_sensitivity")) {
        "weight-sensitivity range (not a CI)"
      } else {
        band$label
      }
    },
    if (type == "profile" && is.finite(overall_score)) {
      sprintf("overall index = %s", .sh_fmt3(overall_score))
    }
  )
  legend_cols <- c(
    bar_col,
    if (any(d$is_missing)) "#666666",
    if (type == "profile" && length(thresholds)) "#000000",
    if (type == "profile" && is.finite(band$lower)) "#E69F00",
    if (type == "profile" && is.finite(overall_score)) "#000000"
  )
  legend_pch <- c(
    15L,
    if (any(d$is_missing)) 4L,
    if (type == "profile" && length(thresholds)) NA_integer_,
    if (type == "profile" && is.finite(band$lower)) 15L,
    if (type == "profile" && is.finite(overall_score)) NA_integer_
  )
  legend_lty <- c(
    0L,
    if (any(d$is_missing)) 0L,
    if (type == "profile" && length(thresholds)) 2L,
    if (type == "profile" && is.finite(band$lower)) 0L,
    if (type == "profile" && is.finite(overall_score)) 1L
  )
  ncol <- .sh_legend_ncol(legend_entries)
  subtitle <- .sh_wrap_lines(subtitle, left_labels = d$component)
  old <- .sh_plot_setup(left_labels = d$component,
                        subtitle_lines = length(subtitle),
                        legend_rows = .sh_legend_rows(length(legend_entries), ncol))
  on.exit(graphics::par(old), add = TRUE)
  graphics::plot(NA, xlim = xlim, ylim = c(0.35, n + 0.65), axes = FALSE,
                 xlab = xlab, ylab = "", main = main, cex.main = 1.05)
  if (type == "profile" && is.finite(band$lower)) {
    graphics::rect(band$lower, 0.35, band$upper, n + 0.65,
                   col = .sh_alpha("#E69F00", "30"), border = NA)
  }
  heights <- ifelse(is.finite(d$value), d$value, 0)
  # barplot() with add = TRUE keeps our axes; positions are 1..n bottom-up,
  # so feed rows in reverse to keep the first component on top.
  graphics::barplot(rev(heights), horiz = TRUE, add = TRUE, axes = FALSE,
                    axisnames = FALSE, col = bar_col, border = "#333333",
                    space = 0.35, width = 0.65)
  # Recompute bar centres under the same spacing barplot used.
  pos <- graphics::barplot(rev(heights), horiz = TRUE, plot = FALSE,
                           space = 0.35, width = 0.65)
  y <- as.numeric(pos)[rev(seq_len(n))]
  if (any(d$is_missing)) {
    slot_right <- if (type == "profile") 1 else xlim[2L] / 1.22
    for (i in which(d$is_missing)) {
      graphics::rect(0, y[i] - 0.325, slot_right, y[i] + 0.325,
                     border = "#999999", lty = 3L, col = NA)
      graphics::points(0.012 * xlim[2L], y[i], pch = 4L, col = "#666666")
      graphics::text(0.03 * xlim[2L], y[i], "NA", adj = c(0, 0.5),
                     cex = 0.85, font = 2L, col = "#666666")
    }
  }
  fin <- is.finite(d$value)
  graphics::text(d$value[fin] + 0.015 * xlim[2L], y[fin],
                 .sh_fmt3(d$value[fin]), adj = c(0, 0.5), cex = 0.82)
  if (type == "profile" && is.finite(band$lower)) {
    graphics::abline(v = c(band$lower, band$upper), lty = 3L,
                     col = "#B07D10", lwd = 1.2)
  }
  if (type == "profile" && length(thresholds)) {
    graphics::abline(v = thresholds, lty = 2L, col = "#000000", lwd = 1.2)
  }
  if (type == "profile" && is.finite(overall_score)) {
    graphics::abline(v = overall_score, lty = 1L, col = "#000000", lwd = 1.5)
  }
  graphics::axis(1L, at = if (type == "profile") seq(0, 1, by = 0.25) else NULL)
  graphics::axis(2L, at = y, labels = d$component, las = 1L, tick = FALSE)
  graphics::box()
  .sh_plot_finish(subtitle, legend = list(
    legend = legend_entries, col = legend_cols, pch = legend_pch,
    lty = legend_lty, ncol = ncol, pt.cex = 1.05))
  d[[id_col]] <- id
  d$overall_score <- overall_score
  d$band_lower <- band$lower
  d$band_upper <- band$upper
  d$band_type <- band$type
  d <- d[c(id_col, "component", "plot_order", "score", "condition", "weight",
           "attained_contribution", "limiting_pressure", "attained_rank",
           "limiting_rank", "value", "is_missing", "overall_score",
           "band_lower", "band_upper", "band_type")]
  rownames(d) <- NULL
  attr(d, "component_order") <- component_order
  attr(d, "thresholds_drawn") <- if (type == "profile") thresholds else numeric()
  attr(d, "shown_n") <- sum(is.finite(d$score))
  attr(d, "omitted_n") <- omitted_n
  attr(d, "subtitle") <- subtitle
  invisible(d)
}

.sh_md_escape <- function(x) {
  x <- ifelse(is.na(x), "NA", as.character(x))
  x <- gsub("\\|", "\\\\|", x)
  gsub("[\r\n]+", " ", x)
}

# Display formatting for report/dashboard tables only. The CSV export stays
# complete and unformatted (faithful values); nothing here feeds back into
# computation. Scores/estimates/contributions get 3 decimals,
# probabilities 3, p-values 3 (with <0.001), Monte Carlo SEs 4, counts
# stay integers, and anything else is capped at 4 significant digits so a
# report never shows 15-decimal false precision.
.sh_format_column <- function(x, name = "") {
  if (is.logical(x)) {
    out <- as.character(x)
    out[is.na(x)] <- "NA"
    return(out)
  }
  if (!is.numeric(x)) {
    out <- as.character(x)
    out[is.na(x)] <- "NA"
    return(out)
  }
  nm <- tolower(name)
  out <- rep("NA", length(x))
  fin <- is.finite(x)
  if (!any(fin)) return(out)
  if (grepl("p_value|p\\.value|^p$", nm)) {
    out[fin] <- ifelse(x[fin] < 0.001, "<0.001", sprintf("%.3f", x[fin]))
  } else if (grepl("mc_se", nm, fixed = TRUE)) {
    out[fin] <- sprintf("%.4f", x[fin])
  } else if (grepl("probability", nm, fixed = TRUE)) {
    out[fin] <- sprintf("%.3f", x[fin])
  } else if (grepl("score|estimate|contribution|pressure|lower|upper|overall|completeness|weight|distance|threshold|delta|observed|mean_change|detectable|emmean|index", nm)) {
    out[fin] <- sprintf("%.3f", x[fin])
  } else if (grepl("^n(_|$)|_n$|count|rank|replicate|successful|^b$|n_units|n_pairs|n_components|n_features|n_time|n_scenarios", nm) &&
             all(x[fin] == round(x[fin]))) {
    out[fin] <- sprintf("%d", as.integer(round(x[fin])))
  } else if (all(x[fin] == round(x[fin])) && max(abs(x[fin])) < 1e7) {
    out[fin] <- sprintf("%d", as.integer(round(x[fin])))
  } else {
    out[fin] <- formatC(x[fin], format = "g", digits = 4)
  }
  out
}

.sh_format_table <- function(d) {
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  out <- as.data.frame(
    stats::setNames(lapply(names(d), function(nm) .sh_format_column(d[[nm]], nm)),
                    names(d)),
    stringsAsFactors = FALSE, check.names = FALSE)
  out
}

# scenario_* columns are weight-sensitivity ranges. Rename them for display
# so no reader mistakes them for sampling confidence intervals; the stored
# object and the CSV export keep the original names.
.sh_rename_scenario <- function(d) {
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  rename <- c(scenario_lower = "weight_sensitivity_lower",
              scenario_upper = "weight_sensitivity_upper",
              scenario_range = "weight_sensitivity_range",
              scenario_mean = "weight_sensitivity_mean",
              scenario_sd = "weight_sensitivity_sd")
  hit <- intersect(names(rename), names(d))
  if (length(hit)) names(d)[match(hit, names(d))] <- unname(rename[hit])
  d
}

.sh_has_scenario <- function(d) {
  any(c("scenario_lower", "scenario_upper") %in% names(as.data.frame(d)))
}

.sh_scenario_note <- paste(
  "Columns renamed weight_sensitivity_* hold the range of the index under",
  "perturbed component weights: a weight-sensitivity range, not a sampling",
  "confidence interval. It says nothing about sampling variability across",
  "experimental units.")

# Interpretation table for report/dashboard, only when the aligned
# uncertainty actually carries usable estimates (an estimate/observed
# column plus interval bounds, or a superiority shape). A bare
# weight-sensitivity band around a score has no delta reading and is
# reported through the explanation/dashboard stability flag instead, so
# the section is omitted without error in that case.
.sh_report_interpretation <- function(x) {
  u <- x@uncertainty
  if (!nrow(u)) return(NULL)
  has_estimate <- any(c("estimate", "observed", "observed_difference",
                        "observed_mean_change") %in% names(u))
  has_interval <- all(c("lower", "upper") %in% names(u))
  if (!has_estimate || !has_interval) return(NULL)
  out <- tryCatch(soilhealth_interpretation_table(u),
                  error = function(e) NULL)
  if (is.null(out) || !nrow(out)) return(NULL)
  out
}

.sh_truncation_note <- function(shown, total) {
  sprintf("Showing %d of %d rows; %d omitted - full table in CSV export.",
          shown, total, total - shown)
}

.sh_md_table <- function(d, max_rows = 100L) {
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  if (!nrow(d)) return("_No rows available._")
  total <- nrow(d)
  shown <- min(total, max_rows)
  d <- .sh_format_table(head(d, max_rows))
  vals <- lapply(d, .sh_md_escape)
  hdr <- paste0("| ", paste(names(d), collapse = " | "), " |")
  sep <- paste0("| ", paste(rep("---", ncol(d)), collapse = " | "), " |")
  rows <- vapply(seq_len(nrow(d)), function(i) paste0("| ", paste(vapply(vals, function(z) z[i], character(1)), collapse = " | "), " |"), character(1))
  out <- paste(c(hdr, sep, rows), collapse = "\n")
  if (total > shown) {
    out <- paste0(out, "\n\n_", .sh_truncation_note(shown, total), "_")
  }
  out
}

.sh_report_markdown <- function(x, title) {
  if (!.sh_is_diagnosis(x)) stop("Reports require a SoilHealthDiagnosis object.", call. = FALSE)
  expl <- soilhealth_explain(x)
  prov <- soilhealth_provenance(x)
  interp <- .sh_report_interpretation(x)
  parts <- c(
    paste0("# ", title),
    "",
    "This report preserves the component profile and does not manufacture an integrated index. Diagnostic drivers are descriptive attributions, not causal effects. Displayed numbers are rounded for reading; the CSV export bundle keeps complete, unformatted values.",
    "",
    "## Integrated diagnosis", "", .sh_md_table(.sh_rename_scenario(x@diagnosis)), "",
    "## Interpretation", "", .sh_md_table(expl), "",
    "## Component profile", "", .sh_md_table(x@components), "",
    "## Diagnostic drivers", "", .sh_md_table(x@drivers), "",
    "## Limiting components", "", .sh_md_table(x@limitations), ""
  )
  if (nrow(x@uncertainty)) {
    parts <- c(parts, "## Uncertainty", "")
    if (.sh_has_scenario(x@uncertainty) || .sh_has_scenario(x@diagnosis)) {
      parts <- c(parts, .sh_scenario_note, "")
    }
    parts <- c(parts, .sh_md_table(.sh_rename_scenario(x@uncertainty)), "")
  }
  if (!is.null(interp)) {
    parts <- c(parts, "## Interpretation table", "",
               "Declared reading rule against the practical threshold delta (see the delta column; delta = 0 when no practical threshold was supplied with the uncertainty table, which for score estimates only states that the interval lies above zero); descriptive/model-based, not by itself causal evidence.",
               "", .sh_md_table(interp), "")
  }
  parts <- c(parts, "## Provenance", "", .sh_md_table(prov), "")
  paste(parts, collapse = "\n")
}

.sh_html_escape <- function(x) {
  x <- ifelse(is.na(x), "NA", as.character(x))
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub('"', "&quot;", x, fixed = TRUE)
}

.sh_html_table <- function(d, max_rows = 100L) {
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  if (!nrow(d)) return("<p><em>No rows available.</em></p>")
  total <- nrow(d)
  shown <- min(total, max_rows)
  d <- .sh_format_table(head(d, max_rows))
  th <- paste0("<th>", vapply(names(d), .sh_html_escape, character(1)), "</th>", collapse = "")
  tr <- vapply(seq_len(nrow(d)), function(i) {
    cells <- vapply(d, function(z) .sh_html_escape(z[i]), character(1))
    paste0("<tr>", paste0("<td>", cells, "</td>", collapse = ""), "</tr>")
  }, character(1))
  out <- paste0("<table><thead><tr>", th, "</tr></thead><tbody>", paste(tr, collapse = ""), "</tbody></table>")
  if (total > shown) {
    out <- paste0(out, "<p><em>", .sh_html_escape(.sh_truncation_note(shown, total)), "</em></p>")
  }
  out
}

.sh_report_files <- function(path, format) {
  data.frame(path = normalizePath(path, winslash = "/", mustWork = FALSE), format = format,
             exists = file.exists(path), stringsAsFactors = FALSE)
}

#' Generate an auditable soil-health report
#'
#' Markdown and HTML are generated without mandatory external reporting
#' packages. DOCX and PDF use optional `rmarkdown` and the local Pandoc/LaTeX
#' toolchain when available. Displayed numbers are rounded for reading
#' (scores/estimates to 3 decimals), long tables declare how many rows are
#' omitted, and `scenario_*` columns are labelled as weight-sensitivity
#' ranges, not sampling confidence intervals. The CSV export bundle stays
#' complete and unformatted.
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param format `markdown`, `html`, `docx`, or `pdf`.
#' @param file Output file. A temporary path is created when omitted.
#' @param title Report title.
#' @param overwrite Allow replacement of an existing file.
#' @return A `SoilHealthReport` object.
#' @export
soilhealth_report <- function(x, format = c("markdown", "html", "docx", "pdf"), file = NULL,
                              title = "agriSoilHealth diagnostic report", overwrite = FALSE) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  format <- match.arg(format)
  ext <- c(markdown = ".md", html = ".html", docx = ".docx", pdf = ".pdf")[[format]]
  if (is.null(file)) file <- tempfile("agriSoilHealth-report-", fileext = ext)
  if (file.exists(file) && !isTRUE(overwrite)) stop("Output file already exists; set `overwrite = TRUE` to replace it.", call. = FALSE)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  md <- .sh_report_markdown(x, title)
  if (format == "markdown") {
    writeLines(md, file, useBytes = TRUE)
  } else if (format == "html") {
    expl <- soilhealth_explain(x); prov <- soilhealth_provenance(x)
    interp <- .sh_report_interpretation(x)
    css <- "body{font-family:Arial,sans-serif;margin:2rem;line-height:1.4}table{border-collapse:collapse;width:100%;margin-bottom:1.5rem}th,td{border:1px solid #ccc;padding:.35rem;text-align:left}th{background:#f3f3f3}h1,h2{margin-top:1.4rem}.note{padding:.75rem;background:#f7f7f7;border-left:4px solid #777}"
    body <- c(
      paste0("<h1>", .sh_html_escape(title), "</h1>"),
      "<p class=\"note\">The report preserves component profiles. Diagnostic drivers are descriptive attributions and are not causal effects. Displayed numbers are rounded for reading; the CSV export bundle keeps complete, unformatted values.</p>",
      "<h2>Integrated diagnosis</h2>", .sh_html_table(.sh_rename_scenario(x@diagnosis)),
      "<h2>Interpretation</h2>", .sh_html_table(expl),
      "<h2>Component profile</h2>", .sh_html_table(x@components),
      "<h2>Diagnostic drivers</h2>", .sh_html_table(x@drivers),
      "<h2>Limiting components</h2>", .sh_html_table(x@limitations)
    )
    if (nrow(x@uncertainty)) {
      body <- c(body, "<h2>Uncertainty</h2>")
      if (.sh_has_scenario(x@uncertainty) || .sh_has_scenario(x@diagnosis)) {
        body <- c(body, paste0("<p class=\"note\">", .sh_html_escape(.sh_scenario_note), "</p>"))
      }
      body <- c(body, .sh_html_table(.sh_rename_scenario(x@uncertainty)))
    }
    if (!is.null(interp)) {
      body <- c(body, "<h2>Interpretation table</h2>",
                "<p>Declared reading rule against the practical threshold delta (see the delta column; delta = 0 when no practical threshold was supplied with the uncertainty table, which for score estimates only states that the interval lies above zero); descriptive/model-based, not by itself causal evidence.</p>",
                .sh_html_table(interp))
    }
    body <- c(body, "<h2>Provenance</h2>", .sh_html_table(prov))
    html <- paste0("<!doctype html><html><head><meta charset=\"utf-8\"><title>", .sh_html_escape(title), "</title><style>", css, "</style></head><body>", paste(body, collapse = "\n"), "</body></html>")
    writeLines(html, file, useBytes = TRUE)
  } else {
    .sh_require_namespace("rmarkdown", paste0(format, " reporting"))
    rmd <- tempfile("agriSoilHealth-report-", fileext = ".Rmd")
    on.exit(unlink(rmd), add = TRUE)
    yaml <- c("---", paste0('title: "', gsub('"', "'", title, fixed = TRUE), '"'),
              if (format == "docx") "output: word_document" else "output: pdf_document", "---", "")
    writeLines(c(yaml, md), rmd, useBytes = TRUE)
    rmarkdown::render(rmd, output_file = basename(file), output_dir = dirname(file), quiet = TRUE, envir = new.env(parent = baseenv()))
  }
  SoilHealthReport(
    sections = list(diagnosis = x@diagnosis, explanation = soilhealth_explain(x)),
    tables = list(components = x@components, drivers = x@drivers, limitations = x@limitations, uncertainty = x@uncertainty),
    files = .sh_report_files(file, format),
    format = format,
    metadata = utils::modifyList(.sh_default_metadata("diagnostic_report"), list(title = title, self_contained_html = format == "html"))
  )
}

#' Create a static self-contained diagnostic dashboard
#'
#' This is a portable HTML snapshot, not a reactive application. It is designed
#' for audit and sharing without introducing a dashboard framework dependency.
#' Cards show the aligned uncertainty band when present; a
#' weight-sensitivity range that crosses a classification threshold is
#' flagged as "class unstable under weight perturbation" and is never
#' presented as a sampling confidence interval.
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param file Output HTML file.
#' @param title Dashboard title.
#' @param overwrite Allow replacement.
#' @return A `SoilHealthReport` object with format `dashboard`.
#' @export
soilhealth_dashboard <- function(x, file = NULL, title = "agriSoilHealth diagnostic dashboard", overwrite = FALSE) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  if (is.null(file)) file <- tempfile("agriSoilHealth-dashboard-", fileext = ".html")
  if (file.exists(file) && !isTRUE(overwrite)) stop("Output file already exists; set `overwrite = TRUE` to replace it.", call. = FALSE)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  id_col <- x@metadata$id_col
  thresholds <- as.numeric(x@metadata$thresholds)
  cards <- vapply(seq_len(nrow(x@diagnosis)), function(i) {
    r <- x@diagnosis[i, , drop = FALSE]
    one <- as.character(r[[id_col]])
    score <- if (is.finite(r$overall_score)) sprintf("%.3f", r$overall_score) else "profile only"
    band <- .sh_band_info(x, one)
    band_html <- ""
    if (is.finite(band$lower)) {
      band_html <- paste0("<div class=\"band\">", .sh_html_escape(band$label),
                          " [", sprintf("%.3f", band$lower), ", ",
                          sprintf("%.3f", band$upper), "]</div>")
      crosses <- .sh_crosses_threshold(band$lower, band$upper, thresholds)
      if (isTRUE(crosses)) {
        band_html <- paste0(band_html, "<div class=\"unstable\">",
                            if (identical(band$type, "weight_sensitivity")) {
                              "class unstable under weight perturbation"
                            } else {
                              "interval crosses a classification threshold"
                            }, "</div>")
      }
    }
    paste0("<div class=\"card\"><strong>", .sh_html_escape(one),
           "</strong><div class=\"score\">", score,
           "</div><div>", .sh_html_escape(r$overall_condition), "</div>",
           band_html, "</div>")
  }, character(1))
  interp <- .sh_report_interpretation(x)
  css <- "body{font-family:Arial,sans-serif;margin:2rem}.cards{display:flex;flex-wrap:wrap;gap:.75rem}.card{border:1px solid #bbb;border-radius:6px;padding:1rem;min-width:160px}.score{font-size:1.6rem;margin:.3rem 0}.band{color:#444;font-size:.85rem;margin-top:.3rem}.unstable{color:#8a4b00;font-weight:bold;font-size:.85rem;margin-top:.2rem}table{border-collapse:collapse;width:100%;margin:1rem 0}th,td{border:1px solid #ccc;padding:.35rem;text-align:left}th{background:#f2f2f2}.note{padding:.75rem;background:#f7f7f7;border-left:4px solid #777}"
  sections <- c(
    "<h2>Main limitations</h2>", .sh_html_table(x@limitations),
    "<h2>Diagnostic drivers</h2>", .sh_html_table(x@drivers),
    "<h2>Interpretation</h2>", .sh_html_table(soilhealth_explain(x)))
  if (nrow(x@uncertainty)) {
    sections <- c(sections, "<h2>Uncertainty</h2>")
    if (.sh_has_scenario(x@uncertainty) || .sh_has_scenario(x@diagnosis)) {
      sections <- c(sections, paste0("<p class=\"note\">",
                                     .sh_html_escape(.sh_scenario_note), "</p>"))
    }
    sections <- c(sections, .sh_html_table(.sh_rename_scenario(x@uncertainty)))
  }
  if (!is.null(interp)) {
    sections <- c(sections, "<h2>Interpretation table</h2>",
                  "<p>Declared reading rule against the practical threshold delta (see the delta column; delta = 0 when no practical threshold was supplied with the uncertainty table, which for score estimates only states that the interval lies above zero); descriptive/model-based, not by itself causal evidence.</p>",
                  .sh_html_table(interp))
  }
  sections <- c(sections, "<h2>Provenance</h2>",
                .sh_html_table(soilhealth_provenance(x)))
  html <- paste0("<!doctype html><html><head><meta charset=\"utf-8\"><title>", .sh_html_escape(title), "</title><style>", css,
    "</style></head><body><h1>", .sh_html_escape(title), "</h1><p class=\"note\">Static audit snapshot. Diagnostic attribution is non-causal and no overall index is manufactured when one was not supplied. Displayed numbers are rounded for reading; the CSV export bundle keeps complete, unformatted values.</p><div class=\"cards\">",
    paste(cards, collapse = ""), "</div>", paste(sections, collapse = "\n"), "</body></html>")
  writeLines(html, file, useBytes = TRUE)
  SoilHealthReport(
    sections = list(diagnosis = x@diagnosis),
    tables = list(drivers = x@drivers, limitations = x@limitations),
    files = .sh_report_files(file, "dashboard"),
    format = "dashboard",
    metadata = utils::modifyList(.sh_default_metadata("diagnostic_dashboard"), list(title = title, interactive = FALSE, self_contained = TRUE))
  )
}

.sh_export_tables <- function(x) {
  if (.sh_is_diagnosis(x)) {
    tabs <- list(diagnosis = x@diagnosis, components = x@components, drivers = x@drivers,
                 limitations = x@limitations, uncertainty = x@uncertainty,
                 provenance = soilhealth_provenance(x))
    return(Filter(function(z) ncol(as.data.frame(z)) > 0L, tabs))
  }
  list(data = soilhealth_as_tidy(x), provenance = soilhealth_provenance(x))
}

#' Export analysis objects for interoperable downstream use
#'
#' @param x An agriSoilHealth object.
#' @param path Output directory for `csv_bundle` or file path for `rds`.
#' @param format `csv_bundle` or `rds`.
#' @param overwrite Allow replacement of existing output.
#' @return A `SoilHealthReport` object recording exported files.
#' @export
soilhealth_export <- function(x, path, format = c("csv_bundle", "rds"), overwrite = FALSE) {
  format <- match.arg(format)
  if (missing(path) || length(path) != 1L || is.na(path) || !nzchar(path)) stop("`path` must be one non-empty output path.", call. = FALSE)
  if (format == "rds") {
    if (file.exists(path) && !isTRUE(overwrite)) stop("RDS output already exists; set `overwrite = TRUE` to replace it.", call. = FALSE)
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    saveRDS(x, path)
    files <- .sh_report_files(path, "rds")
  } else {
    if (file.exists(path) && !dir.exists(path)) stop("CSV bundle `path` exists and is not a directory.", call. = FALSE)
    existing <- if (dir.exists(path)) list.files(path, all.files = FALSE, full.names = TRUE) else character()
    if (length(existing) && !isTRUE(overwrite)) stop("CSV bundle directory is not empty; set `overwrite = TRUE` to replace bundle files.", call. = FALSE)
    if (length(existing) && isTRUE(overwrite)) unlink(existing, recursive = TRUE, force = TRUE)
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
    tabs <- .sh_export_tables(x)
    files_vec <- character()
    for (nm in names(tabs)) {
      f <- file.path(path, paste0(nm, ".csv"))
      utils::write.csv(as.data.frame(tabs[[nm]], stringsAsFactors = FALSE), f, row.names = FALSE, na = "")
      files_vec <- c(files_vec, f)
    }
    manifest <- file.path(path, "EXPORT_MANIFEST.txt")
    writeLines(c(paste0("agriSoilHealth version: ", .sh_package_version),
                 "Format: csv_bundle", paste0("Files: ", paste(basename(files_vec), collapse = ", "))), manifest)
    files_vec <- c(files_vec, manifest)
    files <- data.frame(path = normalizePath(files_vec, winslash = "/", mustWork = FALSE), format = c(rep("csv", length(files_vec) - 1L), "manifest"), exists = file.exists(files_vec), stringsAsFactors = FALSE)
  }
  SoilHealthReport(
    sections = list(), tables = list(), files = files, format = "export_bundle",
    metadata = utils::modifyList(.sh_default_metadata("interoperability_export"), list(export_format = format))
  )
}
