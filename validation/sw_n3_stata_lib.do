* sw_n3_stata_lib.do
*
* The exact p-value of the Shapiro-Wilk W at n = 3, for do-file 87's block
* sw at spec n3 (PATCH_1_4_1_INTERFACE.md, Section 7; QD-4 (a) of
* PATCH_1_4_1_SPEC.md). Stata's swilk reports W at every n, but at n = 3 its
* p-value is an approximation; this program gives the exact one. Not a
* pipeline step, so not numbered; a do-file reads it with -include- or -do-.
*
* The method: at n = 3, W lies between 3/4 and 1, and under normality its
* distribution function is
*     P(W <= w) = (6 / pi) (asin(sqrt(w)) - asin(sqrt(3/4))),  3/4 <= w <= 1
* (Shapiro and Wilk 1965, Biometrika 52: 591-611, the exact distribution of
* W for n = 3). The same formula, with the probability set to 0 below
* w = 3/4, is the exact p-value of R's src/library/stats/src/swilk.c
* (Copyright (C) 2000-2016 The R Core Team, GPL-2 or later; R 4.5.3, svn tag
* R-4-5-3), which stats::shapiro.test() reports at n = 3. As there, the
* p-value is this lower-tail probability (a small W is evidence against
* normality), and z = -invnormal(p), the normalizing transformation's sign
* convention (large when W is small).
*
* Syntax:  sw_n3 <exp>
*   <exp> gives W: the name of a scalar holding swilk's r(W) (the safe form,
*   which keeps W's full double precision), or any expression for W.
*   Example:  quietly swilk e
*             scalar W3 = r(W)
*             sw_n3 W3
* Stored results:  r(p)  the exact p-value of W at n = 3
*                  r(z)  -invnormal(r(p))
* A W rounded just above 1 is taken as 1 (p = 1), and a W below 3/4 gives
* p = 0, as swilk.c gives it (z is then missing).
*
* Written in 1.4.1 (phase Q1); run first in phase Q2, inside do-file 87.

capture program drop sw_n3
program define sw_n3, rclass
    version 19
    tempname w p
    scalar `w' = (`0')
    if missing(`w') {
        display as error "sw_n3: W is missing"
        exit 498
    }
    scalar `p' = (6 / c(pi)) * (asin(sqrt(min(`w', 1))) - asin(sqrt(3 / 4)))
    if `p' < 0 scalar `p' = 0
    return scalar p = `p'
    return scalar z = -invnormal(`p')
end
