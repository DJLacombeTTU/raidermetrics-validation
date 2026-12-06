# c1_freq_cap.R (exploration, Phase C1)
#
# The cap rule of the Observed and Predicted Frequencies table
# (COUNT_SPEC.md, Section 3, "Results", and decision CD5), tried on the
# outcomes that validation/exploration/c0_stata_count.do draws: K is the
# smallest k >= 1 at which the share of rows with y >= k is at most 5%
# (weighted shares when weights are given), but never above max(y) or 20.
# The table then has one row for each of 0, ..., K - 1 and a last row
# "K or more".
# Run from the repository root, after the do-file, with C0_OUT set to its
# folder (outside the repository):
#   $env:C0_OUT = "%USERPROFILE%\Desktop\jamovi_dev\c0_work"
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/c1_freq_cap.R
# Reads   <C0_OUT>/c0_data.dta
# Writes  <C0_OUT>/c1_freq_cap.csv: outcome, weighted, K, the share of rows
#         at or above K and at or above K - 1, max(y)

source("validation/r_validation_lib.R")
validation_lib_use("c1_freq_cap.R", "haven")

out <- Sys.getenv("C0_OUT")
stopifnot(nzchar(out), dir.exists(out))
d <- as.data.frame(haven::read_dta(file.path(out, "c0_data.dta")))

freq_cap <- function(y, w = rep(1, length(y)), threshold = 0.05, max_k = 20) {
  W <- sum(w)
  k <- 1
  while (sum(w[y >= k]) / W > threshold) k <- k + 1
  max(1, min(k, max(y), max_k))
}

d$y_bin <- as.numeric(d$y_nb2 > 0)
rows <- list()
for (v in c("y_p", "y_nb2", "y_nb1", "y_und", "y_bin")) {
  keep <- !is.na(d[[v]])
  y <- d[[v]][keep]
  w <- d$w[keep]
  for (wt in c(FALSE, TRUE)) {
    ww <- if (wt) w else rep(1, length(y))
    K <- freq_cap(y, ww)
    rows[[length(rows) + 1]] <- data.frame(outcome = v, weighted = wt, K = K,
                                           share_ge_K = sum(ww[y >= K]) / sum(ww),
                                           share_ge_K_minus_1 = sum(ww[y >= K - 1]) / sum(ww), max_y = max(y))
  }
}
res <- do.call(rbind, rows)
write.csv(res, file.path(out, "c1_freq_cap.csv"), row.names = FALSE)
print(res, row.names = FALSE, digits = 4)
validation_lib_check("c1_freq_cap.R")
