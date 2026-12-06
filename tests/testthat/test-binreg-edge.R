# test-binreg-edge.R
#
# Test 4 (LOGIT_SPEC.md, Section 5), the edge cases: every case (a) to (n) of
# validation/reference/stata_binary_edge_behavior.dta, and the negative
# controls of the separation_combination check. For each case: the result or
# the rejection code, the notes and their counts, the omitted terms, and the
# rows dropped; where the module departs from Stata (LOGIT_SPEC.md,
# "Conventions and exceptions"), the departure. (The Notice texts are the
# jamovi layer's, tested in L4.)

e <- binreg_edge_data()

# Compare a fit with an edge case for the given canonical terms
expect_edge_fit <- function(fit, ref, terms, label, fac = "f1", scalars = c("N", "ll", "ll_0", "chi2", "df_m", "p", "r2_p")) {
  for (q in c("b", "se", "z", "pvalue", "ll", "ul")) {
    expect_parity(est_vec(fit$coefs, q, e, fac)[terms], ref_vec(ref, "coef", q, drop_base = FALSE, terms = terms)[terms],
                  paste(label, q), p_rule = (q == "pvalue"))
  }
  for (q in scalars) {
    r <- ref$value[ref$block == "fit" & ref$quantity == q]
    expect_parity(setNames(est_fit(fit)[[q]], q), setNames(as.numeric(r), q), paste(label, q), p_rule = (q == "p"))
  }
}
stata_rc <- function(case, model, se = NULL) {
  r <- read_binreg_edge(case, model)
  r <- r[r$quantity == "rc", ]
  if (!is.null(se)) r <- r[r$se_type == se, ]
  as.numeric(r$value)
}
codes <- function(fit) vapply(fit$notes, function(x) x$code, character(1))
note_of <- function(fit, code) fit$notes[[match(code, codes(fit))]]

for (model in c("logit", "probit")) {
  test_that(paste("(a) and (g), ", model, ": a level predicting the event or its absence is dropped with its rows"), {
    for (cs in c("a", "g")) {
      fac <- if (cs == "a") "fa" else "fg"
      lab <- if (cs == "a") "Events only" else "Non-events only"
      ref <- read_binreg_edge(cs, model)
      fit <- binreg_fit(e, "ybin", c("x1", "x2"), fac, link = model)
      expect_edge_fit(fit, ref, c("x1", "x2", paste0(c(2, 3), ".", fac), "_cons"), paste(cs, model), fac)
      key <- raidermetrics:::term_key_fac(fac, lab)
      expect_identical(fit$coefs$omit_reason[fit$coefs$key == key], "perfect")
      expect_identical(fit$pred_margins$omit_reason[fit$pred_margins$key == key], "perfect")
      expect_true(paste0("4o.", fac) %in% ref$term)
      n_level <- sum(e[[fac]] == lab)
      expect_identical(codes(fit), "level_predicts_perfectly")
      expect_identical(note_of(fit, "level_predicts_perfectly")$data,
                       list(factor = fac, level = lab, outcome = if (cs == "a") 1 else 0, n = n_level))
      expect_identical(fit$fit$n_perfect, n_level)
      expect_identical(fit$fit$n, 2000L - n_level)
    }
  })

  test_that(paste("(b) to (f), ", model, ": the rejections"), {
    set.seed(20261027)
    eb <- e
    eb$xsep <- eb$ybin + 0.5 * stats::runif(nrow(eb))
    eb$xquasi <- ifelse(eb$x1 > 1, 1, ifelse(eb$ybin == 1, 1 + stats::runif(nrow(eb)), stats::runif(nrow(eb))))
    err <- expect_reject(binreg_fit(eb, "ybin", c("x1", "xsep"), link = model), "separation_complete")
    expect_identical(err$data$variable, "xsep")
    expect_identical(stata_rc("b", model), 2000)
    err <- expect_reject(binreg_fit(eb, "ybin", c("x1", "x2", "xquasi"), link = model), "separation_quasi")
    expect_identical(err$data[c("variable", "value")], list(variable = "xquasi", value = 1))
    # Stata instead fits the boundary rows (a departure, LOGIT_SPEC.md)
    expect_identical(stata_rc("c", model), 0)
    expect_reject(binreg_fit(e, "yconst", c("x1", "x2"), link = model), "dep_constant")
    expect_identical(stata_rc("d", model), 2000)
    expect_reject(binreg_fit(e, "y012", c("x1", "x2"), "f1", link = model), "dep_not_binary")
    expect_identical(stata_rc("e", model), 0)
    expect_reject(binreg_fit(e, "y12", c("x1", "x2"), "f1", link = model), "dep_not_binary")
    expect_identical(stata_rc("f", model), 2000)
  })

  test_that(paste("(h1) and (h2), ", model, ": a reference level that predicts perfectly; the next level becomes the reference"), {
    for (cs in c("h1", "h2")) {
      fac <- if (cs == "h1") "fh1" else "fh2"
      lab <- if (cs == "h1") "Events only" else "Non-events only"
      ref <- read_binreg_edge(cs, model)
      fit <- binreg_fit(e, "ybin", c("x1", "x2"), fac, link = model)
      # Stata keeps the empty level as the base and omits the last level, so
      # its factor coefficients are against High income (code 3). Convert
      # them to the module's reference, Low income (code 1): Middle = S2 - S1,
      # High = -S1, intercept = cons + S1
      sterms <- c("x1", "x2", paste0(c(1, 2), ".", fac), "_cons")
      expect_true(paste0("3o.", fac) %in% ref$term)
      A <- rbind(c(1, 0, 0, 0, 0), c(0, 1, 0, 0, 0), c(0, 0, -1, 1, 0), c(0, 0, -1, 0, 0), c(0, 0, 1, 0, 1))
      bS <- ref_vec(ref, "coef", "b", drop_base = FALSE, terms = sterms)[sterms]
      VS <- matrix(ref_vec(ref, "coef", "V", drop_base = FALSE)[paste(rep(sterms, times = 5), rep(sterms, each = 5), sep = "|")], 5, 5)
      mterms <- c("x1", "x2", paste0(c(2, 3), ".", fac), "_cons")
      expect_parity(est_vec(fit$coefs, "b", e, fac)[mterms], setNames(drop(A %*% bS), mterms), paste(cs, model, "b"))
      expect_parity(est_vec(fit$coefs, "se", e, fac)[mterms], setNames(sqrt(diag(A %*% VS %*% t(A))), mterms), paste(cs, model, "se"))
      for (q in c("N", "ll", "ll_0", "chi2", "df_m", "r2_p")) {
        r <- ref$value[ref$block == "fit" & ref$quantity == q]
        expect_parity(setNames(est_fit(fit)[[q]], q), setNames(as.numeric(r), q), paste(cs, model, q))
      }
      expect_identical(codes(fit), c("level_predicts_perfectly", "reference_changed"))
      expect_identical(note_of(fit, "level_predicts_perfectly")$data$level, lab)
      expect_identical(note_of(fit, "reference_changed")$data, list(factor = fac, level = "Low income"))
      expect_identical(fit$fit$reference_levels[[fac]], "Low income")
      expect_identical(fit$pred_margins$omit_reason[fit$pred_margins$key == raidermetrics:::term_key_fac(fac, lab)], "perfect")
    }
  })

  test_that(paste("(i1) and (i2), ", model, ": separation by a combination of covariates is rejected"), {
    err <- expect_reject(binreg_fit(e, "ycomb", c("x1", "x2"), "f1", link = model), "separation_combination")
    expect_gt(err$data$n, 0)
    err <- expect_reject(binreg_fit(e, "yq", c("xa", "xb"), "f1", link = model), "separation_combination")
    expect_gt(err$data$n, 0)
    # Stata: (i1) fits with a note; (i2) at 1e-14 tolerances does not converge
    expect_identical(stata_rc("i1", model), 0)
    expect_identical(stata_rc("i2", model), 430)
  })

  test_that(paste("(j), ", model, ": intercept only"), {
    for (se in c("oim", "robust", "cluster", "pw_cluster")) {
      st <- sub("pw_", "", se)
      w <- if (se == "pw_cluster") "w" else NULL
      ref <- read_binreg_edge("j", model)
      ref <- ref[ref$se_type == st & ref$weights == if (is.null(w)) "none" else "w", ]
      fit <- binreg_fit(e, "ybin", link = model, seType = st, cluster = if (st == "cluster") "cluster_id", weights = w)
      expect_edge_fit(fit, ref, "_cons", paste("j", model, se))
      expect_identical(fit$fit$chi2_df, 0L)
      expect_true(is.na(fit$fit$chi2_p))
      if (st == "oim") expect_identical(fit$fit$chi2, 0) else expect_true(is.na(fit$fit$chi2))
      expect_true("no_slopes" %in% codes(fit))
    }
  })

  test_that(paste("(k), ", model, ": few clusters; the Wald test is blank when V is not of full rank"), {
    for (g in c(3, 5, 6)) {
      ref <- read_binreg_edge(paste0("k", g), model)
      fit <- binreg_fit(e, "ybin", c("x1", "x2"), "f1", link = model, seType = "cluster", cluster = paste0("g", g))
      expect_edge_fit(fit, ref, c("x1", "x2", "2.f1", "3.f1", "_cons"), paste0("k", g, " ", model),
                      scalars = c("N", "N_clust", "ll", "chi2", "df_m", "p"))
      # The rank, from Stata's sorted eigenvalues of e(V) (its base column is zero)
      eig <- as.numeric(ref$value[grepl("^eig_", ref$quantity)])
      stata_rank <- sum(eig > 1e-10 * max(eig))
      expect_true("few_clusters" %in% codes(fit))
      if (g < 6) {
        expect_identical(note_of(fit, "wald_unavailable_rank")$data, list(rank = stata_rank, k = 5L))
        expect_identical(fit$fit$chi2_df, stata_rank - 1L)
      } else {
        expect_identical(stata_rank, 5L)
        expect_false("wald_unavailable_rank" %in% codes(fit))
      }
    }
  })

  test_that(paste("(l), ", model, ": a collinear predictor placed last is omitted"), {
    ref <- read_binreg_edge("l", model)
    fit <- binreg_fit(e, "ybin", c("x1", "x2", "x3"), "f1", link = model)
    expect_edge_fit(fit, ref, c("x1", "x2", "2.f1", "3.f1", "_cons"), paste("l", model))
    expect_true("o.x3" %in% ref$term)
    expect_identical(fit$coefs$omit_reason[fit$coefs$key == "cov:x3"], "collinear")
    expect_identical(note_of(fit, "collinear_omitted")$data, list(keys = "cov:x3"))
    expect_true(fit$ame$omitted[fit$ame$key == "cov:x3"])
  })

  test_that(paste("(m), ", model, ": missing, zero and negative weights"), {
    for (cs in c("missing", "zero", "negative", "all")) {
      em <- e
      em$wm <- em$w
      if (cs %in% c("missing", "all")) em$wm[1:3] <- NA
      if (cs %in% c("zero", "all")) em$wm[4:6] <- 0
      if (cs %in% c("negative", "all")) em$wm[7:9] <- -1
      fit <- binreg_fit(em, "ybin", c("x1", "x2"), "f1", link = model, seType = "cluster", cluster = "cluster_id", weights = "wm")
      expected_codes <- c(missing = "rows_dropped", zero = "zero_weights_dropped", negative = "negative_weights_dropped")
      if (cs == "all") {
        expect_identical(codes(fit), c("rows_dropped", "negative_weights_dropped", "zero_weights_dropped"))
      } else {
        expect_identical(codes(fit), expected_codes[[cs]])
      }
      for (cd in codes(fit)) expect_identical(note_of(fit, cd)$data, list(n = 3L))
      expect_identical(fit$fit$n, if (cs == "all") 1991L else 1997L)
      if (cs %in% c("missing", "zero")) {
        ref <- read_binreg_edge(paste0("m_", cs), model)
        expect_edge_fit(fit, ref, c("x1", "x2", "2.f1", "3.f1", "_cons"), paste("m", cs, model),
                        scalars = c("N", "N_clust", "ll", "chi2", "df_m", "p", "sum_w"))
      } else {
        # Stata stops with r(402); the module's estimates are those of an
        # independent glm() fit on the rows with a positive weight
        expect_identical(stata_rc(paste0("m_", cs), model), 402)
        pos <- !is.na(em$wm) & em$wm > 0
        b <- glm_coef(ybin ~ x1 + x2 + f1, em[pos, ], model, weights = "wm")
        expect_parity(setNames(fit$coefs$estimate, fit$coefs$key)[c("intercept", "cov:x1", "cov:x2")],
                      setNames(unname(b[c("(Intercept)", "x1", "x2")]), c("intercept", "cov:x1", "cov:x2")),
                      paste("m", cs, model, "against glm"))
        expect_parity(fit$coefs$estimate[fit$coefs$type == "factor"], unname(b[c("f1Middle income", "f1High income")]),
                      paste("m", cs, model, "factors against glm"))
      }
    }
  })

  test_that(paste("(n), ", model, ": all weights 1 equal the unweighted fits"), {
    for (se in c("robust", "cluster")) {
      ref <- read_binreg_edge("n", model)
      ref <- ref[ref$se_type == se, ]
      fit <- binreg_fit(e, "ybin", c("x1", "x2"), "f1", link = model, seType = se,
                        cluster = if (se == "cluster") "cluster_id", weights = "one")
      expect_edge_fit(fit, ref, c("x1", "x2", "2.f1", "3.f1", "_cons"), paste("n", model, se))
      unw <- binreg_fit(e, "ybin", c("x1", "x2"), "f1", link = model, seType = se, cluster = if (se == "cluster") "cluster_id")
      expect_parity(fit$coefs$se, unw$coefs$se, paste("n", model, se, "against unweighted"))
      expect_parity(fit$ame$estimate, unw$ame$estimate, paste("n", model, se, "AME against unweighted"))
    }
  })

  test_that(paste("negative controls, ", model, ": a row at |x b| > 37, and x1 scaled by 1e5, are not rejected"), {
    nc <- rbind(e[1, ], e)
    nc$x1[1] <- 120
    nc$ybin[1] <- 1
    f1 <- binreg_fit(nc, "ybin", c("x1", "x2"), "f1", link = model)
    expect_gt(f1$fit$separation$n_boundary, 0)
    expect_false(f1$fit$separation$reject)
    b <- glm_coef(ybin ~ x1 + x2 + f1, nc, model, boundary = TRUE)
    expect_parity(f1$coefs$estimate, unname(b), paste("control 1", model, "against glm"))

    nc2 <- nc
    nc2$x1 <- nc2$x1 * 1e5
    f2 <- binreg_fit(nc2, "ybin", c("x1", "x2"), "f1", link = model)
    expect_false(f2$fit$separation$reject)
    x1 <- f2$coefs$key == "cov:x1"
    expect_parity(f2$coefs$estimate[x1] * 1e5, f1$coefs$estimate[x1], paste("control 2", model, "x1 b"))
    expect_parity(f2$coefs$se[x1] * 1e5, f1$coefs$se[x1], paste("control 2", model, "x1 se"))
    expect_parity(f2$coefs$estimate[!x1], f1$coefs$estimate[!x1], paste("control 2", model, "other b"))
    expect_parity(f2$coefs$se[!x1], f1$coefs$se[!x1], paste("control 2", model, "other se"))
    expect_parity(f2$coefs$p, f1$coefs$p, paste("control 2", model, "p"), p_rule = TRUE)
    for (q in c("ll", "chi2", "r2_p", "aic", "bic")) {
      expect_parity(f2$fit[[q]], f1$fit[[q]], paste("control 2", model, q))
    }
    ax1 <- f2$ame$key == "cov:x1"
    expect_parity(f2$ame$estimate[ax1] * 1e5, f1$ame$estimate[ax1], paste("control 2", model, "AME x1"))
    expect_parity(f2$ame$se[ax1] * 1e5, f1$ame$se[ax1], paste("control 2", model, "AME x1 se"))
    expect_parity(f2$ame$estimate[!ax1], f1$ame$estimate[!ax1], paste("control 2", model, "other AMEs"))
    expect_parity(f2$mem$estimate[ax1] * 1e5, f1$mem$estimate[ax1], paste("control 2", model, "MEM x1"))
    expect_parity(f2$mem$estimate[!ax1], f1$mem$estimate[!ax1], paste("control 2", model, "other MEMs"))
    expect_parity(f2$pred_margins$estimate, f1$pred_margins$estimate, paste("control 2", model, "margins"))
    expect_parity(f2$auc, f1$auc, paste("control 2", model, "AUC"))
  })
}
