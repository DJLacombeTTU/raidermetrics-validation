# test-limreg-lp.R
#
# The Tobit existence program on lp_cone_support() (TOBIT_SPEC.md, Section 5,
# test 6): for every existence case of script 57b's classification, the sign
# of the optimum and the columns of the direction it finds, against the
# lpSolve classification recorded in r_limreg_edge.rds. The program runs
# without the rank shortcut here, and on the full data (before
# limreg_fit()'s level_at_limit step), as script 57b ran it.

e <- read_lim_edge()
dt <- lim_edge_tobit()
cls <- readRDS(validation_path("reference", "r_limreg_edge.rds"))$classification
lp_cases <- list(f_lim = list("c", c("x1", "x2"), "fl"), f_lim_kept = list("c", c("x1", "x2"), "fl", dt$fl != "4"),
                 f_lim_up = list("c", c("x1", "x2"), "flu"), f_lim_up_kept = list("c", c("x1", "x2"), "flu", dt$flu != "4"),
                 f_rare = list("c", c("x1", "x2"), "fr"), x_cint = list("c", c("xc", "x1", "x2"), "f1"),
                 comb = list("c", c("xa", "xb", "x2"), "f1"), x_cpos = list("c", c("xcp", "x1", "x2"), "f1"),
                 y_pf = list("y_pf", c("x1", "x2"), "f1"))

lp_run <- function(d, dep, covs, factors) {
  s <- raidermetrics:::prep_sample(d, dep, covs, factors, NULL, FALSE)
  p <- raidermetrics:::prep_design(s, d)
  lim <- c(lower = 0, upper = 15)
  rows <- raidermetrics:::limreg_rows(p$y, "tobit", lim, rep(1, p$n))
  tryCatch(c(list(code = "none"), raidermetrics:::limreg_existence(p$X, rows, p$terms, shortcut = FALSE)),
           raidermetrics_reject = function(err) c(list(code = err$code), err$data$diagnostics))
}

for (cn in names(lp_cases)) {
  test_that(paste("the existence program on", cn, "agrees with lpSolve's classification"), {
    a <- lp_cases[[cn]]
    d <- if (length(a) == 4) dt[a[[4]], ] else dt
    d$fl <- droplevels(d$fl)
    d$flu <- droplevels(d$flu)
    res <- lp_run(d, a[[1]], a[[2]], a[[3]])
    ref <- cls[cls$case == cn, ]
    expect_identical(res$check, "lp")
    positive <- res$code != "none"
    expect_identical(positive, !ref$r_exists)
    if (!positive) {
      expect_lte(abs(res$value), 1e-8)
      return(invisible())
    }
    expect_gt(res$value, 1e-6)
    ref_dir <- strsplit(trimws(sub("^.*direction ?", "", sub("\\)$", "", ref$rule))), " ")[[1]]
    dvec <- res$d
    support <- names(dvec)[abs(dvec) > 1e-8 * max(abs(dvec))]
    expect_setequal(fr_stata_term(support), ref_dir)
    ref_dh <- as.numeric(sub("^.*dh ([0-9.e-]+);.*$", "\\1", ref$rule))
    expect_identical(res$d_h > 1e-8, ref_dh > 1e-8)
    expect_identical(res$code, c(f_lim = "separation_combination", f_lim_up = "separation_combination",
                                 x_cint = "separation_split", comb = "separation_combination", y_pf = "perfect_fit")[[cn]])
  })
}

test_that("the program's direction is a feasible point of the cone, and the rank shortcut skips it", {
  d <- dt
  s <- raidermetrics:::prep_sample(d, "c", c("xc", "x1", "x2"), "f1", NULL, FALSE)
  p <- raidermetrics:::prep_design(s, d)
  rows <- raidermetrics:::limreg_rows(p$y, "tobit", c(lower = 0, upper = 15), rep(1, p$n))
  res <- tryCatch(raidermetrics:::limreg_existence(p$X, rows, p$terms), raidermetrics_reject = function(err) err$data$diagnostics)
  a <- drop(p$X %*% res$d)
  pt <- rows$l == rows$u
  expect_lte(max(abs(res$d_h * rows$l[pt] - a[pt])), 1e-9)
  left <- !pt & !is.finite(rows$l)
  right <- !pt & !is.finite(rows$u)
  expect_true(all(res$d_h * rows$u[left] - a[left] >= -1e-9))
  expect_true(all(res$d_h * rows$l[right] - a[right] <= 1e-9))
  # the sim_tobit fit: full-rank points, no exact fit, no program
  fit <- limreg_fit(read_sim_tobit(), "contrib_pct", c("x1", "x2"), "f1", "tobit", lower = 0, upper = 15)
  expect_identical(fit$fit$existence$check, "rank_shortcut")
  expect_identical(fit$fit$existence$pivots, 0L)
})
