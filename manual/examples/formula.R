# examples/formula.R: the recipes of Chapter 23 (jamovi's formula syntax)
# (MANUAL_SPEC.md, Section 5). Each recipe is a jamovi formula,
# shown in the chapter, and the same computation written in R, run on the
# bundled data at build time, so that the chapter's statements about what a
# recipe gives are computed, not typed. The R side is a description of what
# the formula computes; jamovi evaluates the formula itself, and the
# functions' behavior in jamovi 2.7.41 is on the retake run's list of
# on-screen checks (MANUAL_SPEC.md Section 15).

formula_recipes <- function(panel, ols) {
  hh_mean <- ave(panel$income_k, panel$household)
  list(
    ln_income = log(panel$income_k),                                  # LN(income_k)
    unemployed = as.numeric(panel$employment == "Unemployed"),       # IF(employment == 'Unemployed', 1, 0)
    since_2019 = panel$year - 2019,                                  # year - 2019
    hh_mean = hh_mean,                                               # VMEAN(income_k, group_by = household)
    within = panel$income_k - hh_mean,                               # income_k - VMEAN(income_k, group_by = household)
    centered = panel$income_k - mean(panel$income_k),                # income_k - VMEAN(income_k)
    z = (panel$income_k - mean(panel$income_k)) / stats::sd(panel$income_k),  # Z(income_k)
    pct_rank = rank(ols$y) / sum(!is.na(ols$y)),                     # RANK(y) / VN(y)
    keep_2021 = panel$year >= 2021,                                  # filter: year >= 2021
    keep_2021_ft = panel$year >= 2021 & panel$employment == "Full-time"  # filter: year >= 2021 and employment == 'Full-time'
  )
}
