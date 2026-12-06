# x11_r_behavior.R (exploration, phase X1 of version 1.1.0)
#
# Judges the Stata behaviors of x11_stata_behavior.do against
# INTERACTIONS_SPEC.md (Section 9.3; the X1 prompt's Part 1, items 2, 3, 5, 6
# and 7), with CONVENTIONS 7's decision rule wherever two numbers are compared
# (relative difference at most 1e-6, with an absolute fallback of 1e-8, or
# 1e-10 for p-values, when the expected value is below 1e-6 in magnitude).
#   item 2  r(at) of margins, dydx(*) atmeans against Section 3.4's point
#           (weighted means; factor proportions), and each MEM against the
#           value at that point computed from Stata's b: a product of
#           covariates at the product of the means, a factor-level x
#           covariate column at proportion x mean, a factor x factor column
#           at the product of the proportions; the same MEMs at the mean of
#           each column (1.0.0's mem_at) are reported to show the two points
#           differ. The MEM of a transformed covariate by a hand-set at():
#           r(at) holds ln (or asinh) of the mean, and the MEM there.
#   item 3  SPost13's brant after ologit with factor variables and products:
#           every column's test and the overall test against the Brant test
#           computed by hand from the J - 1 binary logits (the formula of
#           script 23's brant_test(), on any design).
#   item 5  summarize [aw = w]'s SD against Section 3.6's s_u; the
#           Bellemare-Wichman elasticities of Section 3.11 computed here from
#           Stata's b and V (analytic delta method, the means fixed) against
#           nlcom's estimates and variances.
#   item 6  the order of Stata's i.f1#i.f2 columns against Section 2.4.
#   item 7  margins after xtreg, fe: the default prediction, whether the unit
#           effects can be used, and each AME, MEM, predictive margin and
#           conditional effect against its value from the linear prediction.
# Run from the repository root with X11_OUT set, after x11_r_data.R and
# x11_stata_behavior.do:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/x11_r_behavior.R
# Reads   <X11_OUT>/x11_cs.csv, x11_panel.csv, x11_stata_results.dta
# Writes  <X11_OUT>/x11_r_behavior.csv  one row per comparison: item, case,
#         what, Stata's value, the expected value, the difference (relative,
#         or absolute when the expected value is below 1e-6) and the
#         verdict; and prints a summary per item.
# Packages: haven from the validation library; stats from R's own library.

source("validation/r_validation_lib.R")
validation_lib_use("x11_r_behavior.R", c("haven"))
out <- Sys.getenv("X11_OUT")
stopifnot(nzchar(out), dir.exists(out))
s <- as.data.frame(haven::read_dta(file.path(out, "x11_stata_results.dta")))
d <- read.csv(file.path(out, "x11_cs.csv"))
pn <- read.csv(file.path(out, "x11_panel.csv"))

ok <- function(a, e, p = FALSE) {
  if (is.na(a) || is.na(e)) return(FALSE)
  if (abs(e) < 1e-6) return(abs(a - e) <= if (p) 1e-10 else 1e-8)
  abs(a - e) / abs(e) <= 1e-6
}
rows <- list()
add <- function(item, case, what, stata, expected, p = FALSE, note = "") {
  rows[[length(rows) + 1]] <<- data.frame(item = item, case = case, what = what, stata = stata, expected = expected,
                                          diff = if (is.na(stata) || is.na(expected)) NA else if (abs(expected) < 1e-6) abs(stata - expected) else abs(stata - expected) / abs(expected),
                                          pass = ok(stata, expected, p), note = note)
}
note_row <- function(item, case, what, text) rows[[length(rows) + 1]] <<- data.frame(item = item, case = case, what = what,
  stata = NA, expected = NA, diff = NA, pass = NA, note = text)
sv <- function(sec, cs, q, term = "", col = "") {
  v <- s$value[s$section == sec & s$case == cs & s$quantity == q & s$term == term & s$col == col]
  if (length(v) != 1) stop(sprintf("missing or repeated: %s %s %s [%s] [%s]", sec, cs, q, term, col))
  v
}
ss <- function(sec, cs, q, term = "") s$strvalue[s$section == sec & s$case == cs & s$quantity == q & s$term == term]
bvec <- function(sec, cs, eq = "") {
  x <- s[s$section == sec & s$case == cs & s$quantity == "b" & s$term == "y1", ]
  setNames(x$value, sub(paste0("^", eq), "", x$col))
}
wm <- function(v, w) sum(w * v) / sum(w)

# ---------------------------------------------------------------- item 2
for (wc in c("unw", "pw")) {
  w <- if (wc == "pw") d$w else rep(1, nrow(d))
  b <- bvec("atm", paste0(wc, "_prod"), "ybin:")
  m1 <- wm(d$x1, w); m2 <- wm(d$x2, w)
  p1 <- sapply(1:3, function(l) wm(d$f1 == l, w)); p2 <- sapply(1:3, function(l) wm(d$f2 == l, w))
  # r(at): Section 3.4's point
  for (cs in paste0(wc, c("_prod", "_prodall"))) {
    add(2, cs, "r(at) x1 = weighted mean of x1", sv("atm", cs, "at", "r1", "x1"), m1)
    add(2, cs, "r(at) x2 = weighted mean of x2", sv("atm", cs, "at", "r1", "x2"), m2)
    for (l in 1:3) {
      nm1 <- if (l == 1) "1b.f1" else paste0(l, ".f1"); nm2 <- if (l == 1) "1b.f2" else paste0(l, ".f2")
      add(2, cs, sprintf("r(at) %s = proportion of f1 = %d", nm1, l), sv("atm", cs, "at", "r1", nm1), p1[l])
      add(2, cs, sprintf("r(at) %s = proportion of f2 = %d", nm2, l), sv("atm", cs, "at", "r1", nm2), p2[l])
    }
  }
  # the MEM at the product of the means (Section 3.4) and at the column means
  row_at <- function(x1, x2, f1i, f2i) {   # f1i, f2i: indicator vectors for levels 2, 3
    c(x1 = x1, x2 = x2, `2.f1` = f1i[1], `3.f1` = f1i[2], `2.f2` = f2i[1], `3.f2` = f2i[2], `c.x1#c.x2` = x1 * x2,
      `2.f1#c.x2` = f1i[1] * x2, `3.f1#c.x2` = f1i[2] * x2, `2.f1#2.f2` = f1i[1] * f2i[1], `2.f1#3.f2` = f1i[1] * f2i[2],
      `3.f1#2.f2` = f1i[2] * f2i[1], `3.f1#3.f2` = f1i[2] * f2i[2], `_cons` = 1)
  }
  bb <- b[names(row_at(0, 0, c(0, 0), c(0, 0)))]
  xbar <- row_at(m1, m2, p1[2:3], p2[2:3])
  eta <- sum(xbar * bb)
  mem <- c(x1 = dlogis(eta) * (bb[["x1"]] + bb[["c.x1#c.x2"]] * m2),
           x2 = dlogis(eta) * (bb[["x2"]] + bb[["c.x1#c.x2"]] * m1 + bb[["2.f1#c.x2"]] * p1[2] + bb[["3.f1#c.x2"]] * p1[3]))
  lv <- function(l) as.numeric(c(l == 2, l == 3))
  for (l in 2:3) {
    mem[paste0(l, ".f1")] <- plogis(sum(row_at(m1, m2, lv(l), p2[2:3]) * bb)) - plogis(sum(row_at(m1, m2, lv(1), p2[2:3]) * bb))
    mem[paste0(l, ".f2")] <- plogis(sum(row_at(m1, m2, p1[2:3], lv(l)) * bb)) - plogis(sum(row_at(m1, m2, p1[2:3], lv(1)) * bb))
  }
  # 1.0.0's mem_at: the weighted mean of every column
  X <- cbind(x1 = d$x1, x2 = d$x2, `2.f1` = d$f1 == 2, `3.f1` = d$f1 == 3, `2.f2` = d$f2 == 2, `3.f2` = d$f2 == 3,
             `c.x1#c.x2` = d$x1 * d$x2, `2.f1#c.x2` = (d$f1 == 2) * d$x2, `3.f1#c.x2` = (d$f1 == 3) * d$x2,
             `2.f1#2.f2` = (d$f1 == 2) * (d$f2 == 2), `2.f1#3.f2` = (d$f1 == 2) * (d$f2 == 3),
             `3.f1#2.f2` = (d$f1 == 3) * (d$f2 == 2), `3.f1#3.f2` = (d$f1 == 3) * (d$f2 == 3), `_cons` = 1)
  colm <- colSums(X * w) / sum(w)
  eta_c <- sum(colm * bb)
  for (cs in paste0(wc, c("_prod", "_prodall"))) for (v in names(mem)) {
    add(2, cs, sprintf("MEM %s at the product of the means (Section 3.4)", v), sv("atm", cs, "b", v), mem[[v]])
  }
  cs <- paste0(wc, "_prod")
  note_row(2, cs, "MEM x1 at the column means (1.0.0's mem_at), for contrast",
           sprintf("Stata %.10f; at the column means %.10f (rel diff %.2e); at the product of the means %.10f", sv("atm", cs, "b", "x1"),
                   dlogis(eta_c) * (bb[["x1"]] + bb[["c.x1#c.x2"]] * m2),
                   abs(sv("atm", cs, "b", "x1") / (dlogis(eta_c) * (bb[["x1"]] + bb[["c.x1#c.x2"]] * m2)) - 1), mem[["x1"]]))
  note_row(2, cs, "the two points", sprintf("mean(x1 x2) = %.6f against mean(x1) mean(x2) = %.6f; share f1 = 2 and f2 = 2 jointly %.6f against the product of the shares %.6f",
                                            colm[["c.x1#c.x2"]], m1 * m2, colm[["2.f1#2.f2"]], p1[2] * p2[2]))
  # transformed covariates, the hand-set at()
  bt <- bvec("atm", paste0(wc, "_tr"), "ybin:")
  mi <- wm(d$income, w); mw <- wm(d$wealth, w)
  add(2, paste0(wc, "_tr"), "mean of income posted by Stata = weighted mean", sv("atm", paste0(wc, "_tr"), "mean", "income"), mi)
  add(2, paste0(wc, "_tr"), "hand-set at(): margins ran (rc 0)", sv("atm", paste0(wc, "_tr"), "rc_handset"), 0)
  cs <- paste0(wc, "_trhand")
  add(2, cs, "r(at) lninc = ln(mean income)", sv("atm", cs, "at", "r1", "lninc"), log(mi))
  add(2, cs, "r(at) ihsw = asinh(mean wealth)", sv("atm", cs, "at", "r1", "ihsw"), asinh(mw))
  add(2, cs, "r(at) x2 = mean of x2", sv("atm", cs, "at", "r1", "x2"), m2)
  for (l in 2:3) add(2, cs, sprintf("r(at) %d.f1 = proportion", l), sv("atm", cs, "at", "r1", paste0(l, ".f1")), p1[l])
  u <- log(mi); h <- asinh(mw)
  eta_t <- bt[["lninc"]] * u + bt[["ihsw"]] * h + bt[["x2"]] * m2 + bt[["c.lninc#c.x2"]] * u * m2 + bt[["2.f1"]] * p1[2] + bt[["3.f1"]] * p1[3] + bt[["_cons"]]
  add(2, cs, "MEM per unit of ln(income) at ln(mean income), product at ln(mean) x mean(x2)", sv("atm", cs, "b", "lninc"),
      dlogis(eta_t) * (bt[["lninc"]] + bt[["c.lninc#c.x2"]] * m2))
  add(2, cs, "MEM per unit of asinh(wealth) at asinh(mean wealth)", sv("atm", cs, "b", "ihsw"), dlogis(eta_t) * bt[["ihsw"]])
  add(2, paste0(wc, "_trmeans"), "atmeans sets lninc to the mean of ln(income), not ln(mean): r(at) against the mean of the logs",
      sv("atm", paste0(wc, "_trmeans"), "at", "r1", "lninc"), wm(log(d$income), w))
  note_row(2, paste0(wc, "_trmeans"), "ln of the mean against the mean of the logs",
           sprintf("ln(mean income) = %.6f, mean of ln(income) = %.6f: atmeans on a generated variable gives the second, a hand-set at() the first", log(mi), wm(log(d$income), w)))
}

# ---------------------------------------------------------------- item 3
# Brant's statistics from the J - 1 binary logits; B: their coefficients,
# (k + 1) x (J - 1), or NULL to fit them here to convergence
brant_hand <- function(Z, y, B = NULL) {
  J <- max(y); k <- ncol(Z) - 1
  if (is.null(B)) B <- sapply(seq_len(J - 1), function(j) {
    f <- glm.fit(Z, as.numeric(y > j), family = binomial(), control = list(epsilon = 1e-14, maxit = 100))
    stopifnot(f$converged); f$coefficients })
  P <- plogis(Z %*% B)
  inv <- lapply(seq_len(J - 1), function(j) solve(crossprod(Z, Z * (P[, j] * (1 - P[, j])))))
  V <- matrix(0, (J - 1) * (k + 1), (J - 1) * (k + 1))
  for (j in seq_len(J - 1)) for (l in seq_len(J - 1)) {
    a <- min(j, l); bq <- max(j, l)
    V[(j - 1) * (k + 1) + 1:(k + 1), (l - 1) * (k + 1) + 1:(k + 1)] <- inv[[j]] %*% crossprod(Z, Z * (P[, bq] * (1 - P[, a]))) %*% inv[[l]]
  }
  keep <- as.vector(sapply(seq_len(J - 1), function(j) (j - 1) * (k + 1) + 1 + 1:k))
  bs <- as.vector(B[-1, ]); Vs <- V[keep, keep]
  D <- do.call(rbind, lapply(2:(J - 1), function(j) { m <- matrix(0, k, (J - 1) * k); m[, 1:k] <- diag(k); m[, (j - 1) * k + 1:k] <- -diag(k); m }))
  wald <- function(Dm) drop(t(Dm %*% bs) %*% solve(Dm %*% Vs %*% t(Dm), Dm %*% bs))
  c(`_all` = wald(D), setNames(vapply(seq_len(k), function(v) wald(D[seq(v, nrow(D), by = k), , drop = FALSE]), 0), colnames(Z)[-1]))
}
ind <- function(f, l) as.numeric(f == l)
designs <- list(
  cc = cbind(x1 = d$x1, x2 = d$x2, `c.x1#c.x2` = d$x1 * d$x2),
  fac = cbind(x1 = d$x1, x2 = d$x2, `2.f1` = ind(d$f1, 2), `3.f1` = ind(d$f1, 3)),
  fc = cbind(x1 = d$x1, x2 = d$x2, `2.f1` = ind(d$f1, 2), `3.f1` = ind(d$f1, 3), `2.f1#c.x2` = ind(d$f1, 2) * d$x2, `3.f1#c.x2` = ind(d$f1, 3) * d$x2),
  ff = cbind(x1 = d$x1, `2.f1` = ind(d$f1, 2), `3.f1` = ind(d$f1, 3), `2.f2` = ind(d$f2, 2), `3.f2` = ind(d$f2, 3),
             `2.f1#2.f2` = ind(d$f1, 2) * ind(d$f2, 2), `2.f1#3.f2` = ind(d$f1, 2) * ind(d$f2, 3),
             `3.f1#2.f2` = ind(d$f1, 3) * ind(d$f2, 2), `3.f1#3.f2` = ind(d$f1, 3) * ind(d$f2, 3)))
canon <- function(t) gsub("([0-9]+)(bn|b|o)\\.", "\\1.", t)
for (nm in names(designs)) {
  add(3, nm, "brant ran (rc 0)", sv("brant", nm, "rc"), 0)
  ch <- brant_hand(cbind(`_cons` = 1, designs[[nm]]), d$yord)
  add(3, nm, "overall chi2", sv("brant", nm, "chi2", "_all"), ch[["_all"]])
  add(3, nm, "overall df", sv("brant", nm, "df", "_all"), 2 * ncol(designs[[nm]]))
  iv <- s[s$section == "brant" & s$case == nm & s$quantity == "ivtests" & s$col == "chi2", ]
  iv$term <- canon(iv$term)
  add(3, nm, "number of per-column rows = columns of X", nrow(iv), ncol(designs[[nm]]))
  for (t in colnames(designs[[nm]])) add(3, nm, sprintf("chi2 of %s", t), iv$value[iv$term == t], ch[[t]])
  # the same statistics from Stata's own binary logits at logit's default
  # tolerance, as brant fits them: reported, to tell convergence error from a
  # difference in the formula
  Zc <- cbind(`_cons` = 1, designs[[nm]])
  Bs <- sapply(1:3, function(j) { bj <- bvec("brant", paste0(nm, "_lg", j), "ygt:"); names(bj) <- canon(names(bj)); bj[colnames(Zc)] })
  stopifnot(!anyNA(Bs))
  chs <- brant_hand(Zc, d$yord, Bs)
  dd <- max(abs(c(iv$value[match(colnames(designs[[nm]]), iv$term)], sv("brant", nm, "chi2", "_all")) / chs[c(colnames(designs[[nm]]), "_all")] - 1))
  dc <- max(abs(ch / chs - 1))
  note_row(3, nm, "brant against the formula on Stata's default-tolerance logits",
           sprintf("largest rel diff %.2e (every column and the overall test); the converged logits move the statistics by up to %.2e", dd, dc))
}

# ---------------------------------------------------------------- item 5
for (v in c("x2", "wealth")) {
  x <- d[[v]]; w <- d$w; n <- length(x); W <- sum(w); xb <- sum(w * x) / W
  add(5, "sd", sprintf("summarize %s [aw = w]: sd against sqrt(n/(n-1) sum w (u - ubar)^2 / W)", v), sv("bw", "sd", "sd_aw", v),
      sqrt(n / (n - 1) * sum(w * (x - xb)^2) / W))
  add(5, "sd", sprintf("summarize %s: sd against sd()", v), sv("bw", "sd", "sd_unw", v), sd(x))
  add(5, "sd", sprintf("summarize %s [aw = w]: mean against the weighted mean", v), sv("bw", "sd", "mean_aw", v), xb)
}
d$ihsy <- asinh(d$yihs); d$lninc <- log(d$income); d$ihsw <- asinh(d$wealth)
for (wc in c("unw", "pw")) {
  w <- if (wc == "pw") d$w else rep(1, nrow(d))
  # main effects
  cs <- paste0(wc, "_main")
  d$wt_ <- w
  fit <- lm(ihsy ~ x1 + ihsw + lninc + factor(f1), data = d, weights = wt_)
  b <- bvec("bw", cs)
  add(5, cs, "lm's coefficient of x1 against regress's", coef(fit)[["x1"]], b[["x1"]])
  Vs <- s[s$section == "bw" & s$case == cs & s$quantity == "V", ]
  Vm <- function(r, c) Vs$value[Vs$term == r & Vs$col == c]
  ybar <- wm(d$yihs, w); x1b <- wm(d$x1, w); wb <- wm(d$wealth, w)
  for (vn in c("yihs", "x1", "wealth")) add(5, cs, sprintf("mean of %s posted = weighted mean", vn), sv("bw", cs, "mean", vn), wm(d[[vn]], w))
  sy <- sqrt(ybar^2 + 1) / ybar
  # each elasticity: value and gradient in (the coefficients named)
  el <- list(
    el_x1 = list(val = b[["x1"]] * x1b * sy, g = c(x1 = x1b * sy)),
    el_ihsw = list(val = b[["ihsw"]] * wb / sqrt(wb^2 + 1) * sy, g = c(ihsw = wb / sqrt(wb^2 + 1) * sy)),
    el_lninc = list(val = b[["lninc"]] * sy, g = c(lninc = sy)),
    pc_2f1 = list(val = 100 * (sinh(asinh(ybar) + b[["2.f1"]]) / ybar - 1), g = c(`2.f1` = 100 * cosh(asinh(ybar) + b[["2.f1"]]) / ybar)),
    pc_3f1 = list(val = 100 * (sinh(asinh(ybar) + b[["3.f1"]]) / ybar - 1), g = c(`3.f1` = 100 * cosh(asinh(ybar) + b[["3.f1"]]) / ybar)))
  for (e in names(el)) {
    g <- el[[e]]$g
    vv <- sum(outer(names(g), names(g), Vectorize(function(a, c) g[[a]] * g[[c]] * Vm(a, c))))
    add(5, cs, sprintf("%s: Section 3.11's formula against nlcom", e), sv("bw", cs, "nlcom_b", "c1", e), el[[e]]$val)
    add(5, cs, sprintf("%s: delta-method variance against nlcom's", e), sv("bw", cs, "nlcom_V", e, e), vv)
  }
  # with c.x1#c.x2 and i.f1#c.x2: delta at the means
  cs <- paste0(wc, "_int")
  b <- bvec("bw", cs)
  Vs <- s[s$section == "bw" & s$case == cs & s$quantity == "V", ]
  x2b <- wm(d$x2, w)
  el <- list(
    el_x1 = list(val = (b[["x1"]] + b[["c.x1#c.x2"]] * x2b) * x1b * sy, g = c(x1 = x1b * sy, `c.x1#c.x2` = x2b * x1b * sy)),
    pc_2f1 = list(val = 100 * (sinh(asinh(ybar) + b[["2.f1"]] + b[["2.f1#c.x2"]] * x2b) / ybar - 1),
                  g = 100 * cosh(asinh(ybar) + b[["2.f1"]] + b[["2.f1#c.x2"]] * x2b) / ybar * c(`2.f1` = 1, `2.f1#c.x2` = x2b)))
  for (e in names(el)) {
    g <- el[[e]]$g
    vv <- sum(outer(names(g), names(g), Vectorize(function(a, c) g[[a]] * g[[c]] * Vm(a, c))))
    add(5, cs, sprintf("%s: Section 3.11's formula (delta at the means) against nlcom", e), sv("bw", cs, "nlcom_b", "c1", e), el[[e]]$val)
    add(5, cs, sprintf("%s: delta-method variance against nlcom's", e), sv("bw", cs, "nlcom_V", e, e), vv)
  }
}

# ---------------------------------------------------------------- item 6
pos <- function(cs) { x <- s[s$section == "lab" & s$case == cs & s$quantity == "position", ]; setNames(x$value, x$term) }
lab <- function(cs) { x <- s[s$section == "lab" & s$case == cs & s$quantity == "label", ]; setNames(x$strvalue, x$term) }
for (cs in c("f1f2", "full")) {
  p <- pos(cs); names(p) <- canon(names(p))
  cells <- c("2.f1#2.f2", "2.f1#3.f2", "3.f1#2.f2", "3.f1#3.f2")
  add(6, cs, "the non-reference cells come in the order (2,2), (2,3), (3,2), (3,3): f1's levels vary slowest",
      as.numeric(identical(order(p[cells]), 1:4)), 1)
  note_row(6, cs, "Stata's names in order", paste(names(p), collapse = "  "))
  note_row(6, cs, "Stata's labels", paste(lab(cs), collapse = " | "))
}
p <- pos("f2f1"); names(p) <- canon(names(p))
add(6, "f2f1", "i.f2#i.f1: f2's levels vary slowest (the term's first factor)",
    as.numeric(identical(order(p[c("2.f2#2.f1", "2.f2#3.f1", "3.f2#2.f1", "3.f2#3.f1")]), 1:4)), 1)
p <- pos("f1x2"); names(p) <- canon(names(p))
add(6, "f1x2", "i.f1#c.x2: levels in level order", as.numeric(identical(order(p[c("1.f1#c.x2", "2.f1#c.x2", "3.f1#c.x2")]), 1:3)), 1)

# ---------------------------------------------------------------- item 7
b <- bvec("fe", "fit")
note_row(7, "fit", "e(predict)", ss("fe", "fit", "predict_default"))
for (pr in c("default", "xb")) note_row(7, pr, "margins' prediction", paste(ss("fe", pr, "predict_label"), "|", ss("fe", pr, "expression")))
for (pr in c("xbu", "u")) {
  add(7, pr, sprintf("margins, predict(%s) is refused (rc 322)", pr), sv("fe", pr, "rc"), 322)
  add(7, pr, sprintf("margins, dydx(*) predict(%s) is refused (rc 322)", pr), sv("fe", pr, "rc_dydx"), 322)
}
mx1 <- mean(pn$x1); mx2 <- mean(pn$x2); mz <- mean(pn$z)
ame <- c(x1 = b[["x1"]] + b[["c.x1#c.x2"]] * mx2 + b[["c.x1#c.z"]] * mz, x2 = b[["x2"]] + b[["c.x1#c.x2"]] * mx1,
         z = b[["c.x1#c.z"]] * mx1, `2.fac` = b[["2.fac"]], `3.fac` = b[["3.fac"]])
for (pr in c("default", "xb")) for (cs in paste0(pr, c("_ame", "_mem"))) for (v in names(ame))
  add(7, cs, sprintf("%s of %s from the coefficients (no unit effects)", sub(".*_", "", cs), v), sv("fe", cs, "b", v), ame[[v]])
note_row(7, "default_ame", "dydx(z), z time-invariant with its main effect absorbed (o.z)",
         sprintf("Stata reports %.6f (se %.6f): b(x1#z) x mean(x1), the absorbed main effect of z taken as 0", sv("fe", "default_ame", "b", "z"), sv("fe", "default_ame", "se", "z")))
add(7, "fit", "mean of the unit effects u_i over the estimation sample is 0", sv("fe", "fit", "mean_u"), 0)
add(7, "fit", "mean of the linear prediction xb = mean of y", sv("fe", "fit", "mean_xb"), sv("fe", "fit", "mean_y"))
xbr <- b[["_cons"]] + b[["x1"]] * pn$x1 + b[["x2"]] * pn$x2 + b[["c.x1#c.x2"]] * pn$x1 * pn$x2 + b[["c.x1#c.z"]] * pn$x1 * pn$z
for (l in 1:3) {
  pm <- mean(xbr + if (l == 1) 0 else b[[paste0(l, ".fac")]])
  nm <- c("1bn.fac", "2.fac", "3.fac")[l]
  add(7, "default_pm", sprintf("margins fac, level %d = mean of xb with fac set (xb includes _cons, the average unit effect)", l), sv("fe", "default_pm", "b", nm), pm)
}
for (j in 1:3) {
  z0 <- c(-1, 0, 1)[j]
  nm <- c("x1:1bn._at", "x1:2._at", "x1:3._at")[j]
  add(7, "noest_cme", sprintf("dydx(x1) at z = %g, noestimcheck: b1 + b12 mean(x2) + b1z z", z0), sv("fe", "noest_cme", "b", nm),
      b[["x1"]] + b[["c.x1#c.x2"]] * mx2 + b[["c.x1#c.z"]] * z0)
  nmd <- c("x1:1bno._at", "x1:2o._at", "x1:3o._at")[j]
  note_row(7, "default_cme", sprintf("dydx(x1) at z = %g with the estimability check", z0),
           if (is.na(sv("fe", "default_cme", "b", nmd))) "not estimable (missing)" else sprintf("%.6f", sv("fe", "default_cme", "b", nmd)))
}

res <- do.call(rbind, rows)
con <- file(file.path(out, "x11_r_behavior.csv"), open = "wb"); utils::write.csv(res, con, row.names = FALSE); close(con)
options(width = 250)
for (it in sort(unique(res$item))) {
  x <- res[res$item == it, ]
  cmp <- x[!is.na(x$pass), ]
  cat(sprintf("\n==== item %d: %d comparisons, %d pass, %d fail; largest rel diff %.2e\n", it, nrow(cmp), sum(cmp$pass), sum(!cmp$pass),
              max(c(0, cmp$diff[cmp$pass & abs(cmp$expected) >= 1e-6]), na.rm = TRUE)))
  print(x[, c("case", "what", "stata", "expected", "diff", "pass", "note")], row.names = FALSE, right = FALSE, digits = 10)
}
validation_lib_check("x11_r_behavior.R")
