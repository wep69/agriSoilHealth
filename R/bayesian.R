# Bayesian layer (Phase 3), in two tiers.
#
# Tier 1 (core, no new dependency): Dirichlet Bayesian bootstrap over
# experimental units, Dirichlet prior over aggregation weights, Beta /
# Dirichlet posterior for reference percentiles and proportions, and a
# Monte Carlo decomposition over declared uncertainty sources. Posterior
# statements are labelled as posterior under the stated prior and are
# never mixed silently with the Phase 1 bootstrap frequencies.
#
# Tier 2 (optional): soilhealth_bayes() fits a brms/Stan model when the
# Suggests package brms is installed. brms (GPL >= 2) is never an Import;
# this MIT package only calls it when the analyst has installed it.

.sh_check_cred <- function(cred) {
  if (!is.numeric(cred) || length(cred) != 1L || is.na(cred) ||
      !is.finite(cred) || cred <= 0 || cred >= 1) {
    stop("`cred` must be one number in (0, 1), the posterior credible mass.",
         call. = FALSE)
  }
  as.numeric(cred)
}

.sh_check_alpha <- function(alpha) {
  if (!is.numeric(alpha) || length(alpha) != 1L || is.na(alpha) ||
      !is.finite(alpha) || alpha <= 0) {
    stop("`alpha` must be one positive finite number, the symmetric ",
         "Dirichlet prior parameter over experimental-unit weights.",
         call. = FALSE)
  }
  as.numeric(alpha)
}

#' Highest-density interval of posterior draws
#'
#' Shortest interval containing `cred` of the supplied draws (the empirical
#' highest-density interval). For a unimodal posterior this is the usual
#' HDI; for a multimodal posterior the shortest single interval is returned
#' and disjoint regions are not represented.
#'
#' @param x Numeric vector of posterior draws; non-finite draws are dropped
#'   with a warning.
#' @param cred Credible mass in (0, 1).
#' @return Named numeric vector with `lower` and `upper`.
#' @export
soilhealth_hdi <- function(x, cred = 0.95) {
  cred <- .sh_check_cred(cred)
  if (!is.numeric(x) || !length(x)) {
    stop("`x` must be a non-empty numeric vector of posterior draws.", call. = FALSE)
  }
  if (any(!is.finite(x))) {
    warning(sprintf("Dropping %d non-finite draw(s) before computing the HDI.",
                    sum(!is.finite(x))), call. = FALSE)
    x <- x[is.finite(x)]
  }
  if (!length(x)) stop("No finite posterior draws remain.", call. = FALSE)
  z <- sort(x)
  n <- length(z)
  if (n == 1L) return(c(lower = z, upper = z))
  k <- max(1L, ceiling(cred * n))
  widths <- z[k:n] - z[seq_len(n - k + 1L)]
  i <- which.min(widths)
  c(lower = z[i], upper = z[i + k - 1L])
}

# Dirichlet draws: B x length(alpha) matrix, rows sum to one. Zero alpha
# entries stay exactly zero (a feature given zero baseline weight is not
# resurrected by the prior).
.sh_dirichlet_draws <- function(B, alpha) {
  alpha <- as.numeric(alpha)
  if (any(!is.finite(alpha)) || any(alpha < 0) || sum(alpha) <= 0) {
    stop("Dirichlet parameters must be finite, non-negative, and not all zero.",
         call. = FALSE)
  }
  g <- matrix(0, nrow = B, ncol = length(alpha))
  pos <- alpha > 0
  g[, pos] <- stats::rgamma(B * sum(pos),
                            shape = rep(alpha[pos], each = B), rate = 1)
  rs <- rowSums(g)
  bad <- !is.finite(rs) | rs <= 0
  if (any(bad)) {
    g[bad, ] <- matrix(alpha / sum(alpha), nrow = sum(bad),
                       ncol = length(alpha), byrow = TRUE)
    rs <- rowSums(g)
  }
  g / rs
}

# Posterior summary of one estimand's draws against a practical threshold.
.sh_posterior_summary <- function(draws, delta = 0, cred = 0.95,
                                  difference = FALSE) {
  draws <- draws[is.finite(draws)]
  if (!length(draws)) stop("No finite posterior draws to summarise.", call. = FALSE)
  hdi <- soilhealth_hdi(draws, cred = cred)
  ind_gt <- as.numeric(draws > delta)
  ind_rope <- as.numeric(abs(draws) <= delta)
  ind_lt <- as.numeric(draws < -delta)
  mc_gt <- .sh_mc_se(ind_gt); mc_rope <- .sh_mc_se(ind_rope)
  mc_lt <- .sh_mc_se(ind_lt)
  pd <- NA_real_; pd_mc <- list(se = NA_real_, type = NA_character_)
  if (isTRUE(difference)) {
    ind_pos <- as.numeric(draws > 0) + 0.5 * as.numeric(draws == 0)
    p_pos <- mean(ind_pos)
    pd <- max(p_pos, 1 - p_pos)
    pd_mc <- .sh_mc_se(if (p_pos >= 0.5) ind_pos else 1 - ind_pos)
  }
  list(posterior_mean = mean(draws), posterior_median = stats::median(draws),
       posterior_sd = if (length(draws) > 1L) stats::sd(draws) else 0,
       lower = unname(hdi[1L]), upper = unname(hdi[2L]),
       pd = pd, pd_mc_se = pd_mc$se, pd_mc_se_type = pd_mc$type,
       prob_gt_delta = mean(ind_gt),
       prob_gt_delta_mc_se = mc_gt$se,
       prob_gt_delta_mc_se_type = mc_gt$type,
       prob_rope = mean(ind_rope),
       prob_rope_mc_se = mc_rope$se,
       prob_rope_mc_se_type = mc_rope$type,
       prob_lt_minus_delta = mean(ind_lt),
       prob_lt_minus_delta_mc_se = mc_lt$se,
       prob_lt_minus_delta_mc_se_type = mc_lt$type)
}

#' Bayesian bootstrap over experimental units (Dirichlet prior)
#'
#' Tier 1 of the Bayesian layer: no new dependency. Within each group,
#' experimental units receive Dirichlet(alpha, ..., alpha) weights
#' (default alpha = 0.5, the Jeffreys prior for the weight multinomial)
#' and the group
#' mean is recomputed for every draw, so the posterior is over the mean of
#' units (rows within a unit are averaged first, exactly as in
#' [soilhealth_bootstrap()]). This is a posterior under the declared symmetric Dirichlet prior
#' over the unit weights (alpha = 1 reproduces the canonical Rubin
#' Bayesian bootstrap): `pd`, `prob_gt_delta` and
#' `prob_rope` are posterior probabilities, explicitly distinguished from
#' the bootstrap frequencies of [soilhealth_superiority()] through the
#' `probability_type` column. The interval is a highest-density interval
#' ([soilhealth_hdi()]), not a confidence interval.
#'
#' Calibration is declared, not promised. `pd` is two-sided
#' (`max(p, 1 - p)`), so a calibrated `pd > 0.95` occurs in 10% of null
#' replicates (5% per tail), not 5%. In package simulations with known
#' truth (2000 replicates, B = 999, alpha = 0.5) the nominal 95% HDI
#' covered the true group mean in 80.1-95.6% of replicates
#' (Beta(2,5): 80.1% at n = 4, 90.3% at n = 6, 94.2% at n = 10;
#' Normal: 83.3/90.7/95.6%) and the true difference in 88.0-97.0%
#' (Beta: 88.0/94.2/96.8%; Normal: 88.6/93.4/97.0%) at n = 4-10 units per group, and
#' `pd > 0.95` occurred in 15.8-15.9% (n = 4), 8.8-10.3% (n = 6) and
#' 5.8-6.3% (n = 10) of null replicates. The group mean still under-covers at small n and
#' n = 4 remains poor; the difference can over-cover at n = 10. The
#' value of this layer is interpretation (probability statements about
#' the difference against an analyst-declared `delta`), not guaranteed
#' interval coverage: for a calibrated interval use the studentized
#' bootstrap of [soilhealth_bootstrap()] (about 92-96% for nominal 95%
#' in the same scenarios) and report both, labelled.
#'
#' @param x Soil-health score, function, index, or compatible data frame.
#' @param value_col Numeric response column. Inferred for package objects.
#' @param unit_col Independent experimental-unit identifier.
#' @param group Optional single grouping column. Group means and pairwise
#'   differences are returned; with one group, only its mean.
#' @param delta Practical-difference threshold in response units, declared
#'   by the analyst. `prob_rope` is P(|difference| <= delta).
#' @param B Number of posterior draws. Use at least 9999 for reported
#'   probabilities; Monte Carlo standard errors are reported regardless.
#' @param cred Credible mass of the HDI.
#' @param seed Reproducibility seed; the caller's RNG state is restored.
#' @param na_rm Remove missing responses within unit aggregation.
#' @param reference_group Optional group compared against every other
#'   group; otherwise all pairwise differences are returned.
#' @param alpha Symmetric Dirichlet prior parameter over unit weights.
#'   The default 0.5 is the Jeffreys prior, chosen and declared because
#'   package calibration simulations show better small-n coverage of
#'   differences and `pd` than alpha = 1; alpha = 1 reproduces the
#'   canonical Rubin Bayesian bootstrap. Smaller alpha widens the
#'   posterior; report sensitivity when n is small.
#' @return A `SoilHealthUncertainty` object. `estimates` has one row per
#'   group mean and per difference with posterior mean/median/sd, HDI,
#'   `pd` (differences), `prob_gt_delta`, `prob_rope`,
#'   `prob_lt_minus_delta`, Monte Carlo standard errors (with the 1/B
#'   upper-bound floor when all draws agree), `n_units` (and
#'   `n_units_a`/`n_units_b`), and `probability_type`. `draws` retains
#'   every posterior draw.
#' @export
soilhealth_bayes_bootstrap <- function(x, value_col = NULL, unit_col = NULL,
                                       group = NULL, delta = 0, B = 9999L,
                                       cred = 0.95, seed = 1L, na_rm = TRUE,
                                       reference_group = NULL, alpha = 0.5) {
  B <- .sh_check_B(B); cred <- .sh_check_cred(cred)
  alpha <- .sh_check_alpha(alpha)
  delta <- .sh_check_delta(delta)
  w <- .sh_uncertainty_input(x, value_col = value_col, unit_col = unit_col)
  d <- w$data
  if (is.null(group) && identical(w$level, "indicator") && "indicator" %in% names(d)) group <- "indicator"
  if (is.null(group) && identical(w$level, "function") && "function_name" %in% names(d)) group <- "function_name"
  group <- unique(as.character(group))
  if (length(group) > 1L) {
    stop("The Bayesian bootstrap takes at most one `group` column; combine grouping factors upstream or run one factor at a time.",
         call. = FALSE)
  }
  if (length(group)) .sh_assert_columns(d, group, "Bayesian bootstrap group")
  agg <- .sh_unit_aggregate(d, w$value_col, w$unit_col,
                            group = if (length(group)) group else NULL,
                            na_rm = na_rm)
  guard <- .sh_guard_group_units(agg, w$value_col,
                                 group = if (length(group)) group else NULL,
                                 context = "Bayesian bootstrap")
  groups <- if (length(group)) {
    unique(as.character(agg[[group]]))
  } else {
    "all"
  }
  if (any(is.na(groups) | !nzchar(groups))) {
    stop("Bayesian bootstrap groups cannot be missing or empty.", call. = FALSE)
  }
  values <- lapply(groups, function(g) {
    z <- if (length(group)) {
      agg[[w$value_col]][as.character(agg[[group]]) == g]
    } else {
      agg[[w$value_col]]
    }
    z[is.finite(z)]
  })
  names(values) <- groups
  draws_mat <- .sh_rng_preserve(seed, function() {
    m <- vapply(values, function(z) {
      as.numeric(.sh_dirichlet_draws(B, rep(alpha, length(z))) %*% z)
    }, numeric(B))
    if (!is.matrix(m)) m <- matrix(m, ncol = 1L)
    colnames(m) <- groups
    m
  })
  status_of <- function(g) {
    if (!length(group)) return(guard$status[1L])
    guard$status[match(g, as.character(guard[[group]]))]
  }
  rows <- list(); draw_rows <- list(); k <- 0L
  add_row <- function(kind, label, ga, gb, draws, observed, n_a, n_b, status) {
    k <<- k + 1L
    s <- .sh_posterior_summary(draws, delta = delta, cred = cred,
                               difference = identical(kind, "difference"))
    rows[[k]] <<- data.frame(
      kind = kind, label = label, group_a = ga, group_b = gb,
      observed = observed,
      posterior_mean = s$posterior_mean,
      posterior_median = s$posterior_median,
      posterior_sd = s$posterior_sd,
      lower = s$lower, upper = s$upper,
      interval_type = "posterior_hdi_dirichlet_bayes_bootstrap",
      cred = cred, delta = delta,
      pd = s$pd, pd_mc_se = s$pd_mc_se, pd_mc_se_type = s$pd_mc_se_type,
      prob_gt_delta = s$prob_gt_delta,
      prob_gt_delta_mc_se = s$prob_gt_delta_mc_se,
      prob_gt_delta_mc_se_type = s$prob_gt_delta_mc_se_type,
      prob_rope = s$prob_rope,
      prob_rope_mc_se = s$prob_rope_mc_se,
      prob_rope_mc_se_type = s$prob_rope_mc_se_type,
      prob_lt_minus_delta = s$prob_lt_minus_delta,
      prob_lt_minus_delta_mc_se = s$prob_lt_minus_delta_mc_se,
      prob_lt_minus_delta_mc_se_type = s$prob_lt_minus_delta_mc_se_type,
      probability_type = "posterior_dirichlet_bayes_bootstrap",
      alpha = alpha,
      n_units = if (identical(kind, "group_mean")) n_a else NA_integer_,
      n_units_a = n_a, n_units_b = n_b, B = B, status = status,
      stringsAsFactors = FALSE)
    draw_rows[[k]] <<- data.frame(replicate = seq_len(B), estimand = label,
                                  kind = kind, estimate = draws,
                                  stringsAsFactors = FALSE)
  }
  for (g in groups) {
    add_row("group_mean", g, g, NA_character_, draws_mat[, g],
            mean(values[[g]]), length(values[[g]]), NA_integer_,
            status_of(g))
  }
  if (length(groups) >= 2L) {
    if (!is.null(reference_group)) {
      reference_group <- as.character(reference_group)
      if (length(reference_group) != 1L || !reference_group %in% groups) {
        stop("`reference_group` was not found among the groups.", call. = FALSE)
      }
      pairs <- lapply(setdiff(groups, reference_group),
                      function(g) c(g, reference_group))
    } else {
      cm <- utils::combn(groups, 2L)
      pairs <- lapply(seq_len(ncol(cm)), function(j) cm[, j])
    }
    for (p in pairs) {
      add_row("difference", paste0(p[1L], " - ", p[2L]), p[1L], p[2L],
              draws_mat[, p[1L]] - draws_mat[, p[2L]],
              mean(values[[p[1L]]]) - mean(values[[p[2L]]]),
              length(values[[p[1L]]]), length(values[[p[2L]]]),
              if (any(c(status_of(p[1L]), status_of(p[2L])) ==
                      "constant_values")) "constant_values" else "ok")
    }
  }
  estimates <- do.call(rbind, rows); rownames(estimates) <- NULL
  draws <- do.call(rbind, draw_rows); rownames(draws) <- NULL
  SoilHealthUncertainty(
    estimates = estimates, draws = draws,
    method = "dirichlet_bayesian_bootstrap", source = w$level,
    metadata = utils::modifyList(
      .sh_default_metadata("bayesian_bootstrap"),
      list(B = B, cred = cred, delta = delta, seed = as.integer(seed),
           unit_col = w$unit_col, value_col = w$value_col, group = group,
           alpha = alpha,
           prior = sprintf(
             "Dirichlet(alpha, ..., alpha) with alpha = %g over experimental units within each group%s",
             alpha,
             if (alpha == 0.5) " (Jeffreys prior, package default)"
             else if (alpha == 1) " (canonical Rubin Bayesian bootstrap)"
             else ""),
           probability_type = "posterior_dirichlet_bayes_bootstrap",
           estimand = "group_mean_over_experimental_units_within_unit_mean_aggregation",
           calibration = paste0(
             "pd is two-sided: calibrated P(pd > 0.95) under the null is ",
             "10%, not 5%. Nominal HDI coverage is scenario-dependent ",
             "and below nominal for group means at small n in package ",
             "simulations; see the Bayesian vignette. Posterior ",
             "statements are interpretation under the stated prior, not ",
             "a guaranteed frequentist interval."))))
}

# Approximate sd of one weight under Dirichlet(baseline * concentration)
# for equal baseline weights over k features: sqrt(w(1-w)/(conc+1)).
.sh_weight_concentration_guide <- function(k, concentration) {
  w <- 1 / k
  data.frame(concentration = concentration,
             approx_weight_sd_equal_weights = sqrt(w * (1 - w) /
                                                   (concentration + 1)),
             reading = ifelse(concentration <= 10, "diffuse: weights move a lot",
                       ifelse(concentration <= 50, "moderate weight uncertainty",
                       ifelse(concentration <= 200, "mild weight uncertainty",
                              "near-fixed weights"))),
             stringsAsFactors = FALSE)
}

#' Dirichlet prior over aggregation weights, with concentration guide
#'
#' Tier 1 Bayesian layer for the integrated index: baseline feature
#' weights receive a Dirichlet(baseline x concentration) prior and the
#' weighted-mean index is recomputed per draw. Unlike
#' [soilhealth_weight_sensitivity()] (a sensitivity device), the output is
#' labelled a posterior under the declared weight prior, and at least two
#' concentrations are reported by default so prior sensitivity is visible
#' instead of hidden behind one uncalibrated constant.
#'
#' Concentration guide (equal weights over k features, weight sd
#' approximately sqrt(w(1-w)/(concentration+1))): concentration 5-10 is
#' diffuse (weights move a lot), 20-50 moderate, 100-200 mild, and above
#' that weights are near-fixed. The guide table for the actual feature
#' count is returned in `metadata$concentration_guide`. Choose the
#' concentration from how much weight disagreement is scientifically
#' plausible, and report the sensitivity across concentrations.
#'
#' @param x Indicator or soil-function scores.
#' @param weights Optional baseline weights; defaults to equal weights.
#' @param id_col Sampling-unit identifier.
#' @param concentration One or more positive Dirichlet concentrations.
#'   The default reports two, for prior sensitivity.
#' @param B Posterior draws per concentration.
#' @param cred Credible mass of the HDI and of the rank interval.
#' @param seed Reproducibility seed.
#' @param min_features Minimum non-missing features per unit.
#' @return A `SoilHealthUncertainty` object: per unit and concentration,
#'   posterior mean/median/sd and HDI of the index, median rank and rank
#'   interval across units (rank 1 = highest index), and
#'   `probability_best` with Monte Carlo SE. Draws retain index and rank
#'   per replicate; weight draws are in metadata.
#' @export
soilhealth_bayes_weights <- function(x, weights = NULL, id_col = "sample_id",
                                     concentration = c(10, 50), B = 4999L,
                                     cred = 0.95, seed = 1L,
                                     min_features = 2L) {
  B <- .sh_check_B(B); cred <- .sh_check_cred(cred)
  if (!is.numeric(concentration) || !length(concentration) ||
      any(!is.finite(concentration)) || any(concentration <= 0)) {
    stop("`concentration` must contain positive finite values.", call. = FALSE)
  }
  concentration <- unique(as.numeric(concentration))
  wide <- .sh_index_matrix(x, id_col = id_col); mat <- wide$matrix
  if (any(mat < 0 | mat > 1, na.rm = TRUE)) {
    stop("Bayesian weight inputs must be scores in [0, 1].", call. = FALSE)
  }
  if (any(is.infinite(mat))) stop("Scores cannot be infinite.", call. = FALSE)
  base <- .sh_weight_vector(weights, wide$features)
  baseline <- soilhealth_index(x, method = "weighted_mean", weights = base,
                               id_col = id_col, min_features = min_features)
  avail <- (!is.na(mat)) * 1
  n_feat <- rowSums(avail)
  mat0 <- mat; mat0[is.na(mat0)] <- 0
  alpha_tail <- (1 - cred) / 2
  result <- .sh_rng_preserve(seed, function() {
    est_rows <- list(); draw_rows <- list(); weight_rows <- list()
    for (ci in seq_along(concentration)) {
      conc <- concentration[ci]
      wd <- .sh_dirichlet_draws(B, base * conc)
      colnames(wd) <- wide$features
      num <- wd %*% t(mat0)
      den <- wd %*% t(avail)
      idx <- num / den
      idx[, n_feat < min_features] <- NA_real_
      idx[den <= 0] <- NA_real_
      colnames(idx) <- wide$ids
      ranks <- t(apply(idx, 1L, function(z) {
        rank(-z, ties.method = "average", na.last = "keep")
      }))
      if (!is.matrix(ranks)) ranks <- matrix(ranks, nrow = B)
      colnames(ranks) <- wide$ids
      weight_rows[[ci]] <- data.frame(
        replicate = rep(seq_len(B), length(wide$features)),
        concentration = conc,
        feature = rep(wide$features, each = B),
        weight = as.numeric(wd), stringsAsFactors = FALSE)
      for (j in seq_along(wide$ids)) {
        z <- idx[, j]; zf <- z[is.finite(z)]
        rk <- ranks[, j]; rkf <- rk[is.finite(rk)]
        obs <- baseline@index$soil_health_index[
          match(wide$ids[j], as.character(baseline@index[[id_col]]))]
        if (length(zf)) {
          s <- .sh_posterior_summary(zf, delta = 0, cred = cred)
          rq <- stats::quantile(rkf, c(alpha_tail, 0.5, 1 - alpha_tail),
                                names = FALSE, type = 7)
          best_ind <- as.numeric(rk == 1)
          best_ind <- best_ind[is.finite(best_ind)]
          mc_best <- .sh_mc_se(best_ind)
          est_rows[[length(est_rows) + 1L]] <- data.frame(
            .id = wide$ids[j], concentration = conc, observed = obs,
            posterior_mean = s$posterior_mean,
            posterior_median = s$posterior_median,
            posterior_sd = s$posterior_sd, lower = s$lower, upper = s$upper,
            interval_type = "posterior_hdi_dirichlet_weights", cred = cred,
            rank_median = rq[2L], rank_lower = rq[1L], rank_upper = rq[3L],
            probability_best = mean(best_ind),
            probability_best_mc_se = mc_best$se,
            probability_best_mc_se_type = mc_best$type,
            probability_type = "posterior_dirichlet_weights",
            n_features = n_feat[j], B = length(zf),
            status = if (length(zf) > 1L && stats::sd(zf) == 0) {
              "constant_values"
            } else "ok",
            stringsAsFactors = FALSE)
        } else {
          est_rows[[length(est_rows) + 1L]] <- data.frame(
            .id = wide$ids[j], concentration = conc, observed = obs,
            posterior_mean = NA_real_, posterior_median = NA_real_,
            posterior_sd = NA_real_, lower = NA_real_, upper = NA_real_,
            interval_type = "posterior_hdi_dirichlet_weights", cred = cred,
            rank_median = NA_real_, rank_lower = NA_real_,
            rank_upper = NA_real_, probability_best = NA_real_,
            probability_best_mc_se = NA_real_,
            probability_best_mc_se_type = NA_character_,
            probability_type = "posterior_dirichlet_weights",
            n_features = n_feat[j], B = 0L,
            status = "insufficient_features_or_zero_weight",
            stringsAsFactors = FALSE)
        }
        draw_rows[[length(draw_rows) + 1L]] <- data.frame(
          replicate = seq_len(B), .id = wide$ids[j], concentration = conc,
          estimate = z, rank = rk, stringsAsFactors = FALSE)
      }
    }
    list(estimates = do.call(rbind, est_rows),
         draws = do.call(rbind, draw_rows),
         weights = do.call(rbind, weight_rows))
  })
  estimates <- result$estimates; draws <- result$draws
  names(estimates)[names(estimates) == ".id"] <- id_col
  names(draws)[names(draws) == ".id"] <- id_col
  rownames(estimates) <- NULL; rownames(draws) <- NULL
  SoilHealthUncertainty(
    estimates = estimates, draws = draws,
    method = "dirichlet_weight_posterior", source = "weights",
    metadata = utils::modifyList(
      .sh_default_metadata("bayesian_weights"),
      list(B = B, cred = cred, seed = as.integer(seed), id_col = id_col,
           concentration = concentration,
           concentration_guide = .sh_weight_concentration_guide(
             length(wide$features), concentration),
           baseline_weights = data.frame(feature = names(base),
                                         weight = unname(base),
                                         stringsAsFactors = FALSE),
           weight_draws = result$weights,
           prior = "Dirichlet(baseline weights x concentration)",
           probability_type = "posterior_dirichlet_weights",
           interpretation = paste0(
             "Posterior under the declared weight prior only; unit ",
             "sampling, measurement and reference uncertainty are not ",
             "included unless combined through ",
             "soilhealth_uncertainty_sources()."))))
}

# Exact HDI of a Beta(a, b) distribution by width minimisation.
.sh_beta_hdi <- function(a, b, cred) {
  if (a <= 1 && b <= 1) return(c(0, 1))
  if (a <= 1) return(c(0, stats::qbeta(cred, a, b)))
  if (b <= 1) return(c(stats::qbeta(1 - cred, a, b), 1))
  width <- function(lo) {
    hi <- stats::qbeta(stats::pbeta(lo, a, b) + cred, a, b)
    hi - lo
  }
  opt <- stats::optimize(width, interval = c(0, stats::qbeta(1 - cred, a, b)))
  lo <- opt$minimum
  c(lo, stats::qbeta(stats::pbeta(lo, a, b) + cred, a, b))
}

#' Beta posterior for a proportion
#'
#' Tier 1 Bayesian layer for proportions (for example the share of units
#' above a declared threshold, or a reference-population proportion):
#' Beta(prior) updated by `success` of `n`, with exact posterior mean,
#' median and highest-density interval. The prior is declared and its
#' influence at small `n` must be reported, not hidden.
#'
#' @param success Number of successes (0 to `n`).
#' @param n Number of trials/units.
#' @param prior Beta prior parameters `c(alpha, beta)`; default uniform.
#' @param cred Credible mass of the HDI.
#' @return A one-row data frame with posterior parameters, mean, median,
#'   sd, HDI, and the prior used.
#' @export
soilhealth_bayes_proportion <- function(success, n, prior = c(1, 1),
                                        cred = 0.95) {
  cred <- .sh_check_cred(cred)
  if (!is.numeric(success) || length(success) != 1L || !is.finite(success) ||
      !is.numeric(n) || length(n) != 1L || !is.finite(n) ||
      n < 1 || success < 0 || success > n ||
      success %% 1 != 0 || n %% 1 != 0) {
    stop("`success` and `n` must be integers with 0 <= success <= n and n >= 1.",
         call. = FALSE)
  }
  if (!is.numeric(prior) || length(prior) != 2L ||
      any(!is.finite(prior)) || any(prior <= 0)) {
    stop("`prior` must be two positive Beta parameters.", call. = FALSE)
  }
  a <- prior[1L] + success; b <- prior[2L] + n - success
  hdi <- .sh_beta_hdi(a, b, cred)
  data.frame(success = as.integer(success), n = as.integer(n),
             observed = success / n,
             prior_alpha = prior[1L], prior_beta = prior[2L],
             posterior_alpha = a, posterior_beta = b,
             posterior_mean = a / (a + b),
             posterior_median = stats::qbeta(0.5, a, b),
             posterior_sd = sqrt(a * b / ((a + b)^2 * (a + b + 1))),
             lower = hdi[1L], upper = hdi[2L],
             interval_type = "posterior_hdi_beta", cred = cred,
             probability_type = "posterior_beta",
             stringsAsFactors = FALSE)
}

#' Posterior for a reference percentile, propagating reference uncertainty
#'
#' Tier 1 Bayesian layer for percentile scoring: reference observations
#' below / equal to / above the study value receive a Dirichlet prior, so
#' the posterior of the midrank percentile `P(X < v) + 0.5 P(X = v)`
#' carries the finite reference sample size instead of treating the
#' empirical percentile as exact. With a small reference population the
#' HDI is wide, as it should be; [soilhealth_percentile()] remains the
#' point-estimate companion.
#'
#' @param x Study data as a data frame or `SoilHealthData` object.
#' @param reference A `SoilHealthReference` object.
#' @param prior Dirichlet prior over (below, equal, above) categories.
#' @param B Posterior draws per row.
#' @param cred Credible mass of the HDI.
#' @param seed Reproducibility seed.
#' @return A row-aligned data frame with observed midrank percentile,
#'   posterior mean/median/sd, HDI, reference sample size, eligibility
#'   and status (mirroring [soilhealth_percentile()]).
#' @export
soilhealth_bayes_percentile <- function(x, reference, prior = c(1, 1, 1),
                                        B = 9999L, cred = 0.95, seed = 1L) {
  B <- .sh_check_B(B); cred <- .sh_check_cred(cred)
  if (!is.numeric(prior) || length(prior) != 3L ||
      any(!is.finite(prior)) || any(prior <= 0)) {
    stop("`prior` must be three positive Dirichlet parameters (below, equal, above).",
         call. = FALSE)
  }
  point <- soilhealth_percentile(x, reference, ties = "midrank")
  d <- .sh_df(x)
  strata <- reference@strata
  reg <- soilhealth_indicators()
  counts <- matrix(NA_real_, nrow = nrow(d), ncol = 3L)
  for (i in seq_len(nrow(d))) {
    if (!identical(point$status[i], "ok") &&
        !identical(point$status[i], "insufficient_reference")) next
    k <- !is.na(reference@data$indicator) &
      reference@data$indicator == as.character(d$indicator[i])
    for (z in strata) k <- k & .sh_equal_context(reference@data[[z]], d[[z]][i])
    rr <- reference@data[k & !is.na(reference@data$value), , drop = FALSE]
    if (!nrow(rr)) next
    target <- point$reference_unit[i]
    val <- d$value[i]
    source <- .sh_normalize_unit(d$unit[i])
    if (!identical(source, target)) {
      canon <- .sh_match_indicator(d$indicator[i], reg)
      if (is.na(canon)) next
      dim <- reg$unit_dimension[match(canon, reg$name)]
      val2 <- try(soilhealth_convert(val, source, target, dimension = dim),
                  silent = TRUE)
      if (inherits(val2, "try-error")) next
      val <- val2
    }
    if (!is.finite(val)) next
    counts[i, ] <- c(sum(rr$value < val), sum(rr$value == val),
                     sum(rr$value > val))
  }
  out <- point
  names(out)[names(out) == "percentile"] <- "observed_percentile"
  out$posterior_mean <- NA_real_; out$posterior_median <- NA_real_
  out$posterior_sd <- NA_real_; out$lower <- NA_real_; out$upper <- NA_real_
  .sh_rng_preserve(seed, function() {
    for (i in seq_len(nrow(d))) {
      if (any(is.na(counts[i, ]))) next
      if (!identical(point$status[i], "ok")) next
      p <- .sh_dirichlet_draws(B, prior + counts[i, ])
      pct <- p[, 1L] + 0.5 * p[, 2L]
      hdi <- soilhealth_hdi(pct, cred = cred)
      out$posterior_mean[i] <<- mean(pct)
      out$posterior_median[i] <<- stats::median(pct)
      out$posterior_sd[i] <<- stats::sd(pct)
      out$lower[i] <<- hdi[1L]; out$upper[i] <<- hdi[2L]
    }
    NULL
  })
  out$interval_type <- "posterior_hdi_dirichlet_reference"
  out$cred <- cred
  out$probability_type <- "posterior_dirichlet_reference"
  out
}

.sh_source_sd <- function(sd, features, arg) {
  if (!is.numeric(sd) || !length(sd) || any(!is.finite(sd)) || any(sd < 0)) {
    stop(sprintf("`%s` must contain finite non-negative standard deviations.", arg),
         call. = FALSE)
  }
  if (length(sd) == 1L) return(stats::setNames(rep(sd, length(features)), features))
  if (is.null(names(sd)) || !all(features %in% names(sd))) {
    stop(sprintf("`%s` must be one value or named by feature.", arg), call. = FALSE)
  }
  sd[features]
}

#' Monte Carlo uncertainty by source, with variance decomposition
#'
#' Tier 1 Bayesian/Monte Carlo layer combining declared uncertainty
#' sources for the weighted-mean index. Each source can be switched on or
#' off, and what it assumes is stated, so sources are never double-counted
#' silently:
#' \itemize{
#'   \item `measurement`: independent Normal(0, `measurement_sd`) error on
#'     each unit-feature score, truncated to \[0, 1\]. Assumes the declared
#'     sd is the measurement/subsampling error of the score.
#'   \item `reference`: finite reference population behind percentile
#'     scores, approximated by Beta(score x `reference_n` + 1,
#'     (1 - score) x `reference_n` + 1) per unit-feature. Assumes scores
#'     are reference percentiles from a reference sample of that size.
#'   \item `scoring`: shared scoring-curve uncertainty, one Normal(0,
#'     `scoring_sd`) shift per feature on the logit scale, applied to
#'     every unit in a draw. Assumes curve error moves all units of a
#'     feature together; it is not independent measurement error.
#'   \item `weights`: Dirichlet(baseline x `concentration`) prior over
#'     aggregation weights, as in [soilhealth_bayes_weights()].
#'   \item `units`: Dirichlet(alpha, ..., alpha) Bayesian-bootstrap
#'     weights over experimental units within each group (unit sampling
#'     uncertainty; default alpha = 0.5, Jeffreys, as in
#'     [soilhealth_bayes_bootstrap()]).
#' }
#' Sources are applied in the order measurement, reference, scoring,
#' weights, units, and are independent by construction; if two declared
#' sources describe the same physical error, switch one off. The variance
#' decomposition reports, per estimand, the variance with only that source
#' active, its share of the sum of single-source variances, the total
#' variance with all declared sources active, and the interaction residual
#' (total minus sum of singles), so non-additivity is shown, not hidden.
#'
#' @param x Indicator or soil-function scores.
#' @param id_col Sampling-unit identifier.
#' @param group_col Optional grouping column (constant within unit). With
#'   groups, estimands are group-mean differences against
#'   `reference_group` (default: first group); without, the overall mean.
#' @param weights Optional baseline weights.
#' @param sources Named logical vector switching sources on/off; unnamed
#'   entries are an error. Missing names default to `TRUE`.
#' @param measurement_sd Score-scale measurement sd (scalar or named).
#' @param scoring_sd Logit-scale scoring-curve sd (scalar or named).
#' @param reference_n Reference sample size behind percentile scores.
#' @param concentration Dirichlet concentration for weights.
#' @param delta Practical threshold for posterior probabilities.
#' @param reference_group Reference group for differences.
#' @param B Monte Carlo draws per source configuration.
#' @param cred Credible mass of HDIs and rank intervals.
#' @param seed Reproducibility seed.
#' @param min_features Minimum non-missing features per unit.
#' @param alpha Symmetric Dirichlet prior parameter for the `units`
#'   source (default 0.5, Jeffreys; alpha = 1 is the canonical Rubin
#'   Bayesian bootstrap).
#' @return A `SoilHealthUncertainty` object. `estimates` is the variance
#'   decomposition (one row per estimand x source, plus `all_sources` and
#'   `interaction_residual` rows) with posterior summaries of the estimand
#'   under all active sources. `draws` retains all-source estimand draws;
#'   per-unit index draws, rank intervals and source assumptions are in
#'   metadata.
#' @export
soilhealth_uncertainty_sources <- function(
    x, id_col = "sample_id", group_col = NULL, weights = NULL,
    sources = c(measurement = TRUE, reference = TRUE, scoring = TRUE,
                weights = TRUE, units = TRUE),
    measurement_sd = 0.02, scoring_sd = 0.10, reference_n = 30,
    concentration = 50, delta = 0, reference_group = NULL,
    B = 4999L, cred = 0.95, seed = 1L, min_features = 2L,
    alpha = 0.5) {
  B <- .sh_check_B(B); cred <- .sh_check_cred(cred)
  delta <- .sh_check_delta(delta); alpha <- .sh_check_alpha(alpha)
  known <- c("measurement", "reference", "scoring", "weights", "units")
  if (!is.logical(sources) || is.null(names(sources)) ||
      any(!names(sources) %in% known) || anyNA(sources)) {
    stop("`sources` must be a named logical vector with names among: ",
         paste(known, collapse = ", "), ".", call. = FALSE)
  }
  active <- stats::setNames(rep(TRUE, length(known)), known)
  active[names(sources)] <- sources
  if (!any(active)) stop("At least one uncertainty source must be active.", call. = FALSE)
  if (!is.numeric(reference_n) || length(reference_n) != 1L ||
      !is.finite(reference_n) || reference_n < 1) {
    stop("`reference_n` must be one finite number of at least 1.", call. = FALSE)
  }
  if (!is.numeric(concentration) || length(concentration) != 1L ||
      !is.finite(concentration) || concentration <= 0) {
    stop("`concentration` must be positive and finite.", call. = FALSE)
  }
  wide <- .sh_index_matrix(x, id_col = id_col); mat <- wide$matrix
  if (any(mat < 0 | mat > 1, na.rm = TRUE) || any(is.infinite(mat))) {
    stop("Uncertainty-source inputs must be finite scores in [0, 1].", call. = FALSE)
  }
  base <- .sh_weight_vector(weights, wide$features)
  m_sd <- .sh_source_sd(measurement_sd, wide$features, "measurement_sd")
  s_sd <- .sh_source_sd(scoring_sd, wide$features, "scoring_sd")
  groups <- NULL; group_levels <- "all"
  if (!is.null(group_col)) {
    src <- wide$source
    .sh_assert_columns(src, c(id_col, group_col), "uncertainty-source group")
    per_id <- unique(src[c(id_col, group_col)])
    if (anyDuplicated(as.character(per_id[[id_col]]))) {
      stop("`group_col` must be constant within each unit.", call. = FALSE)
    }
    groups <- as.character(per_id[[group_col]])[
      match(wide$ids, as.character(per_id[[id_col]]))]
    if (any(is.na(groups) | !nzchar(groups))) {
      stop("`group_col` cannot be missing or empty.", call. = FALSE)
    }
    group_levels <- unique(groups)
    if (length(group_levels) < 2L) {
      stop("`group_col` needs at least two groups for differences; omit it for the overall mean.",
           call. = FALSE)
    }
    if (is.null(reference_group)) reference_group <- group_levels[1L]
    reference_group <- as.character(reference_group)
    if (!reference_group %in% group_levels) {
      stop("`reference_group` was not found among the groups.", call. = FALSE)
    }
    tab <- table(groups)
    if (any(tab < 2L)) {
      stop("At least two units per group are required for unit-level uncertainty.",
           call. = FALSE)
    }
  }
  avail <- (!is.na(mat)) * 1
  n_feat <- rowSums(avail)
  usable <- n_feat >= min_features
  if (sum(usable) < 2L) stop("At least two usable units are required.", call. = FALSE)
  eps <- 1e-6
  simulate <- function(on) {
    # Returns B x n_units index matrix under the active source set `on`.
    idx <- matrix(NA_real_, nrow = B, ncol = nrow(mat))
    for (b in seq_len(B)) {
      z <- mat
      if (on[["measurement"]] && any(m_sd > 0)) {
        err <- matrix(stats::rnorm(length(z), 0,
                                   rep(m_sd, each = nrow(z))),
                      nrow = nrow(z))
        z <- z + err
        z[] <- pmin(1, pmax(0, z))
      }
      if (on[["reference"]]) {
        ok <- is.finite(z)
        zz <- z[ok]
        z[ok] <- stats::rbeta(length(zz), zz * reference_n + 1,
                              (1 - zz) * reference_n + 1)
      }
      if (on[["scoring"]] && any(s_sd > 0)) {
        shift <- stats::rnorm(length(wide$features), 0, s_sd)
        zz <- pmin(1 - eps, pmax(eps, z))
        z <- stats::plogis(stats::qlogis(zz) +
                             matrix(shift, nrow = nrow(z),
                                    ncol = ncol(z), byrow = TRUE))
        z[is.na(mat)] <- NA_real_
      }
      w <- if (on[["weights"]]) {
        as.numeric(.sh_dirichlet_draws(1L, base * concentration))
      } else {
        base
      }
      z0 <- z; z0[is.na(z0)] <- 0
      den <- as.numeric(avail %*% w)
      val <- as.numeric(z0 %*% w) / den
      val[den <= 0 | !usable] <- NA_real_
      idx[b, ] <- val
    }
    colnames(idx) <- wide$ids
    idx
  }
  estimands_of <- function(idx, on) {
    # B x estimands matrix; unit weights applied here.
    if (is.null(groups)) {
      if (on[["units"]]) {
        uw <- .sh_dirichlet_draws(B, rep(alpha, ncol(idx)))
        uw[!is.finite(idx)] <- 0
        rs <- rowSums(uw)
        val <- rowSums(uw * ifelse(is.finite(idx), idx, 0)) / rs
        val[rs <= 0] <- NA_real_
        return(matrix(val, ncol = 1L, dimnames = list(NULL, "overall mean")))
      }
      return(matrix(rowMeans(idx, na.rm = TRUE), ncol = 1L,
                    dimnames = list(NULL, "overall mean")))
    }
    means <- vapply(group_levels, function(g) {
      cols <- which(groups == g)
      sub <- idx[, cols, drop = FALSE]
      if (on[["units"]]) {
        uw <- .sh_dirichlet_draws(B, rep(alpha, length(cols)))
        uw[!is.finite(sub)] <- 0
        rs <- rowSums(uw)
        val <- rowSums(uw * ifelse(is.finite(sub), sub, 0)) / rs
        val[rs <= 0] <- NA_real_
        val
      } else {
        rowMeans(sub, na.rm = TRUE)
      }
    }, numeric(B))
    if (!is.matrix(means)) means <- matrix(means, ncol = length(group_levels))
    colnames(means) <- group_levels
    others <- setdiff(group_levels, reference_group)
    out <- vapply(others, function(g) means[, g] - means[, reference_group],
                  numeric(B))
    if (!is.matrix(out)) out <- matrix(out, ncol = length(others))
    colnames(out) <- paste0(others, " - ", reference_group)
    out
  }
  configs <- list()
  for (src in known[active]) {
    on <- stats::setNames(rep(FALSE, length(known)), known); on[src] <- TRUE
    configs[[src]] <- on
  }
  configs$all_sources <- active
  result <- .sh_rng_preserve(seed, function() {
    est_draws <- list(); index_all <- NULL
    for (nm in names(configs)) {
      idx <- simulate(configs[[nm]])
      est_draws[[nm]] <- estimands_of(idx, configs[[nm]])
      if (nm == "all_sources") index_all <- idx
    }
    list(est_draws = est_draws, index_all = index_all)
  })
  estimand_names <- colnames(result$est_draws$all_sources)
  alpha_tail <- (1 - cred) / 2
  rows <- list()
  for (en in estimand_names) {
    vars <- vapply(names(configs), function(nm) {
      z <- result$est_draws[[nm]][, en]; z <- z[is.finite(z)]
      if (length(z) > 1L) stats::var(z) else NA_real_
    }, numeric(1))
    single <- vars[names(vars) != "all_sources"]
    total <- vars[["all_sources"]]
    s_all <- .sh_posterior_summary(
      result$est_draws$all_sources[, en], delta = delta, cred = cred,
      difference = !is.null(groups))
    for (src in names(single)) {
      rows[[length(rows) + 1L]] <- data.frame(
        estimand = en, source = src, variance = single[[src]],
        sd = sqrt(single[[src]]),
        share_of_single_source_variance = if (is.finite(sum(single)) &&
                                              sum(single) > 0) {
          single[[src]] / sum(single)
        } else NA_real_,
        share_of_total_variance = if (is.finite(total) && total > 0) {
          single[[src]] / total
        } else NA_real_,
        posterior_mean = NA_real_, posterior_median = NA_real_,
        lower = NA_real_, upper = NA_real_, pd = NA_real_,
        prob_gt_delta = NA_real_, prob_rope = NA_real_,
        stringsAsFactors = FALSE)
    }
    rows[[length(rows) + 1L]] <- data.frame(
      estimand = en, source = "interaction_residual",
      variance = total - sum(single), sd = NA_real_,
      share_of_single_source_variance = NA_real_,
      share_of_total_variance = if (is.finite(total) && total > 0) {
        (total - sum(single)) / total
      } else NA_real_,
      posterior_mean = NA_real_, posterior_median = NA_real_,
      lower = NA_real_, upper = NA_real_, pd = NA_real_,
      prob_gt_delta = NA_real_, prob_rope = NA_real_,
      stringsAsFactors = FALSE)
    rows[[length(rows) + 1L]] <- data.frame(
      estimand = en, source = "all_sources", variance = total,
      sd = sqrt(total), share_of_single_source_variance = NA_real_,
      share_of_total_variance = 1,
      posterior_mean = s_all$posterior_mean,
      posterior_median = s_all$posterior_median,
      lower = s_all$lower, upper = s_all$upper, pd = s_all$pd,
      prob_gt_delta = s_all$prob_gt_delta, prob_rope = s_all$prob_rope,
      stringsAsFactors = FALSE)
  }
  estimates <- do.call(rbind, rows); rownames(estimates) <- NULL
  estimates$interval_type <- "posterior_hdi_uncertainty_sources"
  estimates$cred <- cred; estimates$delta <- delta
  estimates$probability_type <- "posterior_monte_carlo_sources"
  estimates$B <- B
  draws <- do.call(rbind, lapply(estimand_names, function(en) {
    data.frame(replicate = seq_len(B), estimand = en,
               estimate = result$est_draws$all_sources[, en],
               stringsAsFactors = FALSE)
  }))
  rownames(draws) <- NULL
  ranks <- t(apply(result$index_all, 1L, function(z) {
    rank(-z, ties.method = "average", na.last = "keep")
  }))
  if (!is.matrix(ranks)) ranks <- matrix(ranks, nrow = B)
  rank_interval <- do.call(rbind, lapply(seq_along(wide$ids), function(j) {
    rk <- ranks[, j]; rk <- rk[is.finite(rk)]
    z <- result$index_all[, j]; z <- z[is.finite(z)]
    if (!length(rk)) {
      return(data.frame(.id = wide$ids[j], rank_median = NA_real_,
                        rank_lower = NA_real_, rank_upper = NA_real_,
                        posterior_mean = NA_real_, lower = NA_real_,
                        upper = NA_real_, status = "insufficient_features",
                        stringsAsFactors = FALSE))
    }
    rq <- stats::quantile(rk, c(alpha_tail, 0.5, 1 - alpha_tail),
                          names = FALSE, type = 7)
    hdi <- soilhealth_hdi(z, cred = cred)
    data.frame(.id = wide$ids[j], rank_median = rq[2L],
               rank_lower = rq[1L], rank_upper = rq[3L],
               posterior_mean = mean(z), lower = hdi[1L], upper = hdi[2L],
               status = "ok", stringsAsFactors = FALSE)
  }))
  names(rank_interval)[1L] <- id_col
  rownames(rank_interval) <- NULL
  assumptions <- c(
    measurement = sprintf("independent Normal(0, measurement_sd) score error, truncated to [0,1]; sd: %s",
                          paste(sprintf("%s=%g", names(m_sd), m_sd), collapse = ", ")),
    reference = sprintf("Beta(score*%g+1, (1-score)*%g+1) finite-reference approximation",
                        reference_n, reference_n),
    scoring = sprintf("shared logit-scale curve shift per feature, Normal(0, scoring_sd); sd: %s",
                      paste(sprintf("%s=%g", names(s_sd), s_sd), collapse = ", ")),
    weights = sprintf("Dirichlet(baseline x %g) weight prior", concentration),
    units = sprintf("Dirichlet(alpha,...,alpha) Bayesian-bootstrap unit weights within group, alpha = %g%s", alpha, if (alpha == 0.5) " (Jeffreys)" else if (alpha == 1) " (canonical Rubin)" else ""))
  SoilHealthUncertainty(
    estimates = estimates, draws = draws,
    method = "monte_carlo_uncertainty_sources", source = "sources",
    metadata = utils::modifyList(
      .sh_default_metadata("uncertainty_sources"),
      list(B = B, cred = cred, delta = delta, seed = as.integer(seed),
           alpha = alpha,
           id_col = id_col, group_col = group_col,
           reference_group = reference_group,
           active_sources = names(active)[active],
           inactive_sources = names(active)[!active],
           source_assumptions = assumptions,
           application_order = "measurement, reference, scoring, weights, units",
           independence = paste0(
             "Sources are independent by construction; if two declared ",
             "sources describe the same physical error, switch one off ",
             "to avoid double counting."),
           rank_interval = rank_interval,
           index_draws = result$index_all,
           baseline_weights = data.frame(feature = names(base),
                                         weight = unname(base),
                                         stringsAsFactors = FALSE),
           probability_type = "posterior_monte_carlo_sources")))
}

# --- Tier 2: optional brms model -------------------------------------------

# Declared prior table for soilhealth_bayes(); pure logic, testable
# without brms installed.
.sh_bayes_prior_table <- function(prior_scale, family) {
  do.call(rbind, lapply(prior_scale, function(sc) {
    rows <- data.frame(
      prior_scale = sc,
      parameter_class = c("b (fixed effects)", "Intercept"),
      prior = c(sprintf("normal(0, %g)", sc), "normal(0, 2.5)"),
      stringsAsFactors = FALSE)
    extra <- if (identical(family, "beta")) {
      data.frame(prior_scale = sc, parameter_class = "phi (precision)",
                 prior = "gamma(0.01, 0.01) [brms default, declared]",
                 stringsAsFactors = FALSE)
    } else {
      data.frame(prior_scale = sc, parameter_class = "sigma",
                 prior = "student_t(3, 0, 2.5) truncated at 0 [brms default, declared]",
                 stringsAsFactors = FALSE)
    }
    rbind(rows, extra)
  }))
}

# Summarise a named list / matrix of posterior draws. Pure logic.
.sh_bayes_draw_summary <- function(draws, delta = 0, cred = 0.95) {
  if (is.matrix(draws) || is.data.frame(draws)) {
    draws <- as.list(as.data.frame(draws, check.names = FALSE))
  }
  if (!is.list(draws) || !length(draws) || is.null(names(draws))) {
    stop("`draws` must be a named list or matrix of posterior draws.", call. = FALSE)
  }
  rows <- lapply(names(draws), function(nm) {
    z <- as.numeric(draws[[nm]]); z <- z[is.finite(z)]
    if (!length(z)) stop(sprintf("No finite draws for parameter '%s'.", nm), call. = FALSE)
    s <- .sh_posterior_summary(z, delta = delta, cred = cred,
                               difference = TRUE)
    data.frame(parameter = nm, posterior_mean = s$posterior_mean,
               posterior_median = s$posterior_median,
               posterior_sd = s$posterior_sd, lower = s$lower,
               upper = s$upper,
               interval_type = "posterior_hdi_brms", cred = cred,
               delta = delta, pd = s$pd, pd_mc_se = s$pd_mc_se,
               prob_gt_delta = s$prob_gt_delta,
               prob_gt_delta_mc_se = s$prob_gt_delta_mc_se,
               prob_rope = s$prob_rope, prob_rope_mc_se = s$prob_rope_mc_se,
               prob_lt_minus_delta = s$prob_lt_minus_delta,
               probability_type = "posterior_brms_stan",
               n_draws = length(z), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL; out
}

# Diagnostic flags from R-hat / ESS / divergences. Pure logic: thresholds
# are declared (R-hat > 1.01, bulk ESS < 400, any divergence).
.sh_bayes_diagnostics_table <- function(parameter, rhat, ess_bulk,
                                        ess_tail = NA_real_,
                                        divergences = NA_integer_) {
  n <- length(parameter)
  recycle <- function(z) rep_len(z, n)
  rhat <- recycle(as.numeric(rhat)); ess_bulk <- recycle(as.numeric(ess_bulk))
  ess_tail <- recycle(as.numeric(ess_tail))
  flag <- ifelse(is.finite(rhat) & rhat > 1.01, "rhat_above_1.01",
          ifelse(is.finite(ess_bulk) & ess_bulk < 400, "ess_bulk_below_400",
                 "ok"))
  data.frame(parameter = parameter, rhat = rhat, ess_bulk = ess_bulk,
             ess_tail = ess_tail, divergences = as.integer(divergences),
             diagnostic_flag = flag, stringsAsFactors = FALSE)
}

# Map raw brms draw names to declared parameter labels and scales. Pure
# logic, testable with fabricated draw names and no brms installed.
# Real brms beta draws are named e.g. `b_Intercept`, `b_treatmentB`,
# `phi`, `Intercept`, `lprior`, `lp__`: `phi` is already on the
# precision scale, and the bare `Intercept` is the intercept at centred
# predictors, a distinct quantity from `b_Intercept` (the intercept at
# the reference level / x = 0, which pairs with the coefficients and
# the response-scale contrast). Reporting both would duplicate the
# "Intercept" label, so when `b_Intercept` is present the bare
# `Intercept` is classified `other`/excluded, with the reason declared
# (never silently dropped); alone, it is the intercept. The same
# one-label rule covers the distributional aliases: real `phi`/`sigma`
# (already on the precision/sd scale, never exponentiated again) win
# over the log-scale `b_phi_Intercept`/`phi_Intercept` and
# `b_sigma_Intercept`/`sigma_Intercept` variants, which are
# exponentiated and labelled `phi`/`sigma` when they are the only
# variant present. Excluded aliases keep their mapped label in the map
# with `include = FALSE` and an `exclusion_reason`, so
# .sh_bayes_summarise_draws() can declare every excluded column.
# Mean-model coefficients keep their coefficient name (without the
# brms `b_` prefix) and are declared on the link scale: logit for the
# beta family, identity (response units) for gaussian.
.sh_bayes_parameter_map <- function(raw_names, family = c("beta", "gaussian")) {
  family <- match.arg(family)
  link_scale <- if (identical(family, "beta")) "logit" else "identity"
  rows <- lapply(raw_names, function(nm) {
    if (nm %in% c("b_Intercept", "Intercept")) {
      list(parameter = "Intercept", kind = "intercept",
           scale = link_scale, transform = "identity")
    } else if (nm %in% c("b_phi_Intercept", "Intercept_phi",
                         "phi_Intercept", "b_phi")) {
      list(parameter = "phi", kind = "distributional_parameter",
           scale = "phi_precision", transform = "exp")
    } else if (identical(nm, "phi")) {
      list(parameter = "phi", kind = "distributional_parameter",
           scale = "phi_precision", transform = "identity")
    } else if (nm %in% c("b_sigma_Intercept", "Intercept_sigma",
                         "sigma_Intercept", "b_sigma")) {
      list(parameter = "sigma", kind = "distributional_parameter",
           scale = "sigma_sd", transform = "exp")
    } else if (identical(nm, "sigma")) {
      list(parameter = "sigma", kind = "distributional_parameter",
           scale = "sigma_sd", transform = "identity")
    } else if (grepl("^b_phi_.+", nm)) {
      list(parameter = paste0("phi: ", sub("^b_phi_", "", nm)),
           kind = "distributional_coefficient", scale = "log_phi",
           transform = "identity")
    } else if (grepl("^b_sigma_.+", nm)) {
      list(parameter = paste0("sigma: ", sub("^b_sigma_", "", nm)),
           kind = "distributional_coefficient", scale = "log_sigma",
           transform = "identity")
    } else if (grepl("^b_.+", nm)) {
      list(parameter = sub("^b_", "", nm), kind = "coefficient",
           scale = link_scale, transform = "identity")
    } else {
      list(parameter = nm, kind = "other", scale = NA_character_,
           transform = "identity")
    }
  })
  out <- data.frame(raw_parameter = raw_names,
                    parameter = vapply(rows, `[[`, character(1), "parameter"),
                    kind = vapply(rows, `[[`, character(1), "kind"),
                    scale = vapply(rows, `[[`, character(1), "scale"),
                    transform = vapply(rows, `[[`, character(1), "transform"),
                    include = TRUE,
                    exclusion_reason = NA_character_,
                    stringsAsFactors = FALSE)
  # One label per parameter: when several raw aliases of the same
  # parameter are present, keep the canonical one (first in each
  # priority list) and declare the rest excluded instead of emitting
  # duplicated labels. Repeated copies of the *same* raw name are not
  # aliases: they stay included here and remain a genuine-duplication
  # error in .sh_bayes_summarise_draws().
  alias_groups <- list(
    Intercept = c("b_Intercept", "Intercept"),
    phi = c("phi", "b_phi_Intercept", "phi_Intercept",
            "Intercept_phi", "b_phi"),
    sigma = c("sigma", "b_sigma_Intercept", "sigma_Intercept",
              "Intercept_sigma", "b_sigma"))
  for (label in names(alias_groups)) {
    present <- alias_groups[[label]][alias_groups[[label]] %in% raw_names]
    if (length(present) < 2L) next
    kept <- present[1L]
    drop <- out$raw_parameter %in% present[-1L]
    out$include[drop] <- FALSE
    out$kind[drop] <- "other"
    out$exclusion_reason[drop] <- if (identical(label, "Intercept")) {
      paste0("bare 'Intercept' is the brms intercept at centred ",
             "predictors, distinct from 'b_Intercept' (intercept at ",
             "the reference level / x = 0); 'b_Intercept' is the ",
             "reported Intercept and the one used in the ",
             "response-scale contrast, so the bare column is ",
             "excluded to avoid a duplicated 'Intercept' label")
    } else {
      sprintf(paste0("alias of '%s' already reported from '%s'; ",
                     "excluded to avoid a duplicated '%s' label ",
                     "(kept column is on the declared scale, ",
                     "excluded log-scale aliases are not summarised ",
                     "separately)"),
              label, kept, label)
    }
  }
  out
}

# Select, label and summarise brms draws, optionally adding a
# response-scale contrast. Pure logic over a draws matrix.
#
# `delta` is the practical threshold on the coefficient (link) scale:
# logit units for beta, response units for gaussian. The optional
# response-scale contrast (beta only, exactly one non-intercept
# coefficient and no interaction) is
#   plogis(Intercept + coefficient) - plogis(Intercept)
# per draw: for a factor dummy, the population-level (random effects
# at zero) mean difference against the reference level; for a numeric
# coefficient, the mean at x = 1 minus the mean at x = 0. Its ROPE
# uses `delta_response` on the response scale. When the contrast is
# not computed, `response_contrast_status` says why; it is never
# silently absent. Intercept and distributional-parameter rows are
# not differences, so their pd/ROPE entries are NA and `delta` is NA.
# Every draw column not summarised (bare centred `Intercept` when
# `b_Intercept` is present, distributional aliases, `lprior`, `lp__`,
# random-effect sds, ...) is returned in `excluded_draws` with its
# reason, so no column is silently absent; soilhealth_bayes() copies
# that table into metadata. Genuine label duplication that alias
# resolution cannot settle (e.g. the same raw column twice) is an
# instructive error naming the raw columns involved.
.sh_bayes_summarise_draws <- function(mat, family = c("beta", "gaussian"),
                                      delta = 0, delta_response = NULL,
                                      cred = 0.95,
                                      response_contrast = TRUE) {
  family <- match.arg(family)
  if (!is.matrix(mat) || is.null(colnames(mat)) || !nrow(mat)) {
    stop("`mat` must be a draws matrix with named columns.", call. = FALSE)
  }
  if (is.null(delta_response)) delta_response <- delta
  pmap <- .sh_bayes_parameter_map(colnames(mat), family)
  keep <- pmap$include & pmap$kind %in% c("intercept", "coefficient",
                                          "distributional_parameter",
                                          "distributional_coefficient")
  if (!any(keep)) {
    stop("No fixed-effect or distributional-parameter draws were found in the brms fit.",
         call. = FALSE)
  }
  excluded <- pmap[!keep, , drop = FALSE]
  excluded_draws <- data.frame(
    raw_parameter = excluded$raw_parameter,
    parameter = excluded$parameter,
    kind = excluded$kind,
    reason = ifelse(
      is.na(excluded$exclusion_reason),
      paste0("not a fixed-effect or distributional-parameter draw ",
             "summarised by soilhealth_bayes() (e.g. lprior, lp__, ",
             "random-effect sds); retained in the brms fit object ",
             "in metadata$fits"),
      excluded$exclusion_reason),
    stringsAsFactors = FALSE)
  rownames(excluded_draws) <- NULL
  pmap <- pmap[keep, , drop = FALSE]
  if (anyDuplicated(pmap$parameter)) {
    dup <- unique(pmap$parameter[duplicated(pmap$parameter)])
    detail <- vapply(dup, function(lb) {
      sprintf("'%s' from raw column(s) %s", lb,
              paste(sprintf("'%s'", pmap$raw_parameter[pmap$parameter == lb]),
                    collapse = ", "))
    }, character(1))
    stop("Duplicated parameter labels after mapping brms draw names: ",
         paste(detail, collapse = "; "),
         ". Known brms aliases (b_Intercept/Intercept, ",
         "phi/b_phi_Intercept, sigma/b_sigma_Intercept) are resolved ",
         "automatically, so this is a genuine duplication: check for ",
         "repeated draw columns or rename/reparameterise the model ",
         "terms so each reported parameter has one draw column.",
         call. = FALSE)
  }
  draws_list <- lapply(seq_len(nrow(pmap)), function(i) {
    z <- as.numeric(mat[, pmap$raw_parameter[i]])
    if (identical(pmap$transform[i], "exp")) z <- exp(z)
    z
  })
  names(draws_list) <- pmap$parameter
  estimates <- .sh_bayes_draw_summary(draws_list, delta = delta, cred = cred)
  estimates$raw_parameter <- pmap$raw_parameter
  estimates$kind <- pmap$kind
  estimates$scale <- pmap$scale
  not_difference <- estimates$kind %in% c("intercept",
                                          "distributional_parameter")
  prob_cols <- c("pd", "pd_mc_se", "prob_gt_delta",
                 "prob_gt_delta_mc_se", "prob_rope", "prob_rope_mc_se",
                 "prob_lt_minus_delta")
  estimates[not_difference, prob_cols] <- NA_real_
  estimates$delta[not_difference] <- NA_real_
  draw_rows <- lapply(seq_len(nrow(pmap)), function(i) {
    data.frame(replicate = seq_len(nrow(mat)),
               parameter = pmap$parameter[i],
               estimate = draws_list[[i]],
               raw_parameter = pmap$raw_parameter[i],
               kind = pmap$kind[i], scale = pmap$scale[i],
               stringsAsFactors = FALSE)
  })
  status <- "computed"
  reason <- paste0(
    "plogis(Intercept + coefficient) - plogis(Intercept) per draw; ",
    "population-level (random effects at zero). For a factor dummy ",
    "this is the mean difference against the reference level; for a ",
    "numeric coefficient, the mean at x = 1 minus the mean at x = 0.")
  coef_rows <- which(pmap$kind == "coefficient")
  if (!isTRUE(response_contrast)) {
    status <- "not_computed"; reason <- "response_contrast = FALSE"
  } else if (!identical(family, "beta")) {
    status <- "not_computed"
    reason <- "gaussian identity link: coefficients are already on the response scale"
  } else if (!any(pmap$kind == "intercept")) {
    status <- "not_computed"; reason <- "no intercept in the model"
  } else if (length(coef_rows) != 1L) {
    status <- "not_computed"
    reason <- sprintf(
      "response-scale contrast needs exactly one non-intercept coefficient; found %d (declare a reference profile for a general contrast)",
      length(coef_rows))
  } else if (grepl(":", pmap$parameter[coef_rows], fixed = TRUE)) {
    status <- "not_computed"
    reason <- "interaction coefficient: no single response-scale contrast without a declared reference profile"
  }
  if (identical(status, "computed")) {
    intercept_draws <- draws_list[["Intercept"]]
    coef_name <- pmap$parameter[coef_rows]
    contrast_draws <- stats::plogis(intercept_draws +
                                      draws_list[[coef_name]]) -
      stats::plogis(intercept_draws)
    label <- sprintf("%s (response-scale contrast)", coef_name)
    crow <- .sh_bayes_draw_summary(
      stats::setNames(list(contrast_draws), label),
      delta = delta_response, cred = cred)
    crow$raw_parameter <- NA_character_
    crow$kind <- "response_contrast"
    crow$scale <- "response"
    estimates <- rbind(estimates, crow)
    draw_rows[[length(draw_rows) + 1L]] <- data.frame(
      replicate = seq_len(nrow(mat)), parameter = label,
      estimate = contrast_draws, raw_parameter = NA_character_,
      kind = "response_contrast", scale = "response",
      stringsAsFactors = FALSE)
  }
  estimates <- estimates[, c("parameter", "raw_parameter", "kind", "scale",
                             setdiff(names(estimates),
                                     c("parameter", "raw_parameter",
                                       "kind", "scale"))),
                         drop = FALSE]
  rownames(estimates) <- NULL
  draws <- do.call(rbind, draw_rows); rownames(draws) <- NULL
  list(estimates = estimates, draws = draws,
       excluded_draws = excluded_draws,
       response_contrast_status = status,
       response_contrast_reason = reason,
       delta_response = delta_response)
}

#' Bayesian regression via brms/Stan (optional Suggests tier)
#'
#' Tier 2 of the Bayesian layer. Requires the Suggests package `brms`
#' (GPL >= 2, never an Import of this MIT package); without it, an
#' instructive error is raised and the Tier 1 functions remain available.
#' The beta family is the default for scores in (0, 1); exact 0/1 values
#' are squeezed by (y (n - 1) + 0.5) / n and the count is declared in
#' metadata, never silently dropped. Priors are explicit and at least two
#' prior scales are fitted by default so prior sensitivity is reported.
#' Diagnostics (R-hat, bulk/tail ESS, divergences) are mandatory output.
#' Bayes factors are deliberately not computed by default: they are
#' prior-sensitive in a way HDI/pd/ROPE summaries are not, and require a
#' separate analyst decision.
#'
#' Scales are declared per row in `estimates$scale`, and `delta` is read
#' on that row's scale. Mean-model coefficients are on the link scale
#' (`scale = "logit"` for beta, `"identity"` for gaussian), so for beta
#' `delta` is a logit-scale threshold, not a score difference. The beta
#' precision is reported as `parameter = "phi"` on the precision scale
#' (`scale = "phi_precision"`; brms draws `b_phi_Intercept` are
#' log(phi) and are exponentiated, with the raw name kept in
#' `raw_parameter`); a gaussian `sigma` is labelled likewise. Intercept
#' and distributional-parameter rows are not differences, so their
#' pd/ROPE entries and `delta` are `NA`. When eligible (beta family,
#' exactly one non-intercept coefficient, no interaction), a
#' response-scale contrast row (`scale = "response"`) is added:
#' `plogis(Intercept + coefficient) - plogis(Intercept)` per draw,
#' population-level with random effects at zero -- for a factor dummy
#' the mean difference against the reference level, for a numeric
#' coefficient the mean at `x = 1` minus the mean at `x = 0`. Its ROPE
#' uses `delta_response`. When the contrast is not computed,
#' `metadata$response_contrast` states why.
#'
#' @param formula Model formula, e.g. `score ~ treatment + (1 | block)`.
#' @param data Data frame containing the model variables.
#' @param family `beta` for scores in (0, 1) or `gaussian`.
#' @param prior_scale Standard deviations of the Normal(0, scale) prior on
#'   fixed effects; each value is fitted and reported.
#' @param delta Practical threshold for pd/ROPE summaries of coefficients,
#'   on the coefficient (link) scale: logit units for `family = "beta"`,
#'   response units for `family = "gaussian"`.
#' @param cred Credible mass of HDIs.
#' @param seed Stan seed.
#' @param chains,iter,warmup,cores Passed to [brms::brm()].
#' @param delta_response Practical threshold for the response-scale
#'   contrast ROPE, in response (score) units. `NULL` (default) reuses
#'   the numeric value of `delta`, declared as such in metadata; supply
#'   it explicitly when the logit-scale and response-scale thresholds
#'   should differ.
#' @param response_contrast Add the response-scale contrast row when
#'   eligible (see Details). Default `TRUE`.
#' @param ... Additional arguments passed to [brms::brm()].
#' @return A `SoilHealthUncertainty` object: posterior summaries per
#'   prior scale in `estimates` (with `parameter`, `raw_parameter`,
#'   `kind` and `scale` declaring what each row is and on which scale
#'   its `delta` is read), draws in `draws` on the same declared
#'   scales, and priors, diagnostics, scale declarations,
#'   response-contrast status, squeezed-value count and fit objects in
#'   metadata.
#' @export
soilhealth_bayes <- function(formula, data, family = c("beta", "gaussian"),
                             prior_scale = c(1, 2.5), delta = 0,
                             cred = 0.95, seed = 1L, chains = 4L,
                             iter = 2000L, warmup = 1000L, cores = 1L,
                             delta_response = NULL,
                             response_contrast = TRUE, ...) {
  family <- match.arg(family); cred <- .sh_check_cred(cred)
  delta <- .sh_check_delta(delta)
  delta_response_source <- if (is.null(delta_response)) {
    "delta (default: same numeric value, read on the response scale)"
  } else {
    "declared"
  }
  if (!is.null(delta_response)) {
    if (!is.numeric(delta_response) || length(delta_response) != 1L ||
        is.na(delta_response) || !is.finite(delta_response) ||
        delta_response < 0) {
      stop("`delta_response` must be NULL or one finite non-negative number (the practical-difference threshold on the response scale).",
           call. = FALSE)
    }
    delta_response <- as.numeric(delta_response)
  }
  if (!is.logical(response_contrast) || length(response_contrast) != 1L ||
      is.na(response_contrast)) {
    stop("`response_contrast` must be TRUE or FALSE.", call. = FALSE)
  }
  if (!requireNamespace("brms", quietly = TRUE)) {
    stop(paste0(
      "soilhealth_bayes() needs the optional Suggests package 'brms' ",
      "(with Stan), which is not installed. Install it with ",
      "install.packages(\"brms\") to use the Tier 2 Bayesian model, or ",
      "use the Tier 1 functions soilhealth_bayes_bootstrap(), ",
      "soilhealth_bayes_weights() and soilhealth_uncertainty_sources(), ",
      "which need no extra dependency."), call. = FALSE)
  }
  if (!inherits(formula, "formula")) stop("`formula` must be a formula.", call. = FALSE)
  if (!is.data.frame(data) || !nrow(data)) stop("`data` must be a non-empty data frame.", call. = FALSE)
  if (!is.numeric(prior_scale) || !length(prior_scale) ||
      any(!is.finite(prior_scale)) || any(prior_scale <= 0)) {
    stop("`prior_scale` must contain positive finite values.", call. = FALSE)
  }
  prior_scale <- unique(as.numeric(prior_scale))
  response <- all.vars(formula)[1L]
  if (!response %in% names(data) || !is.numeric(data[[response]])) {
    stop("The formula response must be a numeric column of `data`.", call. = FALSE)
  }
  y <- data[[response]]
  if (any(is.infinite(y))) stop("The response cannot be infinite.", call. = FALSE)
  squeezed <- 0L
  if (identical(family, "beta")) {
    if (any(y < 0 | y > 1, na.rm = TRUE)) {
      stop("The beta family needs scores in [0, 1]; transform the response or use family = \"gaussian\".",
           call. = FALSE)
    }
    n_obs <- sum(is.finite(y))
    squeezed <- sum(y %in% c(0, 1), na.rm = TRUE)
    if (squeezed > 0L) {
      data[[response]] <- (y * (n_obs - 1) + 0.5) / n_obs
    }
  }
  fam <- if (identical(family, "beta")) brms::Beta() else stats::gaussian()
  fits <- list(); est_rows <- list(); draw_rows <- list(); diag_rows <- list()
  excluded_rows <- list()
  for (sc in prior_scale) {
    prior <- c(brms::set_prior(sprintf("normal(0, %g)", sc), class = "b"),
               brms::set_prior("normal(0, 2.5)", class = "Intercept"))
    fit <- brms::brm(formula, data = data, family = fam, prior = prior,
                     seed = as.integer(seed), chains = chains, iter = iter,
                     warmup = warmup, cores = cores, refresh = 0, ...)
    fits[[as.character(sc)]] <- fit
    mat <- as.matrix(fit)
    summarised <- .sh_bayes_summarise_draws(
      mat, family = family, delta = delta,
      delta_response = delta_response, cred = cred,
      response_contrast = response_contrast)
    summ <- summarised$estimates
    summ$prior_scale <- sc
    est_rows[[length(est_rows) + 1L]] <- summ
    dr <- summarised$draws
    dr$prior_scale <- sc
    dr <- dr[, c("replicate", "parameter", "prior_scale", "estimate",
                 "raw_parameter", "kind", "scale"), drop = FALSE]
    draw_rows[[length(draw_rows) + 1L]] <- dr
    contrast_status <- summarised$response_contrast_status
    contrast_reason <- summarised$response_contrast_reason
    excl <- summarised$excluded_draws
    excl$prior_scale <- rep(sc, nrow(excl))
    excluded_rows[[length(excluded_rows) + 1L]] <- excl
    sm <- summary(fit)
    fixed <- sm$fixed
    divergences <- tryCatch({
      np <- brms::nuts_params(fit)
      as.integer(sum(np$Value[np$Parameter == "divergent__"]))
    }, error = function(e) NA_integer_)
    if (!is.null(fixed) && nrow(fixed)) {
      dg <- .sh_bayes_diagnostics_table(
        parameter = rownames(fixed),
        rhat = if ("Rhat" %in% names(fixed)) fixed$Rhat else NA_real_,
        ess_bulk = if ("Bulk_ESS" %in% names(fixed)) fixed$Bulk_ESS else NA_real_,
        ess_tail = if ("Tail_ESS" %in% names(fixed)) fixed$Tail_ESS else NA_real_,
        divergences = divergences)
    } else {
      dg <- .sh_bayes_diagnostics_table(
        summ$parameter[summ$kind %in% c("intercept", "coefficient")],
        NA_real_, NA_real_, divergences = divergences)
    }
    dg$prior_scale <- sc
    diag_rows[[length(diag_rows) + 1L]] <- dg
    if (is.finite(divergences) && divergences > 0L) {
      warning(sprintf("brms fit at prior_scale = %g had %d divergent transition(s); inspect the model before interpreting posterior summaries.",
                      sc, divergences), call. = FALSE)
    }
  }
  estimates <- do.call(rbind, est_rows); rownames(estimates) <- NULL
  draws <- do.call(rbind, draw_rows); rownames(draws) <- NULL
  diagnostics <- do.call(rbind, diag_rows); rownames(diagnostics) <- NULL
  excluded_draws <- do.call(rbind, excluded_rows)
  rownames(excluded_draws) <- NULL
  SoilHealthUncertainty(
    estimates = estimates, draws = draws,
    method = paste0("brms_", family), source = "bayesian_model",
    metadata = utils::modifyList(
      .sh_default_metadata("bayesian_model"),
      list(family = family, formula = paste(deparse(formula), collapse = " "),
           prior_scale = prior_scale,
           priors = .sh_bayes_prior_table(prior_scale, family),
           diagnostics = diagnostics,
           squeezed_boundary_values = squeezed,
           squeeze_rule = if (squeezed > 0L) "(y*(n-1)+0.5)/n" else NA_character_,
           bayes_factor = "not_computed_by_default",
           probability_type = "posterior_brms_stan",
           cred = cred, delta = delta, seed = as.integer(seed),
           coefficient_scale = if (identical(family, "beta")) {
             "logit"
           } else {
             "identity"
           },
           delta_scale = if (identical(family, "beta")) {
             "logit (coefficient scale; not a score difference)"
           } else {
             "identity (response units)"
           },
           delta_response = if (is.null(delta_response)) {
             delta
           } else {
             delta_response
           },
           delta_response_source = delta_response_source,
           response_contrast = list(status = contrast_status,
                                    definition_or_reason = contrast_reason),
           parameter_scales = paste0(
             "estimates$scale declares each row: coefficients on the ",
             "link scale, phi on the precision scale (raw 'phi' draws ",
             "are already precision and are not exponentiated; ",
             "log-scale b_phi_Intercept/phi_Intercept aliases are ",
             "exponentiated when they are the only phi variant), ",
             "sigma on the sd scale (raw 'sigma' likewise, ",
             "b_sigma_Intercept exponentiated when alone), and the ",
             "response-scale contrast in response units. The ",
             "reported Intercept is 'b_Intercept' (reference level); ",
             "the bare centred-predictor 'Intercept' column, other ",
             "aliases and non-parameter columns (lprior, lp__, ...) ",
             "are declared in metadata$excluded_draws with reasons. ",
             "raw_parameter keeps the brms draw name."),
           excluded_draws = excluded_draws,
           fits = fits)))
}
