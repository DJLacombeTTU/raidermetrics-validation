* i0_stata_lib.do
*
* The recording programs of the interval-regression exploration's do-files
* (i0_stata_intreg.do, i0_stata_fail.do; TOBIT_SPEC.md, Phase I0), adapted
* from t0_stata_tobit.do: the results frame res, rp (one value), rmat (a
* matrix), rfit (the current fit), emsgs (a captured run's messages), efit
* (a fit under capture noisily, with its return code, time, messages and
* diagnostics), rmarg and rmarg4 (margins), and the Mata function i0_info.
* Run by those do-files after they open their log, named i0. Writes nothing
* itself.

capture frame drop res
frame create res str8 part str40 case str24 quantity str80 term double value str244 strvalue

capture program drop rp
program define rp
    args part case quantity term value strvalue
    frame post res ("`part'") ("`case'") ("`quantity'") ("`term'") (`value') (`"`strvalue'"')
end

capture program drop rmat
program define rmat
    args part case quantity M
    local cn : colfullnames `M'
    local rn : rowfullnames `M'
    local r = rowsof(`M')
    local c = colsof(`M')
    forvalues i = 1/`r' {
        local ri : word `i' of `rn'
        forvalues j = 1/`c' {
            local cj : word `j' of `cn'
            local nm "`cj'"
            if `r' > 1 local nm "`ri'|`cj'"
            frame post res ("`part'") ("`case'") ("`quantity'") ("`nm'") (`M'[`i', `j']) ("")
        }
    }
end

capture program drop rfit
program define rfit
    args part case
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    rmat `part' `case' b `b'
    rmat `part' `case' V `V'
    foreach s in N N_clust N_unc N_lc N_rc N_int ll ll_0 chi2 df_m p rank ic converged sigma se_sigma k {
        capture rp `part' `case' `s' "" e(`s')
    }
    foreach s in cmd vce vcetype chi2type wtype crittype depvar predict marginsok marginsnotok marginsdefault {
        rp `part' `case' `s' "" . "`e(`s')'"
    }
end

capture program drop emsgs
program define emsgs
    args part case file rc
    local k = 0
    local nc = 0
    local bu = 0
    local last ""
    tempname fh
    file open `fh' using "`file'", read text
    file read `fh' line
    local eof = r(eof)
    while `eof' == 0 {
        local t `"`macval(line)'"'
        file read `fh' line
        local eof = r(eof)
        while `eof' == 0 & substr(`"`macval(line)'"', 1, 2) == "> " {
            local more = substr(`"`macval(line)'"', 3, .)
            local t `"`macval(t)'`macval(more)'"'
            file read `fh' line
            local eof = r(eof)
        }
        local t = strtrim(subinstr(`"`macval(t)'"', `"""', "'", .))
        if `"`macval(t)'"' != "" local last `"`macval(t)'"'
        if strpos(`"`macval(t)'"', "(not concave)") local ++nc
        else if strpos(`"`macval(t)'"', "(backed up)") local ++bu
        else if ustrregexm(`"`macval(t)'"', "(WARNING|Warning|[Nn]ote:|convergence not achieved|not allowed|omitted|cannot be computed|invalid|must be|does not vary|negative|r\([0-9]+\);|LR test|censored|observations|not found|unrecognized|no observations|insufficient|initial values|greater than|missing)") {
            local ++k
            local t = usubstr(`"`macval(t)'"', 1, 244)
            rp `part' `case' msg line`k' . `"`macval(t)'"'
            display as text `"  message: `macval(t)'"'
        }
    }
    file close `fh'
    rp `part' `case' n_not_concave "" `nc'
    rp `part' `case' n_backed_up "" `bu'
    if `rc' != 0 {
        local last = usubstr(`"`macval(last)'"', 1, 244)
        rp `part' `case' last_line "" . `"`macval(last)'"'
    }
end

capture program drop efit
program define efit
    gettoken part 0 : 0
    gettoken case 0 : 0
    display as text _n "==== `part' `case': `0'"
    tempfile mf
    ereturn clear
    timer clear 1
    timer on 1
    quietly log off i0
    quietly log using "`mf'.log", text name(msgs) replace
    capture noisily `0'
    local rc = _rc
    tempname RT
    capture matrix `RT' = r(table)
    local hasRT = !_rc
    quietly log close msgs
    quietly log on i0
    timer off 1
    quietly timer list 1
    rp `part' `case' seconds "" r(t1)
    rp `part' `case' rc "" `rc'
    display as text "  return code `rc'"
    emsgs `part' `case' "`mf'.log" `rc'
    erase "`mf'.log"
    capture confirm matrix e(b)
    if _rc exit
    if "`e(cmd)'" == "" exit
    rfit `part' `case'
    if `hasRT' rmat `part' `case' table `RT'
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    mata: i0_info("`b'", "`V'")
    rp `part' `case' maxabsb "" i0_maxb
    rp `part' `case' n_bad_var "" i0_nbad
    rp `part' `case' n_zero_var "" i0_nzero
    rp `part' `case' rank_V "" i0_rank
    display as text "  N " e(N) ", ll " %20.0g e(ll) ", converged " e(converged) ", iterations " e(ic) ", max|b| " %12.0g i0_maxb ", rank(V) " i0_rank
end

capture program drop rmarg
program define rmarg
    args part est name spec
    tempname B V A
    estimates restore `est'
    capture noisily margins `spec'
    local rc = _rc
    if !`rc' {
        matrix `B' = r(b)
        matrix `V' = r(V)
        capture matrix `A' = r(at)
        local hasat = !_rc
        local pl `"`r(predict_label)'"'
        local ex `"`r(expression)'"'
    }
    rp `part' `est'_m_`name' rc "" `rc'
    if `rc' exit
    rp `part' `est'_m_`name' predict_label "" . `"`pl'"'
    rp `part' `est'_m_`name' expression "" . `"`ex'"'
    rmat `part' `est'_m_`name' b `B'
    rmat `part' `est'_m_`name' V `V'
    if `hasat' rmat `part' `est'_m_`name' at `A'
end

capture program drop rmarg4
program define rmarg4
    args part est a b tag
    foreach st in xb ystar e pr {
        local p "predict(`st'(`a',`b'))"
        if "`st'" == "xb" local p "predict(xb)"
        rmarg `part' `est' ame_`st'`tag' ", dydx(*) `p'"
        rmarg `part' `est' mem_`st'`tag' ", dydx(*) `p' atmeans"
        rmarg `part' `est' avg_`st'`tag' ", `p'"
    }
end

mata:
void i0_info(string scalar bn, string scalar vn)
{
    real matrix b, V
    real colvector d
    b = st_matrix(bn)
    V = st_matrix(vn)
    d = diagonal(V)
    st_numscalar("i0_maxb", max(abs(b)))
    st_numscalar("i0_nbad", sum(d :>= .))
    st_numscalar("i0_nzero", sum(d :== 0))
    st_numscalar("i0_rank", hasmissing(V) ? -1 : rank(V))
}
end

