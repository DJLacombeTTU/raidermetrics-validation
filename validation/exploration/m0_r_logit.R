# m0_r_logit.R (scratch, M0 part 3): R's multinomial logit tools against Stata's mlogit
# Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
# written and run in jamovi_dev\m0_work, whose relative paths it keeps.
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" ..\m0_work\m0_r_logit.R
# Packages: nnet (R's own library), VGAM, sandwich, marginaleffects, haven from
# the validation library; nothing is installed.
.libPaths(c(normalizePath("../m0_work/rlib", winslash = "/"),
            normalizePath("../tools/r_validation_lib", winslash = "/"), .libPaths()))
suppressPackageStartupMessages({
  library(nnet); library(VGAM); library(sandwich); library(marginaleffects); library(haven)
})
for (p in c("nnet", "VGAM", "sandwich", "marginaleffects", "haven", "jmvcore"))
  if (p %in% rownames(installed.packages())) cat(p, as.character(packageVersion(p)), "\n")
options(width = 200)
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
mrel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1))   # Stata's mreldif

d <- as.data.frame(read_dta("validation/output/28_sim_multinomial.dta"))
labs <- c("Car", "Bus", "Train", "Walk")
d$y <- factor(labs[d$y4], levels = labs)
d$f <- factor(c("Low", "Middle", "High")[d$f1], levels = c("Low", "Middle", "High"))
st <- as.data.frame(read_dta("validation/output/28_stata_multinomial_results.dta"))
sv <- function(case, q, term = "") {
  r <- st[st$case == case & st$quantity == q & st$term == term, "value"]
  if (length(r) != 1) stop("no unique Stata value: ", case, " ", q, " ", term)
  r
}
# Stata's names in R's order: equations Bus, Train, Walk; (Intercept), x1, x2, Middle, High
snames <- as.vector(t(outer(labs[-1], c("_cons", "x1", "x2", "2.f1", "3.f1"), paste, sep = ":")))
sb <- function(case, q = "b") sapply(snames, function(t) sv(case, q, t))

X <- model.matrix(~ x1 + x2 + f, d)
Y <- sapply(labs, function(l) as.numeric(d$y == l))
n <- nrow(X); kp <- ncol(X); J <- length(labs)

# ---- a hand-written Newton reference (observed information = expected for the logit)
mn_fit <- function(X, Y, w = rep(1, nrow(X)), tol = 1e-13, base = 1) {
  J <- ncol(Y); kp <- ncol(X); eqs <- setdiff(seq_len(J), base)
  B <- matrix(0, kp, J)
  ll_of <- function(B) { E <- X %*% B; m <- apply(E, 1, max); sum(w * (rowSums(Y * E) - m - log(rowSums(exp(E - m))))) }
  for (it in 1:100) {
    E <- X %*% B; P <- exp(E - apply(E, 1, max)); P <- P / rowSums(P)
    g <- as.vector(crossprod(X, w * (Y - P))[, eqs])
    H <- matrix(0, kp * length(eqs), kp * length(eqs))
    for (a in seq_along(eqs)) for (b in seq_along(eqs)) {
      v <- w * P[, eqs[a]] * ((eqs[a] == eqs[b]) - P[, eqs[b]])
      H[(a - 1) * kp + 1:kp, (b - 1) * kp + 1:kp] <- crossprod(X, v * X)
    }
    step <- solve(H, g)
    l0 <- ll_of(B); t <- 1
    repeat { Bn <- B; Bn[, eqs] <- Bn[, eqs] + t * matrix(step, kp); if (ll_of(Bn) >= l0 - 1e-12 * abs(l0) || t < 1e-8) break; t <- t / 2 }
    B <- Bn
    if (sum(g * step) < tol^2 && max(abs(g)) < 1e-9) break
  }
  E <- X %*% B; P <- exp(E - apply(E, 1, max)); P <- P / rowSums(P)
  S <- do.call(cbind, lapply(eqs, function(j) X * (w * (Y[, j] - P[, j]))))
  list(B = B, V = solve(H), H = H, S = S, P = P, ll = ll_of(B), iter = it, grad = max(abs(colSums(S))), eqs = eqs)
}
ref <- mn_fit(X, Y)
cat("\nNewton reference: ll", format(ref$ll, digits = 16), "iterations", ref$iter, "max |gradient|", signif(ref$grad, 3), "\n")
bref <- as.vector(ref$B[, -1]); names(bref) <- snames
seref <- sqrt(diag(ref$V))
cat("Stata mlogit (default tolerances) against the Newton reference: b", signif(rel(sb("c_oim"), bref), 3),
    " se", signif(rel(sb("c_oim", "se"), seref), 3), " ll", signif(rel(sv("c_oim", "ll"), ref$ll), 3), "\n")

# ---- nnet::multinom
cat("\n==== nnet::multinom\n")
fit_nn <- multinom(y ~ x1 + x2 + f, data = d, trace = FALSE, Hess = TRUE)
print(coef(fit_nn))
cat("base level:", fit_nn$lev[1], "; convergence code", fit_nn$convergence, "; iterations (value) ", fit_nn$value, "\n")
bn <- as.vector(t(coef(fit_nn))); sen <- sqrt(diag(vcov(fit_nn)))
cat("defaults: b against the reference", signif(rel(bn, bref), 3), "; se", signif(rel(sen, seref), 3),
    "; against Stata: b", signif(rel(bn, sb("c_oim")), 3), " se", signif(rel(sen, sb("c_oim", "se")), 3), "\n")
cat("vcov() at the default fit against the reference inverse information (it is evaluated at the default estimate):", signif(rel(vcov(fit_nn), ref$V), 3), "\n")
fit_nn_t <- multinom(y ~ x1 + x2 + f, data = d, trace = FALSE, Hess = TRUE, maxit = 10000, abstol = 1e-300, reltol = 1e-16)
bnt <- as.vector(t(coef(fit_nn_t))); sent <- sqrt(diag(vcov(fit_nn_t)))
cat("tight (maxit 10000, abstol 1e-300, reltol 1e-16): convergence", fit_nn_t$convergence,
    "; b against the reference", signif(rel(bnt, bref), 3), "; se", signif(rel(sent, seref), 3),
    "; against Stata b", signif(rel(bnt, sb("c_oim")), 3), " se", signif(rel(sent, sb("c_oim", "se")), 3), "\n")
for (mx in c(100, 200, 500, 1000)) {
  f <- multinom(y ~ x1 + x2 + f, data = d, trace = FALSE, maxit = mx, reltol = 1e-16, abstol = 1e-300)
  cat(sprintf("  maxit %4d, reltol 1e-16: convergence %d, b against the reference %.3g\n", mx, f$convergence, rel(as.vector(t(coef(f))), bref)))
}
# Response rules
cat("\nresponse rules:\n")
tryn <- function(lab, expr) {
  r <- tryCatch(withCallingHandlers(expr, warning = function(w) { cat("  ", lab, "warning:", conditionMessage(w), "\n"); invokeRestart("muffleWarning") }),
                error = function(e) { cat("  ", lab, "error:", conditionMessage(e), "\n"); NULL })
  r
}
for (v in c("y_half", "y_gap", "y_neg", "y4")) {
  f <- tryn(v, multinom(as.formula(paste(v, "~ x1 + x2 + f")), data = d, trace = FALSE))
  if (!is.null(f)) cat("  ", v, ": levels", paste(f$lev, collapse = " "), "; b against y's", signif(rel(as.vector(t(coef(f))), bn), 3), "\n")
}
f2 <- tryn("two levels", multinom(factor(y2) ~ x1 + x2 + f, data = d, trace = FALSE))
if (!is.null(f2)) { cat("   two levels: coef "); print(coef(f2)) }
f2g <- glm(I(y2 == 2) ~ x1 + x2 + f, binomial, d); cat("   glm:", signif(rel(coef(f2), coef(f2g)), 3), "\n")
tryn("one level", multinom(factor(y_const) ~ x1 + x2 + f, data = d, trace = FALSE))
fe <- tryn("empty level", multinom(y ~ x1 + x2 + f, data = d[d$y != "Train", ], trace = FALSE))
if (!is.null(fe)) cat("   empty level: coefficient rows", paste(rownames(coef(fe)), collapse = " "), "\n")

# ---- VGAM
cat("\n==== VGAM::vglm(multinomial)\n")
fv0 <- vglm(y ~ x1 + x2 + f, multinomial, data = d)
cat("default refLevel: the linear predictors are", paste(colnames(predict(fv0)), collapse = ", "), "\n")
fv <- vglm(y ~ x1 + x2 + f, multinomial(refLevel = 1), data = d)
cat("refLevel = 1:", paste(colnames(predict(fv)), collapse = ", "), "\n")
cv <- coef(fv); bv <- as.vector(matrix(cv, ncol = J - 1, byrow = TRUE))
cat("coefficient names:", paste(head(names(cv), 6), collapse = " "), "...\n")
sev <- as.vector(matrix(sqrt(diag(vcov(fv))), ncol = J - 1, byrow = TRUE))
cat("defaults (epsilon", vglm.control()$epsilon, ", maxit", vglm.control()$maxit, "): b against the reference", signif(rel(bv, bref), 3),
    "; se", signif(rel(sev, seref), 3), "; iterations", fv@iter, "\n")
fvt <- vglm(y ~ x1 + x2 + f, multinomial(refLevel = 1), data = d, control = vglm.control(epsilon = 1e-14, maxit = 100))
bvt <- as.vector(matrix(coef(fvt), ncol = J - 1, byrow = TRUE))
sevt <- as.vector(matrix(sqrt(diag(vcov(fvt))), ncol = J - 1, byrow = TRUE))
cat("epsilon 1e-14: b against the reference", signif(rel(bvt, bref), 3), "; se", signif(rel(sevt, seref), 3), "; iterations", fvt@iter, "\n")
cat("observed against expected information: vglm's vcov (Fisher scoring, expected) against the reference's inverse observed information:",
    signif(rel(sevt, seref), 3), "\n")

# ---- sandwich
cat("\n==== sandwich\n")
for (obj in c("fit_nn", "fv")) {
  r1 <- tryCatch({ s <- estfun(get(obj)); paste("estfun: ", nrow(s), "x", ncol(s)) }, error = function(e) paste("estfun error:", conditionMessage(e)))
  r2 <- tryCatch({ s <- sandwich(get(obj)); paste("sandwich: ", nrow(s), "x", ncol(s)) }, error = function(e) paste("sandwich error:", conditionMessage(e)))
  r3 <- tryCatch({ s <- vcovCL(get(obj), cluster = ~ cluster_id); paste("vcovCL: ", nrow(s), "x", ncol(s)) }, error = function(e) paste("vcovCL error:", conditionMessage(e)))
  cat(obj, ":", r1, "|", r2, "|", r3, "\n")
}
# The sandwich by hand, from the reference's scores, against Stata
ord <- order(rep(seq_along(ref$eqs), each = kp))
Vr1 <- ref$V %*% crossprod(ref$S) %*% ref$V
cat("robust, by hand: multiplier 1", signif(rel(sqrt(diag(Vr1)), sb("c_robust", "se")), 3),
    "; n/(n-1)", signif(rel(sqrt(diag(Vr1) * n / (n - 1)), sb("c_robust", "se")), 3), "\n")
Sg <- rowsum(ref$S, d$cluster_id); G <- nrow(Sg)
Vc1 <- ref$V %*% crossprod(Sg) %*% ref$V
cat("clustered, by hand (G =", G, "): multiplier 1", signif(rel(sqrt(diag(Vc1)), sb("c_cluster", "se")), 3),
    "; G/(G-1)", signif(rel(sqrt(diag(Vc1) * G / (G - 1)), sb("c_cluster", "se")), 3), "\n")
if (TRUE) {
  cat("sandwich::sandwich(multinom, tight) against the hand sandwich (multiplier 1):", signif(rel(sandwich(fit_nn_t), Vr1), 3), " ; x n/(n-1) against Stata's robust SEs:", signif(rel(sqrt(diag(sandwich(fit_nn_t)) * n / (n - 1)), sb("c_robust", "se")), 3), "\n")
  vcl <- vcovCL(fit_nn_t, cluster = ~ cluster_id, type = "HC0")
  cat("sandwich::vcovCL(multinom, type = 'HC0') (default cadjust, G/(G-1)) against Stata's clustered SEs:", signif(rel(sqrt(diag(vcl)), sb("c_cluster", "se")), 3),
      "; vcovCL's default type (HC1 for this class?):", signif(rel(sqrt(diag(vcovCL(fit_nn_t, cluster = ~ cluster_id))), sb("c_cluster", "se")), 3), "\n")
  cat("vcov(multinom, tight) against the reference inverse information:", signif(rel(vcov(fit_nn_t), ref$V), 3), "\n")
}
# Weighted
refw <- mn_fit(X, Y, w = d$w)
Vw <- refw$V %*% crossprod(refw$S) %*% refw$V * n / (n - 1)
Sgw <- rowsum(refw$S, d$cluster_id); Vwc <- refw$V %*% crossprod(Sgw) %*% refw$V * G / (G - 1)
bw <- as.vector(refw$B[, -1])
cat("weighted: b against Stata", signif(rel(bw, sb("d_pw_robust")), 3), "; robust se n/(n-1)", signif(rel(sqrt(diag(Vw)), sb("d_pw_robust", "se")), 3),
    "; clustered se G/(G-1)", signif(rel(sqrt(diag(Vwc)), sb("d_pw_cluster", "se")), 3), "; ll", signif(rel(refw$ll, sv("d_pw_robust", "ll")), 3), "\n")
fnw <- multinom(y ~ x1 + x2 + f, data = d, weights = w, trace = FALSE, Hess = TRUE, maxit = 10000, reltol = 1e-16, abstol = 1e-300)
cat("multinom(weights = w): b against the weighted reference", signif(rel(as.vector(t(coef(fnw))), bw), 3),
    "; its model-based SE of [Bus]x1", signif(sqrt(diag(vcov(fnw)))[2], 6), "against Stata's weighted robust", signif(sv("d_pw_robust", "se", "Bus:x1"), 6), "\n")

# ---- inference and the tests
cat("\n==== tests\n")
wald <- function(b, V, idx) { b <- b[idx]; V <- V[idx, idx]; s <- drop(t(b) %*% solve(V, b)); c(chi2 = s, df = length(idx), p = pchisq(s, length(idx), lower.tail = FALSE)) }
ix <- function(term) which(sub("^[^:]*:", "", snames) %in% term)
Vs <- list(oim = ref$V, robust = Vr1 * n / (n - 1), cluster = Vc1 * G / (G - 1))
for (s in names(Vs)) {
  for (tt in list(list("x1", "x1"), list(c("2.f1", "3.f1"), "f1"))) {
    w1 <- wald(bref, Vs[[s]], ix(tt[[1]]))
    cat(sprintf("  %-8s Wald %-3s chi2(%d) = %.10f against Stata %.10f: %.3g; p %.3g against %.3g\n", s, tt[[2]], w1[2], w1[1],
                sv(paste0("g_", s, "_wald_", tt[[2]]), "chi2"), rel(w1[1], sv(paste0("g_", s, "_wald_", tt[[2]]), "chi2")), w1[3], sv(paste0("g_", s, "_wald_", tt[[2]]), "p")))
  }
  # combining Bus and Train: every slope equal
  sl <- c("x1", "x2", "2.f1", "3.f1")
  R <- t(sapply(sl, function(t) { r <- numeric(length(snames)); r[snames == paste0("Bus:", t)] <- 1; r[snames == paste0("Train:", t)] <- -1; r }))
  rb <- R %*% bref; ch <- drop(t(rb) %*% solve(R %*% Vs[[s]] %*% t(R), rb))
  cat(sprintf("  %-8s Wald combine Bus, Train chi2(4) = %.10f against Stata %.10f: %.3g\n", s, ch, sv(paste0("g_", s, "_wald_comb23"), "chi2"),
              rel(ch, sv(paste0("g_", s, "_wald_comb23"), "chi2"))))
}
# LR: nested fits
llf <- function(Xm) mn_fit(Xm, Y)$ll
lr_x1 <- 2 * (ref$ll - llf(X[, colnames(X) != "x1"]))
lr_f1 <- 2 * (ref$ll - llf(X[, !grepl("^f", colnames(X))]))
cat(sprintf("  LR x1 %.10f against Stata %.10f: %.3g; LR f1 %.10f against %.10f: %.3g\n", lr_x1, sv("g_oim_lr_x1", "chi2"), rel(lr_x1, sv("g_oim_lr_x1", "chi2")),
            lr_f1, sv("g_oim_lr_f1", "chi2"), rel(lr_f1, sv("g_oim_lr_f1", "chi2"))))
# LR combine Bus and Train: the constrained fit, by a design with shared slopes
# (equations Bus and Train share the slope block; intercepts separate)
lr_comb <- function(Y, X) {
  # parameters: Bus intercept, Train intercept, Walk (kp), shared slopes (kp - 1)
  kp <- ncol(X)
  th2B <- function(th) cbind(0, c(th[1], th[kp + 3:(kp + 1)]), c(th[2], th[kp + 3:(kp + 1)]), th[3:(kp + 2)])
  nll <- function(th) { E <- X %*% th2B(th); m <- apply(E, 1, max); -sum(rowSums(Y * E) - m - log(rowSums(exp(E - m)))) }
  o <- optim(rep(0, 2 * kp + 1), nll, method = "BFGS", control = list(maxit = 10000, reltol = 1e-16))
  # polish with Newton on a numerical Hessian of the closed-form gradient
  -o$value
}
llc <- lr_comb(Y, X)
cat(sprintf("  LR combine Bus, Train: %.10f against Stata's lrtest %.10f: %.3g\n", 2 * (ref$ll - llc), sv("g_oim_lr_comb23", "chi2"),
            rel(2 * (ref$ll - llc), sv("g_oim_lr_comb23", "chi2"))))

# ---- marginaleffects
cat("\n==== marginaleffects\n")
sm <- st[st$case == "e_oim_ame", ]
cat("Stata margins, dydx(*) column names:", paste(unique(sm$term)[1:8], collapse = " "), "...\n")
for (nd in c("fdforward", "richardson")) {
  t0 <- Sys.time()
  a <- tryCatch(avg_slopes(fit_nn_t, numderiv = nd), error = function(e) { cat("avg_slopes(multinom):", conditionMessage(e), "\n"); NULL })
  if (is.null(a)) next
  a <- as.data.frame(a)
  if (nd == "fdforward") { cat("layout (columns):", paste(names(a), collapse = " "), "\n"); print(head(a[, intersect(c("group", "term", "contrast", "estimate", "std.error"), names(a))], 6)) }
  # Stata's names: "<term>:<j>._predict" or "<j>._predict#<term>"; matched below by term and outcome
  key_r <- paste(a$group, ifelse(a$term == "f", ifelse(grepl("Middle", a$contrast), "2.f1", "3.f1"), a$term))
  out_idx <- match(a$group, labs)
  sname <- function(term, j) {
    cands <- unique(sm$term)
    hit <- cands[grepl(paste0("(^|[:#])", gsub(".", "\\.", term, fixed = TRUE), "($|[:#])"), cands) & grepl(paste0("(^|[:#])", j, "(bn|b)?\\._predict"), cands)]
    if (length(hit) != 1) NA_character_ else hit
  }
  tt <- ifelse(a$term == "f", ifelse(grepl("Middle", a$contrast), "2.f1", "3.f1"), a$term)
  nm <- mapply(sname, tt, out_idx)
  sb_ <- sapply(nm, function(t) if (is.na(t)) NA else sv("e_oim_ame", "b", t))
  ss_ <- sapply(nm, function(t) if (is.na(t)) NA else sv("e_oim_ame", "se", t))
  cat(sprintf("numderiv = %s: %d rows, %d matched; estimates %.3g, SEs %.3g from Stata's margins; %.1f s\n", nd, nrow(a), sum(!is.na(nm)),
              rel(a$estimate, sb_), rel(a$std.error, ss_), as.numeric(Sys.time() - t0, units = "secs")))
  sums <- tapply(a$estimate, tt, sum); cat("  sums across outcomes:", paste(signif(sums, 3), collapse = " "), "\n")
}
av <- tryCatch(avg_slopes(fvt), error = function(e) paste("error:", conditionMessage(e)))
cat("avg_slopes(vglm):", if (is.character(av)) av else paste(nrow(av), "rows; columns", paste(names(av), collapse = " ")), "\n")

# ---- the margins by formula (derivatives in closed form; the delta-method
# Jacobian by numDeriv's Richardson extrapolation), against Stata's margins
cat("\n==== margins by formula against Stata\n")
suppressPackageStartupMessages(library(numDeriv))
Pof <- function(B, X) { E <- X %*% B; E <- exp(E - apply(E, 1, max)); E / rowSums(E) }
marg <- function(th, X, w) {
  B <- cbind(0, matrix(th, kp)); W <- sum(w)
  P <- Pof(B, X)
  ame <- c(); for (v in c(2, 3)) ame <- c(ame, colSums(w * P * (matrix(B[v, ], n, J, byrow = TRUE) - rowSums(P * matrix(B[v, ], n, J, byrow = TRUE)))) / W)
  for (lv in c(4, 5)) { X1 <- X; X1[, 4:5] <- 0; X1[, lv] <- 1; X0 <- X; X0[, 4:5] <- 0; ame <- c(ame, colSums(w * (Pof(B, X1) - Pof(B, X0))) / W) }
  xb <- colSums(w * X) / W; pb <- drop(Pof(B, matrix(xb, 1)))
  mem <- c(); for (v in c(2, 3)) mem <- c(mem, pb * (B[v, ] - sum(pb * B[v, ])))
  for (lv in c(4, 5)) { x1 <- xb; x1[4:5] <- 0; x1[lv] <- 1; x0 <- xb; x0[4:5] <- 0; mem <- c(mem, drop(Pof(B, matrix(x1, 1)) - Pof(B, matrix(x0, 1)))) }
  pm <- c(); for (lv in c(0, 4, 5)) { X1 <- X; X1[, 4:5] <- 0; if (lv) X1[, lv] <- 1; pm <- c(pm, colSums(w * Pof(B, X1)) / W) }
  c(ame, mem, pm)
}
labs_m <- c(paste0(rep(c("x1", "x2", "2.f1", "3.f1"), each = J), ":", 1:J))
st_m <- function(case, q) {
  am <- sapply(labs_m, function(l) { t <- strsplit(l, ":")[[1]]; nm <- unique(st$term[st$case == case & grepl(paste0("^", gsub(".", "\\.", t[1], fixed = TRUE), ":", t[2], "(bn|b)?\\._predict$"), st$term)]); sv(case, q, nm) })
  am
}
st_pm <- function(case, q) {
  unlist(lapply(c("1bn.f1", "2.f1", "3.f1"), function(f) sapply(1:J, function(j) { nm <- unique(st$term[st$case == case & grepl(paste0("^", j, "(bn|b)?\\._predict#", gsub(".", "\\.", f, fixed = TRUE), "$"), st$term)]); sv(case, q, nm) })))
}
for (cs in list(list(tag = "oim", th = bref, V = ref$V, w = rep(1, n)), list(tag = "cluster", th = bref, V = Vc1 * G / (G - 1), w = rep(1, n)),
                list(tag = "pw_cluster", th = bw, V = Vwc, w = d$w))) {
  m <- marg(cs$th, X, cs$w); Jm <- jacobian(function(t) marg(t, X, cs$w), cs$th)
  se <- sqrt(diag(Jm %*% cs$V %*% t(Jm)))
  ia <- 1:16; im <- 17:32; ip <- 33:44
  cat(sprintf("  %-10s AME: estimates %.3g, SEs %.3g | MEM: %.3g, %.3g | predictive margins: %.3g, %.3g\n", cs$tag,
              rel(m[ia], st_m(paste0("e_", cs$tag, "_ame"), "b")), rel(se[ia], st_m(paste0("e_", cs$tag, "_ame"), "se")),
              rel(m[im], st_m(paste0("e_", cs$tag, "_mem"), "b")), rel(se[im], st_m(paste0("e_", cs$tag, "_mem"), "se")),
              rel(m[ip], st_pm(paste0("e_", cs$tag, "_pm"), "b")), rel(se[ip], st_pm(paste0("e_", cs$tag, "_pm"), "se"))))
}
# Relative risk ratios
rr <- exp(bref); cat(sprintf("  rrr: exp(b) against Stata %.3g; SE exp(b) se against Stata %.3g\n", rel(rr, sb("a_rrr")), rel(rr * seref, sb("a_rrr", "se"))))
# estat ic
q <- length(bref)
cat(sprintf("  AIC %.10f against estat ic %.10f; BIC %.10f against %.10f\n", -2 * ref$ll + 2 * q, sv("f_unw", "AIC"), -2 * ref$ll + q * log(n), sv("f_unw", "BIC")))
cat(sprintf("  weighted estat ic: AIC %.10f (from the pseudo log likelihood %.10f)\n", sv("f_pw", "AIC"), refw$ll))

save.image("../m0_work/m0_r_logit.RData")
cat("\nloaded namespaces:", paste(sort(loadedNamespaces()), collapse = " "), "\n")
