# test-ordreg-gen-edge.R
#
# Test 4 (ORDINAL_SPEC.md, Section 5), the generalized model's edge cases:
# the references of validation/21b_stata_genordered_edge.do (Stata's ml with
# the lf2 evaluator, and gologit2 for cross2's negative-probability count)
# and validation/23b_r_genordered_edge.R (clm(nominal = )), with script 21's
# gologit2 count for cross. Each edge variable is first checked against the
# checksums script 21b recorded. Then:
#   separated cases (gsep_*, f_mid as a factor, neg150, comb2): the package
#     rejects (separation_vary before fitting, separation_vary_combination
#     after), naming the predictors and thresholds; Stata's lf2 fit stops
#     with r(430) or reports a rank-deficient variance, and clm does not
#     converge (behavior only);
#   identified cases (comb2_x1, nc1_x1, cross, cross2): the package fits,
#     against lf2 under the decision rule, and against clm where clm
#     converged; nc2_x1e5, which neither lf2 nor clm fits (x1 x 1e5), is
#     judged against nc1's lf2 reference through the exact rescaling;
#   the negative-probability counts: cross and cross2 against lf2 and
#     gologit2 (test 549), nc1 against clm (lf2 rounds a probability of
#     -4e-22 to 0, see below).
# Stata's numbers are a reference only from a fit that completed (rc 0, no
# estimates posted after an error, as edge_ref() in test-ordreg-edge.R) with
# a variance of full rank.

d <- read_sim_ordinal()
e <- ordreg_gen_edge_data(ordreg_edge_data(d))
nc <- ordreg_nc_data(d)
npo <- read_sim_ordinal("sim_ordinal_npo")
cr <- ordreg_cross_data()
E <- 4
gx <- as.data.frame(haven::read_dta(validation_path("reference", "stata_ordreg_gen_edge.dta")))
for (v in c("term", "col", "strvalue", "model", "link", "se_type", "weights", "tol")) gx[[v]][is.na(gx[[v]])] <- ""
rx <- readRDS(validation_path("reference", "r_ordreg_gen_edge.rds"))
ed <- read_ordreg_edge()

g_fit <- function(case, link, model = "ordgen", tol = "tight") {
  x <- gx[gx$case == case & gx$model == model & gx$link == link & gx$tol == tol, ]
  testthat::expect_gt(nrow(x), 0)
  x
}
g_val <- function(x, block, q) as.numeric(x$value[x$block == block & x$quantity == q])
g_posted <- function(x) any(x$block == "fit" & x$quantity == "posted_after_error")
# A reference only from a fit that completed with a full-rank variance
g_ref <- function(x) {
  if (g_val(x, "fit", "rc") != 0 || g_posted(x) || g_val(x, "fit", "rank_V") < n_params[[x$case[1]]])
    stop("Stata's fit ", x$case[1], " did not complete with full rank: not a numeric reference")
  x
}
r_fit <- function(case, link) rx[rx$case == case & rx$link == link, ]
r_val <- function(x, q) as.numeric(x$value[x$block == "fit" & x$quantity == q])

# case: data, outcome, covariates, factors, Vary box
cases <- list(
  gsep_x_low_npl = list(e, "y_ord", "x2", "f1", "x_low"),
  gsep_x_low_full = list(e, "y_ord", character(0), character(0), c("x_low", "x2", "f1")),
  gsep_f_mid_npl = list(e, "y_ord", c("x1", "x2"), character(0), c("fm2", "fm3", "fm4")),
  gsep_f_mid_full = list(e, "y_ord", character(0), character(0), c("x1", "x2", "fm2", "fm3", "fm4")),
  f_mid_factor = list(e, "y_ord", c("x1", "x2"), character(0), "f_mid"),
  neg150 = list(npo[1:150, ], "y_ord", character(0), character(0), c("x1", "x2", "f1")),
  comb2 = list(e, "y_c2", character(0), "f1", c("x1", "x2")),
  comb2_x1 = list(e, "y_c2", "x2", "f1", "x1"),
  nc1_x1 = list(nc, "y_ord", "x2", "f1", "x1"),
  nc2_x1e5 = list(nc, "y_ord", "x2", "f1", "x1e5"),
  cross = list(cr, "y_cross", character(0), character(0), "x2"),
  cross2 = list(e, "y_cross2", character(0), character(0), "x1"))
fit_case <- function(nm, link) {
  cs <- cases[[nm]]
  tryCatch(ordreg_fit(cs[[1]], cs[[2]], cs[[3]], cs[[4]], vary = cs[[5]], link = link), raidermetrics_reject = function(err) err)
}
pair_labels <- function(p) paste0(ifelse(is.na(p$level), p$variable, paste0(p$variable, " (level ", p$level, ")")), " @ ", p$threshold_label)

test_that("the edge variables rebuilt in R are the ones script 21b used", {
  dat <- gx[gx$case == "data", ]
  src <- list(y_c2 = e$y_c2, y_cross2 = e$y_cross2, x_low = e$x_low, fm4 = e$fm4, x1_nc = nc$x1, x1e5 = nc$x1e5,
              y_nc = nc$y_ord, y_cross = cr$y_cross)
  for (v in names(src)) {
    r <- dat[dat$term == v, ]
    expect_gt(nrow(r), 0)
    x <- src[[v]]
    expect_identical(as.numeric(sum(!is.na(x))), as.numeric(r$value[r$quantity == "n"]), label = paste(v, "n"))
    expect_parity(c(sum = sum(x)), c(sum = as.numeric(r$value[r$quantity == "sum"])), paste(v, "sum"))
    cnt <- r[r$quantity == "count", ]
    if (nrow(cnt)) expect_identical(as.numeric(table(x)[cnt$col]), as.numeric(cnt$value), label = paste(v, "counts"))
  }
})

expected_pairs <- list(
  gsep_x_low_npl = "x_low @ 1|2", gsep_x_low_full = "x_low @ 1|2",
  gsep_f_mid_npl = paste("fm4 @", c("1|2", "2|3", "3|4", "4|5")), gsep_f_mid_full = paste("fm4 @", c("1|2", "2|3", "3|4", "4|5")),
  f_mid_factor = paste("f_mid (level Edge only) @", c("1|2", "2|3", "3|4", "4|5")),
  neg150 = "f1 (level High income) @ 1|2",
  comb2 = c("x1 @ 1|2", "x2 @ 1|2"))
n_params <- c(gsep_x_low_npl = 11, gsep_x_low_full = 20, gsep_f_mid_npl = 18, gsep_f_mid_full = 24, f_mid_factor = 18,
              neg150 = 20, comb2 = 14, comb2_x1 = 11, nc1_x1 = 11, nc2_x1e5 = 11, cross = 8, cross2 = 8)

for (link in c("logit", "probit")) {
  test_that(paste(link, ": separated cases are rejected, naming the predictors and thresholds; Stata and clm fail too"), {
    for (nm in names(expected_pairs)) {
      r <- fit_case(nm, link)
      expect_s3_class(r, "raidermetrics_reject")
      expect_identical(r$code, if (nm == "comb2") "separation_vary_combination" else "separation_vary", label = paste(link, nm))
      expect_identical(pair_labels(r$data$pairs), expected_pairs[[nm]], label = paste(link, nm))
      # Stata's lf2 fit: r(430) with its estimates posted, or a rank-deficient variance
      x <- g_fit(nm, link)
      rc <- g_val(x, "fit", "rc")
      expect_true(rc %in% c(0, 430), label = paste(link, nm, "rc"))
      if (rc == 430) expect_true(g_posted(x), label = paste(link, nm)) else
        expect_lt(g_val(x, "fit", "rank_V"), n_params[[nm]], label = paste(link, nm, "rank"))
      expect_error(g_ref(x), "not a numeric reference")
      # clm does not converge: a convergence code other than 0
      rr <- r_fit(nm, link)
      expect_false(r_val(rr, "convergence") == 0, label = paste(link, nm, "clm"))
      expect_identical(r_val(rr, "reference"), 0, label = paste(link, nm, "clm reference"))
    }
  })

  test_that(paste(link, ": identified cases against Stata's lf2 and clm"), {
    for (nm in c("comb2_x1", "nc1_x1", "cross", "cross2")) {
      fit <- fit_case(nm, link)
      expect_s3_class(fit, "raidermetrics_ordreg")
      dd <- cases[[nm]][[1]]
      x <- g_ref(g_fit(nm, link))
      expect_identical(g_val(x, "fit", "rank_V"), n_params[[nm]], label = paste(link, nm, "rank"))
      expect_identical(as.numeric(fit$fit$n_params), n_params[[nm]])
      refs <- list(Stata = x)
      rr <- r_fit(nm, link)
      if (r_val(rr, "reference") == 1) refs$R <- rr else expect_identical(paste(nm, link), "cross2 logit")
      for (src in names(refs)) {
        y <- refs[[src]]
        for (q in c("b", "se")) {
          rv <- setNames(as.numeric(y$value[y$block == "coef" & y$quantity == q]), y$term[y$block == "coef" & y$quantity == q])
          rv <- rv[!grepl("(^|:)1\\.f1$", names(rv))]
          expect_parity(ord_eq_tab(fit$coefs, q, dd, E), rv[!grepl(":_cons$", names(rv))], paste(src, link, nm, q))
          expect_parity(ord_eq_cons(fit, q), rv[grepl(":_cons$", names(rv))], paste(src, link, nm, "_cons", q))
        }
        ll <- if (src == "Stata") g_val(y, "fit", "ll") else r_val(y, "ll")
        expect_parity(c(ll = fit$fit$ll), c(ll = ll), paste(src, link, nm, "ll"))
      }
    }
  })

  test_that(paste(link, ": nc2 (x1 x 1e5), which neither lf2 nor clm fits, is nc1 rescaled"), {
    x <- g_fit("nc2_x1e5", link)
    expect_identical(g_val(x, "fit", "rc"), 430)
    expect_identical(r_val(r_fit("nc2_x1e5", link), "reference"), 0)
    f2 <- fit_case("nc2_x1e5", link)
    y <- g_ref(g_fit("nc1_x1", link))
    for (q in c("b", "se")) {
      rv <- setNames(as.numeric(y$value[y$block == "coef" & y$quantity == q]), y$term[y$block == "coef" & y$quantity == q])
      rv <- rv[!grepl("(^|:)1\\.f1$", names(rv))]
      est <- ord_eq_tab(f2$coefs, q, nc, E)
      scaled <- grepl(":x1e5$", names(est))
      est[scaled] <- est[scaled] * 1e5
      names(est) <- sub(":x1e5$", ":x1", names(est))
      expect_parity(est, rv[!grepl(":_cons$", names(rv))], paste(link, "nc2 rescaled", q))
      expect_parity(ord_eq_cons(f2, q), rv[grepl(":_cons$", names(rv))], paste(link, "nc2 _cons", q))
    }
  })

  test_that(paste(link, ": the negative-probability counts (test 549)"), {
    for (nm in c("cross", "cross2")) {
      fit <- fit_case(nm, link)
      n <- fit$fit$n_negative
      expect_gt(n, 0)
      expect_identical(get_note(fit, "negative_probabilities")$data$n, n)
      expect_identical(as.numeric(n), g_val(g_fit(nm, link), "neg", "n_negative"), label = paste(link, nm, "lf2"))
      gol <- if (nm == "cross") {
        vapply(c("default", "tight"), function(t) as.numeric(ed$value[ed$case == "cross" & ed$model == "gologit2" & ed$link == link &
                                                                          ed$tol == t & ed$block == "neg"]), 0)
      } else {
        vapply(c("default", "tight"), function(t) g_val(g_fit("cross2", link, "gologit2", t), "neg", "n_negative"), 0)
      }
      expect_identical(unname(gol), rep(as.numeric(n), 2), label = paste(link, nm, "gologit2"))
      rr <- r_fit(nm, link)
      if (r_val(rr, "reference") == 1) expect_identical(as.numeric(n), r_val(rr, "n_negative"), label = paste(link, nm, "clm"))
    }
    # nc1 with x1 varying: one row (x1 = 120) has a probability of about
    # -4e-22 (logit) for a category it does not have. clm agrees; lf2 computes
    # F in double precision, where both bounds round to 1, and reports 0.
    fit <- fit_case("nc1_x1", link)
    expect_identical(fit$fit$n_negative, 1L)
    expect_identical(r_val(r_fit("nc1_x1", link), "n_negative"), 1)
    expect_identical(g_val(g_fit("nc1_x1", link), "neg", "n_negative"), 0)
    expect_lt(max(abs(fit$fitted[fit$fitted < 0])), 1e-20)
  })
}
