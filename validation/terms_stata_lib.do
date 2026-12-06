* terms_stata_lib.do
*
* Shared programs for the Stata do-files of the 1.1.0 term pipelines, 75 to 85
* (INTERACTIONS_SPEC.md, Section 9.2). Each do-file reads it with -include-
* (not -do-), so its locals stay defined in the do-file. Not a pipeline step,
* so not numbered.
*
* It sets the default storage type to double: margins holds at() values
* (atmeans, at((mean) _all), at(x = #)) in temporary variables of the default
* type, and as float they are about 1e-8 off the means (X1 Stage A, probes
* x1_probe_mem*.do in the X1 work folder: margins, atmeans after regress
* agreed with lincom at the means to 1e-16 only under set type double).
*
* Every result goes to one frame, T, in the long form that the R scripts
* write too, so that each compare script joins the two on their keys:
*   family model case spec block eq term col quantity value
* family, model, case and spec come from the globals T_FAM, T_MODEL, T_CASE
* and T_SPEC, which the do-file sets before each fit. block names the table
* (coef, vcov, ame, mem, pm, cme_<..>, dif_<..>, tp, tterm, tvar, ratio,
* fit, ...); eq names an equation or a prediction scale or outcome where a
* model has several ("" otherwise); term and col are canonical names
* (tcanon below); quantity is b, se, stat, p, V, chi2, F, df, df_r, omitted,
* at, ...
*
* Canonical names (tcanon): the markers Stata adds to a factor level or a
* covariate are removed, "2bn.f1" -> "2.f1", "co.x2" -> "c.x2", "o.z" -> "z",
* "1bn._at" -> "at1", "r2vs1._at" -> "at2vs1", "r2vs1.f1" -> "2vs1.f1". A
* name with a base marker (b, not bn) on any component is Stata's base row
* and is skipped (kind "base"); a name with an omitted marker (o) and no base
* marker is an omitted column, or a margin margins reports as not estimable
* (kind "omit"), posted as quantity "omitted" with value 1.

capture frame drop T
frame create T str10 family str12 model str16 case str12 spec str32 block str16 eq str80 term str40 col str12 quantity double value

set type double
global T_MDF ""

capture program drop tp
program define tp
    args block eq term col quantity value
    frame post T ("$T_FAM") ("$T_MODEL") ("$T_CASE") ("$T_SPEC") ("`block'") ("`eq'") ("`term'") ("`col'") ("`quantity'") (`value')
end

* tcanon <name>: r(name), the canonical name, and r(kind): ok, base or omit
capture program drop tcanon
program define tcanon, rclass
    args nm
    local parts = subinstr("`nm'", "#", " ", .)
    local out ""
    local kind "ok"
    local isbase 0
    local isomit 0
    foreach p of local parts {
        local c "`p'"
        if ustrregexm("`p'", "^r([0-9]+)vs([0-9]+)(o?)\.(.+)$") {
            local v = ustrregexs(4)
            if ustrregexs(3) == "o" local isomit 1
            local c = ustrregexs(1) + "vs" + ustrregexs(2) + "." + "`v'"
            if "`v'" == "_at" local c = "at" + ustrregexs(1) + "vs" + ustrregexs(2)
        }
        else if ustrregexm("`p'", "^([0-9]+)(bno|bn|b|o|)\.(.+)$") {
            local lv = ustrregexs(1)
            local mk = ustrregexs(2)
            local v = ustrregexs(3)
            if inlist("`mk'", "b") local isbase 1
            if inlist("`mk'", "o", "bno") local isomit 1
            local c "`lv'.`v'"
            if "`v'" == "_at" local c "at`lv'"
        }
        else if ustrregexm("`p'", "^(co|c|o)\.(.+)$") {
            local mk = ustrregexs(1)
            local v = ustrregexs(2)
            if inlist("`mk'", "co", "o") local isomit 1
            local c "c.`v'"
            if "`mk'" == "o" local c "`v'"
        }
        local out = cond("`out'" == "", "`c'", "`out'#`c'")
    }
    * a main-effect covariate is written without c. (Stata's own convention)
    if !strpos("`out'", "#") & substr("`out'", 1, 2) == "c." local out = substr("`out'", 3, .)
    if `isbase' local kind "base"
    else if `isomit' local kind "omit"
    return local name "`out'"
    return local kind "`kind'"
end

* tpcoef <block> <T> [<V>] [keepeq]: the rows of r(table) (or any table with
* rows b, se, z or t, pvalue) of a coefficient vector; with V, its elements.
* keepeq: the equation of each column goes to eq (multi-equation models);
* otherwise eq is "".
capture program drop tpcoef
program define tpcoef
    args block T V keepeq
    local cn : colfullnames `T'
    local k = colsof(`T')
    local ib = rownumb(`T', "b")
    local ise = rownumb(`T', "se")
    local iz = rownumb(`T', "z")
    if missing(`iz') local iz = rownumb(`T', "t")
    local ip = rownumb(`T', "pvalue")
    forvalues j = 1/`k' {
        local f : word `j' of `cn'
        local eq ""
        local nm "`f'"
        if strpos("`f'", ":") {
            local eq = substr("`f'", 1, strpos("`f'", ":") - 1)
            local nm = substr("`f'", strpos("`f'", ":") + 1, .)
        }
        * the base equation of a multinomial model (T_SKIPEQ) holds zeros
        if "$T_SKIPEQ" != "" & "`eq'" == "$T_SKIPEQ" continue
        if "`keepeq'" == "" local eq ""
        tcanon `nm'
        local cname "`r(name)'"
        if "`r(kind)'" == "base" continue
        if "`r(kind)'" == "omit" {
            tp `block' "`eq'" "`cname'" "" omitted 1
            continue
        }
        tp `block' "`eq'" "`cname'" "" b `T'[`ib',`j']
        if !missing(`ise') tp `block' "`eq'" "`cname'" "" se `T'[`ise',`j']
        * a statistic or p-value Stata leaves missing (nbreg, irr's alpha) is
        * not posted
        if !missing(`iz') {
            if !missing(`T'[`iz',`j']) tp `block' "`eq'" "`cname'" "" stat `T'[`iz',`j']
        }
        if !missing(`ip') {
            if !missing(`T'[`ip',`j']) tp `block' "`eq'" "`cname'" "" p `T'[`ip',`j']
        }
    }
    if "`V'" != "" {
        local cn : colfullnames `V'
        local k = colsof(`V')
        forvalues i = 1/`k' {
            local fi : word `i' of `cn'
            local eqi ""
            local ni "`fi'"
            if strpos("`fi'", ":") {
                local eqi = substr("`fi'", 1, strpos("`fi'", ":") - 1)
                local ni = substr("`fi'", strpos("`fi'", ":") + 1, .)
            }
            if "$T_SKIPEQ" != "" & "`eqi'" == "$T_SKIPEQ" continue
            tcanon `ni'
            if "`r(kind)'" != "ok" continue
            local ci "`r(name)'"
            if "`keepeq'" != "" local ci "`eqi':`ci'"
            forvalues j = 1/`k' {
                local fj : word `j' of `cn'
                local eqj ""
                local nj "`fj'"
                if strpos("`fj'", ":") {
                    local eqj = substr("`fj'", 1, strpos("`fj'", ":") - 1)
                    local nj = substr("`fj'", strpos("`fj'", ":") + 1, .)
                }
                if "$T_SKIPEQ" != "" & "`eqj'" == "$T_SKIPEQ" continue
                tcanon `nj'
                if "`r(kind)'" != "ok" continue
                local cj "`r(name)'"
                if "`keepeq'" != "" local cj "`eqj':`cj'"
                tp `block' "" "`ci'" "`cj'" V `V'[`i',`j']
            }
        }
    }
end

* tpmarg <block> <eq> <T> [<V>]: the rows of a margins r(table). A column
* named "focal:at" gives term = canonical focal, col = canonical at part; a
* column without ":" (predictive margins) gives term = canonical name, col =
* "". eq names the prediction (scale or outcome) for models with several.
capture program drop tpmarg
program define tpmarg
    args block eq T V
    local cn : colfullnames `T'
    local k = colsof(`T')
    local ib = rownumb(`T', "b")
    local ise = rownumb(`T', "se")
    local iz = rownumb(`T', "z")
    if missing(`iz') local iz = rownumb(`T', "t")
    local ip = rownumb(`T', "pvalue")
    local keys ""
    forvalues j = 1/`k' {
        local f : word `j' of `cn'
        local a ""
        local nm "`f'"
        if strpos("`f'", ":") {
            local nm = substr("`f'", 1, strpos("`f'", ":") - 1)
            local a = substr("`f'", strpos("`f'", ":") + 1, .)
        }
        tcanon `nm'
        local tn "`r(name)'"
        local kd "`r(kind)'"
        local cl ""
        if "`a'" != "" {
            tcanon `a'
            local cl "`r(name)'"
            if "`r(kind)'" == "omit" & "`kd'" == "ok" local kd "omit"
        }
        local keys "`keys' `kd'|`tn'|`cl'"
        if "`kd'" == "base" continue
        if "`kd'" == "omit" | missing(`T'[`ib',`j']) {
            tp `block' "`eq'" "`tn'" "`cl'" omitted 1
            continue
        }
        tp `block' "`eq'" "`tn'" "`cl'" b `T'[`ib',`j']
        tp `block' "`eq'" "`tn'" "`cl'" se `T'[`ise',`j']
        if !missing(`iz') tp `block' "`eq'" "`tn'" "`cl'" stat `T'[`iz',`j']
        tp `block' "`eq'" "`tn'" "`cl'" p `T'[`ip',`j']
    }
    if "`V'" != "" {
        forvalues i = 1/`k' {
            local ki : word `i' of `keys'
            tokenize "`ki'", parse("|")
            if "`1'" != "ok" | missing(`T'[`ib',`i']) continue
            local ti "`3'|`5'"
            forvalues j = 1/`k' {
                local kj : word `j' of `keys'
                tokenize "`kj'", parse("|")
                if "`1'" != "ok" | missing(`T'[`ib',`j']) continue
                tp `block' "`eq'" "`ti'" "`3'|`5'" V `V'[`i',`j']
            }
        }
    }
end

* tmarg <block> <eq> <margins command and options>: runs it quietly and posts
* r(table) and r(V); a margins command that fails posts its return code
capture program drop tmarg
program define tmarg
    gettoken block 0 : 0
    gettoken eq 0 : 0
    * T_MDF: margins' df() option when set (t on the model's df where
    * margins would use z: after xtreg, fe and be)
    if `"$T_MDF"' != "" {
        if strpos(`"`0'"', ",") local 0 `"`0' $T_MDF"'
        else local 0 `"`0', $T_MDF"'
    }
    capture noisily `0'
    if _rc {
        tp `block' "`eq'" "" "" rc _rc
        exit
    }
    tempname T V
    matrix `T' = r(table)
    matrix `V' = r(V)
    tpmarg `block' "`eq'" `T' `V'
end

* tmarg_both <block> <eq> <margins command and options>: as tmarg, with
* noestimcheck; and margins' own estimability flags, without it, posted to
* block est_<block> (quantity estimable, 1 or 0), as behavior only
capture program drop tmarg_both
program define tmarg_both
    gettoken block 0 : 0
    gettoken eq 0 : 0
    if `"$T_MDF"' != "" local 0 `"`0' $T_MDF"'
    capture noisily `0' noestimcheck
    if _rc {
        tp `block' "`eq'" "" "" rc _rc
        exit
    }
    tempname T V
    matrix `T' = r(table)
    matrix `V' = r(V)
    tpmarg `block' "`eq'" `T' `V'
    quietly `0'
    matrix `T' = r(table)
    local cn : colfullnames `T'
    forvalues j = 1/`=colsof(`T')' {
        local f : word `j' of `cn'
        local a ""
        local nm "`f'"
        if strpos("`f'", ":") {
            local nm = substr("`f'", 1, strpos("`f'", ":") - 1)
            local a = substr("`f'", strpos("`f'", ":") + 1, .)
        }
        tcanon `nm'
        local tn "`r(name)'"
        local kd "`r(kind)'"
        local cl ""
        if "`a'" != "" {
            tcanon `a'
            local cl "`r(name)'"
            if "`r(kind)'" == "omit" & "`kd'" == "ok" local kd "omit"
        }
        if "`kd'" == "base" continue
        tp est_`block' "`eq'" "`tn'" "`cl'" estimable `=("`kd'" == "ok" & !missing(`T'[1,`j']))'
    }
end

* tmoder <var> <wexp>: the default moderator values of Section 3.6 for a
* covariate, the weighted mean and one analytic-weight SD either side, over
* e(sample): r(m), r(s), r(lo), r(hi), and r(ndist), its distinct values
capture program drop tmoder
program define tmoder, rclass
    args v wexp
    quietly summarize `v' if e(sample) `wexp'
    return scalar m = r(mean)
    return scalar s = r(sd)
    return scalar lo = r(mean) - r(sd)
    return scalar hi = r(mean) + r(sd)
end

* ttest <block> <name> <stat> <df> <p> [<df_r>]: one row of a test table
capture program drop ttest
program define ttest
    args block name stat df p dfr
    tp `block' "" "`name'" "" stat `stat'
    tp `block' "" "`name'" "" df `df'
    tp `block' "" "`name'" "" p `p'
    if "`dfr'" != "" tp `block' "" "`name'" "" df_r `dfr'
end

* tsave <file>: the frame T, saved without replace (a reference file is
* never overwritten)
capture program drop tsave
program define tsave
    args file
    frame T {
        compress
        save "`file'"
        display as text "wrote `file': " _N " rows"
    }
end

* tturn <block> <term> <b1> <b2> [<fn>]: the turning point of a covariate
* entered with its square (Section 3.8), -b1 / (2 b2), by nlcom, with b1 and
* b2 the coefficients' names as _b[] takes them; stat b/se and p from t on
* e(df_r) when the model has it, otherwise z; kind 1 for a maximum (b2 < 0);
* with fn log or ihs, also bx = exp(tau) or sinh(tau) and sex = its SE
* (exp(tau) se, cosh(tau) se), each only when it is not missing (an
* overflow; INTERACTIONS_SPEC.md, Section 3.8, X1-K)
capture program drop tturn
program define tturn
    args block term b1 b2 fn
    quietly nlcom (tp: -_b[`b1'] / (2 * _b[`b2']))
    tempname B V tb ts tz tpv tk tx tsx
    matrix `B' = r(b)
    matrix `V' = r(V)
    scalar `tb' = `B'[1,1]
    scalar `ts' = sqrt(`V'[1,1])
    scalar `tz' = `tb' / `ts'
    if !missing(e(df_r)) scalar `tpv' = 2 * ttail(e(df_r), abs(`tz'))
    else scalar `tpv' = 2 * normal(-abs(`tz'))
    scalar `tk' = (_b[`b2'] < 0)
    tp `block' "" "`term'" "" b `tb'
    tp `block' "" "`term'" "" se `ts'
    tp `block' "" "`term'" "" stat `tz'
    tp `block' "" "`term'" "" p `tpv'
    tp `block' "" "`term'" "" kind `tk'
    if "`fn'" == "log" {
        scalar `tx' = exp(`tb')
        scalar `tsx' = exp(`tb') * `ts'
    }
    if "`fn'" == "ihs" {
        scalar `tx' = sinh(`tb')
        scalar `tsx' = cosh(`tb') * `ts'
    }
    if inlist("`fn'", "log", "ihs") {
        if !missing(`tx') tp `block' "" "`term'" "" bx `tx'
        if !missing(`tsx') tp `block' "" "`term'" "" sex `tsx'
    }
end

* tmain_margins <wsum> <eq> [<predict option>]: the main model's margins
* blocks for one prediction (eq names it; predopt as margins takes it, for
* example predict(outcome(#2)) or predict(e(0,.)); "" for the default):
* ame, mem, mem_at, pm_f1, pm_f2, mod_x2, cme_x1_x2, cmeu_x1_x2, cme_x1_treat,
* cme_x2_f1, cme_f1_f2, cme_f1_x2 and their dif_ blocks. Globals: T_DYDX,
* the variables of dydx() (default *); T_NOPM = 1 skips pm_f1 and pm_f2.
* wsum is "[aweight =
* w]" when weighted, so that the moderator's mean and SD are the weighted
* ones (Section 3.6). mem_at and mod_x2 are posted once, with eq "".
capture program drop tmain_margins
program define tmain_margins
    args wsum eq pr
    local dx "*"
    if "$T_DYDX" != "" local dx "$T_DYDX"
    tmarg ame "`eq'" margins, dydx(`dx') `pr'
    tmarg mem "`eq'" margins, dydx(`dx') atmeans `pr'
    tempname AT
    quietly margins, dydx(`dx') atmeans `pr'
    matrix `AT' = r(at)
    local an : colnames `AT'
    forvalues j = 1/`=colsof(`AT')' {
        local a : word `j' of `an'
        tcanon `a'
        local an1 "`r(name)'"
        capture frame T: count if block == "mem_at" & term == "`an1'" & family == "$T_FAM" & model == "$T_MODEL" & case == "$T_CASE" & spec == "$T_SPEC"
        if r(N) == 0 tp mem_at "" "`an1'" "" at `AT'[1,`j']
    }
    if "$T_NOPM" != "1" {
        tmarg pm_f1 "`eq'" margins f1, `pr'
        tmarg pm_f2 "`eq'" margins f2, `pr'
    }
    tmoder x2 "`wsum'"
    local lo : display %24.17g r(lo)
    local m : display %24.17g r(m)
    local hi : display %24.17g r(hi)
    capture frame T: count if block == "mod_x2" & family == "$T_FAM" & model == "$T_MODEL" & case == "$T_CASE" & spec == "$T_SPEC"
    if r(N) == 0 {
        tp mod_x2 "" x2 at1 value `lo'
        tp mod_x2 "" x2 at2 value `m'
        tp mod_x2 "" x2 at3 value `hi'
    }
    local dv "`lo' `m' `hi'"
    tmarg cme_x1_x2 "`eq'" margins, dydx(x1) at(x2 = (`dv')) `pr'
    tmarg dif_x1_x2 "`eq'" margins, dydx(x1) at(x2 = (`dv')) contrast(atcontrast(r)) `pr'
    tmarg cmeu_x1_x2 "`eq'" margins, dydx(x1) at(x2 = (-1 0.5 2 9)) `pr'
    tmarg difu_x1_x2 "`eq'" margins, dydx(x1) at(x2 = (-1 0.5 2 9)) contrast(atcontrast(r)) `pr'
    tmarg cme_x1_treat "`eq'" margins, dydx(x1) at(treat = (0 1)) `pr'
    tmarg dif_x1_treat "`eq'" margins, dydx(x1) at(treat = (0 1)) contrast(atcontrast(r)) `pr'
    tmarg cme_x2_f1 "`eq'" margins f1, dydx(x2) `pr'
    tmarg dif_x2_f1 "`eq'" margins r.f1, dydx(x2) `pr'
    tmarg cme_f1_f2 "`eq'" margins f2, dydx(f1) `pr'
    tmarg dif_f1_f2 "`eq'" margins r.f2, dydx(f1) `pr'
    tmarg cme_f1_x2 "`eq'" margins, dydx(f1) at(x2 = (`dv')) `pr'
    tmarg dif_f1_x2 "`eq'" margins, dydx(f1) at(x2 = (`dv')) contrast(atcontrast(r)) `pr'
end

* tcols <terms> [<eq>]: r(cols), the columns of the terms that the current
* fit estimates (neither a base level nor omitted), as Stata names them, with
* "[eq]" in front when eq is given
capture program drop tcols
program define tcols, rclass
    args terms eq
    local bn : colnames e(b)
    local bq : coleq e(b)
    quietly fvexpand `terms'
    local ex "`r(varlist)'"
    local out ""
    foreach c of local ex {
        tcanon `c'
        if "`r(kind)'" != "ok" continue
        local cn "`r(name)'"
        * present and not omitted in e(b) (in the equation given)
        local j = 0
        local found 0
        foreach b of local bn {
            local ++j
            local q : word `j' of `bq'
            if "`eq'" != "" & "`q'" != "`eq'" continue
            tcanon `b'
            if "`r(kind)'" == "ok" & "`r(name)'" == "`cn'" local found 1
        }
        if `found' local out = trim("`out' " + cond("`eq'" != "", "[`eq']", "") + "`c'")
    }
    return local cols "`out'"
end

* tlr <block> <name> <terms> <fitcmd>: the likelihood-ratio test of the
* columns of terms (Section 3.9): the fit refitted with each column
* constrained to 0 (constraints(), so the other columns keep their coding),
* LR = 2 (ll - ll_r) on q df. fitcmd is the full command with its options
* (it must end with its options, comma included); the current estimates are
* the full fit and are restored afterwards. eqs: the equations to constrain
* (global T_LREQ, "" for a single-equation model); T_VARY, the canonical
* names of the columns with a coefficient per equation when the others share
* one (only the first equation's is constrained for those); T_CONSOPT, the
* fit's option for extra constraints (constraints by default).
capture program drop tlr
program define tlr
    args block name terms fitcmd
    tempname llf
    scalar `llf' = e(ll)
    estimates store TLR_FULL
    local clist ""
    local q 0
    local eqs "$T_LREQ"
    if "`eqs'" == "" local eqs "_none_"
    local first : word 1 of `eqs'
    foreach eq of local eqs {
        local e2 = cond("`eq'" == "_none_", "", "`eq'")
        tcols "`terms'" "`e2'"
        foreach c in `r(cols)' {
            * a column with one coefficient across equations (the generalized
            * ordered model's parallel columns, T_VARY naming the others) is
            * constrained in the first equation only
            if "$T_VARY" != "" & "`eq'" != "`first'" {
                local cb "`c'"
                if substr("`c'", 1, 1) == "[" local cb = substr("`c'", strpos("`c'", "]") + 1, .)
                tcanon `cb'
                local vlist "$T_VARY"
                local cbn "`r(name)'"
                local isv : list posof "`cbn'" in vlist
                if `isv' == 0 continue
            }
            local ++q
            constraint define `=1500 + `q'' `c' = 0
            local clist "`clist' `=1500 + `q''"
        }
    }
    local copt "constraints"
    if "$T_CONSOPT" != "" local copt "$T_CONSOPT"
    capture noisily `fitcmd' `copt'(`clist')
    local rc = _rc
    tempname llr
    scalar `llr' = e(ll)
    if `rc' == 0 & e(converged) == 1 {
        tempname lr pv
        scalar `lr' = 2 * (`llf' - `llr')
        scalar `pv' = chi2tail(`q', `lr')
        tp `block' "" "`name'" "" stat `lr'
        tp `block' "" "`name'" "" df `q'
        tp `block' "" "`name'" "" p `pv'
    }
    else tp `block' "" "`name'" "" rc `rc'
    forvalues k = 1/`q' {
        constraint drop `=1500 + `k''
    }
    estimates restore TLR_FULL
    estimates drop TLR_FULL
end

* twald <block> <name> <terms>: the Wald test of the columns of terms by
* testparm (every equation where they appear, or the equations of T_LREQ):
* chi2 on q df, or F on (q, df_r) after a model with e(df_r)
capture program drop twald
program define twald
    args block name terms
    local eqs "$T_LREQ"
    if "`eqs'" == "" {
        quietly testparm `terms'
        if !missing(r(F)) ttest `block' "`name'" r(F) r(df) r(p) r(df_r)
        else ttest `block' "`name'" r(chi2) r(df) r(p)
    }
    else {
        local cl ""
        foreach eq of local eqs {
            tcols "`terms'" "`eq'"
            local cl "`cl' `r(cols)'"
        }
        quietly test `cl'
        if !missing(r(F)) ttest `block' "`name'" r(F) r(df) r(p) r(df_r)
        else ttest `block' "`name'" r(chi2) r(df) r(p)
    }
end

* tmain_tests <lr> <fitcmd>: tterm and tvar for the main model's terms and
* variables; LR (by tlr) when lr is "lr", otherwise Wald (twald)
capture program drop tmain_tests
program define tmain_tests
    args lr fitcmd
    local vx1 "x1 c.x1#c.x2 c.treat#c.x1"
    local vx2 "x2 c.x1#c.x2 i.f1#c.x2"
    local vtreat "treat c.treat#c.x1"
    local vf1 "i.f1 i.f1#c.x2 i.f1#i.f2"
    local vf2 "i.f2 i.f1#i.f2"
    local vx3 "x3 c.x3#c.x3"
    foreach t in x1 x2 treat i.f1 i.f2 x3 c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.treat#c.x1 c.x3#c.x3 {
        if "`lr'" == "lr" tlr tterm "`t'" "`t'" `"`fitcmd'"'
        else twald tterm "`t'" "`t'"
    }
    foreach v in x1 x2 treat f1 f2 x3 {
        if "`lr'" == "lr" tlr tvar "`v'" "`v`v''" `"`fitcmd'"'
        else twald tvar "`v'" "`v`v''"
    }
end

* tedge_margins <edge> <wsum> <eq> [<predict option>]: the margins of an
* edge case (Section 12): ame (margins, dydx(*)); for t03 (an empty cell)
* ame and pm_f1 with noestimcheck and margins' own estimability flags
* (tmarg_both); for t01 also cme_x1_x2 at x2's defaults
capture program drop tedge_margins
program define tedge_margins
    args e wsum eq pr
    if "`e'" == "t03" {
        tmarg_both ame "`eq'" margins, dydx(*) `pr'
        tmarg_both pm_f1 "`eq'" margins f1, `pr'
    }
    else tmarg ame "`eq'" margins, dydx(*) `pr'
    if "`e'" == "t01" {
        tmoder x2 "`wsum'"
        local lo : display %24.17g r(lo)
        local m : display %24.17g r(m)
        local hi : display %24.17g r(hi)
        tmarg cme_x1_x2 "`eq'" margins, dydx(x1) at(x2 = (`lo' `m' `hi')) `pr'
    }
end

* The edge cases' term lists (Section 12), as locals e_<case> after
* -include-: every family uses them, with its own outcome
local e_t01 "x1 i.f1 c.x1#c.x2"
local e_t01f "x1 x2 i.f1#c.x2"
local e_t02 "x1 treat c.treat#c.treat"
local e_t03 "x1 i.f1 i.f3 i.f1#i.f3"
local e_t05 "x1 i.g50 i.g50#c.x1"
local e_t06 "x2 big1 c.big1#c.x2"
local e_t07 "x1 x2 x4 c.x1#c.x2 c.x4#c.x2 c.x5#c.x2"
local e_t08 "x1 w c.x1#c.w"
local e_t12 "x1 x2m c.x1#c.x2m"
local e_t24 "x1 x6 c.x6#c.x6"
local edges "t01 t01f t02 t03 t05 t06 t07 t08 t12 t24"
local main "x1 x2 treat i.f1 i.f2 x3 c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.treat#c.x1 c.x3#c.x3"

* ------------------------------------------- transformed covariates (85)
* The transformed covariates' margins (INTERACTIONS_SPEC.md, Sections 2.2,
* 3.2, 3.4, 3.6), for the model x1 i.f1 lninc ihsw lnhrs c.lninc#c.x1
* c.ihsw#c.ihsw c.lnhrs#c.lnhrs, with lninc = ln(income), ihsw =
* asinh(wealth), lnhrs = ln(hours) generated variables. Effects are per unit
* of the base variable (income, wealth, hours):
*   AME   margins' dydx() of the generated variable is the average of
*         dm/du; per unit of x it is the average of dm/du t'(x), which is
*         margins with [aweight = w t'(x)] (w the case's weights, 1 without)
*         times c = sum w t'(x) / sum w, a constant: the estimate and SE
*         times c (blocks ame_income, ame_wealth, ame_hours: margins gives no
*         covariance across calls)
*   MEM   at((mean) _all lninc = ln(mean income) ihsw = asinh(mean wealth)
*         lnhrs = ln(mean hours)), the means weighted: the generated
*         variables at the transformation of the mean (Section 3.4); each
*         generated variable's effect times t'(mean x), the block's V scaled
*         to match (block mem)
*   CME   income's effect at x1's default values (cme_income_x1, the
*         [aweight] route), and x1's effect at income's default values on
*         income's own scale, lninc set to their logs (cme_x1_income), with
*         their differences
*   turning points: wealth (sinh tau) and hours (exp tau) by tturn
* ttr_margins <wsum> <wvar> <eq> [<predict option>]
capture program drop ttr_margins
program define ttr_margins
    args wsum wvar eq pr
    tempvar touse wv
    quietly generate byte `touse' = e(sample)
    if "`wvar'" != "" quietly generate double `wv' = `wvar'
    else quietly generate double `wv' = 1
    tmarg ame "`eq'" margins, dydx(x1 f1) `pr'
    foreach set in "lninc income log" "ihsw wealth ihs" "lnhrs hours log" {
        tokenize "`set'"
        local u "`1'"
        local x "`2'"
        local fn "`3'"
        tempvar a
        if "`fn'" == "log" quietly generate double `a' = `wv' / `x' if `touse'
        else quietly generate double `a' = `wv' / sqrt(`x'^2 + 1) if `touse'
        quietly summarize `a' if `touse', meanonly
        local sa = r(sum)
        quietly summarize `wv' if `touse', meanonly
        tempname cc
        scalar `cc' = `sa' / r(sum)
        quietly margins [aweight = `a'] if `touse', dydx(`u') `pr' $T_MDF
        ttr_scale "ame_`x'" "`eq'" "`u'" "`x'" `cc'
        drop `a'
    }
    * MEM at the hand-set point
    local at ""
    tempname cinc cwea chrs
    foreach set in "lninc income log cinc" "ihsw wealth ihs cwea" "lnhrs hours log chrs" {
        tokenize "`set'"
        quietly summarize `2' if `touse' `wsum'
        local mx : display %24.17g r(mean)
        local mx = trim("`mx'")
        if "`3'" == "log" {
            local tv : display %24.17g ln(`mx')
            scalar ``4'' = 1 / `mx'
        }
        else {
            local tv : display %24.17g asinh(`mx')
            scalar ``4'' = 1 / sqrt(`mx'^2 + 1)
        }
        local at "`at' `1' = `=trim("`tv'")'"
    }
    quietly margins, dydx(x1 lninc ihsw lnhrs f1) at((mean) _all `at') `pr' $T_MDF
    ttr_scale mem "`eq'" "lninc ihsw lnhrs" "income wealth hours" "`cinc' `cwea' `chrs'"
    tmarg pm_f1 "`eq'" margins f1, `pr'
    * income's effect at x1's defaults
    tmoder x1 "`wsum'"
    local lo : display %24.17g r(lo)
    local m : display %24.17g r(m)
    local hi : display %24.17g r(hi)
    tempvar a
    quietly generate double `a' = `wv' / income if `touse'
    quietly summarize `a' if `touse', meanonly
    local sa = r(sum)
    quietly summarize `wv' if `touse', meanonly
    tempname cc
    scalar `cc' = `sa' / r(sum)
    quietly margins [aweight = `a'] if `touse', dydx(lninc) at(x1 = (`lo' `m' `hi')) `pr' $T_MDF
    ttr_scale cme_income_x1 "`eq'" "lninc" "income" `cc'
    quietly margins [aweight = `a'] if `touse', dydx(lninc) at(x1 = (`lo' `m' `hi')) contrast(atcontrast(r)) `pr' $T_MDF
    ttr_scale dif_income_x1 "`eq'" "lninc" "income" `cc'
    * x1's effect at income's defaults (income's scale, lninc their logs)
    tmoder income "`wsum'"
    local l1 : display %24.17g ln(r(lo))
    local l2 : display %24.17g ln(r(m))
    local l3 : display %24.17g ln(r(hi))
    capture frame T: count if block == "mod_income" & family == "$T_FAM" & model == "$T_MODEL" & case == "$T_CASE" & spec == "$T_SPEC"
    if r(N) == 0 {
        tmoder income "`wsum'"
        tp mod_income "" income at1 value r(lo)
        tmoder income "`wsum'"
        tp mod_income "" income at2 value r(m)
        tmoder income "`wsum'"
        tp mod_income "" income at3 value r(hi)
    }
    tmarg cme_x1_income "`eq'" margins, dydx(x1) at(lninc = (`l1' `l2' `l3')) `pr'
    tmarg dif_x1_income "`eq'" margins, dydx(x1) at(lninc = (`l1' `l2' `l3')) contrast(atcontrast(r)) `pr'
end

* ttr_scale <block> <eq> <us> <xs> <cs>: post the current margins r(table)
* and r(V) with each generated variable u's rows renamed to its base x and
* scaled by its constant (a scalar's name), the V's rows and columns alike
capture program drop ttr_scale
program define ttr_scale
    args block eq us xs cs
    tempname T V
    matrix `T' = r(table)
    matrix `V' = r(V)
    local cn : colfullnames `T'
    local k = colsof(`T')
    local newn ""
    forvalues j = 1/`k' {
        local f : word `j' of `cn'
        local fac 1
        local nu = wordcount("`us'")
        forvalues i = 1/`nu' {
            local u : word `i' of `us'
            local x : word `i' of `xs'
            local c : word `i' of `cs'
            if "`f'" == "`u'" | strpos("`f'", "`u':") == 1 {
                local fac = scalar(`c')
                local f = subinstr("`f'", "`u'", "`x'", 1)
            }
        }
        local newn "`newn' `f'"
        forvalues r = 1/2 {
            matrix `T'[`r', `j'] = `T'[`r', `j'] * `fac'
        }
        forvalues i = 1/`k' {
            matrix `V'[`j', `i'] = `V'[`j', `i'] * `fac'
            matrix `V'[`i', `j'] = `V'[`i', `j'] * `fac'
        }
    }
    matrix colnames `T' = `newn'
    matrix colnames `V' = `newn'
    matrix rownames `V' = `newn'
    tpmarg `block' "`eq'" `T' `V'
end

* ttr_tests <lr> <fitcmd>: tterm and tvar for the transformed model
capture program drop ttr_tests
program define ttr_tests
    args lr fitcmd
    foreach t in x1 i.f1 lninc ihsw lnhrs c.lninc#c.x1 c.ihsw#c.ihsw c.lnhrs#c.lnhrs {
        if "`lr'" == "lr" tlr tterm "`t'" "`t'" `"`fitcmd'"'
        else twald tterm "`t'" "`t'"
    }
    foreach v in "x1|x1 c.lninc#c.x1" "f1|i.f1" "income|lninc c.lninc#c.x1" "wealth|ihsw c.ihsw#c.ihsw" "hours|lnhrs c.lnhrs#c.lnhrs" {
        gettoken nm cols : v, parse("|")
        local cols = substr("`cols'", 2, .)
        if "`lr'" == "lr" tlr tvar "`nm'" "`cols'" `"`fitcmd'"'
        else twald tvar "`nm'" "`cols'"
    }
end

* ttr_tp: the turning points of wealth (sinh tau) and hours (exp tau)
capture program drop ttr_tp
program define ttr_tp
    args pre
    tturn tp_wealth wealth `pre'ihsw `pre'c.ihsw#c.ihsw ihs
    tturn tp_hours hours `pre'lnhrs `pre'c.lnhrs#c.lnhrs log
end
local trterms "x1 i.f1 lninc ihsw lnhrs c.lninc#c.x1 c.ihsw#c.ihsw c.lnhrs#c.lnhrs"

* tmata_tr <eq> <stat> <a> <b> <wsum>: the transformed model's blocks for one
* statistic of the Tobit family, by the Mata formulas (terms_stata_mata.do),
* whose map of transformed variables makes every effect per unit of the base
* variable: the blocks of ttr_margins, with the same names
capture program drop tmata_tr
program define tmata_tr
    args eq stat a b wsum
    tmata_block ame "`eq'" `stat' `a' `b' ";cov|x1|data|-;dc|f1=2=1|data|-;dc|f1=3=1|data|-" "x1| 2.f1| 3.f1|"
    foreach x in income wealth hours {
        tmata_block ame_`x' "`eq'" `stat' `a' `b' ";cov|`x'|data|-" "`x'|"
    }
    tmata_block mem "`eq'" `stat' `a' `b' ";cov|x1|means|-;cov|income|means|-;cov|wealth|means|-;cov|hours|means|-;dc|f1=2=1|means|-;dc|f1=3=1|means|-" ///
        "x1| income| wealth| hours| 2.f1| 3.f1|"
    tmata_block pm_f1 "`eq'" `stat' `a' `b' ";pm|f1=1|data|-;pm|f1=2|data|-;pm|f1=3|data|-" "1.f1| 2.f1| 3.f1|"
    tmoder x1 "`wsum'"
    local v1 = trim(string(r(lo), "%24.17g"))
    local v2 = trim(string(r(m), "%24.17g"))
    local v3 = trim(string(r(hi), "%24.17g"))
    local it ";cov|income|data|x1=`v1';cov|income|data|x1=`v2';cov|income|data|x1=`v3'"
    tmata_block cme_income_x1 "`eq'" `stat' `a' `b' "`it'" "income|at1 income|at2 income|at3"
    tmata_block dif_income_x1 "`eq'" `stat' `a' `b' "`it'" "income|at2vs1 income|at3vs1" contrast
    tmoder income "`wsum'"
    local i1 = trim(string(r(lo), "%24.17g"))
    local i2 = trim(string(r(m), "%24.17g"))
    local i3 = trim(string(r(hi), "%24.17g"))
    capture frame T: count if block == "mod_income" & family == "$T_FAM" & model == "$T_MODEL" & case == "$T_CASE" & spec == "$T_SPEC"
    if r(N) == 0 {
        tp mod_income "" income at1 value `i1'
        tp mod_income "" income at2 value `i2'
        tp mod_income "" income at3 value `i3'
    }
    local it ";cov|x1|data|income=`i1';cov|x1|data|income=`i2';cov|x1|data|income=`i3'"
    tmata_block cme_x1_income "`eq'" `stat' `a' `b' "`it'" "x1|at1 x1|at2 x1|at3"
    tmata_block dif_x1_income "`eq'" `stat' `a' `b' "`it'" "x1|at2vs1 x1|at3vs1" contrast
end
