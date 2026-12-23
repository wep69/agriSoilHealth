# Interpretation layer (Phase 2): figures and reading tables for estimates,
# contrasts, bootstrap superiority, profiles, heatmaps and trajectories.
#
# Design rules shared by every figure in this file:
# * base graphics only, no new dependency;
# * colourblind-safe Okabe-Ito colours (cividis approximation for the
#   heatmap), always with symbol/line-type redundancy so colour is never
#   the only encoding;
# * component order is fixed by first appearance in the supplied object
#   and is never re-sorted by value, so profiles stay comparable;
# * missing values are drawn explicitly (empty slot + "NA"), never as a
#   silent gap;
# * every figure carries a subtitle naming the interval type, the sample
#   size when known, and the non-causal reading;
# * `par()` is restored on exit and the plotted data are returned
#   invisibly.

.sh_oi_colours <- c("#0072B2", "#D55E00", "#009E73", "#E69F00",
                    "#56B4E9", "#CC79A7", "#F0E442", "#000000")

.sh_oi_palette <- function(n) {
  if (n < 1L) return(character())
  rep_len(.sh_oi_colours, n)
}

# Approximate cividis stops (dark blue -> grey -> yellow), interpolated in
# RGB space. Declared as an approximation wherever it is labelled.
.sh_cividis_stops <- c("#00224E", "#123570", "#3B496C", "#575C6D", "#707173",
                       "#8A8678", "#A59C74", "#C0B46C", "#DDCC5E", "#FEE838")

.sh_hex_ramp <- function(stops, n) {
  if (n < 1L) return(character())
  rgb_stops <- t(vapply(stops, function(z) {
    c(strtoi(substr(z, 2L, 3L), 16L), strtoi(substr(z, 4L, 5L), 16L),
      strtoi(substr(z, 6L, 7L), 16L))
  }, numeric(3)))
  pos <- seq(0, 1, length.out = length(stops))
  at <- if (n == 1L) 0.5 else seq(0, 1, length.out = n)
  chan <- vapply(seq_len(3L), function(k) {
    stats::approx(pos, rgb_stops[, k], xout = at, rule = 2)$y
  }, numeric(n))
  sprintf("#%02X%02X%02X", round(chan[, 1L]), round(chan[, 2L]),
          round(chan[, 3L]))
}

.sh_cividis <- function(n = 32L) .sh_hex_ramp(.sh_cividis_stops, n)

.sh_alpha <- function(colour, alpha = "33") paste0(substr(colour, 1L, 7L), alpha)

.sh_fmt3 <- function(x) {
  out <- sprintf("%.3f", x)
  out[!is.finite(x)] <- "NA"
  out
}

.sh_fmt_prob <- function(x) {
  out <- sprintf("%.3f", x)
  out[!is.finite(x)] <- "NA"
  out
}

# Human-readable interval-type labels for figures. Internal codes such as
# "derived_from_se_95pct" stay in the returned data; figures spell them out.
.sh_interval_label <- function(type) {
  labels <- c(
    derived_from_se_95pct = "95% interval derived from standard errors",
    studentized = "studentized bootstrap-t interval",
    percentile = "percentile bootstrap interval",
    percentile_fallback = "percentile bootstrap interval (fallback: studentized not available)",
    bca = "BCa bootstrap interval",
    posterior_hdi_dirichlet_bayes_bootstrap = "posterior HDI (Dirichlet Bayesian bootstrap)",
    posterior_hdi_dirichlet_weights = "posterior HDI (Dirichlet weight prior)",
    posterior_hdi_dirichlet_reference = "posterior HDI (Dirichlet reference posterior)",
    posterior_hdi_beta = "posterior HDI (Beta posterior)",
    posterior_hdi_uncertainty_sources = "posterior HDI (Monte Carlo uncertainty sources)",
    posterior_hdi_brms = "posterior HDI (brms/Stan model)"
  )
  out <- unname(labels[type])
  out[is.na(out)] <- type[is.na(out)]
  out
}

# Monte Carlo SE text for a probability. When every replicate agrees
# (p = 0 or 1) the plug-in SE is 0 and the honest statement is the 1/B
# upper bound recorded in the *_mc_se_type column; never show a bare
# small number that reads as an ordinary standard error.
.sh_mcse_label <- function(p, mc_se, mc_se_type = NA_character_, B = NA_real_,
                           short = FALSE) {
  upper <- identical(mc_se_type, "upper_bound_1_over_B") ||
    (is.finite(p) && p %in% c(0, 1) && is.finite(mc_se) && mc_se == 0)
  if (upper) {
    bound <- if (is.finite(mc_se) && mc_se > 0) mc_se else if (is.finite(B) && B > 0) 1 / B else NA_real_
    if (short) {
      return(sprintf("MC SE <= %s (1/B bound)", .sh_fmt_mcse(bound)))
    }
    return(sprintf("MC SE <= %s (1/B upper bound, all replicates agree)",
                   .sh_fmt_mcse(bound)))
  }
  sprintf("MC SE %s", .sh_fmt_mcse(mc_se))
}

.sh_fmt_mcse <- function(x) {
  out <- sprintf("%.4f", x)
  out[!is.finite(x)] <- "NA"
  out
}

.sh_first_col <- function(d, candidates) {
  hit <- intersect(candidates, names(d))
  if (length(hit)) hit[1L] else NULL
}

.sh_num_vec <- function(d, candidates) {
  col <- .sh_first_col(d, candidates)
  if (is.null(col)) return(NULL)
  suppressWarnings(as.numeric(d[[col]]))
}

.sh_check_delta_arg <- function(delta, allow_null = FALSE) {
  if (is.null(delta) && allow_null) return(NULL)
  if (!is.numeric(delta) || length(delta) != 1L || is.na(delta) ||
      !is.finite(delta) || delta < 0) {
    stop("`delta` must be one finite non-negative number (the practical-difference threshold, in response units).",
         call. = FALSE)
  }
  as.numeric(delta)
}

# --- plot scaffolding -------------------------------------------------------

# Inches per margin line once plot.new() applies the plot `cex`. Margin
# lines are converted with the character height at the *plotted* cex
# (par("cin")[2] * cex), not the pre-plot par("csi"): dividing a label
# width by the pre-plot csi under-allocates the left margin by the cex
# factor and clips the first character of the widest label.
.sh_line_inches <- function(cex = 0.9) {
  graphics::par("mex") * graphics::par("cin")[2L] * cex
}

# Width/height in inches of text drawn with expansion `k` relative to the
# plot cex (so text(cex = k) / axis(cex.axis = k) after .sh_plot_setup()).
# strwidth()'s cex is relative to the *current* par("cex"), which differs
# before and after setup, hence the rescaling.
.sh_text_width <- function(s, k = 1, cex = 0.9) {
  graphics::strwidth(s, units = "inches", cex = cex * k / graphics::par("cex"))
}
.sh_text_height <- function(s, k = 1, cex = 0.9) {
  graphics::strheight(s, units = "inches", cex = cex * k / graphics::par("cex"))
}

# Left margin in lines fitting `left_labels` drawn with las = 1 at the
# plot cex: the widest line of a multi-line label decides, labels end
# mgp[2] = 0.7 lines left of the axis, plus 0.5 line of figure-edge pad.
.sh_left_lines <- function(left_labels = NULL, cex = 0.9) {
  if (!length(left_labels)) return(4.5)
  lines <- unlist(strsplit(left_labels, "\n", fixed = TRUE))
  width_in <- max(.sh_text_width(lines, k = 1, cex = cex))
  min(32, max(4.5, width_in / .sh_line_inches(cex) + 1.2))
}

# Set margins that fit `left_labels` (drawn with las = 1) and the subtitle /
# legend block below the x axis. Returns the previous par() settings; every
# caller restores them with on.exit().
.sh_plot_setup <- function(left_labels = NULL, subtitle_lines = 0L,
                           legend_rows = 0L, top = 4.2, right = 2,
                           cex = 0.9) {
  old <- graphics::par(no.readonly = TRUE)
  left <- .sh_left_lines(left_labels, cex = cex)
  bottom <- 3.6 + subtitle_lines * 1.05 + legend_rows * 1.35 + 0.6
  graphics::par(mar = c(bottom, left, top, right), mgp = c(2.2, 0.7, 0),
                cex = cex, cex.axis = 1, xpd = FALSE)
  old
}

# Draw subtitle lines and an optional legend in the bottom margin. Must be
# called after the main plot exists (uses par("usr")).
.sh_plot_finish <- function(subtitle = character(), legend = NULL,
                            subtitle_offset = 0) {
  usr <- graphics::par("usr")
  mar <- graphics::par("mar")
  csi <- graphics::par("csi")
  pin <- graphics::par("pin")
  line_h <- csi * graphics::par("mex") * diff(usr[3:4]) / pin[2L]
  x_left <- usr[1L] - (mar[2L] - 0.4) * csi * diff(usr[1:2]) / pin[1L]
  if (length(subtitle)) {
    for (i in seq_along(subtitle)) {
      graphics::mtext(subtitle[i], side = 1L,
                      line = 3.4 + subtitle_offset + (i - 1) * 1.05,
                      adj = 0, cex = 0.8, xpd = TRUE)
    }
  }
  if (!is.null(legend) && length(legend$legend)) {
    y <- usr[3L] - (3.4 + subtitle_offset + length(subtitle) * 1.05 + 0.7) * line_h
    args <- utils::modifyList(
      list(x = x_left, y = y, xjust = 0, yjust = 1, xpd = TRUE,
           bty = "n", cex = 0.8),
      legend)
    do.call(graphics::legend, args)
  }
  invisible(NULL)
}

.sh_legend_rows <- function(n_entries, ncol) {
  if (!n_entries) 0L else as.integer(ceiling(n_entries / ncol))
}

# Wrap subtitle lines so nothing is clipped at the right figure edge.
# .sh_plot_finish() draws them with mtext(adj = 0), i.e. starting at the
# left edge of the *plot region*, so the usable width is the device width
# minus the left margin that `left_labels` will occupy (not the full
# device width). Widths are measured with strwidth() at the subtitle
# expansion: mtext(cex = 0.8) is *not* scaled by par("cex") (unlike
# text()/axis()), so the subtitle is drawn at absolute expansion 0.8 and
# must be measured as such. Wrapping is word by word; a
# single token wider than the usable width is split by character so no
# content is lost. Call before .sh_plot_setup() with the same
# `left_labels` so the bottom margin counts the wrapped lines.
.sh_wrap_lines <- function(lines, left_labels = NULL, cex = 0.9) {
  lines <- lines[nzchar(lines)]
  if (!length(lines)) return(character())
  left_in <- .sh_left_lines(left_labels, cex = cex) * .sh_line_inches(cex)
  avail <- max(1, graphics::par("din")[1L] - left_in - 0.12)
  width_of <- function(s) {
    graphics::strwidth(s, units = "inches", cex = 0.8 / graphics::par("cex"))
  }
  wrap_one <- function(z) {
    words <- strsplit(trimws(z), "[[:space:]]+")[[1L]]
    out <- character()
    current <- ""
    for (word in words) {
      while (width_of(word) > avail && nchar(word) > 1L) {
        # Split an over-wide token at the widest fitting prefix.
        chars <- strsplit(word, "", fixed = TRUE)[[1L]]
        widths <- vapply(seq_along(chars), function(i) {
          width_of(paste(chars[seq_len(i)], collapse = ""))
        }, numeric(1))
        take <- max(1L, sum(widths <= avail))
        piece <- paste(chars[seq_len(take)], collapse = "")
        if (nzchar(current)) {
          out <- c(out, current)
          current <- ""
        }
        out <- c(out, piece)
        word <- paste(chars[-seq_len(take)], collapse = "")
      }
      candidate <- if (nzchar(current)) paste(current, word) else word
      if (width_of(candidate) <= avail || !nzchar(current)) {
        current <- candidate
      } else {
        out <- c(out, current)
        current <- word
      }
    }
    c(out, current[nzchar(current)])
  }
  unlist(lapply(lines, wrap_one), use.names = FALSE)
}

.sh_legend_ncol <- function(entries) {
  if (length(entries) > 3L && max(nchar(entries)) <= 34L) 2L else 1L
}

# --- diagnosis band / threshold helpers ------------------------------------

# Uncertainty band aligned to one diagnosis unit. A scenario_* range is a
# weight-sensitivity range, never a sampling confidence interval, and is
# labelled as such everywhere it appears.
.sh_band_info <- function(x, id) {
  id_col <- x@metadata$id_col
  row <- x@diagnosis[as.character(x@diagnosis[[id_col]]) == id, , drop = FALSE]
  grab <- function(d) {
    if (!nrow(d)) return(NULL)
    if (all(c("scenario_lower", "scenario_upper") %in% names(d)) &&
        is.finite(d$scenario_lower[1L]) && is.finite(d$scenario_upper[1L])) {
      return(list(lower = d$scenario_lower[1L], upper = d$scenario_upper[1L],
                  type = "weight_sensitivity",
                  label = "weight-sensitivity range (not a sampling confidence interval)"))
    }
    if (all(c("lower", "upper") %in% names(d)) &&
        is.finite(d$lower[1L]) && is.finite(d$upper[1L])) {
      return(list(lower = d$lower[1L], upper = d$upper[1L],
                  type = "interval", label = "interval (lower-upper)"))
    }
    NULL
  }
  band <- grab(row)
  if (is.null(band) && nrow(x@uncertainty) && id_col %in% names(x@uncertainty)) {
    band <- grab(x@uncertainty[as.character(x@uncertainty[[id_col]]) == id, ,
                               drop = FALSE])
  }
  if (is.null(band)) {
    band <- list(lower = NA_real_, upper = NA_real_, type = NA_character_,
                 label = NA_character_)
  }
  band
}

# Does [lower, upper] straddle a classification threshold? Classes change
# at the threshold itself (score >= threshold enters the upper class), so a
# band crosses when lower < threshold <= upper.
.sh_crosses_threshold <- function(lower, upper, thresholds) {
  if (!length(thresholds) || !is.finite(lower) || !is.finite(upper)) {
    return(NA)
  }
  any(lower < thresholds & upper >= thresholds)
}

# --- standardising estimate / contrast inputs -------------------------------

# One row per estimate or difference, whatever the source object. Columns:
# label, estimate, lower, upper, n_units, n_units_a, n_units_b,
# probability_a_better(+_mc_se), probability_by_delta(+_mc_se),
# delta_column, interval_type, status; plus `kind` ("difference" or
# "estimate") and a provenance `note`. Bootstrap estimates carry the point
# estimate in `observed`; superiority rows carry n_units_a/n_units_b and
# their total fills n_units when no total was supplied.
.sh_contrast_frame <- function(x) {
  note <- character()
  if (is.list(x) && !is.data.frame(x) && "contrasts" %in% names(x)) {
    if (!is.null(x$adjust)) {
      note <- c(note, paste0("multiplicity adjustment: ", x$adjust))
    }
    if (!is.null(x$interaction_note) && length(x$interaction_note) &&
        !is.na(x$interaction_note)) {
      note <- c(note, "interaction present: marginal means average over the interacting factor")
    }
    inner <- .sh_contrast_frame(x$contrasts)
    inner$note <- c(note, inner$note)
    return(inner)
  }
  if (.sh_is_uncertainty(x)) {
    inner <- .sh_contrast_frame(x@estimates)
    inner$note <- c(paste0("method: ", x@method), inner$note)
    return(inner)
  }
  if (.sh_is_monitoring(x)) {
    if (!"observed_mean_change" %in% names(x@estimates)) {
      stop("This SoilHealthMonitoring object has no mean-change estimates to interpret; supply its estimates data frame or a trajectory/monitor result.",
           call. = FALSE)
    }
    inner <- .sh_contrast_frame(x@estimates)
    inner$note <- c(paste0("method: ", x@method), inner$note)
    return(inner)
  }
  if (!is.data.frame(x)) {
    stop("`x` must be a data frame of estimates/contrasts, a soilhealth_compare() result, a SoilHealthUncertainty object, or an MDC SoilHealthMonitoring object.",
         call. = FALSE)
  }
  d <- as.data.frame(x, stringsAsFactors = FALSE)
  if (!nrow(d)) stop("`x` has no rows to plot or interpret.", call. = FALSE)

  kind <- "estimate"
  label <- NULL
  estimate <- NULL
  if (all(c("group_a", "group_b", "observed_difference") %in% names(d))) {
    kind <- "difference"
    label <- paste0(as.character(d$group_a), " - ", as.character(d$group_b))
    estimate <- as.numeric(d$observed_difference)
  } else if ("observed_mean_change" %in% names(d)) {
    kind <- "difference"
    estimate <- as.numeric(d$observed_mean_change)
    group_cols <- setdiff(names(d)[vapply(d, function(z) is.character(z) || is.factor(z), logical(1))],
                          c("status", "mdc_basis", "power_message", "change_classification"))
    label <- if (length(group_cols)) {
      apply(d[group_cols], 1L, function(z) paste(z, collapse = " / "))
    } else {
      rep("mean change", nrow(d))
    }
  } else {
    estimate <- .sh_num_vec(d, c("estimate", "observed_difference",
                                 "posterior_median", "posterior_mean", "observed",
                                 "emmean", "mean", "change"))
    if (is.null(estimate)) {
      stop("No estimate column found: expected one of estimate, observed_difference, observed, emmean, mean, or observed_mean_change.",
           call. = FALSE)
    }
    if ("contrast" %in% names(d) || "observed_difference" %in% names(d)) {
      kind <- "difference"
    }
    label_col <- .sh_first_col(d, c("label", "contrast", "term"))
    if (!is.null(label_col)) {
      label <- as.character(d[[label_col]])
    } else {
      group_cols <- setdiff(
        names(d)[vapply(d, function(z) is.character(z) || is.factor(z), logical(1))],
        c("interval_type", "status", "probability_type", "interaction_note",
          "mdc_basis", "power_message", "change_classification", "kind",
          "alpha", "group_a", "group_b"))
      label <- if (length(group_cols)) {
        apply(d[group_cols], 1L, function(z) paste(z, collapse = " / "))
      } else {
        paste0("row ", seq_len(nrow(d)))
      }
    }
  }

  lower <- .sh_num_vec(d, c("lower", "lower.CL", "ci_lower", "conf.low"))
  upper <- .sh_num_vec(d, c("upper", "upper.CL", "ci_upper", "conf.high"))
  interval_type <- if ("interval_type" %in% names(d)) {
    as.character(d$interval_type)
  } else {
    rep(NA_character_, nrow(d))
  }
  if (is.null(lower) || is.null(upper)) {
    se <- .sh_num_vec(d, c("SE", "se", "std_error", "std.error"))
    if (!is.null(se)) {
      df <- .sh_num_vec(d, c("df", "df.residual"))
      crit <- if (!is.null(df) && any(is.finite(df) & df > 0)) {
        ifelse(is.finite(df) & df > 0, stats::qt(0.975, df), stats::qnorm(0.975))
      } else {
        rep(stats::qnorm(0.975), nrow(d))
      }
      lower <- estimate - crit * se
      upper <- estimate + crit * se
      interval_type <- ifelse(is.na(interval_type),
                              "derived_from_se_95pct", interval_type)
    } else {
      lower <- rep(NA_real_, nrow(d))
      upper <- rep(NA_real_, nrow(d))
    }
  }
  bad <- is.finite(lower) & is.finite(upper) & lower > upper
  if (any(bad)) {
    stop("Interval lower bound exceeds the upper bound in at least one row; fix the supplied interval before plotting.",
         call. = FALSE)
  }

  n_units <- .sh_num_vec(d, c("n_units", "n_pairs", "n", "n_obs"))
  if (is.null(n_units)) n_units <- rep(NA_real_, nrow(d))
  n_a <- .sh_num_vec(d, c("n_units_a", "n_a"))
  n_b <- .sh_num_vec(d, c("n_units_b", "n_b"))
  # A difference row that declares per-group unit counts also declares
  # its total: fill n_units = n_units_a + n_units_b where the total was
  # not supplied, instead of reporting NA next to known counts. A
  # supplied n_units is never overwritten.
  if (!is.null(n_a) && !is.null(n_b)) {
    fill <- !is.finite(n_units) & is.finite(n_a) & is.finite(n_b)
    n_units[fill] <- n_a[fill] + n_b[fill]
  }
  prob <- .sh_num_vec(d, c("probability_a_better", "probability"))
  prob_se <- .sh_num_vec(d, c("probability_a_better_mc_se", "probability_mc_se"))
  prob_delta <- .sh_num_vec(d, c("probability_a_better_by_delta",
                                 "prob_gt_delta"))
  prob_delta_se <- .sh_num_vec(d, c("probability_a_better_by_delta_mc_se",
                                    "prob_gt_delta_mc_se"))
  pd_col <- .sh_num_vec(d, "pd")
  prob_rope <- .sh_num_vec(d, "prob_rope")
  probability_type <- if ("probability_type" %in% names(d)) {
    as.character(d$probability_type)
  } else {
    rep(NA_character_, nrow(d))
  }
  prob_se_type <- if ("probability_a_better_mc_se_type" %in% names(d)) {
    as.character(d$probability_a_better_mc_se_type)
  } else {
    rep(NA_character_, nrow(d))
  }
  prob_delta_se_type <- if ("probability_a_better_by_delta_mc_se_type" %in% names(d)) {
    as.character(d$probability_a_better_by_delta_mc_se_type)
  } else {
    rep(NA_character_, nrow(d))
  }
  b_reps <- .sh_num_vec(d, "B")
  delta_col <- .sh_num_vec(d, "delta")
  fill_na <- function(z) if (is.null(z)) rep(NA_real_, nrow(d)) else z
  status <- if ("status" %in% names(d)) {
    as.character(d$status)
  } else {
    rep("ok", nrow(d))
  }
  status[is.na(status) | !nzchar(status)] <- "ok"

  # Per-row kind: Bayesian-bootstrap estimates mix group means and
  # differences in one frame; delta readings apply only to differences.
  row_kind <- rep(kind, nrow(d))
  # Delta readings are restricted only where the input declares row
  # kinds (e.g. Bayesian group means vs differences); a generic
  # estimate/contrast frame keeps the legacy reading against delta.
  delta_applies <- rep(TRUE, nrow(d))
  if ("kind" %in% names(d)) {
    supplied_kind <- as.character(d$kind)
    row_kind <- ifelse(supplied_kind == "difference", "difference",
                       "estimate")
    delta_applies <- supplied_kind == "difference"
  }
  out <- data.frame(
    label = label, kind = row_kind, delta_applies = delta_applies,
    estimate = estimate, lower = lower,
    upper = upper,
    n_units = n_units, n_units_a = fill_na(n_a), n_units_b = fill_na(n_b),
    probability_a_better = fill_na(prob),
    probability_a_better_mc_se = fill_na(prob_se),
    probability_by_delta = fill_na(prob_delta),
    probability_by_delta_mc_se = fill_na(prob_delta_se),
    probability_a_better_mc_se_type = prob_se_type,
    probability_by_delta_mc_se_type = prob_delta_se_type,
    B = fill_na(b_reps),
    pd = fill_na(pd_col),
    prob_rope = fill_na(prob_rope),
    probability_type = probability_type,
    delta_column = fill_na(delta_col),
    interval_type = interval_type, status = status,
    stringsAsFactors = FALSE
  )
  list(data = out, kind = kind, note = note)
}

# Declared reading rule against a practical threshold delta.
.sh_reading <- function(lower, upper, delta) {
  out <- rep("inconclusive", length(lower))
  ok <- is.finite(lower) & is.finite(upper)
  out[ok & lower > delta] <- "exceeds_delta"
  out[ok & upper < -delta] <- "below_minus_delta"
  out[ok & lower >= -delta & upper <= delta] <- "within_delta"
  out[!ok] <- "inconclusive"
  out
}

# Bootstrap probability matching the requested delta, when the supplied
# table actually contains it. Never recomputed from a mismatched delta.
.sh_prob_for_delta <- function(row, delta) {
  if (delta == 0 && is.finite(row$delta_column) && row$delta_column == 0 &&
      is.finite(row$probability_by_delta)) {
    return(list(p = row$probability_by_delta,
                mc_se = row$probability_by_delta_mc_se,
                mc_se_type = row$probability_by_delta_mc_se_type,
                B = row$B, basis = "delta = 0"))
  }
  if (delta == 0 && is.finite(row$probability_a_better)) {
    return(list(p = row$probability_a_better,
                mc_se = row$probability_a_better_mc_se,
                mc_se_type = row$probability_a_better_mc_se_type,
                B = row$B, basis = "delta = 0"))
  }
  if (is.finite(row$delta_column) && delta == row$delta_column &&
      is.finite(row$probability_by_delta)) {
    return(list(p = row$probability_by_delta,
                mc_se = row$probability_by_delta_mc_se,
                mc_se_type = row$probability_by_delta_mc_se_type,
                B = row$B,
                basis = paste0("delta = ", .sh_fmt3(delta))))
  }
  list(p = NA_real_, mc_se = NA_real_, mc_se_type = NA_character_,
       B = row$B, basis = NA_character_)
}

.sh_n_label <- function(row) {
  if (is.finite(row$n_units_a) && is.finite(row$n_units_b)) {
    return(sprintf("n = %d vs %d units", row$n_units_a, row$n_units_b))
  }
  if (is.finite(row$n_units)) {
    return(sprintf("n = %d units", row$n_units))
  }
  NA_character_
}

# --- forest-style drawing shared by forest and superiority plots -----------

.sh_reading_style <- function(reading) {
  style <- list(
    exceeds_delta = list(col = "#009E73", pch = 19L, label = "interval above delta"),
    below_minus_delta = list(col = "#D55E00", pch = 17L, label = "interval below -delta"),
    within_delta = list(col = "#0072B2", pch = 15L, label = "interval within +/-delta"),
    inconclusive = list(col = "#666666", pch = 1L, label = "inconclusive vs delta"),
    not_a_difference = list(col = "#666666", pch = 1L,
                            label = "estimate (delta reading applies to differences only)")
  )
  style[reading]
}

# d: standardised frame from .sh_contrast_frame() plus `reading` and
# `label_display`. Draws ROPE band, zero line, intervals and points.
.sh_forest_draw <- function(d, delta, main, xlab, subtitle,
                            legend_extra = NULL) {
  n <- nrow(d)
  # Multi-line row labels (superiority rows carry estimate + probability)
  # need more vertical room than one unit per row, or labels overlap.
  label_lines <- max(vapply(strsplit(d$label_display, "\n", fixed = TRUE),
                            length, integer(1)))
  step <- max(1, 0.52 * label_lines)
  y <- rev(seq_len(n)) * step
  y_top <- n * step
  styles <- .sh_reading_style(d$reading)
  cols <- vapply(styles, function(z) z$col, character(1))
  pchs <- vapply(styles, function(z) z$pch, integer(1))
  vals <- c(d$estimate, d$lower, d$upper, 0, -delta, delta)
  vals <- vals[is.finite(vals)]
  if (!length(vals)) stop("No finite estimates or intervals to plot.", call. = FALSE)
  xr <- range(vals)
  pad <- max(0.05 * diff(xr), 0.01)
  xlim <- c(xr[1L] - pad, xr[2L] + pad)
  present <- unique(d$reading)
  legend_entries <- c(
    if (delta > 0) sprintf("ROPE +/-%s (analyst-declared)", .sh_fmt3(delta)),
    "zero",
    vapply(present, function(r) .sh_reading_style(r)[[1L]]$label, character(1)),
    legend_extra$legend
  )
  legend_cols <- c(if (delta > 0) "#999999", "#000000",
                   vapply(present, function(r) .sh_reading_style(r)[[1L]]$col, character(1)),
                   legend_extra$col)
  legend_pch <- c(if (delta > 0) 15L, NA_integer_,
                  vapply(present, function(r) .sh_reading_style(r)[[1L]]$pch, integer(1)),
                  legend_extra$pch)
  legend_lty <- c(if (delta > 0) 0L, 2L,
                  rep(0L, length(present)), legend_extra$lty)
  ncol <- .sh_legend_ncol(legend_entries)
  subtitle <- .sh_wrap_lines(subtitle, left_labels = d$label_display)
  old <- .sh_plot_setup(left_labels = d$label_display,
                        subtitle_lines = length(subtitle),
                        legend_rows = .sh_legend_rows(length(legend_entries), ncol))
  on.exit(graphics::par(old), add = TRUE)
  # Headroom above the top row so the ROPE label sits inside the panel,
  # clear of the top border (it was previously struck through by it).
  graphics::plot(NA, xlim = xlim, ylim = c(0.4, y_top + 1.05), axes = FALSE,
                 xlab = xlab, ylab = "", main = main, cex.main = 1.05)
  if (delta > 0) {
    graphics::rect(-delta, 0.4, delta, y_top + 0.6,
                   col = .sh_alpha("#999999", "2E"), border = NA)
    graphics::abline(v = c(-delta, delta), lty = 3L, col = "#666666")
    # Label above the plot box, centred on the band: inside the band the
    # dashed zero line would strike through the text. Clamp the centre so
    # the label stays inside the x range when zero is near an edge.
    half_w <- graphics::strwidth("ROPE", units = "user", cex = 0.75) / 2
    x_rope <- if (2 * half_w < diff(xlim)) {
      min(max(0, xlim[1L] + half_w), xlim[2L] - half_w)
    } else {
      mean(xlim)
    }
    graphics::text(x_rope, y_top + 0.83, "ROPE",
                   adj = c(0.5, 0.5), cex = 0.75, col = "#444444")
  }
  graphics::abline(v = 0, lty = 2L, col = "#000000")
  ok <- is.finite(d$lower) & is.finite(d$upper)
  if (any(ok)) {
    graphics::segments(d$lower[ok], y[ok], d$upper[ok], y[ok],
                       col = cols[ok], lwd = 1.6)
    cap <- 0.14
    graphics::segments(d$lower[ok], y[ok] - cap, d$lower[ok], y[ok] + cap,
                       col = cols[ok], lwd = 1.2)
    graphics::segments(d$upper[ok], y[ok] - cap, d$upper[ok], y[ok] + cap,
                       col = cols[ok], lwd = 1.2)
  }
  fin <- is.finite(d$estimate)
  graphics::points(d$estimate[fin], y[fin], pch = pchs[fin], col = cols[fin],
                   cex = 1.15)
  if (any(!fin)) {
    graphics::text(xlim[1L], y[!fin], "NA", adj = c(0, 0.5), cex = 0.85,
                   col = "#666666", font = 2L)
  }
  graphics::axis(1L)
  # Row labels drawn manually: axis() silently thins multi-line labels
  # it judges too tall, which dropped the middle superiority row.
  usr <- graphics::par("usr")
  pin <- graphics::par("pin")
  gap_x <- 0.7 * graphics::par("csi") * graphics::par("mex") *
    diff(usr[1:2]) / pin[1L]
  # Shrink row labels when the panel is short (long subtitle) so
  # multi-line labels never overlap neighbouring rows.
  spacing_in <- pin[2L] * step / diff(usr[3:4])
  label_cex <- min(1, 0.92 * spacing_in /
                     (((label_lines - 1) * 1.3 + 1) *
                      graphics::strheight("M", units = "inches", cex = 1)))
  # Draw line by line: multi-line text() line spacing does not scale
  # with cex, so a shrunk 3-line label would still overlap its neighbour.
  line_step <- 1.3 * graphics::strheight("M", units = "inches", cex = 1) *
    label_cex * diff(usr[3:4]) / pin[2L]
  for (i in seq_len(n)) {
    lines_i <- strsplit(d$label_display[i], "\n", fixed = TRUE)[[1L]]
    offsets <- (length(lines_i) - 1) / 2 - (seq_along(lines_i) - 1)
    graphics::text(usr[1L] - gap_x, y[i] + offsets * line_step, lines_i,
                   adj = c(1, 0.5), cex = label_cex, xpd = TRUE)
  }
  graphics::box()
  .sh_plot_finish(subtitle, legend = list(
    legend = legend_entries, col = legend_cols, pch = legend_pch,
    lty = legend_lty, ncol = ncol, pt.cex = 1.05))
  invisible(NULL)
}

.sh_interval_subtitle <- function(d, note = character()) {
  types <- unique(d$interval_type[!is.na(d$interval_type) & nzchar(d$interval_type)])
  method <- if (length(types)) {
    paste0("Interval: ",
           paste(.sh_interval_label(types), collapse = "; "), ".")
  } else {
    "Interval as supplied (type not declared in the input)."
  }
  c(method, note)
}

#' Forest plot of contrasts or group differences
#'
#' Draws one estimate and interval per row against zero and an
#' analyst-declared practical threshold `delta` (the shaded ROPE band
#' \eqn{\pm delta}). Colour and symbol both encode the declared reading
#' rule (see [soilhealth_interpretation_table()]). The plot is a display
#' of supplied estimates; it does not by itself establish causality.
#'
#' @param x A data frame of contrasts (columns `label`/`contrast`,
#'   `estimate`/`observed_difference`, `lower`, `upper`, optionally
#'   `n_units`), a [soilhealth_superiority()] result, a
#'   [soilhealth_compare()] result, bootstrap estimates, or a
#'   `SoilHealthUncertainty` object.
#' @param delta Practical-difference threshold in response units; the ROPE
#'   band is `[-delta, delta]`. `delta = 0` draws no band.
#' @param main Plot title.
#' @param xlab X-axis label; include the response unit when known.
#' @param ... Currently unused; reserved for graphical parameters.
#' @return The plotted data, invisibly, including `reading` and
#'   `plot_order`.
#' @export
soilhealth_plot_forest <- function(x, delta = 0, main = "Estimates and intervals",
                                   xlab = "Estimate (response units)", ...) {
  delta <- .sh_check_delta_arg(delta)
  z <- .sh_contrast_frame(x)
  d <- z$data
  d$reading <- .sh_reading(d$lower, d$upper, delta)
  # delta is a practical-difference threshold: group-mean/estimate rows
  # get no delta reading (grey, inconclusive symbol, labelled as such).
  d$reading[!d$delta_applies] <- "not_a_difference"
  d$delta <- delta
  d$plot_order <- seq_len(nrow(d))
  d$label_display <- vapply(seq_len(nrow(d)), function(i) {
    n_lab <- .sh_n_label(d[i, , drop = FALSE])
    est_lab <- if (is.finite(d$lower[i]) && is.finite(d$upper[i])) {
      sprintf("%s [%s, %s]", .sh_fmt3(d$estimate[i]), .sh_fmt3(d$lower[i]),
              .sh_fmt3(d$upper[i]))
    } else {
      sprintf("%s [no interval]", .sh_fmt3(d$estimate[i]))
    }
    paste0(d$label[i], if (!is.na(n_lab)) paste0(" (", n_lab, ")"),
           "\n", est_lab)
  }, character(1))
  subtitle <- c(
    .sh_interval_subtitle(d, z$note),
    if (delta > 0) {
      sprintf("Shaded band: ROPE +/-%s, declared by the analyst, not a package default.",
              .sh_fmt3(delta))
    } else {
      "delta = 0: no practical-threshold (ROPE) band declared."
    },
    if (any(!d$delta_applies)) {
      "Estimate rows carry no delta reading: delta is a difference threshold."
    },
    "Reading is associational unless the design and model support a causal estimand."
  )
  .sh_forest_draw(d, delta, main, xlab, subtitle)
  attr(d, "subtitle") <- subtitle
  invisible(d)
}

#' Profile plot of group estimates by component
#'
#' Points and intervals per component for one or more groups (for example
#' bootstrap estimates by treatment and indicator). Component order is
#' fixed by first appearance in the input and never sorted by value;
#' groups differ by colour and symbol. When every estimate and interval
#' lies in `[0, 1]` the axis is the score scale 0-1.
#'
#' @param x A data frame with `group` (or other grouping columns),
#'   `component`/`indicator`, `estimate`/`observed`, `lower`, `upper` and
#'   optionally `n_units`; or a `SoilHealthUncertainty` object whose
#'   estimates have that shape.
#' @param main Plot title.
#' @param xlab X-axis label.
#' @param ... Currently unused; reserved for graphical parameters.
#' @return The plotted data, invisibly, including `plot_order`, `colour`
#'   and `symbol`.
#' @export
soilhealth_plot_profile <- function(x, main = "Component profile by group",
                                    xlab = NULL, ...) {
  note <- character()
  if (.sh_is_uncertainty(x)) {
    note <- paste0("method: ", x@method)
    x <- x@estimates
  }
  if (!is.data.frame(x) || !nrow(x)) {
    stop("`x` must be a non-empty data frame of group-by-component estimates or a SoilHealthUncertainty object.",
         call. = FALSE)
  }
  d0 <- as.data.frame(x, stringsAsFactors = FALSE)
  comp_col <- .sh_first_col(d0, c("component", "indicator", "function_name",
                                  "biofunction"))
  if (is.null(comp_col)) {
    stop("No component column found: expected component, indicator, or function_name.",
         call. = FALSE)
  }
  estimate <- .sh_num_vec(d0, c("estimate", "observed", "mean", "score"))
  if (is.null(estimate)) {
    stop("No estimate column found: expected estimate, observed, mean, or score.",
         call. = FALSE)
  }
  lower <- .sh_num_vec(d0, c("lower", "lower.CL"))
  upper <- .sh_num_vec(d0, c("upper", "upper.CL"))
  if (is.null(lower)) lower <- rep(NA_real_, nrow(d0))
  if (is.null(upper)) upper <- rep(NA_real_, nrow(d0))
  n_units <- .sh_num_vec(d0, c("n_units", "n", "n_pairs"))
  if (is.null(n_units)) n_units <- rep(NA_real_, nrow(d0))
  interval_type <- if ("interval_type" %in% names(d0)) {
    as.character(d0$interval_type)
  } else {
    rep(NA_character_, nrow(d0))
  }
  status <- if ("status" %in% names(d0)) {
    as.character(d0$status)
  } else {
    rep("ok", nrow(d0))
  }
  status[is.na(status) | !nzchar(status)] <- "ok"
  group_cols <- setdiff(
    names(d0)[vapply(d0, function(z) is.character(z) || is.factor(z), logical(1))],
    c(comp_col, "interval_type", "status", "probability_type",
      "interaction_note"))
  group <- if (length(group_cols)) {
    apply(d0[group_cols], 1L, function(z) paste(z, collapse = " / "))
  } else {
    rep("all", nrow(d0))
  }
  d <- data.frame(group = group, component = as.character(d0[[comp_col]]),
                  estimate = estimate, lower = lower, upper = upper,
                  n_units = n_units, interval_type = interval_type,
                  status = status, stringsAsFactors = FALSE)
  # A constant component has a degenerate zero-width interval: that is
  # absence of variation in the units, not certainty, and the figure
  # must say so instead of showing a bare point.
  d$constant <- status == "constant_values" |
    (is.finite(estimate) & is.finite(lower) & is.finite(upper) &
     lower == upper & estimate == lower)
  # Point exactly on an interval edge (studentized interval truncated to
  # the [0, 1] score support, or a very asymmetric bootstrap interval).
  tol <- 1e-9
  d$interval_edge <- !d$constant & is.finite(estimate) &
    ((is.finite(lower) & abs(estimate - lower) <= tol) |
     (is.finite(upper) & abs(estimate - upper) <= tol))
  components <- unique(d$component)
  groups <- unique(d$group)
  d$plot_order <- match(d$component, components)
  d$group_order <- match(d$group, groups)
  d <- d[order(d$plot_order, d$group_order), , drop = FALSE]
  rownames(d) <- NULL
  colours <- .sh_oi_palette(length(groups))
  symbols <- rep_len(c(19L, 17L, 15L, 18L, 1L, 2L, 0L, 5L), length(groups))
  d$colour <- colours[d$group_order]
  d$symbol <- symbols[d$group_order]
  # Vertical layout: one block per component (first component on top),
  # groups dodged inside the block.
  block <- length(groups) + 0.9
  d$y <- (length(components) - d$plot_order) * block +
    (length(groups) - d$group_order + 1) * 0.85
  score_scale <- all(is.finite(c(d$estimate, d$lower, d$upper))) &&
    all(c(d$estimate, d$lower, d$upper) >= 0 &
        c(d$estimate, d$lower, d$upper) <= 1)
  xlim <- if (score_scale) {
    c(0, 1)
  } else {
    vals <- c(d$estimate, d$lower, d$upper)
    vals <- vals[is.finite(vals)]
    if (!length(vals)) stop("No finite estimates to plot.", call. = FALSE)
    xr <- range(vals)
    xr + c(-1, 1) * max(0.05 * diff(xr), 0.01)
  }
  if (is.null(xlab)) {
    xlab <- if (score_scale) "Estimate (score scale 0-1)" else "Estimate (response units)"
  }
  group_labels <- vapply(groups, function(g) {
    ns <- unique(d$n_units[d$group == g & is.finite(d$n_units)])
    if (length(ns) == 1L) sprintf("%s (n = %d units)", g, ns) else g
  }, character(1))
  types <- unique(d$interval_type[!is.na(d$interval_type) & nzchar(d$interval_type)])
  subtitle <- c(
    "Component order is fixed as first supplied (not sorted by value).",
    if (length(types)) {
      paste0("Interval: ",
             paste(.sh_interval_label(types), collapse = "; "), ".")
    } else if (any(is.finite(d$lower))) {
      "Interval as supplied (type not declared in the input)."
    } else {
      "No intervals supplied; points only."
    },
    note,
    if (any(d$constant)) {
      sprintf("Constant component(s) (%s): all units equal, no interval exists; a bare point is not certainty.",
              paste(unique(d$component[d$constant]), collapse = ", "))
    },
    if (any(d$interval_edge)) {
      "Point on an interval edge: interval truncated to the [0, 1] support or strongly asymmetric."
    },
    "Group differences are descriptive unless the design supports a causal estimand."
  )
  subtitle <- .sh_wrap_lines(subtitle[nzchar(subtitle)],
                             left_labels = components)
  ncol <- .sh_legend_ncol(group_labels)
  old <- .sh_plot_setup(left_labels = components,
                        subtitle_lines = length(subtitle),
                        legend_rows = .sh_legend_rows(length(groups), ncol))
  on.exit(graphics::par(old), add = TRUE)
  graphics::plot(NA, xlim = xlim, ylim = c(0.2, length(components) * block),
                 axes = FALSE, xlab = xlab, ylab = "", main = main,
                 cex.main = 1.05)
  ok <- is.finite(d$lower) & is.finite(d$upper)
  if (any(ok)) {
    graphics::segments(d$lower[ok], d$y[ok], d$upper[ok], d$y[ok],
                       col = d$colour[ok], lwd = 1.5)
    graphics::segments(d$lower[ok], d$y[ok] - 0.16, d$lower[ok],
                       d$y[ok] + 0.16, col = d$colour[ok], lwd = 1.1)
    graphics::segments(d$upper[ok], d$y[ok] - 0.16, d$upper[ok],
                       d$y[ok] + 0.16, col = d$colour[ok], lwd = 1.1)
  }
  fin <- is.finite(d$estimate)
  graphics::points(d$estimate[fin], d$y[fin], pch = d$symbol[fin],
                   col = d$colour[fin], cex = 1.15)
  if (any(d$constant & fin)) {
    # One annotation per constant component (at the mean height of its
    # constant rows): labelling every group overlaps when several
    # groups are constant at the same value.
    for (comp in unique(d$component[d$constant & fin])) {
      ci <- which(d$constant & fin & d$component == comp)
      est <- d$estimate[ci[1L]]
      to_left <- est > mean(xlim)
      graphics::text(est + ifelse(to_left, -0.015, 0.015) * diff(xlim),
                     mean(d$y[ci]), "constant, no interval",
                     adj = c(ifelse(to_left, 1, 0), 0.5), cex = 0.72,
                     col = "#444444")
    }
  }
  if (any(!fin)) {
    graphics::text(xlim[1L], d$y[!fin], "NA", adj = c(0, 0.5), cex = 0.85,
                   col = "#666666", font = 2L)
  }
  centres <- (length(components) - seq_along(components)) * block +
    (length(groups) + 1) * 0.85 / 2
  graphics::axis(1L)
  graphics::axis(2L, at = centres, labels = components, las = 1L,
                 tick = FALSE)
  graphics::box()
  .sh_plot_finish(subtitle, legend = list(
    legend = group_labels, col = colours, pch = symbols, ncol = ncol,
    pt.cex = 1.05))
  d$y <- NULL
  attr(d, "subtitle") <- subtitle
  invisible(d)
}

#' Plot bootstrap superiority results
#'
#' Without replicate draws, each comparison is drawn as estimate and
#' interval against zero and the practical threshold `delta`, annotated
#' with the bootstrap probability of exceeding `delta` and its Monte
#' Carlo standard error when the supplied table contains that probability
#' for exactly this `delta`. When a numeric `draws` attribute (or a list
#' column `draws`) of bootstrap differences is supplied for a single
#' comparison, a histogram of the draws is drawn instead, with zero and
#' `delta` lines. Probabilities are bootstrap frequencies over resampled
#' experimental units, not posterior probabilities. The returned data
#' declare what was drawn in the `display` column.
#'
#' @param x A [soilhealth_superiority()] data frame (one or more rows),
#'   optionally with a numeric `draws` attribute.
#' @param delta Practical-difference threshold. Defaults to the `delta`
#'   column of `x` when present, otherwise 0.
#' @param main Plot title.
#' @param xlab X-axis label; include the response unit when known.
#' @param ... Currently unused; reserved for graphical parameters.
#' @return The plotted data, invisibly. For the histogram display this is
#'   the bin table; for the estimate display, one row per comparison.
#' @export
soilhealth_plot_superiority <- function(x, delta = NULL,
                                        main = "Bootstrap superiority",
                                        xlab = "Difference A - B (response units)",
                                        ...) {
  draws <- attr(x, "draws")
  if (is.null(draws) && is.data.frame(x) && "draws" %in% names(x) &&
      is.list(x$draws)) {
    draws <- x$draws[[1L]]
  }
  z <- .sh_contrast_frame(x)
  d <- z$data
  if (is.null(delta)) {
    supplied <- unique(d$delta_column[is.finite(d$delta_column)])
    delta <- if (length(supplied) == 1L) supplied else 0
  }
  delta <- .sh_check_delta_arg(delta)
  use_hist <- is.numeric(draws) && length(draws) >= 10L && nrow(d) == 1L
  if (is.numeric(draws) && length(draws) && nrow(d) > 1L) {
    warning("`draws` supplied for multiple comparisons cannot be attributed to one row; drawing estimates and intervals instead.",
            call. = FALSE)
  }
  if (use_hist) {
    draws <- draws[is.finite(draws)]
    prob <- .sh_prob_for_delta(d[1L, , drop = FALSE], delta)
    p_empirical <- mean(draws > delta)
    subtitle <- c(
      sprintf("Histogram of %d bootstrap differences for %s; probabilities are bootstrap frequencies, not posterior probabilities.",
              length(draws), d$label[1L]),
      sprintf("P(difference > %s) = %s from the draws%s.",
              .sh_fmt3(delta), .sh_fmt_prob(p_empirical),
              if (is.finite(prob$p)) {
                sprintf("; table value %s (%s)",
                        .sh_fmt_prob(prob$p),
                        .sh_mcse_label(prob$p, prob$mc_se,
                                       prob$mc_se_type, prob$B))
              } else {
                ""
              }),
      if (min(draws) > delta) {
        "Zero and delta lines lie outside the drawn range of the draws."
      },
      "Reading is associational unless the design supports a causal estimand."
    )
    subtitle <- subtitle[nzchar(subtitle)]
    legend_entries <- c("zero", sprintf("delta = %s", .sh_fmt3(delta)),
                        sprintf("observed difference = %s",
                                .sh_fmt3(d$estimate[1L])))
    subtitle <- .sh_wrap_lines(subtitle)
    old <- .sh_plot_setup(subtitle_lines = length(subtitle),
                          legend_rows = 1L)
    on.exit(graphics::par(old), add = TRUE)
    hist_obj <- graphics::hist(draws, breaks = "Sturges", plot = FALSE)
    graphics::plot(hist_obj, col = .sh_alpha("#0072B2", "66"),
                   border = "#0072B2", main = main, xlab = xlab,
                   ylab = "Bootstrap replicates", cex.main = 1.05)
    graphics::abline(v = 0, lty = 2L, col = "#000000", lwd = 1.4)
    if (delta > 0) {
      graphics::abline(v = delta, lty = 3L, col = "#D55E00", lwd = 1.4)
    }
    if (is.finite(d$estimate[1L])) {
      graphics::abline(v = d$estimate[1L], lty = 1L, col = "#009E73",
                       lwd = 1.4)
    }
    .sh_plot_finish(subtitle, legend = list(
      legend = legend_entries,
      col = c("#000000", "#D55E00", "#009E73"), lty = c(2L, 3L, 1L),
      ncol = 3L))
    out <- data.frame(
      display = "histogram_of_draws", label = d$label[1L],
      bin_lower = hist_obj$breaks[-length(hist_obj$breaks)],
      bin_upper = hist_obj$breaks[-1L], count = hist_obj$counts,
      estimate = d$estimate[1L], delta = delta,
      probability = p_empirical,
      probability_table = prob$p, probability_mc_se = prob$mc_se,
      n_draws = length(draws), stringsAsFactors = FALSE
    )
    return(invisible(out))
  }
  d$reading <- .sh_reading(d$lower, d$upper, delta)
  # delta is a practical-difference threshold: group-mean/estimate rows
  # get no delta reading (grey, inconclusive symbol, labelled as such).
  d$reading[!d$delta_applies] <- "not_a_difference"
  d$delta <- delta
  d$plot_order <- seq_len(nrow(d))
  probs <- lapply(seq_len(nrow(d)), function(i) {
    .sh_prob_for_delta(d[i, , drop = FALSE], delta)
  })
  d$probability <- vapply(probs, function(z) z$p, numeric(1))
  d$probability_mc_se <- vapply(probs, function(z) z$mc_se, numeric(1))
  d$label_display <- vapply(seq_len(nrow(d)), function(i) {
    n_lab <- .sh_n_label(d[i, , drop = FALSE])
    p_lab <- if (is.finite(d$probability[i])) {
      sprintf("P(diff > %s) = %s (%s)", .sh_fmt3(delta),
              .sh_fmt_prob(d$probability[i]),
              .sh_mcse_label(d$probability[i], d$probability_mc_se[i],
                             probs[[i]]$mc_se_type, probs[[i]]$B,
                             short = TRUE))
    } else {
      sprintf("P(diff > %s) not in supplied table", .sh_fmt3(delta))
    }
    paste0(d$label[i], if (!is.na(n_lab)) paste0(" (", n_lab, ")"),
           "\n", sprintf("%s [%s, %s]", .sh_fmt3(d$estimate[i]),
                         .sh_fmt3(d$lower[i]), .sh_fmt3(d$upper[i])),
           "\n", p_lab)
  }, character(1))
  subtitle <- c(
    .sh_interval_subtitle(d, z$note),
    if (any(vapply(probs, function(z) identical(z$mc_se_type, "upper_bound_1_over_B"), logical(1)))) {
      "MC SE <= 1/B where P = 0 or 1 (all replicates agree): an upper bound, not an estimated SE."
    },
    "Probabilities are bootstrap frequencies, not posterior probabilities; no draws supplied, so no histogram.",
    "Reading is associational unless the design supports a causal estimand."
  )
  .sh_forest_draw(d, delta, main, xlab, subtitle)
  d$display <- "estimate_interval"
  attr(d, "subtitle") <- subtitle
  invisible(d)
}

#' Heatmap of component scores by unit
#'
#' Matrix image of scores (rows = units, columns = components, both in
#' first-appearance order) on the cividis scale (approximated stops) with
#' a 0-1 scale legend. Missing scores are grey cells labelled "NA",
#' never blank. Row labels and cell text shrink adaptively to the row
#' height of the current device, so many units stay legible instead of
#' overlapping; cell text colour is chosen by the luminance of each
#' cell colour for maximum contrast. The returned data carry a
#' `suggested_height_in` attribute: the device height at which cell
#' values and row labels reach comfortable size for this many units.
#'
#' @param x A `SoilHealthDiagnosis` object or a long data frame with id,
#'   component/indicator and score columns.
#' @param main Plot title.
#' @param show_values Show the numeric score inside each cell. The
#'   default `NULL` is adaptive: values are shown only when the row
#'   height on the current device fits them legibly (about 0.12 inches
#'   per row or more), and the subtitle declares when they are omitted
#'   and what device height would fit them. `TRUE`/`FALSE` force the
#'   choice; forced values still shrink to their cells.
#' @param ... Currently unused; reserved for graphical parameters.
#' @return The plotted long data, invisibly, including `is_missing`,
#'   `row_order` and `col_order`, with `cell_values_shown`, `subtitle`,
#'   `suggested_height_in`, `row_label_cex` and `cell_value_cex`
#'   attributes.
#' @export
soilhealth_plot_heatmap <- function(x, main = "Component scores by unit",
                                    show_values = NULL, ...) {
  if (!is.null(show_values) &&
      (!is.logical(show_values) || length(show_values) != 1L ||
       is.na(show_values))) {
    stop("`show_values` must be NULL (adaptive), TRUE, or FALSE.",
         call. = FALSE)
  }
  if (.sh_is_diagnosis(x)) {
    id_col <- x@metadata$id_col
    d0 <- x@components
    ids <- as.character(d0[[id_col]])
    component <- as.character(d0$component)
    score <- as.numeric(d0$score)
  } else if (is.data.frame(x) && nrow(x)) {
    d0 <- as.data.frame(x, stringsAsFactors = FALSE)
    comp_col <- .sh_first_col(d0, c("component", "indicator", "function_name"))
    score_col <- .sh_first_col(d0, c("score", "value", "estimate"))
    id_candidates <- setdiff(
      names(d0)[vapply(d0, function(z) is.character(z) || is.factor(z), logical(1))],
      comp_col)
    id_col <- .sh_first_col(d0, c("sample_id", "id", "unit_id", "unit",
                                  id_candidates))
    if (is.null(comp_col) || is.null(score_col) || is.null(id_col)) {
      stop("Long heatmap data must contain id, component/indicator, and score columns.",
           call. = FALSE)
    }
    ids <- as.character(d0[[id_col]])
    component <- as.character(d0[[comp_col]])
    score <- suppressWarnings(as.numeric(d0[[score_col]]))
  } else {
    stop("`x` must be a SoilHealthDiagnosis object or a long id-by-component score data frame.",
         call. = FALSE)
  }
  if (any(score < 0 | score > 1, na.rm = TRUE)) {
    stop("Heatmap scores must lie in [0, 1]; rescale upstream instead of clipping silently.",
         call. = FALSE)
  }
  units <- unique(ids)
  components <- unique(component)
  n_units <- length(units)
  n_comp <- length(components)
  mat <- matrix(NA_real_, nrow = n_units, ncol = n_comp,
                dimnames = list(units, components))
  mat[cbind(match(ids, units), match(component, components))] <- score
  long <- data.frame(
    id = rep(units, times = n_comp),
    component = rep(components, each = n_units),
    score = as.numeric(mat),
    row_order = rep(seq_len(n_units), times = n_comp),
    col_order = rep(seq_len(n_comp), each = n_units),
    stringsAsFactors = FALSE
  )
  long$is_missing <- !is.finite(long$score)
  names(long)[1L] <- id_col

  # --- geometry in inches, sized to the actual device ------------------
  # Component labels wrap at underscores ("electrical\nconductivity")
  # instead of running rotated down a deep bottom margin, which used to
  # compress the matrix into the top half of the figure.
  din <- graphics::par("din")
  top_in <- 0.55
  right_in <- 1.05
  char_h <- graphics::strheight("M", units = "inches", cex = 1)
  comp_labels <- gsub("_", "\n", components, fixed = TRUE)
  comp_lines <- strsplit(comp_labels, "\n", fixed = TRUE)
  # Provisional left margin from unit labels at a readable size; refined
  # once the row height (hence label size) is known.
  left_in <- max(graphics::strwidth(units, units = "inches", cex = 0.8)) + 0.18
  col_w <- max(0.2, (din[1L] - left_in - right_in) / n_comp)
  comp_cex <- min(0.8, 0.92 * col_w /
                    max(graphics::strwidth(unlist(comp_lines),
                                           units = "inches", cex = 1)))
  comp_cex <- max(0.35, comp_cex)
  comp_label_in <- max(vapply(comp_lines, length, integer(1))) *
    char_h * comp_cex * 1.15
  subtitle <- c(
    sprintf("%d units x %d components; order is first appearance in the input, not sorted by score.",
            n_units, n_comp),
    "Grey cells labelled NA are missing scores, not zeroes. Scores are descriptive diagnostics, not causal effects."
  )
  # Wrap subtitle to the device width (drawn at absolute cex 0.8).
  wrap_sub <- function(lines) {
    avail <- max(1, din[1L] - 0.25)
    width_of <- function(z) {
      graphics::strwidth(z, units = "inches",
                         cex = 0.8 / graphics::par("cex"))
    }
    out <- character()
    for (line in lines) {
      words <- strsplit(line, " ", fixed = TRUE)[[1L]]
      current <- ""
      for (word in words) {
        candidate <- if (nzchar(current)) paste(current, word) else word
        if (width_of(candidate) <= avail || !nzchar(current)) {
          current <- candidate
        } else {
          out <- c(out, current)
          current <- word
        }
      }
      out <- c(out, current)
    }
    out[nzchar(out)]
  }
  subtitle_wrapped <- wrap_sub(subtitle)
  bottom_in <- comp_label_in + 0.22 + length(subtitle_wrapped) * 0.19 + 0.18
  avail_h <- max(0.5, din[2L] - top_in - bottom_in)
  row_h <- avail_h / n_units
  # Comfortable row height for values + labels; suggested device height
  # follows from it so the user can size the figure instead of guessing.
  comfortable_row_h <- 0.17
  suggested_height <- top_in + bottom_in + n_units * comfortable_row_h
  show <- if (!is.null(show_values)) {
    show_values
  } else {
    row_h >= 0.12 && col_w >= 0.45
  }
  if (!show) {
    subtitle <- c(subtitle, sprintf(
      "Cell values omitted for legibility; see returned data. A device height of about %.1f inches fits values for %d units.",
      suggested_height, n_units))
    subtitle_wrapped <- wrap_sub(subtitle)
    bottom_in <- comp_label_in + 0.22 + length(subtitle_wrapped) * 0.19 + 0.18
    avail_h <- max(0.5, din[2L] - top_in - bottom_in)
    row_h <- avail_h / n_units
    suggested_height <- top_in + bottom_in + n_units * comfortable_row_h
  }
  # Absolute text sizes (cex 1 = par("cex") 1); drawn relative to the
  # plot cex 0.9 set below.
  row_cex <- max(0.3, min(0.9, 0.78 * row_h / char_h))
  left_in <- max(graphics::strwidth(units, units = "inches",
                                    cex = row_cex)) + 0.18
  col_w <- max(0.2, (din[1L] - left_in - right_in) / n_comp)
  cell_cex <- max(0.3, min(0.8, 0.72 * row_h / char_h,
                           0.9 * col_w / graphics::strwidth("0.00", units = "inches", cex = 1)))
  na_cex <- max(0.3, min(0.8, 0.72 * row_h / char_h,
                         0.9 * col_w / graphics::strwidth("NA", units = "inches", cex = 1)))

  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  graphics::par(mai = c(bottom_in, left_in, top_in, right_in),
                mgp = c(2.2, 0.7, 0), cex = 0.9, xpd = FALSE)
  colours <- .sh_cividis(32L)
  # image() draws rows bottom-to-top; reverse so the first unit is on top.
  graphics::image(x = seq_len(n_comp), y = seq_len(n_units),
                  z = t(mat[rev(seq_len(n_units)), , drop = FALSE]),
                  col = colours, zlim = c(0, 1), axes = FALSE,
                  xlab = "", ylab = "", main = main, cex.main = 1.05)
  pin <- graphics::par("pin")
  usr <- graphics::par("usr")
  x_unit <- diff(usr[1:2]) / pin[1L]
  y_unit <- diff(usr[3:4]) / pin[2L]
  # Cell text colour by relative luminance of the actual cell colour:
  # whichever of black/white has the higher contrast ratio.
  luminance <- function(hex) {
    rgb <- c(strtoi(substr(hex, 2L, 3L), 16L),
             strtoi(substr(hex, 4L, 5L), 16L),
             strtoi(substr(hex, 6L, 7L), 16L)) / 255
    lin <- ifelse(rgb <= 0.03928, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
    sum(lin * c(0.2126, 0.7152, 0.0722))
  }
  cell_colour <- colours[pmin(32L, pmax(1L, floor(mat * 32) + 1L))]
  dim(cell_colour) <- dim(mat)
  text_colour <- matrix("#FFFFFF", nrow = n_units, ncol = n_comp)
  for (i in seq_len(n_units)) {
    for (j in seq_len(n_comp)) {
      if (is.finite(mat[i, j])) {
        lum <- luminance(cell_colour[i, j])
        contrast_black <- (lum + 0.05) / 0.05
        contrast_white <- 1.05 / (lum + 0.05)
        text_colour[i, j] <- if (contrast_black >= contrast_white) {
          "#000000"
        } else {
          "#FFFFFF"
        }
      }
    }
  }
  for (i in seq_len(n_units)) {
    for (j in seq_len(n_comp)) {
      yy <- n_units - i + 1L
      if (!is.finite(mat[i, j])) {
        graphics::rect(j - 0.5, yy - 0.5, j + 0.5, yy + 0.5,
                       col = "#BDBDBD", border = "#FFFFFF")
        graphics::text(j, yy, "NA", cex = na_cex / 0.9, font = 2L,
                       col = "#333333")
      } else if (show) {
        graphics::text(j, yy, sprintf("%.2f", mat[i, j]),
                       cex = cell_cex / 0.9, col = text_colour[i, j])
      }
    }
  }
  # Labels drawn manually, not via axis(): axis() silently thins labels
  # it judges too tall for the row spacing, dropping unit labels.
  graphics::text(seq_len(n_comp), usr[3L] - 0.08 * y_unit,
                 comp_labels, adj = c(0.5, 1), cex = comp_cex / 0.9,
                 xpd = TRUE)
  graphics::text(usr[1L] - 0.08 * x_unit, seq_len(n_units), rev(units),
                 adj = c(1, 0.5), cex = row_cex / 0.9, xpd = TRUE)
  graphics::box()
  # Cividis scale bar in the right margin.
  bar_x0 <- usr[2L] + 0.14 * x_unit
  bar_x1 <- bar_x0 + 0.2 * x_unit
  bar_y <- seq(usr[3L], usr[4L], length.out = length(colours) + 1L)
  for (k in seq_along(colours)) {
    graphics::rect(bar_x0, bar_y[k], bar_x1, bar_y[k + 1L],
                   col = colours[k], border = NA, xpd = TRUE)
  }
  graphics::rect(bar_x0, usr[3L], bar_x1, usr[4L], border = "#666666",
                 xpd = TRUE)
  for (v in c(0, 0.25, 0.5, 0.75, 1)) {
    graphics::text(bar_x1 + 0.06 * x_unit,
                   usr[3L] + v * diff(usr[3:4]),
                   sprintf("%.2f", v), adj = c(0, 0.5), cex = 0.75,
                   xpd = TRUE)
  }
  graphics::text(bar_x0, usr[4L] + 0.1 * y_unit,
                 "Score\n(cividis)", adj = c(0, 0), cex = 0.75, xpd = TRUE)
  # Subtitle below the component labels, left-aligned to the figure edge.
  sub_y <- usr[3L] - (comp_label_in + 0.3) * y_unit
  for (i in seq_along(subtitle_wrapped)) {
    graphics::text(usr[1L] - (left_in - 0.1) * x_unit,
                   sub_y - (i - 1) * 0.19 * y_unit,
                   subtitle_wrapped[i], adj = c(0, 1), cex = 0.8 / 0.9,
                   xpd = TRUE)
  }
  attr(long, "cell_values_shown") <- show
  attr(long, "subtitle") <- subtitle_wrapped
  attr(long, "suggested_height_in") <- suggested_height
  attr(long, "row_label_cex") <- row_cex
  attr(long, "cell_value_cex") <- if (show) cell_cex else NA_real_
  invisible(long)
}

# Aggregate monitoring observations to group-by-time means with descriptive
# t intervals. Used only when the estimates slot is not itself a time
# series; the subtitle declares the aggregation.
.sh_trajectory_from_observations <- function(x) {
  obs <- x@observations
  time_col <- x@time
  response <- x@response
  if (!all(c(time_col, response) %in% names(obs))) {
    stop("Monitoring observations lack the declared time/response columns; no trajectory can be drawn.",
         call. = FALSE)
  }
  group_cols <- intersect(as.character(x@metadata$group), names(obs))
  time_num <- if (".sh_monitor_time" %in% names(obs)) {
    as.numeric(obs$.sh_monitor_time)
  } else {
    suppressWarnings(as.numeric(obs[[time_col]]))
  }
  if (all(!is.finite(time_num))) {
    time_num <- match(as.character(obs[[time_col]]),
                      unique(as.character(obs[[time_col]])))
  }
  group <- if (length(group_cols)) {
    apply(obs[group_cols], 1L, function(z) paste(z, collapse = " / "))
  } else {
    rep("all", nrow(obs))
  }
  key <- paste(group, time_num, sep = "\r")
  rows <- lapply(unique(key), function(k) {
    ii <- which(key == k)
    z <- as.numeric(obs[[response]])[ii]
    z <- z[is.finite(z)]
    n <- length(z)
    mean_z <- if (n) mean(z) else NA_real_
    half <- if (n > 1L) {
      stats::qt(0.975, n - 1L) * stats::sd(z) / sqrt(n)
    } else {
      NA_real_
    }
    data.frame(time = time_num[ii[1L]],
               time_label = as.character(obs[[time_col]])[ii[1L]],
               group = group[ii[1L]], estimate = mean_z,
               lower = mean_z - half, upper = mean_z + half,
               n_units = n, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out <- out[order(out$group, out$time), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Plot a monitoring trajectory by group
#'
#' Lines, points and interval segments per group (colour, line type and
#' symbol all differ). Accepts a data frame with `time`, optional
#' `group`, `estimate` and optional `lower`/`upper`/`n_units`/
#' `minimum_detectable_mean_change`, or a `SoilHealthMonitoring` object:
#' monitor results use their time-summary estimates, other methods
#' aggregate the retained observations to descriptive group-by-time means
#' (declared in the subtitle), and MDC results error clearly because a
#' detectable-change summary is not a trajectory. A supplied
#' `minimum_detectable_mean_change` is annotated and drawn as
#' \eqn{\pm MDC} reference lines.
#'
#' @param x Trajectory data frame or `SoilHealthMonitoring` object.
#' @param main Plot title.
#' @param xlab X-axis label.
#' @param ylab Y-axis label; include the response unit when known.
#' @param ... Currently unused; reserved for graphical parameters.
#' @return The plotted data, invisibly.
#' @export
soilhealth_plot_trajectory <- function(x, main = "Monitoring trajectory",
                                       xlab = "Time",
                                       ylab = "Estimate (response units)",
                                       ...) {
  note <- character()
  if (.sh_is_monitoring(x)) {
    if (x@method %in% c("mdc", "change_classification")) {
      stop("An MDC result summarises paired mean change, not a time trajectory; plot its estimates with soilhealth_plot_forest() or soilhealth_interpretation_table() instead.",
           call. = FALSE)
    }
    est <- x@estimates
    if (identical(x@method, "monitor") && x@time %in% names(est) &&
        "mean" %in% names(est)) {
      group_cols <- intersect(as.character(x@metadata$group), names(est))
      d <- data.frame(
        time = suppressWarnings(as.numeric(est[[x@time]])),
        time_label = as.character(est[[x@time]]),
        group = if (length(group_cols)) {
          apply(est[group_cols], 1L, function(z) paste(z, collapse = " / "))
        } else {
          rep("all", nrow(est))
        },
        estimate = as.numeric(est$mean),
        lower = if ("lower" %in% names(est)) as.numeric(est$lower) else NA_real_,
        upper = if ("upper" %in% names(est)) as.numeric(est$upper) else NA_real_,
        n_units = if ("n_units" %in% names(est)) as.numeric(est$n_units) else NA_real_,
        stringsAsFactors = FALSE
      )
      if (all(!is.finite(d$time))) {
        d$time <- match(d$time_label, unique(d$time_label))
      }
      note <- "Time summaries from soilhealth_monitor(); intervals are descriptive t intervals for the mean at each time."
    } else {
      d <- .sh_trajectory_from_observations(x)
      note <- sprintf("Descriptive group-by-time means aggregated from the retained observations of a '%s' result (t intervals); not the fitted model.",
                      x@method)
    }
    d$minimum_detectable_mean_change <- NA_real_
  } else if (is.data.frame(x) && nrow(x)) {
    d0 <- as.data.frame(x, stringsAsFactors = FALSE)
    time_col <- .sh_first_col(d0, c("time", "year", "occasion", "date"))
    if (is.null(time_col)) {
      stop("Trajectory data must contain a time column (time, year, occasion, or date).",
           call. = FALSE)
    }
    estimate <- .sh_num_vec(d0, c("estimate", "mean", "observed", "value",
                                  "score", "observed_mean_change"))
    if (is.null(estimate)) {
      stop("Trajectory data must contain an estimate column (estimate, mean, observed, value, or score).",
           call. = FALSE)
    }
    time_num <- suppressWarnings(as.numeric(d0[[time_col]]))
    time_label <- as.character(d0[[time_col]])
    if (all(!is.finite(time_num))) {
      time_num <- match(time_label, unique(time_label))
    }
    group_col <- .sh_first_col(d0, c("group", "treatment"))
    lower <- .sh_num_vec(d0, c("lower", "lower.CL"))
    upper <- .sh_num_vec(d0, c("upper", "upper.CL"))
    n_units <- .sh_num_vec(d0, c("n_units", "n", "n_pairs"))
    mdc <- .sh_num_vec(d0, "minimum_detectable_mean_change")
    fill_na <- function(z) if (is.null(z)) rep(NA_real_, nrow(d0)) else z
    d <- data.frame(
      time = time_num, time_label = time_label,
      group = if (is.null(group_col)) "all" else as.character(d0[[group_col]]),
      estimate = estimate, lower = fill_na(lower), upper = fill_na(upper),
      n_units = fill_na(n_units),
      minimum_detectable_mean_change = fill_na(mdc),
      stringsAsFactors = FALSE
    )
  } else {
    stop("`x` must be a trajectory data frame or a SoilHealthMonitoring object.",
         call. = FALSE)
  }
  d <- d[order(d$group, d$time), , drop = FALSE]
  rownames(d) <- NULL
  groups <- unique(d$group)
  colours <- .sh_oi_palette(length(groups))
  symbols <- rep_len(c(19L, 17L, 15L, 18L, 1L, 2L, 0L, 5L), length(groups))
  ltys <- rep_len(c(1L, 2L, 4L, 5L, 3L, 6L), length(groups))
  d$colour <- colours[match(d$group, groups)]
  d$symbol <- symbols[match(d$group, groups)]
  d$lty <- ltys[match(d$group, groups)]
  mdc_values <- unique(d$minimum_detectable_mean_change[
    is.finite(d$minimum_detectable_mean_change)])
  vals <- c(d$estimate, d$lower, d$upper)
  vals <- vals[is.finite(vals)]
  # +/-MDC reference lines only make sense on a change scale whose range
  # reaches zero; on a level/score trajectory the MDC is annotated in the
  # legend and subtitle instead of drawn at a meaningless position.
  draw_mdc <- length(mdc_values) && length(vals) &&
    min(vals) <= max(mdc_values) && max(vals) >= -max(mdc_values) &&
    min(vals) < 0.5 * max(mdc_values)
  if (draw_mdc) vals <- c(vals, -mdc_values, mdc_values)
  if (!length(vals)) stop("No finite trajectory estimates to plot.", call. = FALSE)
  yr <- range(vals)
  # Scores live on [0, 1]: draw the full scale so change is not visually
  # amplified by a truncated axis. Other responses keep a data-range
  # axis, declared in the subtitle.
  score_scale <- !draw_mdc && all(vals >= 0 & vals <= 1)
  ylim <- if (score_scale) {
    c(0, 1)
  } else {
    yr + c(-1, 1) * max(0.06 * diff(yr), 0.01)
  }
  group_labels <- vapply(groups, function(g) {
    sub <- d[d$group == g, , drop = FALSE]
    ns <- unique(sub$n_units[is.finite(sub$n_units)])
    mdcs <- unique(sub$minimum_detectable_mean_change[
      is.finite(sub$minimum_detectable_mean_change)])
    paste0(g,
           if (length(ns) == 1L) sprintf(" (n = %d units)", ns),
           if (length(mdcs) == 1L) sprintf(" (MDC = %s)", .sh_fmt3(mdcs)))
  }, character(1))
  subtitle <- c(
    note,
    if (length(mdc_values)) {
      sprintf("%sMDC = %s: minimum detectable mean change, a group-level design quantity%s.",
              if (draw_mdc) "Dashed lines at +/-" else "",
              paste(.sh_fmt3(mdc_values), collapse = ", "),
              if (draw_mdc) "" else " (annotated, not drawn on this level scale)")
    },
    if (any(is.finite(d$lower))) {
      "Vertical segments are the supplied intervals at each time."
    } else {
      "No intervals supplied; points and lines only."
    },
    if (score_scale) {
      "Y axis is the full 0-1 score scale (not truncated), so vertical change is on the score scale."
    } else {
      sprintf("Y axis is zoomed to the data range [%s, %s] and is not zero-based; vertical differences look larger than on the full scale.",
              .sh_fmt3(ylim[1L]), .sh_fmt3(ylim[2L]))
    },
    "Change over time is descriptive and is not by itself a treatment effect."
  )
  subtitle <- .sh_wrap_lines(subtitle[nzchar(subtitle)])
  ncol <- .sh_legend_ncol(group_labels)
  old <- .sh_plot_setup(subtitle_lines = length(subtitle),
                        legend_rows = .sh_legend_rows(length(groups), ncol),
                        left_labels = NULL)
  on.exit(graphics::par(old), add = TRUE)
  x_pad <- max(0.04 * diff(range(d$time)), 0.02)
  graphics::plot(NA, xlim = range(d$time) + c(-x_pad, x_pad), ylim = ylim,
                 axes = FALSE,
                 xlab = xlab, ylab = ylab, main = main, cex.main = 1.05)
  if (draw_mdc) {
    graphics::abline(h = c(-mdc_values, mdc_values), lty = 2L,
                     col = "#666666")
  }
  for (g in groups) {
    sub <- d[d$group == g, , drop = FALSE]
    ok <- is.finite(sub$lower) & is.finite(sub$upper) &
      is.finite(sub$estimate)
    if (sum(ok) >= 3L) {
      graphics::polygon(c(sub$time[ok], rev(sub$time[ok])),
                        c(sub$upper[ok], rev(sub$lower[ok])),
                        col = .sh_alpha(sub$colour[1L], "26"), border = NA)
    }
    if (any(ok)) {
      graphics::segments(sub$time[ok], sub$lower[ok], sub$time[ok],
                         sub$upper[ok], col = sub$colour[1L], lwd = 1.2)
    }
    fin <- is.finite(sub$estimate)
    if (sum(fin) >= 2L) {
      graphics::lines(sub$time[fin], sub$estimate[fin],
                      col = sub$colour[1L], lty = sub$lty[1L], lwd = 1.6)
    }
    graphics::points(sub$time[fin], sub$estimate[fin],
                     pch = sub$symbol[1L], col = sub$colour[1L], cex = 1.1)
  }
  time_ticks <- unique(d[c("time", "time_label")])
  time_ticks <- time_ticks[order(time_ticks$time), , drop = FALSE]
  # Discrete occasions are labelled as occasions: with few distinct
  # times, tick only at the observed times (no fractional years between
  # two sampling occasions).
  if (nrow(time_ticks) <= 12L) {
    graphics::axis(1L, at = time_ticks$time, labels = time_ticks$time_label)
  } else {
    graphics::axis(1L)
  }
  graphics::axis(2L)
  graphics::box()
  .sh_plot_finish(subtitle, legend = list(
    legend = group_labels, col = colours, pch = symbols, lty = ltys,
    ncol = ncol, pt.cex = 1.05))
  attr(d, "subtitle") <- subtitle
  attr(d, "y_axis") <- if (score_scale) "full_0_1_score_scale" else "data_range_zoomed"
  invisible(d)
}

#' Standard interpretation table for estimates and differences
#'
#' One row per estimate or difference with a declared reading rule
#' against a practical threshold `delta`: `exceeds_delta` when the whole
#' interval lies above `delta`, `below_minus_delta` when it lies below
#' `-delta`, `within_delta` when it lies inside `[-delta, delta]`, and
#' `inconclusive` otherwise. Bootstrap probabilities are reported only
#' when the supplied table contains the probability for exactly this
#' `delta`; they are bootstrap frequencies, not posterior probabilities.
#' Interpretation text is generated from the numbers in the table and is
#' explicitly non-causal.
#'
#' @param x A [soilhealth_superiority()] data frame, bootstrap estimates,
#'   a contrasts data frame, a [soilhealth_compare()] result, or a
#'   `SoilHealthUncertainty` object.
#' @param delta Practical-difference threshold in response units. When
#'   `NULL`, the `delta` column of a superiority table is used if it is
#'   unique; otherwise `delta = 0` is used and declared in the
#'   `delta_source` attribute.
#' @return A data frame with `label`, `estimate`, `lower`, `upper`,
#'   `delta`, `probability`, `probability_mc_se`, `n_units`, `status`,
#'   `reading` and `interpretation` (plus `n_units_a`/`n_units_b` when
#'   supplied).
#' @export
soilhealth_interpretation_table <- function(x, delta = NULL) {
  z <- .sh_contrast_frame(x)
  d <- z$data
  delta_source <- "supplied"
  if (is.null(delta)) {
    supplied <- unique(d$delta_column[is.finite(d$delta_column)])
    if (length(supplied) == 1L) {
      delta <- supplied
      delta_source <- "delta column of the supplied superiority table"
    } else {
      delta <- 0
      delta_source <- "default delta = 0 (no practical threshold supplied)"
    }
  }
  delta <- .sh_check_delta_arg(delta)
  reading <- .sh_reading(d$lower, d$upper, delta)
  # delta readings and by-delta probabilities apply to differences only;
  # group-mean/estimate rows are labelled, not silently read vs delta.
  is_diff <- d$delta_applies
  reading[!is_diff] <- "not_a_difference"
  probs <- lapply(seq_len(nrow(d)), function(i) {
    if (!is_diff[i]) {
      return(list(p = NA_real_, mc_se = NA_real_,
                  mc_se_type = NA_character_, B = d$B[i],
                  basis = NA_character_))
    }
    .sh_prob_for_delta(d[i, , drop = FALSE], delta)
  })
  probability <- vapply(probs, function(p) p$p, numeric(1))
  probability_mc_se <- vapply(probs, function(p) p$mc_se, numeric(1))
  status <- d$status
  no_interval <- !(is.finite(d$lower) & is.finite(d$upper))
  status[no_interval & status == "ok"] <- "no_interval_supplied"
  noun <- if (identical(z$kind, "difference")) "difference" else "estimate"
  interpretation <- vapply(seq_len(nrow(d)), function(i) {
    est <- sprintf("Estimate %s, interval [%s, %s]",
                   .sh_fmt3(d$estimate[i]), .sh_fmt3(d$lower[i]),
                   .sh_fmt3(d$upper[i]))
    noun_i <- if (is_diff[i]) "difference" else "estimate"
    verdict <- switch(reading[i],
      not_a_difference = paste0(
        "this row is an estimate level, not a difference, so the ",
        "practical-difference threshold delta does not apply to it"),
      exceeds_delta = sprintf(
        "the whole interval lies above delta = %s, so the %s exceeds the declared practical threshold",
        .sh_fmt3(delta), noun_i),
      below_minus_delta = sprintf(
        "the whole interval lies below -delta = %s, so the %s is below the declared practical threshold in the negative direction",
        .sh_fmt3(-delta), noun_i),
      within_delta = sprintf(
        "the whole interval lies within [-%s, %s], so the %s is compatible only with values inside the declared practical band",
        .sh_fmt3(delta), .sh_fmt3(delta), noun_i),
      inconclusive = if (no_interval[i]) {
        "no interval was supplied, so no reading against delta is possible"
      } else {
        sprintf("the interval crosses the delta = %s boundary, so the reading against the practical threshold is inconclusive",
                .sh_fmt3(delta))
      })
    is_posterior <- is.finite(probability[i]) &&
      !is.na(d$probability_type[i]) &&
      grepl("^posterior", d$probability_type[i])
    prob_text <- if (is.finite(probability[i]) && is_posterior) {
      sprintf(" Posterior probability of exceeding delta = %s (%s) under the declared prior%s.",
              .sh_fmt_prob(probability[i]),
              sub("MC SE", "Monte Carlo SE",
                  .sh_mcse_label(probability[i], probability_mc_se[i],
                                 probs[[i]]$mc_se_type, probs[[i]]$B),
                  fixed = TRUE),
              if (is.finite(d$pd[i])) {
                sprintf("; pd = %s", .sh_fmt_prob(d$pd[i]))
              } else {
                ""
              })
    } else if (is.finite(probability[i])) {
      sprintf(" Bootstrap probability of exceeding delta = %s (%s); a bootstrap frequency, not a posterior probability.",
              .sh_fmt_prob(probability[i]),
              sub("MC SE", "Monte Carlo SE",
                  .sh_mcse_label(probability[i], probability_mc_se[i],
                                 probs[[i]]$mc_se_type, probs[[i]]$B),
                  fixed = TRUE))
    } else {
      ""
    }
    n_lab <- .sh_n_label(d[i, , drop = FALSE])
    n_text <- if (!is.na(n_lab)) paste0(" Based on ", n_lab, ".") else ""
    paste0(est, "; ", verdict, ".", prob_text, n_text,
           " Descriptive/model-based reading, not by itself causal evidence.")
  }, character(1))
  out <- data.frame(
    label = d$label, estimate = d$estimate, lower = d$lower,
    upper = d$upper, delta = delta, probability = probability,
    probability_mc_se = probability_mc_se,
    probability_type = d$probability_type,
    pd = ifelse(is_diff, d$pd, NA_real_),
    prob_rope = ifelse(is_diff, d$prob_rope, NA_real_),
    kind = d$kind, n_units = d$n_units,
    status = status, reading = reading, interpretation = interpretation,
    stringsAsFactors = FALSE
  )
  if (any(is.finite(d$n_units_a)) || any(is.finite(d$n_units_b))) {
    out$n_units_a <- d$n_units_a
    out$n_units_b <- d$n_units_b
  }
  attr(out, "delta_source") <- delta_source
  attr(out, "kind") <- z$kind
  out
}
