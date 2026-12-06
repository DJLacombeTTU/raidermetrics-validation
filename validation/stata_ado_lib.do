* stata_ado_lib.do
*
* The ado folder and the checks of the user-written commands, for every
* do-file that uses one (19, 21, 21a, 21b, 22 and 28). Each reads it with
* -include- (not -do-), so the local adodir and the recorded hashes stay
* defined in the do-file. Not a pipeline step, so not numbered.
*
* The ado folder (R4 of 1.0.0, O4): the environment variable
* RAIDERMETRICS_STATA_ADO when it is set, otherwise
* %USERPROFILE%\Desktop\jamovi_dev\tools\stata_ado. It goes first on the
* ado-path for the run (adopath ++), ahead of the owner's PLUS, which also
* holds SPost13 and an older gologit2 (3.2.5). Set the variable in the same
* PowerShell command that starts Stata, so the batch process inherits it
* (CLAUDE.md, "Set the environment variables in the command that starts the
* job"). The commands are installed there by the setup in ORDINAL_SPEC.md
* ("Installing the commands on a new machine"), never by a do-file.
*
* The version checks (R4 of 1.0.0, O5): rm_check_ado <command> <SHA-256>
* stops the do-file unless <command>.ado is read from the ado folder and its
* SHA-256, computed with Windows' certutil, is the value ORDINAL_SPEC.md
* records (its hash table), as brant.ado has been checked since 2026-11-03.

local adodir : env RAIDERMETRICS_STATA_ADO
if `"`adodir'"' == "" local adodir = subinstr("`: env USERPROFILE'", "\", "/", .) + "/Desktop/jamovi_dev/tools/stata_ado"
local adodir = subinstr(`"`adodir'"', "\", "/", .)
if substr("`adodir'", -1, 1) == "/" local adodir = substr("`adodir'", 1, strlen("`adodir'") - 1)
adopath ++ "`adodir'"

* The recorded SHA-256 of each command's .ado file (ORDINAL_SPEC.md)
local sha_gologit2 "f6660e65542f732cb8b4d98e5963b1dde6daa1d38b9d1547316176d7f881f7c4"
local sha_oparallel "b648f1124de0bf3fcb4e2a7bc47d5a32db5eb4b2ba2d51ac13a1091f4eaa7d49"

capture program drop rm_check_ado
program define rm_check_ado
    args cmd sha adodir
    capture findfile `cmd'.ado
    if _rc {
        display as error "`cmd' is not installed: `cmd'.ado is not on the ado-path."
        display as error "Install it into `adodir' as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
        exit 601
    }
    local fn = subinstr("`r(fn)'", "\", "/", .)
    if strpos("`fn'", "`adodir'") != 1 {
        display as error "`cmd' is read from `fn', not from `adodir'."
        display as error "Install it into `adodir' as ORDINAL_SPEC.md describes (Installing the commands on a new machine)."
        exit 601
    }
    tempfile hash
    tempname fh
    shell certutil -hashfile "`fn'" SHA256 > "`hash'"
    local got ""
    capture file open `fh' using "`hash'", read text
    if _rc == 0 {
        file read `fh' line
        file read `fh' line
        file close `fh'
        local got = lower(subinstr(strtrim(`"`line'"'), " ", "", .))
    }
    if "`got'" != "`sha'" {
        display as error "`cmd'.ado (`fn') has SHA-256 `got', not the recorded `sha': another version of `cmd'."
        display as error "Install the version ORDINAL_SPEC.md records into `adodir' (Installing the commands on a new machine)."
        exit 9
    }
    display as text "  `cmd'.ado's SHA-256 is the recorded value"
end
