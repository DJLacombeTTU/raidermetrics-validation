# 27_r_readme_defaults.R
#
# The README's "Relation to R defaults" tables for Binary and Ordered
# Regression (CONVENTIONS 6.2): every R entry, run on the bundled data, and a
# check that the README shows each one exactly as computed here. Run from the
# repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/27_r_readme_defaults.R
#
# Reads  validation/data/sim_binary.csv and validation/data/sim_ordinal.csv
#        (exact doubles; the bundled datasets' columns), and R_EQUIVALENTS.md
#        (from 1.5.0 the tables are there: D5b moved "Relation to R defaults"
#        out of the README word for word, so "the README" below means that
#        section, which now ends at "## For developers"; the output is
#        unchanged)
# Writes validation/output/27_r_readme_defaults.csv (LF endings): one row per
#        entry (table, id, what, value at full precision or the message
#        text, the text the README shows, and whether it was found in that
#        table), in the folder named by RAIDERMETRICS_REF_DIR instead when it
#        is set (a rerun, which leaves the committed file untouched)
# Each entry is computed from R's default and compared with the module's
# value from binreg_fit() or ordreg_fit() in this repository's R/ (loaded
# with pkgload); the module's values agree with Stata's references under
# CONVENTIONS 7 (scripts 17 and 24). The rows on separation and perfect
# prediction use variables built here from the data, as the README says.
# The script stops if any entry's text is missing from its table, naming it.
# Validation-only dependencies (not in DESCRIPTION): pkgload, sandwich,
# ordinal, marginaleffects, brant and fixest, all from the R validation
# library at the versions in validation/r_validation_packages.csv (built by
# validation/00_setup_r_validation_lib.R): the folder named by
# RM_VALIDATION_LIB when it is set, otherwise ../tools/r_validation_lib from
# the repository root. MASS is R's recommended package. A missing package or
# version stops the script. At the end, every loaded namespace is checked
# against the library's rules (validation_lib_check(), in
# validation/r_validation_lib.R).

source("validation/r_validation_lib.R")
pkgs <- c("pkgload", "sandwich", "ordinal", "marginaleffects", "brant", "fixest")
validation_lib_use("Script 27", pkgs)
suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
suppressMessages({
  library(sandwich); library(ordinal); library(MASS); library(marginaleffects); library(fixest)
})
ver <- function(p) as.character(packageVersion(p))
cat("Script 27: R", format(getRversion()), "| MASS", ver("MASS"), "| sandwich", ver("sandwich"),
    "| ordinal", ver("ordinal"), "| marginaleffects", ver("marginaleffects"), "| brant", ver("brant"),
    "| fixest", ver("fixest"), "\n")

# ---- Helpers ----------------------------------------------------------------

rd <- function(a, b) max(abs(a - b) / abs(b))
# "$1.9 \times 10^{-9}$", the README's form for a relative difference
sci <- function(x, digits = 1) {
  e <- floor(log10(x)); m <- round(x / 10^e, digits)
  if (m >= 10) { m <- m / 10; e <- e + 1 }
  sprintf("$%s \\times 10^{%d}$", formatC(m, format = "f", digits = digits), e)
}
f <- function(x, d, big = ",") formatC(x, format = "f", digits = d, big.mark = big)
rng <- function(x, d = 4) paste(f(min(x), d), "to", f(max(x), d))
minus <- function(s) sub("^-", "\u2212", s)
# Errors and warnings of an expression, with its value
catch <- function(expr) {
  w <- character(0); e <- NA_character_; v <- NULL
  v <- withCallingHandlers(tryCatch(expr, error = function(err) { e <<- conditionMessage(err); NULL }),
                           warning = function(x) { w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning") })
  list(value = v, error = e, warnings = unique(w))
}
rows <- list()
rec <- function(table, id, what, value, shown) {
  rows[[length(rows) + 1]] <<- data.frame(table = table, id = id, what = what,
                                          value = if (is.numeric(value)) sprintf("%.17g", value) else as.character(value),
                                          readme = shown, stringsAsFactors = FALSE)
}
need <- function(ok, what) if (!isTRUE(ok)) stop("Script 27: ", what)
lev <- c("Low income", "Middle income", "High income")

# ---- Binary regression ------------------------------------------------------

B <- "binary"
b <- read.csv("validation/data/sim_binary.csv")
b$f1 <- factor(b$f1, levels = lev)
n <- nrow(b)
fml <- ybin ~ x1 + x2 + f1
tight <- glm.control(epsilon = 1e-14, maxit = 100)
m <- function(...) binreg_fit(b, "ybin", c("x1", "x2"), "f1", ...)
m_oim <- m(); m_poim <- m(link = "probit"); m_rob <- m(seType = "robust"); m_prob <- m(link = "probit", seType = "robust")
m_cl <- m(seType = "cluster", cluster = "cluster_id"); m_pcl <- m(link = "probit", seType = "cluster", cluster = "cluster_id")
m_wrob <- m(seType = "robust", weights = "w"); m_wcl <- m(seType = "cluster", cluster = "cluster_id", weights = "w")
se <- function(x) x$coefs$se
gl <- glm(fml, binomial, b, control = tight)
gp <- glm(fml, binomial("probit"), b, control = tight)

rec(B, "versions", "package versions", "", sprintf("sandwich %s, marginaleffects %s, fixest %s", ver("sandwich"), ver("marginaleffects"), ver("fixest")))
rec(B, "n", "rows", n, f(n, 0))
r <- catch(glm(I(ybin + 1) ~ x1 + x2 + f1, binomial, b))
r2 <- catch(glm(I(ybin + (x1 > 1.5)) ~ x1 + x2 + f1, binomial, b))
need(identical(r$error, r2$error), "1/2 and 0/1/2 give different errors")
rec(B, "coded12", "glm(), outcome 1/2 and 0/1/2: error", r$error, r$error)
r <- catch(f3 <- glm(f1 ~ x1 + x2, binomial, b))
gc <- glm(I(f1 != "Low income") ~ x1 + x2, binomial, b)
need(is.na(r$error) && !length(r$warnings) && max(abs(coef(f3) - coef(gc))) == 0, "three-level factor outcome")
rec(B, "factor3", "glm(), three-level factor: no warning, coefficients identical to the collapsed outcome", 0,
    "the coefficients are identical to those of the collapsed outcome")
gf <- glm(factor(ybin_f) ~ x1 + x2 + f1, binomial, b, control = tight)
need(identical(levels(factor(b$ybin_f)), c("No", "Yes")) && max(abs(coef(gf) - coef(gl))) == 0, "two-level factor outcome")
rec(B, "factor2", "glm(), ybin_f: event Yes, coefficients equal to ybin's", 0, "the coefficients equal those of `ybin` exactly")
rec(B, "probit_vcov", "probit vcov() SE / module model-based SE", rng(sqrt(diag(vcov(gp))) / se(m_poim)),
    paste("SEs", rng(sqrt(diag(vcov(gp))) / se(m_poim)), "times the module's model-based SEs"))
gl2 <- glm(fml, binomial, b, start = coef(gl), control = tight)
x1 <- rd(sqrt(diag(vcov(gl))), se(m_oim)); x2 <- rd(sqrt(diag(vcov(gl2))), se(m_oim))
rec(B, "logit_vcov", "logit vcov() SE rel. diff., and after a refit from its own estimate", paste(x1, x2),
    sprintf("the SEs agree within %s, and within %s after refitting", sci(x1), sci(x2)))
need(formals(sandwich:::vcovHC.default)$type[[2]] == "HC3", "vcovHC's default type is not HC3")
rec(B, "hc3", "vcovHC() default SE / module robust SE", rng(sqrt(diag(vcovHC(gl))) / se(m_rob)),
    paste("SEs", rng(sqrt(diag(vcovHC(gl))) / se(m_rob)), "times the module's robust SEs (logit)"))
hc1 <- sqrt(diag(vcovHC(gl, type = "HC1"))) / se(m_rob)
need(f(min(hc1), 4) == f(max(hc1), 4), "HC1 ratio varies")
rec(B, "hc1", "vcovHC(HC1) SE / module robust SE", f(hc1[1], 4), paste0(f(hc1[1], 4), " times"))
rec(B, "hc0", "vcovHC(HC0) * n/(n-1) rel. diff. (logit)", rd(sqrt(diag(vcovHC(gl, type = "HC0") * n / (n - 1))), se(m_rob)),
    paste("rel. diff.", sci(rd(sqrt(diag(vcovHC(gl, type = "HC0") * n / (n - 1))), se(m_rob))), "(logit)"))
x <- sqrt(diag(vcovHC(gp, type = "HC0") * n / (n - 1))) / se(m_prob)
rec(B, "hc0_probit", "probit vcovHC(HC0) * n/(n-1) SE / module robust SE", rng(x), paste(rng(x), "times, so the bread"))
x <- rd(sqrt(diag(vcovCL(gl, cluster = ~cluster_id))), se(m_cl))
rec(B, "cl", "vcovCL() default rel. diff. (logit)", x, paste("Clustered SEs, rel. diff.", sci(x), "(logit)"))
x <- sqrt(diag(vcovCL(gp, cluster = ~cluster_id))) / se(m_pcl)
rec(B, "cl_probit", "probit vcovCL() SE / module clustered SE", rng(x), paste("For probit,", rng(x), "times"))
fx <- feglm(fml, data = b, family = binomial(), cluster = ~cluster_id)
x <- diag(vcov(fx)) / diag(m_cl$vcov)
need(f(min(x), 4) == f(max(x), 4) && f(x[1], 4) == f((n - 1) / (n - 5), 4), "feglm ratio is not (n-1)/(n-k)")
rec(B, "fixest", "feglm clustered V / module clustered V", f(x[1], 4), paste0("$\\frac{n-1}{n-k}$ = ", f(x[1], 4)))
r <- catch(fw <- glm(fml, binomial, b, weights = w, control = tight))
rec(B, "w_warning", "glm(weights = w): warning", r$warnings, r$warnings)
x <- rd(coef(fw), m_wrob$coefs$estimate)
rec(B, "w_est", "weighted glm() estimates rel. diff.", x, paste("rel. diff.", sci(x)))
x <- sqrt(diag(vcov(fw))) / se(m_wrob)
rec(B, "w_vcov", "weighted glm() vcov() SE / module weighted robust SE", rng(x, 3), paste("SEs", rng(x, 3), "times"))
nw <- sum(b$w > 0)
x1 <- rd(sqrt(diag(vcovHC(fw, type = "HC0") * nw / (nw - 1))), se(m_wrob))
x2 <- rd(sqrt(diag(vcovCL(fw, cluster = ~cluster_id))), se(m_wcl))
rec(B, "w_sandwich", "weighted HC0 * n/(n-1) and vcovCL rel. diff.", paste(x1, x2), paste("rel. diff.", sci(x1), "and", sci(x2)))
aic_w <- AIC(fw); aic_p <- -2 * m_wrob$fit$ll + 2 * 5
rec(B, "aic_w", "AIC() of the weighted glm(), and the pseudo-likelihood's", paste(aic_w, aic_p),
    paste0(f(aic_w, 2, ""), ", with no warning; the pseudo-likelihood gives ", f(aic_p, 2, "")))
need(abs(AIC(gl) - m_oim$fit$aic) < 1e-9 && abs(BIC(gl) - m_oim$fit$bic) < 1e-9, "unweighted AIC/BIC differ")
rec(B, "aic", "unweighted AIC(), BIC() equal to the module's", paste(AIC(gl), BIC(gl)),
    paste0("(", f(AIC(gl), 3, ""), " and ", f(BIC(gl), 3, ""), ")"))
b9 <- b; edge <- which(b$ybin == 1)[1:60]
b9$f4 <- factor(ifelse(seq_len(n) %in% edge, "Edge", as.character(b$f1)), levels = c(lev, "Edge"))
r <- catch(f9 <- glm(ybin ~ x1 + x2 + f4, binomial, b9))
f9p <- glm(ybin ~ x1 + x2 + f4, binomial("probit"), b9)
need(is.na(r$error) && !length(r$warnings) && f9$converged, "the perfect level's glm() fit warned or did not converge")
c9 <- summary(f9)$coefficients["f4Edge", ]; c9p <- summary(f9p)$coefficients["f4Edge", ]
rec(B, "perfect_level", "glm(), a level whose 60 rows have y = 1: iterations, logit and probit coefficient and SE",
    paste(f9$iter, c9[1], c9[2], c9p[1], c9p[2]),
    sprintf("after %d iterations, with the level's coefficient %s (SE %s) for logit and %s (SE %s) for probit",
            f9$iter, f(c9[1], 2), f(c9[2], 1), f(c9p[1], 2), f(c9p[2], 1)))
need("level_predicts_perfectly" %in% vapply(binreg_fit(b9, "ybin", c("x1", "x2"), "f4")$notes, function(z) z$code, ""),
     "the module does not omit the perfect level")
b10 <- b; b10$xsep <- b$ybin + 0.5 * plogis(b$x1)
r <- catch(f10 <- glm(ybin ~ x1 + x2 + xsep, binomial, b10))
c10 <- summary(f10)$coefficients["xsep", ]
need(identical(r$warnings, "glm.fit: algorithm did not converge"), "complete separation warnings")
rec(B, "separation", "glm(), complete separation: warning, coefficient, SE, iterations", paste(r$warnings, c10[1], c10[2], f10$iter),
    sprintf("\"%s\", and estimates anyway: %s (SE %s) after %d iterations", r$warnings, f(c10[1], 2), f(c10[2], 0), f10$iter))
need(identical(catch(binreg_fit(b10, "ybin", c("x1", "x2", "xsep")))$error, "raidermetrics: separation_complete"),
     "the module does not reject complete separation")
am <- avg_slopes(gl)
o <- match(c("dY/dX x1", "dY/dX x2", "Middle income - Low income f1", "High income - Low income f1"), paste(am$contrast, am$term))
x1 <- rd(am$estimate[o], m_oim$ame$estimate); x2 <- rd(am$std.error[o], m_oim$ame$se)
rec(B, "avg_slopes", "avg_slopes() AMEs rel. diff. estimates, SEs", paste(x1, x2),
    paste("rel. diff.", sci(x1), "(estimates) and", sci(x2), "(SEs)"))
dg <- as.character(datagrid(model = gl)$f1)
rec(B, "datagrid", "datagrid() level of f1", dg, paste0("its most frequent level, ", dg))

# ---- Ordered regression -----------------------------------------------------

O <- "ordered"
d <- read.csv("validation/data/sim_ordinal.csv")
d$f1 <- factor(d$f1, levels = lev)
d$yf <- factor(d$y_ord)
no <- nrow(d)
q <- function(...) ordreg_fit(d, "y_ord", c("x1", "x2"), "f1", ...)
q_oim <- q(); q_poim <- q(link = "probit"); q_rob <- q(seType = "robust")
q_cl <- q(seType = "cluster", cluster = "cluster_id"); q_wrob <- q(seType = "robust", weights = "w")
q_npl <- ordreg_fit(d, "y_ord", "x1", "f1", vary = "x2")
qb <- function(x) c(x$coefs$estimate, x$thresholds$estimate)
qs <- function(x) c(x$coefs$se, x$thresholds$se)
ord <- c(5:8, 1:4)   # clm: thresholds first; the module: slopes first
ctl <- clm.control(gradTol = 1e-12, relTol = 1e-12)

rec(O, "versions", "package versions", "", sprintf("MASS %s, ordinal %s, sandwich %s, marginaleffects %s, brant %s",
                                                    ver("MASS"), sub("\\.([0-9]+)$", "-\\1", ver("ordinal")), ver("sandwich"), ver("marginaleffects"),
                                                    sub("\\.([0-9]+)$", "-\\1", ver("brant"))))
e1 <- catch(polr(y_ord ~ x1 + x2 + f1, d, Hess = TRUE))$error
e2 <- catch(clm(y_ord ~ x1 + x2 + f1, data = d))$error
rec(O, "numeric", "polr() and clm(), numeric outcome: errors", paste(e1, "|", e2), paste0("\"", e1, "\"; \"", e2, "\""))
r <- catch(p2 <- polr(yf ~ x1 + x2 + f1, d, Hess = TRUE))
need(is.na(r$error) && !length(r$warnings), "polr warned")
pp <- polr(yf ~ x1 + x2 + f1, d, Hess = TRUE, method = "probit")
xe <- c(rd(c(coef(p2), p2$zeta), qb(q_oim)), rd(c(coef(pp), pp$zeta), qb(q_poim)))
xs <- c(rd(sqrt(diag(vcov(p2))), qs(q_oim)), rd(sqrt(diag(vcov(pp))), qs(q_poim)))
rec(O, "polr", "polr() rel. diff. estimates (logit, probit), SEs (logit, probit)", paste(c(xe, xs), collapse = " "),
    sprintf("Estimates within %s (logit) and %s (probit) of the module's, SEs within %s and %s", sci(xe[1]), sci(xe[2]), sci(xs[1]), sci(xs[2])))
need(identical(colnames(coef(summary(p2)))[3], "t value"), "polr's summary column")
rec(O, "polr_t", "summary(polr) statistic column", "t value", "\"t value\"")
cc <- clm.control()
need(cc$method == "Newton" && cc$gradTol == 1e-6 && cc$relTol == 1e-6, "clm.control() defaults")
c2 <- clm(yf ~ x1 + x2 + f1, data = d)
xe <- rd(coef(c2)[ord], qb(q_oim)); xs <- rd(sqrt(diag(vcov(c2)))[ord], qs(q_oim))
rec(O, "clm", "clm() default rel. diff. estimates, SEs", paste(xe, xs), sprintf("Estimates within %s and SEs within %s", sci(xe), sci(xs)))
ct <- clm(yf ~ x1 + x2 + f1, data = d, control = ctl)
sw <- sandwich(ct)[ord, ord]
x <- sqrt(diag(sw)) / qs(q_rob)
need(f(min(x), 4) == f(max(x), 4), "sandwich ratio varies")
rec(O, "sandwich", "sandwich(clm) SE / module robust SE", f(x[1], 4), paste0("SEs ", f(x[1], 4), " times the module's robust SEs"))
x <- rd(sqrt(diag(sw * no / (no - 1))), qs(q_rob))
rec(O, "sandwich_n", "sandwich * n/(n-1) rel. diff.", x, paste("rel. diff.", sci(x)))
x <- rd(sqrt(diag(vcovCL(ct, cluster = ~cluster_id)[ord, ord])), qs(q_cl))
rec(O, "vcovCL", "vcovCL(clm) default rel. diff.", x, paste("Clustered SEs, rel. diff.", sci(x)))
cw <- clm(yf ~ x1 + x2 + f1, data = d, weights = w, control = ctl)
xe <- rd(coef(cw)[ord], qb(q_wrob))
rec(O, "w_est", "weighted clm() estimates rel. diff.", xe, paste0("The estimates equal the module's (", sci(xe), ")"))
rec(O, "w_se", "weighted clm() model-based SE of x1, and the module's weighted robust SE", paste(sqrt(vcov(cw)["x1", "x1"]), q_wrob$coefs$se[1]),
    sprintf("the model-based SE of x1 is %s against the module's weighted robust %s", f(sqrt(vcov(cw)["x1", "x1"]), 4), f(q_wrob$coefs$se[1], 4)))
ow <- sum(d$w > 0)
x <- rd(sqrt(diag(sandwich(cw)[ord, ord] * ow / (ow - 1))), qs(q_wrob))
rec(O, "w_sandwich", "weighted sandwich * n/(n-1) rel. diff.", x, paste("on the weighted fit: rel. diff.", sci(x)))
oa <- q_oim$ame
align <- function(a) {
  k <- ifelse(a$term == "f1", paste("f1", a$group, sub(" - Low income", "", a$contrast)), paste(a$term, a$group, "NA"))
  a[match(paste(oa$variable, oa$outcome, oa$level), k), ]
}
a1 <- align(avg_slopes(ct)); a2 <- align(avg_slopes(ct, numderiv = "richardson"))
need(!anyNA(a1$estimate) && !anyNA(a2$estimate), "avg_slopes rows do not match the module's")
x1 <- rd(a1$estimate, oa$estimate); x2 <- rd(a1$std.error, oa$se); x3 <- rd(a2$std.error, oa$se)
rec(O, "avg_slopes", "avg_slopes(clm) default: estimates, SEs; richardson SEs", paste(x1, x2, x3),
    sprintf("The AMEs agree (%s), but their SEs are up to %s from the module's", sci(x1), sci(x2)))
rec(O, "avg_slopes_r", "avg_slopes(clm, numderiv = \"richardson\") SEs", x3, paste("SEs within", sci(x3)))
cn <- clm(yf ~ x1 + f1, nominal = ~ x2, data = d, control = ctl)
x <- rd(-coef(cn)[grep("x2", names(coef(cn)))], q_npl$coefs$estimate[q_npl$coefs$variable == "x2"])
rec(O, "nominal", "clm(nominal = ~ x2): minus delta against the module's x2 coefficients", x,
    paste0("x2's coefficients are minus the module's (rel. diff. ", sci(x), ")"))
need(!"x2" %in% unique(avg_slopes(cn)$term), "avg_slopes on the nominal fit includes x2")
e <- catch(estfun(cn))$error
rec(O, "estfun", "estfun() on the nominal fit: error", e, paste0("\"", e, "\""))
invisible(capture.output(bb <- brant::brant(p2)))
mb <- q_oim$brant$table
x1 <- abs(bb[1, 1] - mb$chi2[1]) / mb$chi2[1]; x2 <- rd(bb[2:5, 1], mb$chi2[2:5])
rec(O, "brant", "brant::brant() omnibus, module overall, rel. diffs", paste(bb[1, 1], mb$chi2[1], x1, x2),
    sprintf("Omnibus %s against the module's %s (rel. diff. %s), and the per-predictor statistics up to %s off",
            f(bb[1, 1], 3), f(mb$chi2[1], 3), sci(x1), sci(x2)))
d$y2 <- factor(as.integer(d$y_ord >= 3))
e <- catch(polr(y2 ~ x1 + x2 + f1, d))$error
need(is.na(catch(clm(y2 ~ x1 + x2 + f1, data = d))$error), "clm does not fit two categories")
rec(O, "two", "polr(), two categories: error", e, paste0("\"", e, "\""))
de <- d[d$y_ord != 3, ]; de$ye <- factor(de$y_ord, levels = 1:5)
r <- catch(pe <- polr(ye ~ x1 + x2 + f1, de, Hess = TRUE))
ce <- clm(ye ~ x1 + x2 + f1, data = de)
need(is.na(r$error) && !length(r$warnings) && length(pe$zeta) == 4, "polr with an empty level")
rec(O, "empty", "clm() thresholds with an empty level", paste(names(ce$alpha), collapse = ", "),
    paste0("(thresholds ", paste(gsub("|", "\\|", names(ce$alpha), fixed = TRUE), collapse = ", "), ")"))
d12 <- d; low <- which(d$y_ord == 1)[1:60]
d12$f4 <- factor(ifelse(seq_len(no) %in% low, "Edge", as.character(d$f1)), levels = c(lev, "Edge"))
r <- catch(p12 <- polr(yf ~ x1 + x2 + f4, d12, Hess = TRUE))
need(is.na(r$error) && !length(r$warnings), "polr warned on the extreme level")
r2 <- catch(c12 <- clm(yf ~ x1 + x2 + f4, data = d12))
need(any(grepl("Hessian is numerically singular", r2$warnings, fixed = TRUE)), "clm's warning on the extreme level")
s12 <- sqrt(diag(vcov(p12)))["f4Edge"]
rec(O, "extreme", "polr() and clm(), a level whose 60 rows are in the lowest category: coefficients, polr SE",
    paste(coef(p12)["f4Edge"], s12, coef(c12)["f4Edge"]),
    sprintf("`polr()`: %s (SE %s), with no warning. `clm()`: %s, with \"Hessian is numerically singular\"",
            minus(f(coef(p12)["f4Edge"], 2)), sci(s12, 0), minus(f(coef(c12)["f4Edge"], 2))))
need("level_predicts_extreme" %in% vapply(ordreg_fit(d12, "y_ord", c("x1", "x2"), "f4")$notes, function(z) z$code, ""),
     "the module does not omit the extreme level")

# ---- The README check -------------------------------------------------------

readme <- paste(readLines("R_EQUIVALENTS.md", encoding = "UTF-8"), collapse = "\n")
section <- function(start, end) {
  i <- regexpr(start, readme, fixed = TRUE); j <- regexpr(end, substring(readme, i), fixed = TRUE)
  need(i > 0 && j > 0, paste("README section not found:", start))
  substring(readme, i, i + j - 2)
}
tables <- list(binary = section("### Binary regression\n\nEvery entry", "### Ordered regression\n\nEvery entry"),
               ordered = section("### Ordered regression\n\nEvery entry", "## For developers"))
out <- do.call(rbind, rows)
out$found <- mapply(function(t, s) grepl(s, tables[[t]], fixed = TRUE), out$table, out$readme)
refdir <- Sys.getenv("RAIDERMETRICS_REF_DIR")
out_file <- file.path(if (nzchar(refdir)) refdir else "validation/output", "27_r_readme_defaults.csv")
dir.create(dirname(out_file), showWarnings = FALSE)
con <- file(out_file, "wb")
write.csv(out, con, row.names = FALSE, fileEncoding = "UTF-8")
close(con)
cat("Script 27:", nrow(out), "entries;", sum(out$found), "found in the README's tables\n")
if (!all(out$found)) {
  print(out[!out$found, c("table", "id", "readme")], right = FALSE)
  stop("Script 27: the README differs from R for ", sum(!out$found), " entries")
}
validation_lib_check("Script 27")
cat("Script 27: done; wrote", out_file, "\n")
