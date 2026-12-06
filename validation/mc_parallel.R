# mc_parallel.R
#
# Parallel replications for new Monte Carlo scripts (CLAUDE.md, "Monte Carlo
# in parallel"). Sourced from the repository root, after r_validation_lib.R.
# Existing scripts (04 to 55) stay serial. Used by 73, by 1.1.0's 78b, 85b and 86, and by
# 1.2.0's 92b, 92d and 93b (diag_r_lib.R's dg_mn_run()) and 94.
#
# mc_run(reps, fun, seed, setup, export, workers, script) runs fun(r) for
# every replication r in reps and returns the results bound in replication
# order:
#   fun      returns a named list of data frames, one per output file, with
#            the same names for every r; it may set further seeds of its own
#   seed     a function of r giving the replication's seed: set.seed(seed(r))
#            runs, in whichever process, just before fun(r)
#   setup    a function of no arguments run once in each worker before any
#            replication: it sources the libraries, calls validation_lib_use()
#            and loads the package (the script runs the same steps itself)
#   export   names of the objects in the calling environment that fun and
#            seed use (constants, data, functions), copied to each worker
#   workers  1 runs every replication in this process, in order, as a serial
#            script does. More starts that many R processes (a PSOCK cluster
#            of the base package parallel), pins each to the performance
#            threads at high priority, gives each this process's working
#            directory and RNG kinds, and hands out the replications one at a
#            time. The default is RAIDERMETRICS_MC_WORKERS, or 8; at most 16,
#            the performance threads
#   script   the script's name, for messages and the workers' namespace check
# Each replication starts from its own seed and the results are put back in
# replication order before binding, so the output files are byte-identical
# whatever the number of workers, provided a replication depends only on r
# and on what setup and export give it: no <<-, no counter or cache carried
# from one replication to the next. Checked by
# validation/mc_parallel_check.R.

# Logical processors 0 to 15: the i9-13900F's performance threads (CLAUDE.md,
# "Common commands")
mc_perf_mask <- 65535

mc_workers <- function() as.integer(Sys.getenv("RAIDERMETRICS_MC_WORKERS", "8"))

# Pin processes to the performance threads at high priority, and read both
# back; stops unless every process reports them
mc_pin <- function(pids, mask = mc_perf_mask) {
  ps <- tempfile(fileext = ".ps1")
  on.exit(unlink(ps))
  writeLines(sprintf(paste0("foreach ($i in @(%s)) { $p = Get-Process -Id $i; $p.PriorityClass = 'High'; ",
                            "$p.ProcessorAffinity = [IntPtr]%d; $p.Refresh(); ",
                            "'{0} {1} {2}' -f $p.Id, $p.PriorityClass, [int64]$p.ProcessorAffinity }"),
                     paste(pids, collapse = ","), mask), ps)
  out <- system2("powershell.exe", c("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", shQuote(ps, type = "cmd")),
                 stdout = TRUE, stderr = TRUE)
  want <- sprintf("%d High %d", pids, mask)
  if (!setequal(trimws(out), want))
    stop("The Monte Carlo workers could not be pinned: ", paste(out, collapse = " | "), call. = FALSE)
  invisible(TRUE)
}

# One replication: its seed, then fun. Built here so that what is sent to a
# worker holds only fun and seed
mc_one <- function(fun, seed) function(r) { set.seed(seed(r)); fun(r) }

# Run in each worker (defined at top level, so that nothing of mc_run's frame
# is sent with them): this process's working directory and RNG kinds; and the
# loaded namespaces under the validation library's rules
mc_worker_init <- function(wd, kinds) { setwd(wd); do.call(RNGkind, as.list(kinds)); invisible() }
mc_worker_check <- function(s) {
  if (!exists("validation_lib_check")) return(paste0(s, ": no namespace check (setup did not source r_validation_lib.R)"))
  utils::tail(utils::capture.output(validation_lib_check(s)), 1)
}

mc_run <- function(reps, fun, seed, setup = NULL, export = character(), workers = mc_workers(),
                   script = "Monte Carlo", envir = parent.frame()) {
  stopifnot(is.function(fun), is.function(seed), length(reps) > 0, !anyDuplicated(reps),
            length(workers) == 1, !is.na(workers), workers >= 1, workers <= 16)
  t0 <- Sys.time()
  one <- mc_one(fun, seed)
  if (workers == 1) {
    res <- lapply(reps, one)
  } else {
    cl <- parallel::makePSOCKcluster(workers)
    on.exit(parallel::stopCluster(cl), add = TRUE)
    mc_pin(unlist(parallel::clusterCall(cl, Sys.getpid)))
    parallel::clusterCall(cl, mc_worker_init, getwd(), RNGkind())
    if (length(export)) parallel::clusterExport(cl, export, envir = envir)
    if (!is.null(setup)) parallel::clusterCall(cl, setup)
    res <- parallel::clusterApplyLB(cl, reps, one)
    for (m in unique(unlist(parallel::clusterCall(cl, mc_worker_check, paste(script, "worker"))))) cat(m, "\n", sep = "")
  }
  res <- res[order(reps)]
  out <- lapply(stats::setNames(nm = names(res[[1]])), function(k) {
    d <- do.call(rbind, lapply(res, `[[`, k))
    rownames(d) <- NULL
    d
  })
  cat(sprintf("%s: %d replications, %d worker%s%s, %.1f s\n", script, length(reps), workers,
              if (workers == 1) "" else "s", if (workers == 1) " (this process)" else " (pinned: affinity 65535, High)",
              as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  out
}
