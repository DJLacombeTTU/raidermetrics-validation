# 23b_r_genordered_edge.R
#
# R references for the generalized ordered model's edge cases (ORDINAL_SPEC.md,
# Section 1, Perfect prediction, and Section 5, test 4), as in script 23:
# ordinal::clm(nominal = ) at gradTol = relTol = 1e-12, with the OIM variance
# vcov(clm), each identified fit checked against an analytic gradient written
# here (below 1e-9). It shares no code with the package. The cases and their
# data are those of script 21b (whose header lists them):
#   identified (numeric references): comb2_x1, nc1_x1, nc2_x1e5, cross, cross2;
#   separated (behavior: clm's convergence code and message, the largest
#   coefficient, the gradient): gsep_x_low_npl, gsep_x_low_full,
#   gsep_f_mid_npl, gsep_f_mid_full, f_mid_factor, neg150, comb2.
# For every fit it also records the count of rows with a negative predicted
# probability for some category, from the estimates by the formula
# P_m = F(kappa_m - x'b_m) - F(kappa_{m-1} - x'b_{m-1}).
# Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/23b_r_genordered_edge.R
#
# Reads  validation/data/sim_ordinal.dta and validation/data/sim_ordinal_npo.dta
# Writes validation/reference/r_ordreg_gen_edge.rds: a data frame (case, data,
#        model "clm", link, se_type "oim", weights "none", block, term, col,
#        quantity, value, strvalue): block coef (b and se for eq<j>:<term>
#        and eq<j>:_cons = -kappa_j, script 22's names), block fit (N, ll,
#        convergence, max_gradient, n_negative, iterations) and block msg
#        (clm's message, in strvalue), with the package versions in
#        attr(, "versions"). An existing file is never overwritten (CLAUDE.md,
#        hard rule 1); RAIDERMETRICS_REF_DIR redirects the output for a dry
#        run outside the repository.
# Validation-only dependencies: haven from the validation library, and
# ordinal, from the validation library at the pinned versions
# (validation/r_validation_lib.R; its namespace check runs before the file
# is written).

source("validation/r_validation_lib.R")
validation_lib_use("Script 23b", c("haven", "ordinal"))
for (p in c("haven", "ordinal"))
  if (!requireNamespace(p, quietly = TRUE)) stop("Script 23b needs the ", p, " package.")
versions <- c(R = paste(R.version$major, R.version$minor, sep = "."),
              ordinal = as.character(packageVersion("ordinal")), haven = as.character(packageVersion("haven")))
ref_dir <- Sys.getenv("RAIDERMETRICS_REF_DIR", "validation/reference")
target <- file.path(ref_dir, "r_ordreg_gen_edge.rds")
if (file.exists(target)) stop("Reference file exists and is never overwritten: ", target)

# Data: the columns of script 21b, built the same way
read_dta <- function(path) as.data.frame(haven::read_dta(path))
d <- read_dta("validation/data/sim_ordinal.dta")
stopifnot(nrow(d) == 2000)
f1c <- as.integer(d$f1)
d$f1_2 <- as.numeric(f1c == 2)
d$f1_3 <- as.numeric(f1c == 3)
f_mid <- ifelse(d$y_ord == 3 & d$x1 > 1, 4L, f1c)
d$fm2 <- as.numeric(f_mid == 2)
d$fm3 <- as.numeric(f_mid == 3)
d$fm4 <- as.numeric(f_mid == 4)
d$x_low <- ifelse(d$y_ord == 1, -10 + d$x1 / 10, d$x1)
d$y_c2 <- ifelse(d$x1 + d$x2 < -2.2, 1, pmax(d$y_ord, 2))
u2 <- stats::pnorm(d$x2)
r1 <- stats::plogis(2.2 + 1.5 * d$x1)
r2 <- pmin(r1, stats::plogis(1.0 + 0.5 * d$x1))
r3 <- pmin(r2, stats::plogis(-0.5 - 0.5 * d$x1))
r4 <- pmin(r3, stats::plogis(-2.2 - 1.5 * d$x1))
d$y_cross2 <- 1 + (u2 < r1) + (u2 < r2) + (u2 < r3) + (u2 < r4)
nc <- rbind(d[1, ], d)
nc$x1[1] <- 120
nc$y_ord[1] <- 5
nc$x1e5 <- nc$x1 * 1e5
npo <- read_dta("validation/data/sim_ordinal_npo.dta")
stopifnot(nrow(npo) == 2000)
fn <- as.integer(npo$f1)
npo$f1_2 <- as.numeric(fn == 2)
npo$f1_3 <- as.numeric(fn == 3)
u_c <- stats::pnorm(npo$x1)
q1 <- stats::plogis(2.2 + 1.5 * npo$x2)
q2 <- pmin(q1, stats::plogis(1.0 + 0.5 * npo$x2))
q3 <- pmin(q2, stats::plogis(-0.5 - 0.5 * npo$x2))
q4 <- pmin(q3, stats::plogis(-2.2 - 1.5 * npo$x2))
npo$y_cross <- 1 + (u_c < q1) + (u_c < q2) + (u_c < q3) + (u_c < q4)
n150 <- npo[1:150, ]

# Canonical names (script 22's): column -> term
canon <- c(x1 = "x1", x2 = "x2", x1e5 = "x1e5", x_low = "x_low", f1_2 = "2.f1", f1_3 = "3.f1",
           fm2 = "fm2", fm3 = "fm3", fm4 = "fm4")
# case: data, outcome, parallel columns, varying columns, identified?
cases <- list(
  gsep_x_low_npl = list("ord", d, "y_ord", c("x2", "f1_2", "f1_3"), "x_low", FALSE),
  gsep_x_low_full = list("ord", d, "y_ord", character(0), c("x_low", "x2", "f1_2", "f1_3"), FALSE),
  gsep_f_mid_npl = list("ord", d, "y_ord", c("x1", "x2"), c("fm2", "fm3", "fm4"), FALSE),
  gsep_f_mid_full = list("ord", d, "y_ord", character(0), c("x1", "x2", "fm2", "fm3", "fm4"), FALSE),
  f_mid_factor = list("ord", d, "y_ord", c("x1", "x2"), c("fm2", "fm3", "fm4"), FALSE),
  comb2 = list("ord", d, "y_c2", c("f1_2", "f1_3"), c("x1", "x2"), FALSE),
  comb2_x1 = list("ord", d, "y_c2", c("x2", "f1_2", "f1_3"), "x1", TRUE),
  cross2 = list("ord", d, "y_cross2", character(0), "x1", TRUE),
  nc1_x1 = list("ord", nc, "y_ord", c("x2", "f1_2", "f1_3"), "x1", TRUE),
  nc2_x1e5 = list("ord", nc, "y_ord", c("x2", "f1_2", "f1_3"), "x1e5", TRUE),
  cross = list("npo", npo, "y_cross", character(0), "x2", TRUE),
  neg150 = list("npo", n150, "y_ord", character(0), c("x1", "x2", "f1_2", "f1_3"), FALSE))
# f_mid_factor in script 21b is i.f_mid with levels 2, 3 and 4 varying; here
# the same columns, named as Stata's levels
canon_fmid <- c(fm2 = "2.f_mid", fm3 = "3.f_mid", fm4 = "4.f_mid")

ctl <- ordinal::clm.control(gradTol = 1e-12, relTol = 1e-12, maxIter = 200, convergence = "silent")

# The analytic gradient of the log likelihood in the equation layout psi =
# (b_1, kappa_1, ..., b_E, kappa_E), b_j over the columns cols
analytic_gradient <- function(psi, X, y, J, link) {
  k <- ncol(X)
  E <- J - 1
  B <- t(vapply(seq_len(E), function(j) psi[(j - 1) * (k + 1) + seq_len(k)], numeric(k)))
  if (k == 1) B <- matrix(B, E, 1)
  kappa <- psi[(seq_len(E) - 1) * (k + 1) + k + 1]
  L <- matrix(kappa, nrow(X), E, byrow = TRUE) - X %*% t(B)
  ext <- cbind(-Inf, L, Inf)
  n <- length(y)
  u <- ext[cbind(seq_len(n), y + 1)]
  l <- ext[cbind(seq_len(n), y)]
  Fn <- if (link == "logit") stats::plogis else stats::pnorm
  fn <- function(t) ifelse(is.finite(t), if (link == "logit") stats::dlogis(t) else stats::dnorm(t), 0)
  P <- Fn(u) - Fn(l)
  g <- numeric(length(psi))
  for (j in seq_len(E)) {
    cu <- (y == j) * fn(u) / P
    cl <- (y == j + 1) * fn(l) / P
    g[(j - 1) * (k + 1) + seq_len(k)] <- -colSums(X * (cu - cl))
    g[(j - 1) * (k + 1) + k + 1] <- sum(cu - cl)
  }
  list(g = g, P_all = function() {
    Fm <- cbind(0, Fn(L), 1)
    Fm[, -1] - Fm[, -ncol(Fm)]
  })
}

rows_of <- function(case, data_name, link, block, term, quantity, value, strvalue = "") {
  data.frame(case = case, data = data_name, model = "clm", link = link, se_type = "oim", weights = "none",
             block = block, term = term, col = "", quantity = quantity, value = as.numeric(value),
             strvalue = strvalue, stringsAsFactors = FALSE)
}

out <- list()
for (link in c("logit", "probit")) for (nm in names(cases)) {
  cs <- cases[[nm]]
  dd <- cs[[2]]
  P <- cs[[4]]
  N <- cs[[5]]
  cols <- c(P, N)
  nmap <- canon[cols]
  if (nm == "f_mid_factor") nmap[names(canon_fmid)] <- canon_fmid
  y <- as.integer(dd[[cs[[3]]]])
  J <- max(y)
  stopifnot(identical(sort(unique(y)), seq_len(J)))
  df <- data.frame(yf = factor(y), dd[, cols, drop = FALSE])
  fml <- if (length(P)) stats::as.formula(paste("yf ~", paste(P, collapse = " + "))) else yf ~ 1
  nom <- stats::as.formula(paste("~", paste(N, collapse = " + ")))
  msgs <- character(0)
  fit <- withCallingHandlers(
    tryCatch(ordinal::clm(fml, nominal = nom, data = df, link = link, control = ctl), error = function(e) e),
    warning = function(w) { msgs <<- c(msgs, conditionMessage(w)); invokeRestart("muffleWarning") })
  if (inherits(fit, "error")) {
    msgs <- c(msgs, conditionMessage(fit))
    out[[length(out) + 1]] <- rbind(rows_of(nm, cs[[1]], link, "fit", "", "fitted", 0),
                                    rows_of(nm, cs[[1]], link, "msg", "", paste0("line", seq_along(msgs)), NA, msgs))
    cat(sprintf("%-7s %-16s clm error: %s\n", link, nm, paste(msgs, collapse = " | ")))
    next
  }
  if (length(fit$message)) msgs <- c(msgs, fit$message)
  # psi = A theta, in the equation layout over cols; then script 22's eq form
  th <- names(coef(fit))
  k <- length(cols)
  E <- J - 1
  A <- matrix(0, E * (k + 1), length(th), dimnames = list(NULL, th))
  cut_names <- paste0(seq_len(E), "|", seq_len(E) + 1)
  for (p in th) {
    if (p %in% cut_names) {
      A[(match(p, cut_names) - 1) * (k + 1) + k + 1, p] <- 1
    } else if (grepl("^[0-9]+\\|[0-9]+\\.", p)) {
      j <- match(sub("\\..*$", "", p), cut_names)
      v <- sub("^[0-9]+\\|[0-9]+\\.", "", p)
      if (v == "(Intercept)") A[(j - 1) * (k + 1) + k + 1, p] <- 1 else A[(j - 1) * (k + 1) + match(v, cols), p] <- -1
    } else {
      for (j in seq_len(E)) A[(j - 1) * (k + 1) + match(p, cols), p] <- 1
    }
  }
  stopifnot(all(rowSums(abs(A)) == 1))
  psi <- drop(A %*% coef(fit))
  X <- as.matrix(dd[, cols, drop = FALSE])
  ag <- analytic_gradient(psi, X, y, J, link)
  g_theta <- drop(t(A) %*% ag$g)
  gmax <- max(abs(g_theta))
  # The check is on the gradient in standardized units, d ll / d (b s) =
  # (d ll / d b) / s with s the column's standard deviation (1 for a
  # threshold), so that rescaling a column (nc2's x1 x 1e5) does not change it
  s_psi <- rep(c(apply(X, 2, stats::sd), 1), E)
  s_theta <- apply(abs(A) * s_psi, 2, max)
  gmax_std <- max(abs(g_theta / s_theta))
  Pall <- ag$P_all()
  n_neg <- sum(apply(Pall < 0, 1, any))
  V <- tryCatch(stats::vcov(fit), error = function(e) NULL)
  se <- if (is.null(V) || anyNA(V)) rep(NA_real_, length(psi)) else sqrt(pmax(diag(A %*% V %*% t(A)), 0))
  # eq<j>:term for b_j, eq<j>:_cons = -kappa_j
  terms <- unlist(lapply(seq_len(E), function(j) c(paste0("eq", j, ":", nmap[cols]), paste0("eq", j, ":_cons"))))
  sgn <- rep(c(rep(1, k), -1), E)
  r <- rbind(rows_of(nm, cs[[1]], link, "coef", terms, "b", sgn * psi),
             rows_of(nm, cs[[1]], link, "coef", terms, "se", se),
             rows_of(nm, cs[[1]], link, "fit", "", c("fitted", "N", "ll", "convergence", "max_gradient", "max_gradient_std",
                                                     "n_negative", "iterations"),
                     c(1, length(y), fit$logLik, fit$convergence$code, gmax, gmax_std, n_neg, fit$niter[1])))
  if (length(msgs)) r <- rbind(r, rows_of(nm, cs[[1]], link, "msg", "", paste0("line", seq_along(msgs)), NA, msgs))
  # An identified case is a reference only when clm converged (code 0) with
  # the standardized gradient below 1e-9; otherwise it is recorded, marked
  # reference = 0, and judged against Stata's lf2 fit alone
  usable <- cs[[6]] && fit$convergence$code == 0 && gmax_std < 1e-9
  r <- rbind(r, rows_of(nm, cs[[1]], link, "fit", "", "reference", as.numeric(usable)))
  out[[length(out) + 1]] <- r
  cat(sprintf("%-7s %-16s convergence %s, %d iterations, max|gradient| %.2e (standardized %.2e), ll %.10f, largest |b| %.4g, n_negative %d, reference %s%s\n",
              link, nm, fit$convergence$code, fit$niter[1], gmax, gmax_std, fit$logLik, max(abs(psi[-((seq_len(E) - 1) * (k + 1) + k + 1)])),
              n_neg, usable, if (length(msgs)) paste0(" | ", paste(msgs, collapse = " | ")) else ""))
}
res <- do.call(rbind, out)
attr(res, "versions") <- versions
validation_lib_check("Script 23b")
saveRDS(res, target)
cat("Wrote", target, "(", nrow(res), "rows ); versions:", paste(names(versions), versions, collapse = ", "), "\n")
