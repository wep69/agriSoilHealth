# Phase 4: regressions from the PC validation of 1.2.0.9002
# (fase3/validacao_pc.md): phi labelling and declared scales in
# soilhealth_bayes(), and variogram starting values / non-convergence
# reporting in soilhealth_spatial_model(). Pure logic is tested with
# fabricated draws and a mocked gstat warning, so these run without
# brms/gstat installed; integration blocks skip when they are absent.

fase4_beta_draws <- function(n = 4000) {
  set.seed(7)
  cbind(b_Intercept = rnorm(n, 0.4, 0.2),
        b_treatmentB = rnorm(n, -0.45, 0.25),
        b_phi_Intercept = rnorm(n, log(8), 0.15))
}

# Real brms beta draw names (PC revalidation): `phi` is already on the
# precision scale and the bare `Intercept` (centred predictors, mean
# 0.1558 in the real fit) coexists with `b_Intercept` (reference level,
# mean 0.3711). The fabricated fixture above has neither column.
fase4_real_brms_draws <- function(n = 4000) {
  set.seed(11)
  cbind(b_Intercept = rnorm(n, 0.3711, 0.2),
        b_treatmentB = rnorm(n, -0.43, 0.25),
        phi = exp(rnorm(n, log(8), 0.15)),
        Intercept = rnorm(n, 0.1558, 0.18),
        lprior = rnorm(n, -2, 0.1),
        lp__ = rnorm(n, -30, 1))
}

test_that("phi is labelled phi on the precision scale, never Intercept", {
  mat <- fase4_beta_draws()
  out <- agriSoilHealth:::.sh_bayes_summarise_draws(
    mat, family = "beta", delta = 0.05, delta_response = 0.02)
  est <- out$estimates
  expect_equal(est$parameter,
               c("Intercept", "treatmentB", "phi",
                 "treatmentB (response-scale contrast)"))
  expect_equal(est$raw_parameter[1:3],
               c("b_Intercept", "b_treatmentB", "b_phi_Intercept"))
  expect_equal(est$kind,
               c("intercept", "coefficient", "distributional_parameter",
                 "response_contrast"))
  # Scales are declared per row; delta is read on that row's scale.
  expect_equal(est$scale,
               c("logit", "logit", "phi_precision", "response"))
  expect_equal(est$delta, c(NA_real_, 0.05, NA_real_, 0.02))
  # phi draws are exponentiated from log(phi): mean near 8, not log(8).
  phi <- est[est$parameter == "phi", ]
  expect_equal(phi$posterior_mean, mean(exp(mat[, "b_phi_Intercept"])))
  expect_gt(phi$posterior_mean, 5)
  # Intercept and phi are not differences: no pd/ROPE reading.
  expect_true(all(is.na(est$pd[est$kind %in%
                                 c("intercept",
                                   "distributional_parameter")])))
  expect_true(all(is.na(est$prob_rope[est$kind %in%
                                        c("intercept",
                                          "distributional_parameter")])))
  # Retained draws carry the same labels/scales and transformed phi.
  dr <- out$draws
  expect_setequal(unique(dr$parameter), est$parameter)
  expect_equal(dr$estimate[dr$parameter == "phi"],
               exp(mat[, "b_phi_Intercept"]))
  expect_equal(unique(dr$scale[dr$parameter == "treatmentB"]), "logit")
})

test_that("response-scale contrast is the plogis difference of draws", {
  mat <- fase4_beta_draws()
  out <- agriSoilHealth:::.sh_bayes_summarise_draws(
    mat, family = "beta", delta = 0.05, delta_response = 0.02)
  est <- out$estimates
  crow <- est[est$kind == "response_contrast", ]
  expected <- plogis(mat[, "b_Intercept"] + mat[, "b_treatmentB"]) -
    plogis(mat[, "b_Intercept"])
  expect_equal(crow$posterior_mean, mean(expected))
  expect_equal(out$draws$estimate[out$draws$kind == "response_contrast"],
               unname(expected))
  expect_equal(crow$delta, 0.02)
  expect_true(is.finite(crow$pd) && crow$pd > 0.9)
  expect_equal(crow$prob_gt_delta + crow$prob_rope +
                 crow$prob_lt_minus_delta, 1, tolerance = 1e-9)
  expect_true(crow$lower < crow$posterior_mean &&
                crow$posterior_mean < crow$upper)
  expect_equal(out$response_contrast_status, "computed")
  # Default delta_response reuses the numeric delta, declared.
  out_default <- agriSoilHealth:::.sh_bayes_summarise_draws(
    mat, family = "beta", delta = 0.05)
  expect_equal(out_default$delta_response, 0.05)
  expect_equal(out_default$estimates$delta[
    out_default$estimates$kind == "response_contrast"], 0.05)
})

test_that("real brms names: bare Intercept excluded, phi not re-exponentiated", {
  mat <- fase4_real_brms_draws()
  # Regression: this used to error with "Duplicated parameter labels
  # after mapping brms draw names: Intercept".
  out <- agriSoilHealth:::.sh_bayes_summarise_draws(
    mat, family = "beta", delta = 0.05, delta_response = 0.02)
  est <- out$estimates
  expect_equal(est$parameter,
               c("Intercept", "treatmentB", "phi",
                 "treatmentB (response-scale contrast)"))
  expect_equal(sum(est$parameter == "Intercept"), 1L)
  expect_equal(est$raw_parameter[1:3],
               c("b_Intercept", "b_treatmentB", "phi"))
  # The single Intercept is b_Intercept, not the bare centred column.
  expect_equal(est$posterior_mean[est$parameter == "Intercept"],
               mean(mat[, "b_Intercept"]))
  expect_false(isTRUE(all.equal(
    est$posterior_mean[est$parameter == "Intercept"],
    mean(mat[, "Intercept"]))))
  expect_equal(out$draws$estimate[out$draws$parameter == "Intercept"],
               unname(mat[, "b_Intercept"]))
  # phi: labelled phi on the precision scale, identity transform.
  phi <- est[est$parameter == "phi", ]
  expect_equal(phi$scale, "phi_precision")
  expect_equal(phi$posterior_mean, mean(mat[, "phi"]))
  expect_false(isTRUE(all.equal(phi$posterior_mean,
                                mean(exp(mat[, "phi"])))))
  expect_equal(out$draws$estimate[out$draws$parameter == "phi"],
               unname(mat[, "phi"]))
  # Response-scale contrast uses b_Intercept, never the bare column.
  crow <- est[est$kind == "response_contrast", ]
  expected <- plogis(mat[, "b_Intercept"] + mat[, "b_treatmentB"]) -
    plogis(mat[, "b_Intercept"])
  bare <- plogis(mat[, "Intercept"] + mat[, "b_treatmentB"]) -
    plogis(mat[, "Intercept"])
  expect_equal(crow$posterior_mean, mean(expected))
  expect_false(isTRUE(all.equal(crow$posterior_mean, mean(bare))))
  expect_equal(out$response_contrast_status, "computed")
  # Exclusion is declared, not silent: bare Intercept, lprior, lp__.
  excl <- out$excluded_draws
  expect_setequal(excl$raw_parameter, c("Intercept", "lprior", "lp__"))
  expect_true(all(nzchar(excl$reason)))
  expect_match(excl$reason[excl$raw_parameter == "Intercept"],
               "b_Intercept")
  expect_match(excl$reason[excl$raw_parameter == "Intercept"],
               "centred")
  expect_false("Intercept" %in% est$raw_parameter)
  expect_false("Intercept" %in% out$draws$raw_parameter)
  # The map itself classifies the bare column as other/excluded only
  # when b_Intercept is present; alone it is the intercept.
  pmap <- agriSoilHealth:::.sh_bayes_parameter_map(colnames(mat), "beta")
  bare_row <- pmap[pmap$raw_parameter == "Intercept", ]
  expect_equal(bare_row$kind, "other")
  expect_false(bare_row$include)
  expect_true(nzchar(bare_row$exclusion_reason))
  expect_true(pmap$include[pmap$raw_parameter == "b_Intercept"])
  solo <- agriSoilHealth:::.sh_bayes_parameter_map(
    c("Intercept", "b_treatmentB", "phi"), "beta")
  expect_equal(solo$kind[solo$raw_parameter == "Intercept"], "intercept")
  expect_true(solo$include[solo$raw_parameter == "Intercept"])
})

test_that("distributional aliases never duplicate phi/sigma labels", {
  mat <- fase4_real_brms_draws()
  n <- nrow(mat)
  set.seed(3)
  # phi (identity) wins over log-scale aliases; both are declared.
  both <- cbind(mat, b_phi_Intercept = rnorm(n, log(8), 0.15),
                phi_Intercept = rnorm(n, log(7), 0.15))
  out <- agriSoilHealth:::.sh_bayes_summarise_draws(both, family = "beta")
  expect_equal(sum(out$estimates$parameter == "phi"), 1L)
  expect_equal(out$estimates$raw_parameter[
    out$estimates$parameter == "phi"], "phi")
  expect_equal(out$estimates$posterior_mean[
    out$estimates$parameter == "phi"], mean(mat[, "phi"]))
  expect_true(all(c("b_phi_Intercept", "phi_Intercept") %in%
                    out$excluded_draws$raw_parameter))
  expect_true(all(nzchar(out$excluded_draws$reason[
    out$excluded_draws$raw_parameter %in%
      c("b_phi_Intercept", "phi_Intercept")])))
  # Log-scale variants alone are exponentiated onto the declared scale.
  phi_int <- agriSoilHealth:::.sh_bayes_summarise_draws(
    cbind(b_Intercept = mat[, "b_Intercept"],
          b_treatmentB = mat[, "b_treatmentB"],
          phi_Intercept = log(mat[, "phi"])), family = "beta")
  expect_equal(phi_int$estimates$parameter[
    phi_int$estimates$kind == "distributional_parameter"], "phi")
  expect_equal(phi_int$estimates$scale[
    phi_int$estimates$parameter == "phi"], "phi_precision")
  expect_equal(phi_int$estimates$posterior_mean[
    phi_int$estimates$parameter == "phi"], mean(mat[, "phi"]))
  # Gaussian real names: sigma identity wins over b_sigma_Intercept,
  # bare Intercept excluded in favour of b_Intercept.
  set.seed(5)
  gmat <- cbind(b_Intercept = rnorm(n, 1, 0.1),
                b_treatmentB = rnorm(n, -0.2, 0.05),
                sigma = abs(rnorm(n, 0.3, 0.02)),
                b_sigma_Intercept = rnorm(n, log(0.3), 0.05),
                Intercept = rnorm(n, 0.9, 0.1),
                lprior = rnorm(n), lp__ = rnorm(n))
  gout <- agriSoilHealth:::.sh_bayes_summarise_draws(
    gmat, family = "gaussian", delta = 0.05)
  expect_equal(gout$estimates$parameter,
               c("Intercept", "treatmentB", "sigma"))
  expect_equal(gout$estimates$raw_parameter,
               c("b_Intercept", "b_treatmentB", "sigma"))
  expect_equal(gout$estimates$posterior_mean[
    gout$estimates$parameter == "sigma"], mean(gmat[, "sigma"]))
  expect_setequal(gout$excluded_draws$raw_parameter,
                  c("b_sigma_Intercept", "Intercept", "lprior", "lp__"))
  # b_sigma_Intercept alone: exponentiated onto the sd scale.
  bsig <- agriSoilHealth:::.sh_bayes_summarise_draws(
    cbind(b_Intercept = gmat[, "b_Intercept"],
          b_treatmentB = gmat[, "b_treatmentB"],
          b_sigma_Intercept = log(gmat[, "sigma"])),
    family = "gaussian")
  expect_equal(bsig$estimates$posterior_mean[
    bsig$estimates$parameter == "sigma"], mean(gmat[, "sigma"]))
  expect_equal(bsig$estimates$scale[
    bsig$estimates$parameter == "sigma"], "sigma_sd")
  # Genuine duplication (same raw column twice) stays an instructive
  # error naming the raw columns, not a silent alias resolution.
  dup <- cbind(mat[, c("b_Intercept", "b_treatmentB", "phi")],
               b_Intercept = mat[, "b_Intercept"])
  expect_error(agriSoilHealth:::.sh_bayes_summarise_draws(
    dup, family = "beta"), "Duplicated parameter labels")
  expect_error(agriSoilHealth:::.sh_bayes_summarise_draws(
    dup, family = "beta"), "b_Intercept")
})

test_that("response contrast absence is declared, never silent", {
  mat <- fase4_beta_draws()
  off <- agriSoilHealth:::.sh_bayes_summarise_draws(
    mat, family = "beta", response_contrast = FALSE)
  expect_equal(off$response_contrast_status, "not_computed")
  expect_false(any(off$estimates$kind == "response_contrast"))
  multi <- agriSoilHealth:::.sh_bayes_summarise_draws(
    cbind(mat, b_block = rnorm(nrow(mat))), family = "beta")
  expect_equal(multi$response_contrast_status, "not_computed")
  expect_match(multi$response_contrast_reason, "exactly one")
  inter <- agriSoilHealth:::.sh_bayes_summarise_draws(
    cbind(b_Intercept = mat[, 1], "b_treatmentB:dose" = mat[, 2]),
    family = "beta")
  expect_equal(inter$response_contrast_status, "not_computed")
  expect_match(inter$response_contrast_reason, "interaction")
  # Gaussian: identity scale declared, sigma labelled, no contrast row.
  set.seed(1)
  gmat <- cbind(b_Intercept = rnorm(1000, 1, 0.1),
                b_treatmentB = rnorm(1000, -0.2, 0.05),
                sigma = abs(rnorm(1000, 0.3, 0.02)))
  gout <- agriSoilHealth:::.sh_bayes_summarise_draws(
    gmat, family = "gaussian", delta = 0.05)
  expect_equal(gout$estimates$parameter,
               c("Intercept", "treatmentB", "sigma"))
  expect_equal(gout$estimates$scale,
               c("identity", "identity", "sigma_sd"))
  expect_equal(gout$response_contrast_status, "not_computed")
  expect_match(gout$response_contrast_reason, "identity")
  # Random-effect draws are not silently relabelled as coefficients.
  rmat <- cbind(mat, sd_block__Intercept = abs(rnorm(nrow(mat))))
  rout <- agriSoilHealth:::.sh_bayes_summarise_draws(rmat, family = "beta")
  expect_false(any(grepl("sd_block", rout$estimates$parameter)))
  expect_true("sd_block__Intercept" %in% rout$excluded_draws$raw_parameter)
})

test_that("soilhealth_bayes validates new arguments before needing brms", {
  d <- data.frame(score = c(0.4, 0.6), trt = c("A", "B"))
  expect_error(soilhealth_bayes(score ~ trt, d, delta_response = -0.01),
               "delta_response")
  expect_error(soilhealth_bayes(score ~ trt, d, delta_response = NA_real_),
               "delta_response")
  expect_error(soilhealth_bayes(score ~ trt, d, response_contrast = NA),
               "response_contrast")
  expect_error(soilhealth_bayes(score ~ trt, d,
                                response_contrast = c(TRUE, FALSE)),
               "response_contrast")
})

test_that("brms integration: phi row, logit scale, response contrast", {
  skip_if_not_installed("brms")
  set.seed(1)
  d <- data.frame(score = c(rbeta(12, 5, 3), rbeta(12, 3, 5)),
                  trt = rep(c("A", "B"), each = 12))
  fit <- soilhealth_bayes(score ~ trt, d, prior_scale = 1,
                          delta = 0.05, delta_response = 0.02,
                          chains = 2, iter = 1000, warmup = 500, seed = 1)
  est <- fit@estimates
  expect_true("phi" %in% est$parameter)
  # Real brms names: phi is raw `phi` (precision, not exponentiated),
  # the reported Intercept is `b_Intercept`, and the bare centred
  # `Intercept` column is declared excluded in metadata.
  expect_equal(est$raw_parameter[est$parameter == "phi"], "phi")
  expect_equal(est$raw_parameter[est$parameter == "Intercept"],
               "b_Intercept")
  expect_true("Intercept" %in% fit@metadata$excluded_draws$raw_parameter)
  expect_true(all(nzchar(fit@metadata$excluded_draws$reason)))
  expect_equal(sum(est$parameter == "Intercept"), 1L)
  expect_equal(est$scale[est$parameter == "trtB"], "logit")
  expect_equal(est$delta[est$parameter == "trtB"], 0.05)
  crow <- est[est$kind == "response_contrast", ]
  expect_equal(nrow(crow), 1L)
  expect_equal(crow$scale, "response")
  expect_equal(crow$delta, 0.02)
  expect_equal(fit@metadata$coefficient_scale, "logit")
  expect_equal(fit@metadata$delta_response, 0.02)
  expect_equal(fit@metadata$delta_response_source, "declared")
  expect_equal(fit@metadata$response_contrast$status, "computed")
})

test_that("variogram starting values come from the empirical variogram", {
  vg <- data.frame(np = c(100, 90, 80, 70),
                   dist = c(20, 40, 60, 80),
                   gamma = c(0.001, 0.004, 0.007, 0.008))
  start <- agriSoilHealth:::.sh_variogram_initial(vg)
  expect_equal(start$sill, 0.008)
  expect_equal(start$nugget, 0.001)
  expect_equal(start$psill, 0.007)
  # Half-sill target 0.001 + 0.0035 = 0.0045 first reached at 60.
  expect_equal(start$range, 60)
  expect_true(all(start$initial_parameters$source != "user"))
  # User values are always respected, missing ones still filled.
  user <- agriSoilHealth:::.sh_variogram_initial(vg, nugget = 0,
                                                 range = 33)
  expect_equal(user$nugget, 0)
  expect_equal(user$range, 33)
  expect_equal(user$psill, 0.008)
  expect_equal(user$initial_parameters$source,
               c("user", "empirical_sill_minus_nugget", "user"))
  # Decreasing empirical variogram: nugget capped at half the sill so
  # a positive psill remains.
  dec <- agriSoilHealth:::.sh_variogram_initial(
    data.frame(dist = c(10, 20, 30), gamma = c(0.010, 0.006, 0.004)))
  expect_equal(dec$nugget, 0.005)
  expect_gt(dec$psill, 0)
  expect_gt(dec$range, 0)
  expect_error(agriSoilHealth:::.sh_variogram_initial(
    data.frame(dist = numeric(), gamma = numeric())), "no finite")
})

test_that("gstat non-convergence is captured with a status, not hidden", {
  captured <- agriSoilHealth:::.sh_capture_variogram_fit(function() {
    warning("No convergence after 200 iterations: try different initial values")
    "fitted"
  })
  expect_equal(captured$value, "fitted")
  expect_false(captured$converged)
  expect_equal(captured$status, "no_convergence")
  expect_match(captured$warnings, "No convergence after 200 iterations")
  ok <- agriSoilHealth:::.sh_capture_variogram_fit(function() "fitted")
  expect_true(ok$converged)
  expect_equal(ok$status, "converged")
  expect_length(ok$warnings, 0L)
  # Other warnings propagate untouched and do not fake non-convergence.
  expect_warning(
    other <- agriSoilHealth:::.sh_capture_variogram_fit(function() {
      warning("some other gstat warning")
      "fitted"
    }),
    "some other gstat warning")
  expect_true(other$converged)
  expect_match(other$warnings, "some other gstat warning")
})

test_that("spatial model records fit status and starting values", {
  skip_if_not_installed("sf")
  skip_if_not_installed("gstat")
  x <- make_spatial_object()
  v <- soilhealth_variogram(x)
  warns <- character()
  m <- withCallingHandlers(
    soilhealth_spatial_model(v, model = "Exp"),
    warning = function(w) {
      warns <<- c(warns, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
  expect_true(m@metadata$variogram_fit_status %in%
                c("converged", "no_convergence"))
  expect_true("fit_converged" %in% m@diagnostics$metric)
  expect_equal(
    m@diagnostics$value[m@diagnostics$metric == "fit_converged"],
    as.numeric(identical(m@metadata$variogram_fit_status, "converged")))
  expect_true(all(c("nugget", "psill", "range") %in%
                    m@metadata$initial_parameters$parameter))
  expect_true(all(is.finite(m@metadata$initial_parameters$value)))
  if (identical(m@metadata$variogram_fit_status, "no_convergence")) {
    # The bare gstat message is replaced by a package warning with
    # context; the original is retained in metadata.
    expect_true(any(grepl("Variogram model fitting did not converge",
                          warns)))
    expect_true(any(grepl("No convergence after [0-9]+ iterations",
                          m@metadata$variogram_fit_warnings)))
  }
})
