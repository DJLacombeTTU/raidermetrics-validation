* probitparam_example.do (scratch): mprobit's probitparam
* Kept in validation/exploration/ since R4 of 1.0.0 (R0-D15), as a record:
* written and run in jamovi_dev\m2_work, whose paths it keeps.
* standard errors against the rescaling it implies, on the example dataset of
* the [R] mprobit manual (webuse sysdsn1; insure on age, male, nonwhite,
* i.site). Run from jamovi_dev\m2_work in batch mode.
version 19
clear all
set more off
set linesize 200
display "Stata " c(stata_version) " (" c(edition_real) "), born " c(born_date) ", run " c(current_date) " " c(current_time)
which mprobit
webuse sysdsn1, clear

foreach tol in default tight {
    local T ""
    if "`tol'" == "tight" local T "tolerance(1e-14) ltolerance(1e-14) nrtolerance(1e-14)"
    display as text _n "==================== `tol' tolerances"
    * The default normalization (each error's variance 1)
    mprobit insure age male nonwhite i.site, `T'
    matrix b0 = e(b)
    matrix V0 = e(V)
    scalar ll0 = e(ll)
    local names : colfullnames b0
    _ms_omit_info b0
    matrix om = r(omit)
    * nlcom of every estimated coefficient divided by sqrt(2)
    local expr ""
    local k = 0
    local keep ""
    forvalues j = 1/`=colsof(b0)' {
        if om[1, `j'] == 0 {
            local ++k
            local t : word `j' of `names'
            local eq = substr("`t'", 1, strpos("`t'", ":") - 1)
            local v = substr("`t'", strpos("`t'", ":") + 1, .)
            local expr "`expr' (c`k': _b[`eq':`v'] / sqrt(2))"
            local keep "`keep' `j'"
        }
    }
    quietly nlcom `expr', post
    matrix bN = e(b)
    matrix VN = e(V)
    quietly mprobit insure age male nonwhite i.site, `T'
    * The probitparam normalization (the differenced errors' variance 1)
    mprobit insure age male nonwhite i.site, probitparam `T'
    matrix b1 = e(b)
    matrix V1 = e(V)
    display as text "  log likelihood: default " %21.15g ll0 ", probitparam " %21.15g e(ll)
    mata: k = strtoreal(tokens("`keep'")); b0 = st_matrix("b0")[k]; b1 = st_matrix("b1")[k]; ///
        s0 = sqrt(diagonal(st_matrix("V0")))'[k]; s1 = sqrt(diagonal(st_matrix("V1")))'[k]; ///
        bN = st_matrix("bN"); sN = sqrt(diagonal(st_matrix("VN")))'; ///
        printf("  coefficients: probitparam / default, from %14.12f to %14.12f (1/sqrt(2) = %14.12f)\n", min(b1 :/ b0), max(b1 :/ b0), 1/sqrt(2)); ///
        printf("  nlcom estimates against probitparam's: largest relative difference %9.3e\n", mreldif(bN, b1)); ///
        printf("  nlcom SEs / default SEs: from %14.12f to %14.12f (1/sqrt(2) = %14.12f)\n", min(sN :/ s0), max(sN :/ s0), 1/sqrt(2)); ///
        printf("  probitparam SEs / default SEs: from %14.12f to %14.12f (2^(-1/4) = %14.12f)\n", min(s1 :/ s0), max(s1 :/ s0), 2^(-1/4)); ///
        printf("  probitparam SEs / nlcom SEs: from %14.12f to %14.12f (2^(1/4) = %14.12f)\n", min(s1 :/ sN), max(s1 :/ sN), 2^(1/4)); ///
        z0 = b0 :/ s0; z1 = b1 :/ s1; printf("  z (probitparam) / z (default): from %14.12f to %14.12f\n", min(z1 :/ z0), max(z1 :/ z0))
    * One coefficient in full, for the report
    display as text "  [Prepaid]age: default b = " %12.9f el(b0, 1, colnumb(b0, "Prepaid:age")) ", se = " %12.9f sqrt(el(V0, colnumb(V0, "Prepaid:age"), colnumb(V0, "Prepaid:age")))
    display as text "                nlcom c1 = _b[Prepaid:age]/sqrt(2) = " %12.9f el(bN, 1, 1) ", se = " %12.9f sqrt(el(VN, 1, 1))
    display as text "                probitparam b = " %12.9f el(b1, 1, colnumb(b1, "Prepaid:age")) ", se = " %12.9f sqrt(el(V1, colnumb(V1, "Prepaid:age"), colnumb(V1, "Prepaid:age")))
}
