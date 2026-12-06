* 13_stata_binary_convergence.do
*
* Exploratory, for version 0.3 (binary outcomes, Phase L1): for every model
* the L2 references will hold (logit and probit x oim, robust, cluster, and
* robust and cluster with [pweight=w]), how far Stata's default fit is from a
* fit at tight tolerances. Decides whether the reference do-files need
* tightened tolerance(), ltolerance() and nrtolerance() (LOGIT_SPEC.md,
* Section 1, Estimation): they do if any quantity below differs by more than
* 1e-8 relative. Nothing it writes is a reference file.
* Run in batch mode from the repository root (CLAUDE.md, Environment):
*   Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe"
*     -ArgumentList '/e', 'do', 'validation\13_stata_binary_convergence.do'
*     -WorkingDirectory <repository root> -Wait
*
* Reads   validation/output/12_sim_binary.dta   (written by script 12)
* Writes  validation/output/13_stata_binary_convergence.log
*         validation/output/13_stata_binary_convergence.dta
*
* With RAIDERMETRICS_REF_DIR set, it reads script 12's data from the folder that
* variable names, and every file it writes goes there too (a rerun, which
* leaves the committed files untouched).
*
* Compared, default against tight: the coefficients, the standard errors,
* every element of e(V), the log likelihood, the model chi2, and the AMEs
* of margins, dydx(*) with their standard errors. "Relative" is
* |default - tight| / |tight| over the elements where tight is not zero
* (the base level of f1 is zero in both fits and is skipped).

version 19
clear all
set more off

local outdir : env RAIDERMETRICS_REF_DIR
if "`outdir'" == "" local outdir "validation/output"
local outdir = subinstr("`outdir'", "\", "/", .)
capture mkdir "`outdir'"
capture log close _all
log using "`outdir'/13_stata_binary_convergence.log", replace text name(conv)

display "Stata " c(stata_version) " (" c(edition_real) "), run " c(current_date) " " c(current_time)

local tight "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
display "Tight options: `tight'"

capture frame drop cres
frame create cres str24 model str12 quantity double maxrel double ic_default double ic_tight

mata:
// Largest relative difference over the elements where the tight value is not zero
real scalar relmax(real matrix A, real matrix B)
{
    real colvector a, b, keep
    a = vec(A)
    b = vec(B)
    keep = selectindex(b :!= 0)
    if (length(keep) == 0) return(0)
    return(max(abs(a[keep] - b[keep]) :/ abs(b[keep])))
}
end

use "`outdir'/12_sim_binary.dta", clear
assert _N == 2000
count if ybin == 1
assert r(N) == 600

foreach m in logit probit {
    foreach spec in oim robust cluster pw_robust pw_cluster {
        local wt = cond(substr("`spec'", 1, 3) == "pw_", "[pweight=w]", "")
        local v = subinstr("`spec'", "pw_", "", .)
        local vce = cond("`v'" == "cluster", "cluster cluster_id", "`v'")
        local model "`m'_`spec'"

        quietly `m' ybin x1 x2 i.f1 `wt', vce(`vce')
        assert e(converged) == 1
        matrix bD = e(b)
        matrix VD = e(V)
        local llD = e(ll)
        local chiD = e(chi2)
        local icD = e(ic)
        quietly margins, dydx(*)
        matrix mbD = r(b)
        matrix mVD = r(V)

        capture quietly `m' ybin x1 x2 i.f1 `wt', vce(`vce') `tight'
        if _rc != 0 {
            display as error "`model': tight fit failed, return code " _rc
            continue
        }
        assert e(converged) == 1
        matrix bT = e(b)
        matrix VT = e(V)
        local llT = e(ll)
        local chiT = e(chi2)
        local icT = e(ic)
        quietly margins, dydx(*)
        matrix mbT = r(b)
        matrix mVT = r(V)

        mata: st_local("r_b", strofreal(relmax(st_matrix("bD"), st_matrix("bT")), "%10.3e"))
        mata: st_local("r_se", strofreal(relmax(sqrt(diagonal(st_matrix("VD"))), sqrt(diagonal(st_matrix("VT")))), "%10.3e"))
        mata: st_local("r_V", strofreal(relmax(st_matrix("VD"), st_matrix("VT")), "%10.3e"))
        mata: st_local("r_ll", strofreal(abs(`llD' - `llT') / abs(`llT'), "%10.3e"))
        mata: st_local("r_chi", strofreal(abs(`chiD' - `chiT') / abs(`chiT'), "%10.3e"))
        mata: st_local("r_ame", strofreal(relmax(st_matrix("mbD"), st_matrix("mbT")), "%10.3e"))
        mata: st_local("r_amese", strofreal(relmax(sqrt(diagonal(st_matrix("mVD"))), sqrt(diagonal(st_matrix("mVT")))), "%10.3e"))

        display as text _n "`model': iterations default " `icD' ", tight " `icT'
        display as text "  max relative difference, default against tight:"
        display as text "    b `r_b'   se `r_se'   V `r_V'   ll `r_ll'   chi2 `r_chi'   AME `r_ame'   AME se `r_amese'"
        foreach q in b se V ll chi2 ame ame_se {
            local key = cond("`q'" == "chi2", "chi", cond("`q'" == "ame_se", "amese", "`q'"))
            frame post cres ("`model'") ("`q'") (real("`r_`key''")) (`icD') (`icT')
        }
    }
}

frame cres {
    summarize maxrel
    display as text _n "Largest relative difference over every model and quantity: " %10.3e r(max)
    display as text "Within 1e-8 for every model and quantity: " cond(r(max) <= 1e-8, "yes", "NO")
    list model quantity maxrel if maxrel > 1e-8, noobs abbreviate(24)
    save "`outdir'/13_stata_binary_convergence.dta", replace
}

log close conv
