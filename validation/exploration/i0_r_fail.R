# i0_r_fail.R (exploration, Phase I0)
#
# What Stata's -intreg- did on the samples without a maximum that
# i0_stata_fail.do ran (TOBIT_SPEC.md, Section 6, "I0 result"), by the
# rule's code: its return code, convergence flag, iterations, the largest
# |b|, the rank of e(V) and its messages, at the tight tolerances and at the
# defaults. Run after i0_stata_fail.do, from the repository root, with I0_OUT
# set:
#   & "C:\Program Files\R\R-4.5.3\bin\Rscript.exe" validation/exploration/i0_r_fail.R
# Reads   <I0_OUT>/i0_stata_fail.dta
# Writes  <I0_OUT>/i0_stata_fail_summary.csv  one row per sample and run
# Validation-only dependencies: haven (validation library).

source("validation/r_validation_lib.R")
validation_lib_use("i0_r_fail.R", c("haven"))
out <- Sys.getenv("I0_OUT")
stopifnot(nzchar(out), dir.exists(out))
st <- as.data.frame(haven::read_dta(file.path(out, "i0_stata_fail.dta")))
sval <- function(cs, q) { v <- st$value[st$case == cs & st$quantity == q & st$term == ""]; if (length(v)) v[1] else NA_real_ }
sstr <- function(cs, q) { v <- st$strvalue[st$case == cs & st$quantity == q & st$term == ""]; if (length(v)) v[1] else NA_character_ }
samples <- unique(st$case[grepl("^s[0-9]+$", st$case)])
rows <- list()
for (s in samples) for (tag in c("", "_def")) {
  cs <- paste0(s, tag)
  msgs <- st$strvalue[st$case == cs & st$quantity %in% c("msg", "last_line")]
  msgs <- unique(msgs[!grepl("censored|Uncensored|observations", msgs)])
  rows[[length(rows) + 1]] <- data.frame(sample = s, run = if (tag == "") "tight" else "defaults", design = sval(s, "design"),
                                         rep = sval(s, "rep"), code = sstr(s, "code"), rc = sval(cs, "rc"),
                                         converged = sval(cs, "converged"), iterations = sval(cs, "ic"),
                                         maxabsb = sval(cs, "maxabsb"), rank_V = sval(cs, "rank_V"), k = sval(cs, "k"),
                                         messages = paste(msgs, collapse = " | "))
}
res <- do.call(rbind, rows)
write.csv(res, file.path(out, "i0_stata_fail_summary.csv"), row.names = FALSE)
res$outcome <- ifelse(res$rc == 0 & res$converged %in% 1, "rc 0, converged", ifelse(res$rc == 0, "rc 0, not converged",
                      paste0("r(", res$rc, ")")))
for (run in c("tight", "defaults")) {
  cat(sprintf("== %s\n", run))
  print(table(res$code[res$run == run], res$outcome[res$run == run]))
}
cat("messages of the failed runs (tight):\n")
print(table(res$code[res$run == "tight" & res$rc != 0], substr(res$messages[res$run == "tight" & res$rc != 0], 1, 60)))
validation_lib_check("i0_r_fail.R")
