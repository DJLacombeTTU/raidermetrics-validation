* dbg293.do: development only: zinb on design B replication 293 (script 54), logit and probit inflation
* Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
* written and run in jamovi_dev\z2b, whose paths it keeps.
* Run in batch mode from the repository root; writes only to jamovi_dev\z2b\rep293
version 19
clear all
set more off
local out = subinstr("`: env USERPROFILE'", "\", "/", .) + "/Desktop/jamovi_dev/z2b/rep293"
log using "`out'/dbg293_stata.log", replace text
import delimited using "`out'/rep293.csv", clear
summarize
tempname fh
file open `fh' using "`out'/stata_points.csv", write replace
file write `fh' "link,case,rc,converged,ic,ll,term,b,se" _n
local tight "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14) iterate(300)"
foreach link in logit probit {
    local popt = cond("`link'" == "probit", "probit", "")
    foreach case in tight default {
        local topt = cond("`case'" == "tight", "`tight'", "")
        capture noisily zinb y x1 x2 i.f1, exposure(months) inflate(x2 i.f1) `popt' vce(oim) `topt'
        local rc = _rc
        if `rc' == 0 | `rc' == 430 {
            matrix b = e(b)
            matrix V = e(V)
            local names : colfullnames b
            local j = 0
            foreach t of local names {
                local ++j
                file write `fh' "`link',`case',`rc',`e(converged)',`e(ic)'," %21.15g (e(ll)) ",`t'," %21.15g (b[1, `j']) "," %21.15g (sqrt(V[`j', `j'])) _n
            }
        }
        else {
            file write `fh' "`link',`case',`rc',,,,,," _n
        }
    }
}
file close `fh'
log close
