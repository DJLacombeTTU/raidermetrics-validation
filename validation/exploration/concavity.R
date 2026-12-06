# concavity.R (exploration, F0 part 4): h(eta, y) = -d2/deta2 [y ln G + (1 - y) ln(1 - G)]
# is linear in y, so h > 0 on [0, 1] iff h(eta, 0) > 0 and h(eta, 1) > 0.
# Exploration code (FRACTIONAL_SPEC.md, Section 1, "Concavity"): written in
# jamovi_dev\f0_work on 2026-11-01 and added to the repository on 2026-11-02
# unchanged. Base R only; reads and writes no file. Run from the repository root:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/concavity.R
eta <- seq(-38, 38, by = 0.001)
l1 <- exp(dnorm(eta, log = TRUE) - pnorm(eta, log.p = TRUE))
l0 <- exp(dnorm(eta, log = TRUE) - pnorm(-eta, log.p = TRUE))
h1 <- l1 * (l1 + eta)      # y = 1: -(ln Phi)''
h0 <- l0 * (l0 - eta)      # y = 0: -(ln(1 - Phi))''
cat("probit: min over eta of h(eta, 1) =", min(h1), "at", eta[which.min(h1)], "; of h(eta, 0) =", min(h0), "at", eta[which.min(h0)], "\n")
cat("probit: max h(eta, 1) =", max(h1), " max h(eta, 0) =", max(h0), "(both below 1)\n")
# numerical second derivative of ln Phi as a check of the closed form
f <- function(e) pnorm(e, log.p = TRUE)
e0 <- c(-30, -5, -1, 0, 1, 5); hh <- 1e-4
num <- -(f(e0 + hh) - 2 * f(e0) + f(e0 - hh)) / hh^2
cl <- exp(dnorm(e0, log = TRUE) - pnorm(e0, log.p = TRUE)); cl <- cl * (cl + e0)
print(rbind(eta = e0, numeric = num, closed = cl))
cat("logit: h = Lambda (1 - Lambda) > 0 for every y; min over the grid", min(plogis(eta) * plogis(-eta)), "\n")
