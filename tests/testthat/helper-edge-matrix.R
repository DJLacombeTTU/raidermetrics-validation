# helper-edge-matrix.R
#
# The R3 edge-case matrix (RELEASE_1_0_PLAN.md, Section 4.1, and Section 6,
# "R3 result"): every analysis, run headless on its bundled data, on each
# edge case, twice: at the analysis's standard errors and with clustered
# standard errors on cluster_id (Panel Regression, whose default is already
# clustered by unit, runs its second time with model-based standard errors).
# A cell's outcome is one of
#   REJECT    the analysis's rejection: jmvcore::reject() was called with
#             the message, and rm_reject()'s code is recorded when there
#             was one;
#   RESULT    tables with values, with or without Notices;
#   EMPTY     no error, but no table holds a value;
#   ERROR     an error that did not come from jmvcore::reject(): an
#             unhandled R error;
#   WARNING   a result, or a rejection, during which an R warning escaped.
# A case that should give a result the same as another run's also carries an
# invariance check (em_check()): renamed variables give the same numbers;
# a covariate (or the outcome) multiplied by a constant gives the
# coefficients divided (or multiplied) by it; a 50-level factor gives the
# coefficients of its 49 indicators entered as covariates.
#
# The 18 columns are the 11 analyses at their defaults, every optional table
# on, plus zero inflation (Poisson and negative binomial), the multinomial
# probit, and the panel's pooled, random-effects, between and
# first-difference estimators. test-edge-matrix.R runs every cell and checks
# it against tests/testthat/fixtures/edge_matrix_expected.csv.
#
# 1.1.0's rows T01 to T28 (INTERACTIONS_SPEC.md, Section 12) are at the end
# of this file, apart from em_cases(): the test-edge-terms-*.R files run them
# against tests/testthat/fixtures/edge_matrix_terms_expected.csv. 1.2.0's
# rows D01 to D20 (DIAGNOSTICS_SPEC.md, Section 13) follow them: the
# test-edge-diag-*.R files run them against
# tests/testthat/fixtures/edge_matrix_diag_expected.csv. 1.3.0's rows Y01 to
# Y20 (EXTENSIONS_SPEC.md, Section 8.3) follow them: the
# test-edge-extensions-*.R files run them against
# tests/testthat/fixtures/edge_matrix_extensions_expected.csv. 1.4.0's rows
# P01 to P08, the group "outputs" (IMPROVEMENTS_SPEC.md, Section 11.2), come
# last: the test-edge-outputs-*.R files run them against
# tests/testthat/fixtures/edge_matrix_outputs_expected.csv.

em_f1 <- c("Low income", "Middle income", "High income")

em_read <- function(file, factors = character(0), levels = list()) {
  d <- utils::read.csv(validation_path("data", file), stringsAsFactors = FALSE)
  for (v in factors) d[[v]] <- factor(d[[v]], levels = levels[[v]] %||% sort(unique(d[[v]])))
  d
}
`%||%` <- function(a, b) if (is.null(a)) b else a

# The data of each column, read once
em_data <- local({
  cache <- list()
  function(key) {
    if (is.null(cache[[key]])) {
      cache[[key]] <<- switch(key,
        ols = em_read("sim_ols_pw.csv", "f1", list(f1 = em_f1)),
        binary = em_read("sim_binary.csv", "f1", list(f1 = em_f1)),
        ordinal = em_read("sim_ordinal.csv", "f1", list(f1 = em_f1)),
        multinomial = em_read("sim_multinomial.csv", c("f1", "mode"),
                              list(f1 = em_f1, mode = c("Car", "Bus", "Train", "Walk"))),
        fractional = em_read("sim_fractional.csv", "f1", list(f1 = em_f1)),
        count = em_read("sim_count.csv", "f1", list(f1 = em_f1)),
        tobit = em_read("sim_tobit.csv", "f1", list(f1 = em_f1)),
        truncated = em_read("sim_truncated.csv", "f1", list(f1 = em_f1)),
        panel = em_read("sim_panel.csv", "employment", list(employment = c("Full-time", "Part-time", "Unemployed"))))
    }
    cache[[key]]
  }
})

# A column: the analysis function, its data, the variables in each role, the
# options always set (every optional table on), the standard errors of the
# two runs, those used with weights in the first run (where the default
# rejects weights), and whether the outcome can be rescaled
em_col <- function(id, fun, data, roles, fixed = list(), se = c("oim", "cluster"), se_weights = "robust",
                   scale_dep = FALSE, dep_kind = "numeric") {
  list(id = id, fun = fun, data = data, roles = roles, fixed = fixed, se = se, se_weights = se_weights,
       scale_dep = scale_dep, dep_kind = dep_kind)
}

em_columns <- function() {
  r <- function(dep, ...) c(list(dep = dep, cov1 = "x1", cov2 = "x2", fac = "f1", cluster = "cluster_id", weight = "w"),
                            list(...))
  count_fixed <- list(exposure = "months_observed", irr = TRUE, outcomeSummary = TRUE, freqTable = TRUE, ame = TRUE,
                      mem = TRUE, predMargins = TRUE)
  zi <- list(zeroInflated = TRUE, ziTable = TRUE)
  panel <- function(estimator) {
    em_col(paste0("panelreg_", estimator), "panelreg", "panel",
           list(dep = "savings_pct", cov1 = "income_k", cov2 = "debt_ratio", fac = "employment", unit = "household",
                time = "year", weight = "hh_weight"),
           list(estimator = estimator, timeEffects = TRUE, mundlak = estimator %in% c("re", "fe"),
                hausman = estimator %in% c("re", "fe"), panelSummary = TRUE, varComp = TRUE, specTests = TRUE),
           se = c("cluster", "model"), se_weights = "cluster", scale_dep = TRUE)
  }
  list(
    ols = em_col("ols", "ols", "ols", r("y"), list(residPlot = TRUE), se = c("hc1", "cluster"), se_weights = "hc1",
                 scale_dep = TRUE),
    binreg = em_col("binreg", "binreg", "binary", r("ybin"),
                    list(eventLevel = NULL, oddsRatios = TRUE, ame = TRUE, mem = TRUE, predMargins = TRUE,
                         classTable = TRUE, auc = TRUE), dep_kind = "binary"),
    ordreg = em_col("ordreg", "ordreg", "ordinal", r("y_ord"),
                    list(oddsRatios = TRUE, ame = TRUE, mem = TRUE, predMargins = TRUE, brant = TRUE),
                    dep_kind = "categorical"),
    mnreg = em_col("mnreg", "mnreg", "multinomial", r("mode"),
                   list(baseLevel = NULL, rrr = TRUE, ame = TRUE, mem = TRUE, predMargins = TRUE, predTests = TRUE,
                        combineTests = TRUE), dep_kind = "categorical"),
    mnreg_probit = em_col("mnreg_probit", "mnreg", "multinomial", r("mode"),
                          list(baseLevel = NULL, link = "probit", ame = TRUE, mem = TRUE, predMargins = TRUE,
                               predTests = TRUE, combineTests = TRUE), dep_kind = "categorical"),
    fracreg = em_col("fracreg", "fracreg", "fractional", r("stock_share"),
                     list(oddsRatios = TRUE, outcomeSummary = TRUE, ame = TRUE, mem = TRUE, predMargins = TRUE),
                     se = c("robust", "cluster")),
    poissonreg = em_col("poissonreg", "poissonreg", "count", r("late_payments"), c(count_fixed, gof = TRUE),
                        se = c("robust", "cluster")),
    poissonreg_zi = em_col("poissonreg_zi", "poissonreg", "count", r("late_payments_zi"),
                           c(count_fixed, gof = TRUE, zi), se = c("robust", "cluster")),
    nbreg = em_col("nbreg", "nbreg", "count", r("late_payments"), count_fixed),
    nbreg_zi = em_col("nbreg_zi", "nbreg", "count", r("late_payments_zi"), c(count_fixed, zi)),
    tobitreg = em_col("tobitreg", "tobitreg", "tobit", r("contrib_pct"),
                      list(lowerOn = TRUE, lower = 0, upperOn = TRUE, upper = 15, censSummary = TRUE, scale = TRUE,
                           meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE), scale_dep = TRUE),
    truncatedreg = em_col("truncatedreg", "truncatedreg", "truncated", r("assets_k"),
                          list(lowerOn = TRUE, lower = 250, outcomeSummary = TRUE, scale = TRUE, meXb = TRUE,
                               meE = TRUE, mePr = TRUE), scale_dep = TRUE),
    intreg = em_col("intreg", "intreg", "tobit",
                    list(lo = "contrib_lo", hi = "contrib_hi", cov1 = "x1", cov2 = "x2", fac = "f1",
                         cluster = "cluster_id", weight = "w"),
                    list(boundSummary = TRUE, scale = TRUE, meXb = TRUE, meYstar = TRUE, meE = TRUE, mePr = TRUE,
                         meLowerOn = TRUE, meLower = 0, meUpperOn = TRUE, meUpper = 15), scale_dep = TRUE,
                    dep_kind = "interval"),
    panelreg_fe = panel("fe"),
    panelreg_pooled = panel("pooled"),
    panelreg_re = panel("re"),
    panelreg_be = panel("be"),
    panelreg_fd = panel("fd"))
}

# The arguments of one call. `roles` may hold extra covariates (covs_extra),
# a replaced factor list (factors) and weights (use_weights).
em_args <- function(col, data, roles, se, use_weights = FALSE, opts = list()) {
  covs <- c(roles$cov1, roles$cov2, roles$covs_extra)
  if (!is.null(roles$covs_override)) covs <- roles$covs_override
  factors <- if (!is.null(roles$factors_override)) roles$factors_override else roles$fac
  a <- list(data = data, covs = covs, factors = if (length(factors)) factors else NULL)
  if (col$fun == "intreg") {
    a$lowerBound <- roles$lo
    a$upperBound <- roles$hi
  } else {
    a$dep <- roles$dep
  }
  if (col$fun == "panelreg") {
    a$unit <- roles$unit
    a$time <- roles$time
  }
  a$seType <- se
  if (se == "cluster" && col$fun != "panelreg") a$cluster <- roles$cluster
  if (use_weights) a$weights <- roles$weight
  if (isTRUE(col$fixed$zeroInflated)) {
    a$inflCovs <- roles$infl_covs %||% covs
    a$inflFactors <- if (isTRUE(roles$infl_no_factors)) NULL else a$factors
  }
  a <- c(a, col$fixed[setdiff(names(col$fixed), names(a))])
  a[names(opts)] <- opts
  a
}

# The tables of a result: every visible Table, as data frames with their
# row keys, found through the results' items (Groups searched too)
em_tables <- function(res) {
  out <- list()
  walk <- function(items) {
    for (it in items) {
      if (inherits(it, "Table")) {
        if (isTRUE(it$visible)) {
          df <- it$asDF
          df$.key <- vapply(it$rowKeys, function(k) paste(unlist(k), collapse = "|"), "")
          out[[it$name]] <<- df
        }
      } else if (inherits(it, "Group") || inherits(it, "Array")) {
        walk(it$items)
      }
    }
  }
  walk(res$items)
  out
}

em_has_values <- function(tables) {
  any(vapply(tables, function(df) {
    num <- vapply(df, function(x) is.numeric(x) && any(is.finite(x)), TRUE)
    any(num)
  }, TRUE))
}

# Run one call with the rejection, the code and every escaping warning
# recorded. Returns the outcome record; with `keep`, also the results
# object (the D rows read the plots' states from it).
em_call <- function(col, args, keep = FALSE) {
  rec <- new.env()
  rec$code <- character(0)
  rec$reject <- character(0)
  rec$warnings <- character(0)
  orig_rm <- get("rm_reject", envir = asNamespace("raidermetrics"))
  orig_jr <- jmvcore::reject
  t0 <- proc.time()[["elapsed"]]
  res <- testthat::with_mocked_bindings(
    testthat::with_mocked_bindings(
      withCallingHandlers(
        tryCatch(do.call(getExportedValue("raidermetrics", col$fun), args), error = function(e) e),
        warning = function(w) {
          rec$warnings <- c(rec$warnings, conditionMessage(w))
          invokeRestart("muffleWarning")
        }),
      reject = function(formats, ...) {
        rec$reject <- c(rec$reject, paste(formats, collapse = " "))
        orig_jr(formats, ...)
      },
      .package = "jmvcore"),
    rm_reject = function(code, ...) {
      rec$code <- c(rec$code, code)
      orig_rm(code, ...)
    },
    .package = "raidermetrics")
  secs <- proc.time()[["elapsed"]] - t0
  out <- list(seconds = secs, code = paste(unique(rec$code), collapse = ","), warnings = unique(rec$warnings),
              message = "", notices = character(0), tables = NULL)
  if (inherits(res, "error")) {
    out$message <- conditionMessage(res)
    # reject() stops the analysis, so an error after a call to it is that
    # rejection
    out$outcome <- if (length(rec$reject)) "REJECT" else "ERROR"
  } else {
    out$notices <- unname(vapply(Filter(function(i) inherits(i, "Notice"), res$items), function(x) x$content, ""))
    out$tables <- em_tables(res)
    out$outcome <- if (em_has_values(out$tables)) "RESULT" else "EMPTY"
  }
  if (length(out$warnings) && out$outcome != "ERROR") out$outcome <- "WARNING"
  # The code the user sees: the last rejection raised, for a rejection only
  # (a rejection caught inside the analysis, such as an auxiliary fit's, is
  # not the outcome)
  out$code <- if (out$outcome %in% c("REJECT", "WARNING") && length(rec$code)) rec$code[length(rec$code)] else ""
  if (keep && !inherits(res, "error")) out$res <- res
  out
}

# ---- the cases ----------------------------------------------------------

# Rename variables (a named character vector: role = new name). Columns not
# in a role whose names collide with a new name are renamed out of the way.
em_rename <- function(d, roles, map) {
  old <- unlist(roles[names(map)])
  others <- setdiff(names(d), old)
  clash <- intersect(others, map)
  names(d)[match(clash, names(d))] <- paste0("other_", clash)
  names(d)[match(old, names(d))] <- unname(map)
  for (k in names(map)) roles[[k]] <- unname(map[[k]])
  list(data = d, roles = roles)
}

# A 50-level factor, its levels dealt out in turn within each outcome group
# (by the outcome's value for a categorical outcome, by its rank in ten
# groups otherwise), so that every level meets every outcome
em_f50 <- function(d, col, roles) {
  y <- if (col$fun == "intreg") rowMeans(cbind(d[[roles$lo]], d[[roles$hi]]), na.rm = TRUE) else d[[roles$dep]]
  grp <- if (col$dep_kind %in% c("binary", "categorical")) as.integer(factor(y)) else
    as.integer(cut(rank(y, ties.method = "first"), 10))
  lev <- integer(nrow(d))
  for (g in unique(grp)) {
    at <- which(grp == g)
    lev[at] <- (seq_along(at) - 1) %% 50 + 1
  }
  factor(sprintf("L%02d", lev), levels = sprintf("L%02d", 1:50))
}

# G11's data: four rows on which the outcome varies (binary: two 0s and two
# 1s; ordered and multinomial: three categories; zero-inflated: two zeros and
# two positive counts; otherwise four distinct values) and every level of
# the factor appears, so that the covariates and the factor give more
# parameters than rows. Panel: two units at two consecutive times.
em_g11 <- function(d, col, roles) {
  fac <- d[[roles$fac]]
  levs <- levels(droplevels(fac))[1:3]
  if (col$fun == "panelreg") {
    u <- d[[roles$unit]]
    tt <- d[[roles$time]]
    pairs <- list()
    for (unit in unique(u)[1:40]) {
      at <- which(u == unit)
      at <- at[order(tt[at])]
      for (i in seq_len(length(at) - 1)) pairs[[length(pairs) + 1]] <- at[i:(i + 1)]
    }
    for (a in seq_along(pairs)) for (b in seq_along(pairs)) {
      if (b <= a || u[pairs[[a]][1]] == u[pairs[[b]][1]]) next
      rows <- c(pairs[[a]], pairs[[b]])
      if (all(levs %in% as.character(fac[rows])) && length(unique(d[[roles$dep]][rows])) == 4) {
        return(d[rows, , drop = FALSE])
      }
    }
    stop("em_g11: no panel rows found")
  }
  y <- if (col$fun == "intreg") paste(d[[roles$lo]], d[[roles$hi]]) else d[[roles$dep]]
  ok_y <- if (col$fun == "intreg") !(is.na(d[[roles$lo]]) & is.na(d[[roles$hi]])) else !is.na(y)
  zi <- isTRUE(col$fixed$zeroInflated)
  pattern <- if (col$dep_kind == "binary") c(0, 0, 1, 1) else
    if (col$fun == "ordreg") c(1, 2, 3, 3) else
      if (col$fun == "mnreg") c("Car", "Bus", "Train", "Car") else
        if (zi) c("zero", "zero", "pos", "pos") else rep(NA, 4)
  slot_ok <- function(i, r, chosen) {
    if (!ok_y[r] || r %in% chosen) return(FALSE)
    pat <- pattern[i]
    if (zi) return(if (pat == "zero") y[r] == 0 else y[r] > 0 && !(y[r] %in% y[chosen]))
    if (is.na(pat)) {
      if (col$fun == "tobitreg" && !(y[r] > 0 && y[r] < 15)) return(FALSE)
      return(!(y[r] %in% y[chosen]))
    }
    as.character(y[r]) == as.character(pat)
  }
  perms <- rbind(c(1, 2, 3), c(1, 3, 2), c(2, 1, 3), c(2, 3, 1), c(3, 1, 2), c(3, 2, 1))
  for (k in seq_len(nrow(perms))) {
    chosen <- integer(0)
    for (i in 1:4) {
      lev <- if (i <= 3) levs[perms[k, i]] else NA
      cand <- which(vapply(seq_len(nrow(d)), function(r) (is.na(lev) || identical(as.character(fac[r]), lev)) &&
                             slot_ok(i, r, chosen), TRUE))
      if (!length(cand)) break
      chosen <- c(chosen, cand[1])
    }
    if (length(chosen) == 4) return(d[chosen, , drop = FALSE])
  }
  stop("em_g11: no rows found for ", col$id)
}

# Spurious significance (G06, the owner's R3 decision 2a): a coefficient
# shown with a finite test statistic whose SE is near zero, below 1e-6 times
# the same coefficient's SE in the plain run. Residual-based SEs of a fit
# with no residual variation are zero up to rounding, and dividing a slope
# that is zero up to rounding by them gives noise that reads as significant
em_coef_tables <- c("coefs", "timeTable", "unitMeans")
em_stat_col <- function(df) intersect(c("z", "t", "stat"), names(df))[1]
em_check_spurious <- function(cell, base) {
  if (is.null(cell$tables) || is.null(base$tables)) return(NULL)
  for (tn in intersect(em_coef_tables, names(cell$tables))) {
    a <- cell$tables[[tn]]
    b <- base$tables[[tn]]
    sc <- em_stat_col(a)
    if (is.na(sc)) next
    for (i in seq_len(nrow(a))) {
      st <- em_as_num(a[[sc]][i])
      se <- em_as_num(a$se[i])
      if (!is.finite(st) || !is.finite(se)) next
      se0 <- if (!is.null(b)) em_as_num(b$se[match(a$.key[i], b$.key)]) else NA_real_
      if (is.finite(se0) && se < 1e-6 * se0) {
        return(list(ok = FALSE, rel = se / se0, where = paste0(tn, " | ", a$.key[i], " [se ", format(se, digits = 3),
                                                                ", ", sc, " ", format(st, digits = 3), "]")))
      }
    }
  }
  list(ok = TRUE, rel = 0, where = "")
}

# The exact outcome (G16, the owner's R3 decision 2b): y = 1 + x1 + 2 x2.
# The coefficients must be exact (x1 1, x2 2, the intercept 1, or 0 under
# first differences, every other coefficient 0, within the decision rule or
# 1e-8 absolute), and no coefficient may carry a finite test statistic on an
# SE that is zero up to rounding (below 1e-8 times max(1, |estimate|))
em_check_exact <- function(col, cell) {
  if (is.null(cell$tables)) return(NULL)
  worst <- list(ok = TRUE, rel = 0, where = "")
  for (tn in intersect(em_coef_tables, names(cell$tables))) {
    a <- cell$tables[[tn]]
    sc <- em_stat_col(a)
    for (i in seq_len(nrow(a))) {
      key <- a$.key[i]
      est <- em_as_num(a$est[i])
      if (is.na(est)) next
      target <- if (tn != "coefs") 0 else if (key == paste0("cov:", col$roles$cov1)) 1 else
        if (key == paste0("cov:", col$roles$cov2)) 2 else
          if (key == "intercept") (if (identical(col$fixed$estimator, "fd")) 0 else cell$built$intercept %||% 1) else 0
      err <- abs(est - target)
      bad <- if (target == 0) err > 1e-8 else err / abs(target) > 1e-6
      if (bad) return(list(ok = FALSE, rel = err, where = paste0(tn, " | ", key, " [est ", format(est, digits = 6), "]")))
      se <- em_as_num(a$se[i])
      st <- if (is.na(sc)) NA_real_ else em_as_num(a[[sc]][i])
      if (is.finite(st) && is.finite(se) && se <= 1e-8 * max(1, abs(est))) {
        return(list(ok = FALSE, rel = se, where = paste0(tn, " | ", key, " [se ", format(se, digits = 3), ", ", sc, " ",
                                                          format(st, digits = 3), "]")))
      }
    }
  }
  worst
}

em_text <- function(...) intToUtf8(c(...))

# Each case: id, label, the columns it applies to (NULL: all), whether it
# runs in the second (clustered) run only, the builder, and its invariance
# check (none, rename, scale_cov, scale_dep, f50).
em_cases <- function() {
  case <- function(id, label, build, check = "none", applies = NULL, cluster_only = FALSE, weights = FALSE,
                   group = "generic") {
    list(id = id, label = label, build = build, check = check, applies = applies, cluster_only = cluster_only,
         weights = weights, group = group)
  }
  same <- function(d, col, roles) list(data = d, roles = roles)
  dep_set <- function(d, col, roles, f) {
    if (col$fun == "intreg") {
      d[[roles$lo]] <- f(d[[roles$lo]])
      d[[roles$hi]] <- f(d[[roles$hi]])
    } else {
      d[[roles$dep]] <- f(d[[roles$dep]])
    }
    d
  }
  scale_cov <- function(s) function(d, col, roles) {
    d[[roles$cov1]] <- d[[roles$cov1]] * s
    list(data = d, roles = roles, scale = s)
  }
  scale_dep <- function(s) function(d, col, roles) {
    d <- dep_set(d, col, roles, function(v) v * s)
    opts <- list()
    if (col$fun == "tobitreg") opts <- list(lower = 0 * s, upper = 15 * s)
    if (col$fun == "truncatedreg") opts <- list(lower = 250 * s)
    if (col$fun == "intreg") opts <- list(meLower = 0, meUpper = 15 * s)
    list(data = d, roles = roles, opts = opts, scale = s)
  }
  renamer <- function(map) function(d, col, roles) {
    keep <- map[names(map) %in% names(roles) & !vapply(roles[names(map)], is.null, TRUE)]
    em_rename(d, roles, keep)
  }
  numeric_dep <- c("ols", "fracreg", "poissonreg", "poissonreg_zi", "nbreg", "nbreg_zi", "tobitreg", "truncatedreg",
                   "intreg", "panelreg_fe", "panelreg_pooled", "panelreg_re", "panelreg_be", "panelreg_fd")
  long <- function(stem) paste0(stem, "_", strrep("long_name_", 6))
  list(
    case("G01", "0 rows (a new data set: no levels)", function(d, col, roles) {
      d <- d[0, , drop = FALSE]
      for (v in names(d)) if (is.factor(d[[v]])) d[[v]] <- factor(character(0))
      list(data = d, roles = roles)
    }),
    case("G02", "1 row", function(d, col, roles) list(data = d[1, , drop = FALSE], roles = roles)),
    case("G03", "all rows filtered out (0 rows, levels kept)", function(d, col, roles)
      list(data = d[0, , drop = FALSE], roles = roles)),
    case("G04", "the outcome all missing", function(d, col, roles)
      list(data = dep_set(d, col, roles, function(v) v[NA_integer_][seq_along(v)]), roles = roles)),
    case("G05", "a covariate all missing", function(d, col, roles) {
      d[[roles$cov1]] <- NA_real_
      list(data = d, roles = roles)
    }),
    case("G06", "the outcome constant", function(d, col, roles) {
      if (col$fun == "intreg") {
        i <- which(!is.na(d[[roles$lo]]) & !is.na(d[[roles$hi]]))[1]
        d[[roles$lo]] <- d[[roles$lo]][i]
        d[[roles$hi]] <- d[[roles$hi]][i]
      } else {
        d[[roles$dep]] <- d[[roles$dep]][rep(1, nrow(d))]
      }
      list(data = d, roles = roles)
    }, check = "spurious"),
    case("G07", "a covariate constant", function(d, col, roles) {
      d[[roles$cov1]] <- 1
      list(data = d, roles = roles)
    }, check = "omit_cov1"),
    case("G08", "perfectly collinear covariates", function(d, col, roles) {
      d$collin_sum <- d[[roles$cov1]] + d[[roles$cov2]]
      roles$covs_extra <- "collin_sum"
      list(data = d, roles = roles)
    }, check = "omit_extra"),
    case("G09", "a factor with one level", function(d, col, roles) {
      d[[roles$fac]] <- factor(rep(levels(d[[roles$fac]])[1], nrow(d)))
      list(data = d, roles = roles)
    }, check = "omit_fac"),
    case("G10", "a factor with 50 levels", function(d, col, roles) {
      d$f50 <- em_f50(d, col, roles)
      roles$fac <- "f50"
      # The inflation equation keeps the two covariates only: with the 50
      # levels in it too, each zero-inflated fit took about 160 s
      roles$infl_covs <- c(roles$cov1, roles$cov2)
      roles$infl_no_factors <- TRUE
      list(data = d, roles = roles)
    }, check = "f50"),
    case("G11", "more parameters than rows (4 rows, the outcome varying, every level of the factor)", function(d, col, roles)
      list(data = em_g11(d, col, roles), roles = roles)),
    case("G12a", "a covariate times 1e8", scale_cov(1e8), check = "scale_cov"),
    case("G12b", "a covariate times 1e-8", scale_cov(1e-8), check = "scale_cov"),
    # The sign flipped: with G12b, every column with ratios has a ratio that
    # overflows and one that underflows (the owner's R3 decision 6a)
    case("G12e", "a covariate times -1e-8", scale_cov(-1e-8), check = "scale_cov"),
    case("G12c", "the outcome times 1e8 (limits too)", scale_dep(1e8), check = "scale_dep",
         applies = c("ols", "tobitreg", "truncatedreg", "intreg", "panelreg_fe", "panelreg_pooled", "panelreg_re",
                     "panelreg_be", "panelreg_fd")),
    case("G12d", "the outcome times 1e-8 (limits too)", scale_dep(1e-8), check = "scale_dep",
         applies = c("ols", "tobitreg", "truncatedreg", "intreg", "panelreg_fe", "panelreg_pooled", "panelreg_re",
                     "panelreg_be", "panelreg_fd")),
    case("G13a", "a covariate stored as text holding numbers", function(d, col, roles) {
      d[[roles$cov1]] <- format(d[[roles$cov1]], digits = 17, trim = TRUE)
      list(data = d, roles = roles)
    }, check = "rename"),
    case("G13b", "a covariate stored as text holding words", function(d, col, roles) {
      d[[roles$cov1]] <- rep(c("low", "medium", "high"), length.out = nrow(d))
      list(data = d, roles = roles)
    }),
    case("G13c", "a numeric outcome stored as text holding numbers", function(d, col, roles) {
      d <- dep_set(d, col, roles, function(v) ifelse(is.na(v), NA, format(v, digits = 17, trim = TRUE)))
      list(data = d, roles = roles)
    }, check = "rename", applies = numeric_dep),
    case("G14a", "weights all zero", function(d, col, roles) {
      d[[roles$weight]] <- 0
      list(data = d, roles = roles)
    }, weights = TRUE),
    case("G14b", "weights all negative", function(d, col, roles) {
      d[[roles$weight]] <- -1
      list(data = d, roles = roles)
    }, weights = TRUE),
    case("G14c", "weights all missing", function(d, col, roles) {
      d[[roles$weight]] <- NA_real_
      list(data = d, roles = roles)
    }, weights = TRUE),
    case("G15a", "names with spaces", renamer(c(dep = "my outcome", lo = "lower bound", hi = "upper bound",
                                                 cov1 = "x 1", cov2 = "x 2", fac = "f 1", cluster = "cluster id",
                                                 unit = "house hold", time = "the year")), check = "rename"),
    case("G15b", "names with punctuation", renamer(c(dep = "y+z (%)", lo = "lo-[a]", hi = "hi-[b]", cov1 = "x1-(%)",
                                                      cov2 = "x2/$", fac = "f1[a]", cluster = "id#1",
                                                      unit = "unit's id", time = "year:t")), check = "rename"),
    case("G15c", "names with non-English letters",
         renamer(c(dep = em_text(114, 233, 115, 117, 108, 116, 97, 116), lo = em_text(98, 97, 115, 95, 241),
                   hi = em_text(97, 108, 116, 111, 95, 241), cov1 = em_text(97, 241, 111),
                   cov2 = em_text(103, 114, 246, 223, 101), fac = em_text(25910, 20837),
                   cluster = em_text(937, 109, 101, 103, 97), unit = em_text(1076, 1086, 1084),
                   time = em_text(1075, 1086, 1076))), check = "rename"),
    case("G15d", "names of 60 or more characters",
         renamer(c(dep = long("outcome"), lo = long("lower"), hi = long("upper"), cov1 = long("covariate_one"),
                   cov2 = long("covariate_two"), fac = long("factor"), cluster = long("cluster"),
                   unit = long("unit"), time = long("time"))), check = "rename"),
    case("G15e", "R keywords as names (if, TRUE, NA, function, else)",
         renamer(c(dep = "if", lo = "if", hi = "else", cov1 = "TRUE", cov2 = "NA", fac = "function",
                   cluster = "for", unit = "repeat", time = "while")), check = "rename"),
    case("G15f", "names R would make the same (x 1 and x.1)",
         renamer(c(cov1 = "x 1", cov2 = "x.1")), check = "rename"),
    case("G15g", "names of the code's internal columns",
         renamer(c(dep = "w", lo = "w", hi = ".y", cov1 = "(Intercept)", cov2 = "y", fac = "intercept",
                   cluster = "wt", weight = "cluster", unit = "cluster", time = "(weights)")), check = "rename"),
    case("G15h", "the outcome also as a covariate", function(d, col, roles) {
      roles$covs_extra <- if (col$fun == "intreg") roles$lo else roles$dep
      list(data = d, roles = roles)
    }),
    case("G15i", "the cluster variable also as a covariate", function(d, col, roles) {
      roles$covs_extra <- if (col$fun == "panelreg") roles$unit else roles$cluster
      list(data = d, roles = roles)
    }, check = "copy"),
    case("G15j", "the weight variable also as a covariate (weighted)", function(d, col, roles) {
      roles$covs_extra <- roles$weight
      list(data = d, roles = roles)
    }, weights = TRUE, check = "copy"),
    case("G15k", "the outcome also in Factors", function(d, col, roles) {
      roles$factors_override <- c(roles$fac, roles$dep)
      list(data = d, roles = roles)
    }, applies = c("ordreg", "mnreg", "mnreg_probit")),
    case("G16", "the outcome an exact linear function of the covariates (1 + x1 + 2 x2)", function(d, col, roles) {
      v <- d[[roles$cov1]] + 2 * d[[roles$cov2]]
      intercept <- 1
      if (col$fun == "tobitreg") {
        d[[roles$dep]] <- pmin(pmax(1 + v, 0), 15)  # censored at the limits 0 and 15
      } else if (col$fun == "truncatedreg") {
        intercept <- 300  # above the truncation point 250 in every row
        d[[roles$dep]] <- intercept + v
      } else if (col$fun == "intreg") {
        d[[roles$lo]] <- 1 + v - 1
        d[[roles$hi]] <- 1 + v + 1
      } else {
        d[[roles$dep]] <- 1 + v
      }
      list(data = d, roles = roles, intercept = intercept)
    }, check = "exact", applies = c("ols", "tobitreg", "truncatedreg", "intreg", "panelreg_fe", "panelreg_pooled",
                                    "panelreg_re", "panelreg_be", "panelreg_fd")),
    case("C1", "a single cluster", function(d, col, roles) {
      if (col$fun == "panelreg") {
        d <- d[d[[roles$unit]] == d[[roles$unit]][1], , drop = FALSE]
      } else {
        d[[roles$cluster]] <- 1L
      }
      list(data = d, roles = roles)
    }, cluster_only = TRUE),
    case("C2", "the cluster variable all missing", function(d, col, roles) {
      if (col$fun == "panelreg") d[[roles$unit]] <- NA_integer_ else d[[roles$cluster]] <- NA_integer_
      list(data = d, roles = roles)
    }, cluster_only = TRUE),
    case("S1", "interval: every row left-open", function(d, col, roles) {
      d[[roles$hi]] <- d$contrib_pct
      d[[roles$lo]] <- NA_real_
      list(data = d, roles = roles)
    }, applies = "intreg", group = "specific"),
    case("S2", "interval: every row right-open", function(d, col, roles) {
      d[[roles$lo]] <- d$contrib_pct
      d[[roles$hi]] <- NA_real_
      list(data = d, roles = roles)
    }, applies = "intreg", group = "specific"),
    case("S3", "truncated: every row beyond the truncation point", function(d, col, roles)
      list(data = d, roles = roles, opts = list(lower = max(d[[roles$dep]]) + 1)),
      applies = "truncatedreg", group = "specific"),
    case("S4", "truncated: the two limits equal", function(d, col, roles)
      list(data = d, roles = roles, opts = list(lowerOn = TRUE, lower = 300, upperOn = TRUE, upper = 300)),
      applies = "truncatedreg", group = "specific"),
    case("S5", "binary: a single 1", function(d, col, roles) {
      d[[roles$dep]] <- 0L
      d[[roles$dep]][1] <- 1L
      list(data = d, roles = roles)
    }, applies = "binreg", group = "specific"),
    case("S6", "binary: a single 0", function(d, col, roles) {
      d[[roles$dep]] <- 1L
      d[[roles$dep]][1] <- 0L
      list(data = d, roles = roles)
    }, applies = "binreg", group = "specific"),
    case("S7", "ordered: a category with one row", function(d, col, roles) {
      top <- which(d[[roles$dep]] == 5)
      d[[roles$dep]][top[-1]] <- 4
      list(data = d, roles = roles)
    }, applies = "ordreg", group = "specific"),
    case("S11", "ordered: a factor level whose rows are all in the middle categories (2 and 3)", function(d, col, roles) {
      f <- as.character(d[[roles$fac]])
      mid <- which(d[[roles$dep]] %in% c(2, 3))[1:150]
      f[mid] <- "Middle only"
      d[[roles$fac]] <- factor(f, levels = c(levels(d[[roles$fac]]), "Middle only"))
      list(data = d, roles = roles)
    }, applies = "ordreg", group = "specific"),
    case("S8", "multinomial: a category with one row", function(d, col, roles) {
      walk <- which(d[[roles$dep]] == "Walk")
      d[[roles$dep]][walk[-1]] <- "Train"
      list(data = d, roles = roles)
    }, applies = c("mnreg", "mnreg_probit"), group = "specific"),
    case("S9", "panel: the outcome constant within every unit", function(d, col, roles) {
      d[[roles$dep]] <- stats::ave(d[[roles$dep]], d[[roles$unit]])
      list(data = d, roles = roles)
    }, applies = c("panelreg_fe", "panelreg_pooled", "panelreg_re", "panelreg_be", "panelreg_fd"), group = "specific"),
    case("S10", "panel: three units (as many as the terms of the regression on the unit means)", function(d, col, roles) {
      keep <- d[[roles$unit]] %in% unique(d[[roles$unit]])[1:3]
      list(data = d[keep, , drop = FALSE], roles = roles)
    }, applies = c("panelreg_fe", "panelreg_pooled", "panelreg_re", "panelreg_be", "panelreg_fd"), group = "specific")
  )
}

# Whether a case runs in a column's run (1: the default SEs, 2: clustered or,
# for panel, model-based); NA when it does not apply
em_applies <- function(case, col, run) {
  if (!is.null(case$applies) && !(col$id %in% case$applies)) return(FALSE)
  if (case$cluster_only) {
    clustered_run <- if (col$fun == "panelreg") 1 else 2
    return(run == clustered_run)
  }
  TRUE
}

# The SEs of a run; weights cases use se_weights in the first run when the
# default does not take weights
em_se <- function(col, run, weights) {
  se <- col$se[run]
  if (weights && run == 1 && se == "oim") se <- col$se_weights
  se
}

# One cell
em_cell <- function(col, case, run) {
  d <- em_data(col$data)
  roles <- col$roles
  b <- case$build(d, col, roles)
  se <- em_se(col, run, case$weights)
  args <- em_args(col, b$data, b$roles, se, use_weights = case$weights, opts = b$opts %||% list())
  out <- em_call(col, args)
  out$se <- se
  out$built <- b
  out
}

# ---- invariance checks --------------------------------------------------

# Columns whose values do not change when a covariate or the outcome is
# rescaled, those that scale with it, and those that shift (log
# likelihoods): judged by the column name
em_invariant_cols <- c("z", "t", "p", "df", "df1", "df2", "chi2", "f", "stat", "n", "nclust", "r2", "r2adj", "r2p",
                       "r2dev", "r2w", "r2b", "r2o", "auc", "pct", "count", "pred", "zeros", "zerosPct", "piBar",
                       "lr", "ratio", "rho", "theta", "units", "tmin", "tmean", "tmax", "gaps", "singletons",
                       "observed", "predEvent", "predNonEvent", "total")
em_ratio_tables <- c("oddsRatios", "rrr", "irr")

em_numcols <- function(df) names(df)[vapply(df, is.numeric, TRUE)]

# Compare two runs' tables: TRUE/FALSE and the largest relative difference
# with where it occurs. `fn(table, column, row key, row label, base value,
# other value, base row, other row)` returns the base-scale value of
# `other`, or NULL to skip the cell.
em_compare <- function(base, other, fn) {
  worst <- list(rel = 0, where = "")
  skipped <- 0
  if (!setequal(names(base), names(other))) {
    return(list(ok = FALSE, rel = Inf, where = paste("tables differ:", paste(setdiff(union(names(base), names(other)),
                                                                                        intersect(names(base), names(other))), collapse = ", "))))
  }
  for (tn in names(base)) {
    a <- base[[tn]]
    b <- other[[tn]]
    if (nrow(a) != nrow(b)) return(list(ok = FALSE, rel = Inf, where = paste(tn, "row count", nrow(a), nrow(b))))
    lab <- vapply(seq_len(nrow(a)), function(i) {
      chr <- vapply(a, function(x) is.character(x) || is.factor(x), TRUE)
      paste(c(tn, unlist(lapply(a[i, chr & names(a) != ".key", drop = FALSE], as.character))), collapse = " | ")
    }, "")
    for (cn in intersect(em_numcols(a), em_numcols(b))) {
      for (i in seq_len(nrow(a))) {
        x <- a[[cn]][i]
        y <- fn(tn, cn, a$.key[i], lab[i], x, b[[cn]][i], a[i, , drop = FALSE], b[i, , drop = FALSE])
        if (is.null(y)) {
          skipped <- skipped + 1
          next
        }
        if (is.na(x) && is.na(y)) next
        rel <- if (is.na(x) || is.na(y)) Inf else if (x == y) 0 else abs(x - y) / max(abs(x), 1e-300)
        near <- !is.na(x) && abs(x) < 1e-6 && !is.na(y) && abs(x - y) <= 1e-8
        if (!near && rel > worst$rel) worst <- list(rel = rel, where = paste0(lab[i], " [", cn, "]"))
      }
    }
  }
  list(ok = worst$rel <= 1e-6, rel = worst$rel, where = worst$where, skipped = skipped)
}

# The check of a case against the column's plain run (same SEs)
em_check <- function(case, col, cell, base) {
  if (case$check == "none" || is.null(cell$tables) || is.null(base$tables)) return(NULL)
  if (case$check == "rename") {
    return(em_compare(base$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) y))
  }
  s <- cell$built$scale
  if (case$check == "scale_cov") {
    v <- col$roles$cov1
    # A ratio that overflows stays Inf, with a Notice naming the term (the
    # owner's F6 decision): Inf cells are not compared, but the Notice must
    # be there
    overflow <- any(vapply(cell$tables[intersect(em_ratio_tables, names(cell$tables))], function(df)
      any(vapply(df[c("est", "se", "lower", "upper")], function(x) any(is.infinite(em_as_num(x))), TRUE)), TRUE))
    if (overflow && !any(grepl("too large to display", cell$notices, fixed = TRUE))) {
      return(list(ok = FALSE, rel = Inf, where = "a ratio overflowed without its Notice"))
    }
    # A ratio that underflows to 0 likewise, with its own Notice (N4)
    underflow <- any(vapply(cell$tables[intersect(em_ratio_tables, names(cell$tables))], function(df)
      any(vapply(df[c("est", "lower", "upper")], function(x) any(!is.na(em_as_num(x)) & em_as_num(x) == 0), TRUE)), TRUE))
    if (underflow && !any(grepl("too close to 0 to display", cell$notices, fixed = TRUE))) {
      return(list(ok = FALSE, rel = Inf, where = "a ratio underflowed to 0 without its Notice"))
    }
    return(em_compare(base$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) {
      mine <- grepl(paste0("(^|[:| ])", v, "($| |[|])"), lab) || grepl(paste0("cov:", v, "($|[|])"), key)
      if (!mine) return(y)
      # A negative factor (G12e) flips the statistic's sign and swaps the
      # confidence limits; an SE scales by |s|
      if (cn %in% c("z", "t", "stat")) return(y * sign(s))
      if (cn %in% em_invariant_cols) return(y)
      lim <- if (s < 0 && cn %in% c("lower", "upper")) em_as_num(br[[if (cn == "lower") "upper" else "lower"]]) else y
      if (tn %in% em_ratio_tables) {
        est <- em_as_num(br$est)
        if (any(is.infinite(c(y, lim, est))) || any(c(lim, est) == 0, na.rm = TRUE)) return(NULL)
        if (cn %in% c("est", "lower", "upper")) return(exp(log(lim) * s))
        if (cn == "se") return(y / est * abs(s) * exp(log(est) * s))
        return(y)
      }
      if (cn == "se") return(y * abs(s))
      if (cn %in% c("mean", "sd", "min", "max")) return(y / s)
      lim * s
    }))
  }
  if (case$check == "scale_dep") {
    return(em_compare(base$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) {
      if (cn %in% em_invariant_cols) return(y)
      if (cn %in% c("ll", "aic", "bic", "ll0", "llf", "deviance")) return(NULL)
      # ln(sigma) shifts by ln(s); its SE does not change
      if (tn == "scale" && grepl("| ln ", lab, fixed = TRUE)) return(if (cn == "se") y else y - log(s))
      if ((tn == "meCompare" && cn == "pr") ||
          tn %in% c("mePr", "censSummary", "boundSummary", "outcomeSummary", "panelSummary")) {
        return(if (tn %in% c("outcomeSummary", "boundSummary") && cn %in% c("mean", "sd", "min", "max")) y / s else y)
      }
      y / s
    }))
  }
  if (case$check == "f50") return(NULL)
  NULL
}

# The 50-level factor against its 49 indicators entered as covariates: the
# coefficient table's estimates and SEs, and the Model Fit table
em_check_f50 <- function(col, cell, run) {
  if (is.null(cell$tables)) return(NULL)
  d <- cell$built$data
  roles <- cell$built$roles
  ind <- model.matrix(~ f50, data = d)[, -1, drop = FALSE]
  colnames(ind) <- sub("^f50", "f50_", colnames(ind))
  d2 <- cbind(d, ind)
  roles$fac <- NULL
  roles$covs_extra <- colnames(ind)
  roles$factors_override <- character(0)
  se <- em_se(col, run, FALSE)
  alt <- em_call(col, em_args(col, d2, roles, se))
  if (is.null(alt$tables)) return(list(ok = FALSE, rel = Inf, where = paste("indicator fit:", alt$outcome, alt$message)))
  keep <- intersect(c("coefs", "modelFit"), intersect(names(cell$tables), names(alt$tables)))
  a <- cell$tables[keep]
  b <- alt$tables[keep]
  if ("coefs" %in% keep) {
    norm <- function(df) {
      chr <- vapply(df, function(x) is.character(x) || is.factor(x), TRUE)
      id <- do.call(paste, c(lapply(df[chr & names(df) != ".key"], function(x) sub("^f50: ", "f50_", as.character(x))),
                             sep = " | "))
      df <- df[order(id), , drop = FALSE]
      df$.key <- sort(id)
      df[, setdiff(names(df), names(df)[chr & names(df) != ".key"]), drop = FALSE]
    }
    a$coefs <- norm(a$coefs)
    b$coefs <- norm(b$coefs)
    if (!identical(a$coefs$.key, b$coefs$.key)) return(list(ok = FALSE, rel = Inf, where = "coefficient rows differ"))
  }
  em_compare(a, b, function(tn, cn, key, lab, x, y, ar, br) y)
}

# A table's numeric values, with text that reads as a number ("omitted"
# rows give NA) converted
em_as_num <- function(x) if (is.numeric(x)) x else suppressWarnings(as.numeric(as.character(x)))

# Compare two runs' tables row by row, matching rows by their keys: every
# row of `base` must be in `other` with the same values; rows only in
# `other` must hold no number (an omitted term)
em_compare_keys <- function(base, other) {
  worst <- list(rel = 0, where = "")
  # A table shown in only one of the two runs (Predictive Margins, with and
  # without a factor) is not compared
  for (tn in intersect(names(base), names(other))) {
    a <- base[[tn]]
    b <- other[[tn]]
    if (any(duplicated(a$.key)) || any(duplicated(b$.key))) return(list(ok = FALSE, rel = Inf, where = paste(tn, "keys repeat")))
    if (!all(a$.key %in% b$.key)) {
      return(list(ok = FALSE, rel = Inf, where = paste(tn, "rows missing:", paste(setdiff(a$.key, b$.key), collapse = ", "))))
    }
    numc <- intersect(names(a), names(b))
    numc <- numc[vapply(numc, function(k) any(!is.na(em_as_num(a[[k]]))), TRUE)]
    extra <- setdiff(b$.key, a$.key)
    for (k in extra) {
      # an omitted term's row: its estimate reads "omitted" or is empty
      vc <- if ("est" %in% names(b)) "est" else numc
      vals <- vapply(vc, function(cn) em_as_num(b[[cn]][b$.key == k]), 0)
      if (any(!is.na(vals))) return(list(ok = FALSE, rel = Inf, where = paste(tn, k, "has values but is not in the plain run")))
    }
    for (cn in numc) {
      x <- em_as_num(a[[cn]])
      y <- em_as_num(b[[cn]])[match(a$.key, b$.key)]
      for (i in seq_along(x)) {
        if (is.na(x[i]) && is.na(y[i])) next
        rel <- if (is.na(x[i]) || is.na(y[i])) Inf else if (x[i] == y[i]) 0 else abs(x[i] - y[i]) / max(abs(x[i]), 1e-300)
        near <- !is.na(x[i]) && !is.na(y[i]) && abs(x[i]) < 1e-6 && abs(x[i] - y[i]) <= 1e-8
        if (!near && rel > worst$rel) worst <- list(rel = rel, where = paste0(tn, " | ", a$.key[i], " [", cn, "]"))
      }
    }
  }
  list(ok = worst$rel <= 1e-6, rel = worst$rel, where = worst$where)
}

# The checks against another run: an omitted term against the fit without
# it (omit_cov1, omit_extra, omit_fac; compared by row keys), and a variable
# in a second role against the fit with a copy of it under another name
# (copy; compared by position)
em_check_alt <- function(case, col, cell, run) {
  if (is.null(cell$tables)) return(NULL)
  d <- cell$built$data
  roles <- cell$built$roles
  if (case$check == "omit_cov1") roles$covs_override <- c(roles$cov2, roles$covs_extra)
  if (case$check == "omit_extra") roles$covs_extra <- NULL
  if (case$check == "omit_fac") roles$factors_override <- character(0)
  if (case$check == "copy") {
    d$copy_var <- d[[roles$covs_extra]]
    roles$covs_extra <- "copy_var"
  }
  alt <- em_call(col, em_args(col, d, roles, cell$se, use_weights = case$weights, opts = cell$built$opts %||% list()))
  if (is.null(alt$tables)) return(list(ok = FALSE, rel = Inf, where = paste("comparison fit:", alt$outcome, substr(alt$message, 1, 120))))
  if (case$check == "copy") return(em_compare(alt$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) y))
  em_compare_keys(alt$tables, cell$tables)
}

# Every cell of one column: a data frame, one row per case and run
em_run_column <- function(col, cases = em_cases(), progress = NULL) {
  rows <- list()
  for (run in 1:2) {
    base <- em_cell(col, list(build = function(d, col, roles) list(data = d, roles = roles), weights = FALSE), run)
    for (case in cases) {
      if (!em_applies(case, col, run)) next
      cell <- em_cell(col, case, run)
      chk <- if (case$check == "f50") em_check_f50(col, cell, run) else
        if (case$check %in% c("omit_cov1", "omit_extra", "omit_fac", "copy")) em_check_alt(case, col, cell, run) else
          if (case$check == "spurious") em_check_spurious(cell, base) else
            if (case$check == "exact") em_check_exact(col, cell) else
              em_check(case, col, cell, base)
      rows[[length(rows) + 1]] <- data.frame(
        column = col$id, case = case$id, run = run, se = cell$se, outcome = cell$outcome, code = cell$code,
        message = substr(gsub("[\r\n]+", " ", cell$message), 1, 300),
        warnings = substr(paste(cell$warnings, collapse = " / "), 1, 300),
        notices = length(cell$notices),
        check = if (is.null(chk)) "" else if (isTRUE(chk$ok)) "pass" else "miss",
        check_rel = if (is.null(chk)) NA_real_ else chk$rel,
        check_where = if (is.null(chk)) "" else substr(chk$where, 1, 200),
        seconds = round(cell$seconds, 2), stringsAsFactors = FALSE)
      if (!is.null(progress)) progress(rows[[length(rows)]])
    }
  }
  do.call(rbind, rows)
}

# ---- 1.1.0's edge rows (INTERACTIONS_SPEC.md, Section 12; phase X7) -------
#
# The rows T01 to T27 (and T28, X7's own: an IHS outcome whose weighted mean
# is 0) in every column that accepts terms (all 18), at the analysis's
# default SEs and clustered (panel: model-based), as em_cases() runs the R3
# rows. They are kept apart from em_cases(), so test-edge-matrix.R and its
# fixture are unchanged: the test-edge-terms-*.R files run them, each on a
# few columns, against tests/testthat/fixtures/edge_matrix_terms_expected.csv.
# Each cell records, besides the R3 outcome and rejection code, the codes of
# the notes the estimator returned (em_tcall(); its Notices and footnotes are
# the layer's text, settled at Stop 2), and its own check:
#   blanks      T03: the margins left blank (effect_not_identified) against
#               the references' estimability flags (the est_* blocks of
#               pipelines 75 to 81, as X4's tests read them), or, where a
#               family has none, against the same pattern;
#   omit_sq     T02: the square omitted;
#   cme_rows    T04: one finite discrete change per non-reference level of
#               the focal factor and level of the moderator (and outcome or
#               statistic);
#   prod49      T05: 49 identified product columns;
#   scale_cov   T06: the R3 rescaling check (em_check()) against the same
#               model unscaled;
#   t07         T07: the exactly collinear product omitted, the nearly
#               collinear ones estimated;
#   rename      T11a: the same numbers as with the original names;
#   same_main   T11b: the same numbers as the main-effects model;
#   listwise    T12: the same numbers as the data without the rows that have
#               a missing value in either variable of the product;
#   inf_na      T13, T14: the same numbers as with each +Inf or -Inf set to missing
#               (an interval bound's -Inf below or +Inf above: open);
#   t21_blank   T21: the time-invariant moderator's own AME and every
#               conditional effect of it blank;
#   two_values  T22: the moderator's two values;
#   tp_row      T24: the turning point shown, with its interval;
#   t26         T26: Predictive Margins under fixed effects, none under
#               first differences;
#   tp_units    T27: the turning point on the term's scale, its value in
#               units of x blank, and outside the data.

em_fit_names <- c("ols_fit", "binreg_fit", "ordreg_fit", "mnreg_fit", "fracreg_fit", "countreg_fit", "limreg_fit",
                  "panelreg_fit")

# em_call() with each estimator's return value recorded: the fits the
# analysis itself calls (a refit inside a fit, such as an auxiliary fit, is
# not recorded). The last such fit and the codes of its notes are returned.
em_tcall <- function(col, args) {
  rec <- new.env()
  rec$depth <- 0
  rec$fits <- list()
  ns <- asNamespace("raidermetrics")
  wrap <- function(name) {
    orig <- get(name, envir = ns)
    force(orig)
    function(...) {
      rec$depth <- rec$depth + 1
      on.exit(rec$depth <- rec$depth - 1)
      f <- orig(...)
      if (rec$depth == 1) rec$fits[[length(rec$fits) + 1]] <- f
      f
    }
  }
  mocks <- stats::setNames(lapply(em_fit_names, wrap), em_fit_names)
  run <- function() {
    do.call(testthat::local_mocked_bindings, c(mocks, list(.package = "raidermetrics")))
    em_call(col, args)
  }
  out <- run()
  fit <- if (length(rec$fits)) rec$fits[[length(rec$fits)]] else NULL
  out$fit <- fit
  out$note_codes <- if (is.null(fit)) character(0) else
    sort(unique(vapply(fit$notes, function(n) as.character(n$code), "")))
  out
}

em_is_limreg <- function(col) col$fun %in% c("tobitreg", "truncatedreg", "intreg")
em_is_panel <- function(col) col$fun == "panelreg"
em_ord_mn <- c("ordreg", "mnreg", "mnreg_probit")
em_panel_ids <- c("panelreg_fe", "panelreg_pooled", "panelreg_re", "panelreg_be", "panelreg_fd")

# A deterministic sequence in [0, 1) (the golden-ratio sequence), for
# constructed variables that must not depend on the RNG
em_seq01 <- function(n) (seq_len(n) * 0.6180339887498949) %% 1

# The main effects of a cell (the covariates, then the factors) as terms
em_main <- function(roles) as.list(c(roles$covs_override %||% c(roles$cov1, roles$cov2, roles$covs_extra),
                                     roles$factors_override %||% roles$fac))

# The tests options a column takes (Multinomial Regression has no termTests:
# its term tests are in Tests of Each Predictor, which is on)
em_tests_opts <- function(col) if (col$fun == "mnreg") list(varTests = TRUE) else list(termTests = TRUE, varTests = TRUE)

# The conditional-effects options
em_cme_opts <- function(focal, moderator, values = "", diff = TRUE)
  list(cme = TRUE, cmeFocal = focal, cmeModerator = moderator, cmeValues = values, cmeDiff = diff)

# The predictive margins and AME options a column needs for a check (the
# Tobit family has no ame option: its effects are on with the statistics)
em_me_opts <- function(col, ame = TRUE, mem = FALSE, pm = TRUE) {
  o <- list()
  if (!em_is_limreg(col)) {
    if (ame) o$ame <- TRUE
    if (mem) o$mem <- TRUE
  }
  if (pm) o$predMargins <- TRUE
  o
}

# T03's reference regime: the columns whose family has estimability flags
# in its references (pipelines 75 to 81), the family's data, outcome and
# model, and the reference case of each run (blanking does not depend on the
# standard errors, so the flags of the model-based and clustered cases serve)
em_t03_refs <- list(
  ols = list(file = "stata_terms_ols.dta", family = "ols", dep = "y", model = "ols", cases = c("classical", "cluster")),
  binreg = list(file = "stata_terms_binreg.dta", family = "binary", dep = "ybin", model = "logit"),
  ordreg = list(file = "stata_terms_ordreg.dta", family = "ordinal", dep = "yord", model = "ologit"),
  mnreg = list(file = "stata_terms_mnreg.dta", family = "multinomial", dep = "ymn", model = "mlogit"),
  mnreg_probit = list(file = "stata_terms_mnreg.dta", family = "multinomial", dep = "ymn", model = "mprobit"),
  fracreg = list(file = "stata_terms_fracreg.dta", family = "fractional", dep = "yfrac", model = "logit"),
  poissonreg = list(file = "stata_terms_count.dta", family = "count", dep = "ycnt", model = "poisson",
                    opts = list(exposure = "months")),
  nbreg = list(file = "stata_terms_count.dta", family = "count", dep = "ycnt", model = "nb2",
               opts = list(exposure = "months")),
  poissonreg_zi = list(file = "stata_terms_zi.dta", family = "zi", dep = "yzi", model = "zip",
                       opts = list(exposure = "months", inflCovs = "x2", inflFactors = "f1")),
  nbreg_zi = list(file = "stata_terms_zi.dta", family = "zi", dep = "yzi", model = "zinb",
                  opts = list(exposure = "months", inflCovs = "x2", inflFactors = "f1")))

# A second factor of three levels, A to C dealt out by the golden-ratio
# sequence (not by row, which would line up with a panel's years), with the
# cell (the factor's third level, B) emptied into C
em_f2_empty <- function(d, fac) {
  f2 <- factor(c("A", "B", "C")[floor(3 * em_seq01(nrow(d))) + 1], levels = c("A", "B", "C"))
  f2[as.integer(d[[fac]]) == 3 & f2 == "B"] <- "C"
  f2
}

em_terms_cases <- function() {
  case <- function(id, label, build, check = "none", applies = NULL, weights = FALSE) {
    list(id = id, label = label, build = build, check = check, applies = applies, cluster_only = FALSE,
         weights = weights, group = "terms")
  }
  set_dep <- function(d, col, roles, f) {
    if (col$fun == "intreg") {
      d[[roles$lo]] <- f(d[[roles$lo]])
      d[[roles$hi]] <- f(d[[roles$hi]])
    } else {
      d[[roles$dep]] <- f(d[[roles$dep]])
    }
    d
  }
  numeric_dep <- setdiff(names(em_columns()), c("mnreg", "mnreg_probit"))
  not_ord_mn <- setdiff(names(em_columns()), em_ord_mn)
  fe_fd <- c("panelreg_fe", "panelreg_fd")
  prod_opts <- function(col, roles, extra = list()) {
    c(list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2)))),
      em_cme_opts(roles$cov1, roles$cov2), extra)
  }
  list(
    case("T01", "an interaction without one of its main effects", function(d, col, roles)
      list(data = d, roles = roles,
           opts = c(list(modelTerms = list(roles$cov1, roles$fac, c(roles$cov1, roles$cov2))),
                    em_cme_opts(roles$cov1, roles$cov2), em_tests_opts(col)))),
    case("T02", "a 0/1 covariate squared", function(d, col, roles) {
      d$treat01 <- as.numeric(d[[roles$cov1]] > stats::median(d[[roles$cov1]], na.rm = TRUE))
      roles$covs_extra <- "treat01"
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c("treat01", "treat01"))),
                                                turningPoints = TRUE))
    }, check = "omit_sq"),
    case("T03", "factor x factor with an empty cell", function(d, col, roles) {
      ref <- em_t03_refs[[col$id]]
      if (!is.null(ref)) {
        d <- terms_read_data(ref$family)
        roles$dep <- ref$dep
        roles$covs_override <- "x1"
        roles$factors_override <- c("f1", "f3")
        opts <- c(list(modelTerms = list("x1", "f1", "f3", c("f1", "f3"))), em_me_opts(col), ref$opts)
        return(list(data = d, roles = roles, opts = opts, ref = ref))
      }
      d$f2e <- em_f2_empty(d, roles$fac)
      roles$covs_override <- roles$cov1
      roles$factors_override <- c(roles$fac, "f2e")
      list(data = d, roles = roles, opts = c(list(modelTerms = list(roles$cov1, roles$fac, "f2e", c(roles$fac, "f2e"))),
                                             em_me_opts(col)))
    }, check = "blanks"),
    case("T04", "factor x factor, a factor as the focal variable", function(d, col, roles) {
      d$f2b <- factor(c("Lo", "Mid", "Hi")[as.integer(cut(rank(d[[roles$cov2]], ties.method = "first", na.last = "keep"),
                                                          3, labels = FALSE))], levels = c("Lo", "Mid", "Hi"))
      roles$factors_override <- c(roles$fac, "f2b")
      list(data = d, roles = roles, opts = c(list(modelTerms = c(em_main(roles), list(c(roles$fac, "f2b")))),
                                             em_cme_opts(roles$fac, "f2b")))
    }, check = "cme_rows"),
    case("T05", "a 50-level factor x covariate", function(d, col, roles) {
      d$f50 <- em_f50(d, col, roles)
      roles$fac <- "f50"
      roles$infl_covs <- c(roles$cov1, roles$cov2)
      roles$infl_no_factors <- TRUE
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c("f50", roles$cov1)))))
    }, check = "prod49"),
    case("T06", "a covariate times 1e8 inside a product", function(d, col, roles) {
      d[[roles$cov1]] <- d[[roles$cov1]] * 1e8
      list(data = d, roles = roles, opts = prod_opts(col, roles, em_tests_opts(col)), scale = 1e8)
    }, check = "scale_cov"),
    case("T07", "products of nearly collinear variables", function(d, col, roles) {
      x <- d[[roles$cov1]]
      d$x_near <- x + 0.01 * stats::sd(x, na.rm = TRUE) * (em_seq01(nrow(d)) - 0.5)
      d$x_twice <- 2 * x
      roles$covs_extra <- c("x_near", "x_twice")
      opts <- list(modelTerms = list(roles$cov1, roles$cov2, "x_near", roles$fac, c(roles$cov1, roles$cov2),
                                     c("x_near", roles$cov2), c("x_twice", roles$cov2)))
      list(data = d, roles = roles, opts = opts)
    }, check = "t07"),
    case("T08a", "an interaction with the cluster variable (also a covariate)", function(d, col, roles) {
      cl <- if (em_is_panel(col)) roles$unit else roles$cluster
      roles$covs_extra <- cl
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, cl)))))
    }),
    case("T08b", "an interaction with the weight variable (also a covariate; weighted)", function(d, col, roles) {
      roles$covs_extra <- roles$weight
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$weight)))))
    }, weights = TRUE),
    case("T09", "the same term declared twice", function(d, col, roles)
      list(data = d, roles = roles,
           opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2), c(roles$cov2, roles$cov1)))))),
    case("T10", "an interaction involving the outcome", function(d, col, roles) {
      y <- if (col$fun == "intreg") roles$lo else roles$dep
      roles$covs_extra <- y
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, y)))))
    }),
    case("T11a", "the variables of a term renamed", function(d, col, roles) {
      r <- em_rename(d, roles, c(cov1 = "renamed one", cov2 = "renamed two", fac = "renamed factor"))
      roles <- r$roles
      list(data = r$data, roles = roles,
           opts = c(list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2), c(roles$fac, roles$cov1)))),
                    em_cme_opts(roles$cov1, roles$cov2)))
    }, check = "rename"),
    case("T11b", "a term naming a variable no longer among the covariates", function(d, col, roles)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, "deleted_var")))))),
    case("T12", "missing values in either variable of a product", function(d, col, roles) {
      d[[roles$cov1]][1:5] <- NA
      d[[roles$cov2]][6:10] <- NA
      list(data = d, roles = roles, opts = prod_opts(col, roles), drop_rows = 1:10)
    }, check = "listwise"),
    case("T13", "+Inf and -Inf in a covariate", function(d, col, roles) {
      d[[roles$cov1]][3] <- Inf
      d[[roles$cov1]][5] <- -Inf
      list(data = d, roles = roles, opts = prod_opts(col, roles))
    }, check = "inf_na"),
    case("T14", "+Inf in the outcome (interval: -Inf in a lower bound, +Inf in an upper bound)", function(d, col, roles) {
      if (col$fun == "intreg") {
        d[[roles$lo]][3] <- -Inf
        d[[roles$hi]][5] <- Inf
      } else {
        d[[roles$dep]][3] <- Inf
      }
      list(data = d, roles = roles, opts = prod_opts(col, roles))
    }, check = "inf_na", applies = numeric_dep),
    case("T15", "the log of a covariate with values at or below 0 (2 rows)", function(d, col, roles) {
      x <- abs(d[[roles$cov1]]) + 1
      x[1:2] <- c(0, -1)
      d[[roles$cov1]] <- x
      list(data = d, roles = roles, opts = list(transforms = list(list(var = roles$cov1, fn = "log"))))
    }),
    case("T16", "the log outcome with values at or below 0 (2 rows)", function(d, col, roles) {
      y <- abs(d[[roles$dep]]) + 1
      y[1:2] <- c(0, -1)
      d[[roles$dep]] <- y
      list(data = d, roles = roles, opts = list(depTransform = "log"))
    }, applies = c("ols", em_panel_ids)),
    case("T17", "an IHS outcome whose effects move materially with its units", function(d, col, roles)
      list(data = d, roles = roles, opts = list(depTransform = "ihs", ame = TRUE, mem = TRUE)),
      applies = c("ols", em_panel_ids)),
    case("T18", "negative binomial with a non-integer outcome", function(d, col, roles) {
      d[[roles$dep]][1] <- d[[roles$dep]][1] + 0.5
      list(data = d, roles = roles, opts = prod_opts(col, roles))
    }, applies = c("nbreg", "nbreg_zi")),
    case("T19", "zero inflation with a non-count Poisson outcome", function(d, col, roles) {
      d[[roles$dep]][1] <- d[[roles$dep]][1] + 0.5
      list(data = d, roles = roles, opts = prod_opts(col, roles))
    }, applies = "poissonreg_zi"),
    case("T20", "panel: two time-invariant variables interacted", function(d, col, roles) {
      d$tinv_a <- stats::ave(d[[roles$cov1]], d[[roles$unit]])
      d$tinv_b <- stats::ave(d[[roles$cov2]], d[[roles$unit]])
      roles$covs_extra <- c("tinv_a", "tinv_b")
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c("tinv_a", "tinv_b")))))
    }, applies = fe_fd),
    case("T21", "panel: a time-invariant moderator", function(d, col, roles) {
      d$tinv_m <- stats::ave(d[[roles$cov2]], d[[roles$unit]])
      roles$covs_extra <- "tinv_m"
      list(data = d, roles = roles, opts = c(list(modelTerms = c(em_main(roles), list(c(roles$cov1, "tinv_m"))), ame = TRUE),
                                             em_cme_opts("tinv_m", roles$cov1)))
    }, check = "t21_blank", applies = fe_fd),
    case("T22", "a covariate with two distinct values as moderator", function(d, col, roles) {
      d$two_vals <- as.numeric(d[[roles$cov2]] > stats::median(d[[roles$cov2]], na.rm = TRUE))
      roles$covs_extra <- "two_vals"
      list(data = d, roles = roles, opts = c(list(modelTerms = c(em_main(roles), list(c(roles$cov1, "two_vals")))),
                                             em_cme_opts(roles$cov1, "two_vals")))
    }, check = "two_values"),
    case("T23", "a user moderator value outside the data", function(d, col, roles)
      list(data = d, roles = roles,
           opts = c(list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2)))),
                    em_cme_opts(roles$cov1, roles$cov2, values = "0 1000")))),
    case("T24", "a turning point with b2 near zero", function(d, col, roles) {
      d$x_flat <- 4 * em_seq01(nrow(d)) - 2
      roles$covs_extra <- "x_flat"
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c("x_flat", "x_flat"))),
                                                turningPoints = TRUE))
    }, check = "tp_row", applies = not_ord_mn),
    case("T25", "a turning point in an ordered or multinomial model", function(d, col, roles)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov1))),
                                                turningPoints = TRUE)),
      applies = em_ord_mn),
    case("T26", "panel: AME, MEM and Predictive Margins under fixed effects and first differences", function(d, col, roles)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2))),
                                                ame = TRUE, mem = TRUE, predMargins = TRUE)),
      check = "t26", applies = fe_fd),
    case("T27", "a squared IHS term whose turning point overflows in units of x", function(d, col, roles) {
      # spread over (-700, 700) on the IHS scale, so that a turning point
      # outside the data overflows sinh(); under the between estimator built
      # from each unit's mean of the covariate, whose range the unit means
      # would otherwise narrow
      x <- d[[roles$cov1]]
      if (identical(col$fixed$estimator, "be")) x <- stats::ave(x, d[[roles$unit]])
      z <- (x - mean(x, na.rm = TRUE)) / stats::sd(x, na.rm = TRUE)
      d$x_wide <- sinh(700 / max(abs(z), na.rm = TRUE) * z)
      roles$covs_override <- c("x_wide", roles$cov2)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c("x_wide", "x_wide"))),
                                                transforms = list(list(var = "x_wide", fn = "ihs")),
                                                turningPoints = TRUE))
    }, check = "tp_units", applies = not_ord_mn),
    case("T28", "an IHS outcome whose mean is exactly 0", function(d, col, roles) {
      y <- d[[roles$dep]]
      y <- y - mean(y)
      # the last row takes up what rounding leaves, until the mean is 0
      for (i in 1:5) if (sum(y) != 0) y[length(y)] <- y[length(y)] - sum(y)
      d[[roles$dep]] <- y
      list(data = d, roles = roles, opts = list(depTransform = "ihs", ame = TRUE, mem = TRUE))
    }, applies = c("ols", em_panel_ids))
  )
}

# One T cell: the case's data and options, with the notes recorded
em_tcell <- function(col, case, run, build = NULL) {
  d <- em_data(col$data)
  b <- if (is.null(build)) case$build(d, col, col$roles) else build
  se <- em_se(col, run, case$weights)
  # zero inflation: terms are in the count equation only (decision 5), so
  # the inflation equation keeps the column's own two covariates and factor
  # (none with the 50-level factor, as G10), not the case's added variables
  if (isTRUE(col$fixed$zeroInflated) && is.null(b$opts$inflCovs)) {
    b$opts$inflCovs <- c(b$roles$cov1, b$roles$cov2)
    b$opts$inflFactors <- if (isTRUE(b$roles$infl_no_factors)) NULL else b$roles$fac
  }
  args <- em_args(col, b$data, b$roles, se, use_weights = case$weights, opts = b$opts %||% list())
  out <- em_tcall(col, args)
  out$se <- se
  out$built <- b
  out
}

# Another run of a cell's model on other data (same roles, options and SEs)
em_trun <- function(col, case, cell, data, opts = NULL) {
  b <- cell$built
  args <- em_args(col, data, b$roles, cell$se, use_weights = case$weights, opts = opts %||% b$opts %||% list())
  em_tcall(col, args)
}

# ---- the T checks ----------------------------------------------------------

em_ok <- function(ok, where = "", rel = if (ok) 0 else Inf) list(ok = ok, rel = rel, where = where)

# The margins left blank for an empty cell, as items "block|level.factor"
# (block ame or pm; the level by its position, as Stata numbers it), one set
# over every outcome or statistic; NULL when they differ between them
em_blank_items <- function(fit, d) {
  tabs <- list()
  add <- function(block, x) if (is.data.frame(x) && "omit_reason" %in% names(x)) tabs[[length(tabs) + 1]] <<- list(block = block, x = x)
  add("ame", fit$ame)
  add("pm", fit$pred_margins)
  add("pm", fit$pred_probs)
  for (s in names(fit$margins)) {
    add("ame", fit$margins[[s]]$ame)
    add("pm", fit$margins[[s]]$pred_margins)
  }
  per <- list()
  for (t in tabs) {
    x <- t$x
    bl <- x[!is.na(x$omit_reason) & x$omit_reason == "effect_not_identified", , drop = FALSE]
    grp <- if ("outcome" %in% names(x)) as.character(x$outcome) else rep("", nrow(x))
    for (g in unique(grp)) {
      b <- bl[(if ("outcome" %in% names(bl)) as.character(bl$outcome) else rep("", nrow(bl))) == g, , drop = FALSE]
      items <- if (nrow(b)) paste0(t$block, "|", mapply(function(v, l) match(l, levels(d[[v]])), b$variable, b$level), ".",
                                   b$variable) else character(0)
      per[[length(per) + 1]] <- list(block = t$block, items = sort(items))
    }
  }
  out <- character(0)
  for (blk in c("ame", "pm")) {
    sets <- lapply(Filter(function(p) p$block == blk, per), `[[`, "items")
    if (!length(sets)) next
    if (!all(vapply(sets, identical, TRUE, sets[[1]]))) return(NULL)
    out <- c(out, sets[[1]])
  }
  sort(out)
}

em_check_blanks <- function(col, cell, run) {
  if (is.null(cell$fit)) return(NULL)
  b <- cell$built
  got <- em_blank_items(cell$fit, b$data)
  if (is.null(got)) return(em_ok(FALSE, "the blank items differ between outcomes or statistics"))
  if (!is.null(b$ref)) {
    ref <- terms_read_ref(b$ref$file)
    case <- (b$ref$cases %||% c("oim", "cluster"))[run]
    est <- ref[ref$model == b$ref$model & ref$case == case & ref$spec == "t03" & startsWith(ref$block, "est_"), ]
    if (!nrow(est)) return(em_ok(FALSE, "no estimability flags in the reference"))
    flagged <- est[est$value == 0, ]
    want <- sort(unique(paste0(ifelse(flagged$block == "est_ame", "ame", "pm"), "|", flagged$term)))
    # the flags cover the AME and the predictive margins of f1 only
    got <- got[startsWith(got, "ame|") | grepl("^pm\\|[0-9]+\\.f1$", got)]
  } else {
    fac <- b$roles$factors_override[1]
    want <- c(paste0("ame|3.", fac), "ame|2.f2e")
    if (!identical(col$fixed$estimator, "fd")) want <- c(want, paste0("pm|3.", fac), "pm|2.f2e")
    want <- sort(want)
  }
  em_ok(identical(got, want), paste("blank:", paste(got, collapse = ", "), "| expected:", paste(want, collapse = ", ")))
}

# The coefficient rows whose key holds `pattern`, their keys without any
# outcome or equation prefix, and whether each is omitted
em_coef_rows <- function(fit, pattern) {
  co <- fit$coefs
  if (is.null(co)) return(NULL)
  at <- regexpr(pattern, co$key, fixed = TRUE)
  rows <- co[at > 0, , drop = FALSE]
  key <- substring(rows$key, at[at > 0])
  data.frame(key = key, omitted = if ("omitted" %in% names(rows)) rows$omitted else is.na(rows$estimate),
             stringsAsFactors = FALSE)
}

em_check_t <- function(case, col, cell, run) {
  fit <- cell$fit
  b <- cell$built
  switch(case$check,
    blanks = em_check_blanks(col, cell, run),
    omit_sq = {
      if (is.null(fit)) return(NULL)
      r <- em_coef_rows(fit, "sq:cov:treat01")
      em_ok(!is.null(r) && nrow(r) > 0 && all(r$omitted), paste("square rows", nrow(r), "omitted", sum(r$omitted)))
    },
    cme_rows = {
      if (is.null(fit)) return(NULL)
      cm <- fit$cme
      nfac <- length(levels(droplevels(b$data[[b$roles$fac]])))
      eqs <- if ("eq" %in% names(cm)) length(unique(cm$eq)) else 1
      want <- (nfac - 1) * 3 * eqs
      em_ok(!is.null(cm) && nrow(cm) == want && all(is.finite(cm$estimate)) && !any(cm$omitted),
            paste("rows", if (is.null(cm)) 0 else nrow(cm), "expected", want))
    },
    prod49 = {
      if (is.null(fit)) return(NULL)
      r <- em_coef_rows(fit, "prod:")
      k <- unique(r$key[!r$omitted])
      em_ok(length(k) == 49, paste(length(k), "identified product columns"))
    },
    scale_cov = {
      if (is.null(cell$tables)) return(NULL)
      d0 <- b$data
      d0[[b$roles$cov1]] <- d0[[b$roles$cov1]] / b$scale
      alt <- em_trun(col, case, cell, d0)
      if (is.null(alt$tables)) return(em_ok(FALSE, paste("unscaled fit:", alt$outcome)))
      em_check(list(check = "scale_cov"), col, cell, alt)
    },
    t07 = {
      if (is.null(fit)) return(NULL)
      tw <- em_coef_rows(fit, "cov:x_twice")
      nr <- em_coef_rows(fit, "cov:x_near")
      em_ok(nrow(tw) > 0 && all(tw$omitted) && nrow(nr) > 0 && !any(nr$omitted),
            paste("x_twice rows omitted", sum(tw$omitted), "of", nrow(tw), "| x_near rows omitted", sum(nr$omitted), "of", nrow(nr)))
    },
    rename = {
      if (is.null(cell$tables)) return(NULL)
      roles0 <- col$roles
      opts0 <- list(modelTerms = c(em_main(roles0), list(c(roles0$cov1, roles0$cov2), c(roles0$fac, roles0$cov1))))
      opts0 <- c(opts0, em_cme_opts(roles0$cov1, roles0$cov2))
      alt <- em_tcall(col, em_args(col, em_data(col$data), roles0, cell$se, opts = opts0))
      if (is.null(alt$tables)) return(em_ok(FALSE, paste("original names:", alt$outcome)))
      em_compare(alt$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) y)
    },
    same_main = NULL,
    listwise = {
      if (is.null(cell$tables)) return(NULL)
      alt <- em_trun(col, case, cell, b$data[-b$drop_rows, , drop = FALSE])
      if (is.null(alt$tables)) return(em_ok(FALSE, paste("complete rows:", alt$outcome)))
      em_compare(alt$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) y)
    },
    inf_na = {
      if (is.null(cell$tables)) return(NULL)
      d0 <- b$data
      for (v in names(d0)) if (is.numeric(d0[[v]])) d0[[v]][is.infinite(d0[[v]])] <- NA
      alt <- em_trun(col, case, cell, d0)
      if (is.null(alt$tables)) return(em_ok(FALSE, paste("missing in place of infinite:", alt$outcome)))
      em_compare(alt$tables, cell$tables, function(tn, cn, key, lab, x, y, ar, br) y)
    },
    t21_blank = {
      if (is.null(fit)) return(NULL)
      a <- fit$ame[fit$ame$variable == "tinv_m", , drop = FALSE]
      cm <- fit$cme
      em_ok(nrow(a) == 1 && isTRUE(a$omitted) && identical(a$omit_reason, "effect_not_identified") &&
              !is.null(cm) && nrow(cm) > 0 && all(cm$omitted),
            paste("AME of tinv_m blank:", nrow(a) == 1 && isTRUE(a$omitted), "| conditional effects blank:",
                  if (is.null(cm)) "none" else paste(sum(cm$omitted), "of", nrow(cm))))
    },
    two_values = {
      if (is.null(fit)) return(NULL)
      v <- sort(unique(fit$cme$at_value))
      em_ok(identical(v, c(0, 1)), paste("moderator values:", paste(v, collapse = ", ")))
    },
    tp_row = {
      if (is.null(fit)) return(NULL)
      tp <- fit$turning_points
      r <- if (is.null(tp)) NULL else tp[tp$variable == "x_flat", , drop = FALSE]
      em_ok(!is.null(r) && nrow(r) >= 1 && all(is.finite(r$estimate)),
            paste("rows", if (is.null(r)) 0 else nrow(r), "tau", if (is.null(r) || !nrow(r)) "" else format(r$estimate[1], digits = 4)))
    },
    t26 = {
      if (is.null(fit)) return(NULL)
      fd <- identical(col$fixed$estimator, "fd")
      pm <- fit$pred_margins
      ok <- !is.null(fit$ame) && !is.null(fit$mem) && (if (fd) is.null(pm) else !is.null(pm) && nrow(pm) > 0)
      em_ok(ok, paste("ame", !is.null(fit$ame), "mem", !is.null(fit$mem), "pm rows", if (is.null(pm)) 0 else nrow(pm)))
    },
    tp_units = {
      if (is.null(fit)) return(NULL)
      tp <- fit$turning_points
      r <- if (is.null(tp)) NULL else tp[tp$variable == "x_wide", , drop = FALSE]
      em_ok(!is.null(r) && nrow(r) >= 1 && all(is.finite(r$estimate)) && all(is.na(r$tpx)) && all(r$outside),
            if (is.null(r) || !nrow(r)) "no turning point" else
              paste("tau", format(r$estimate[1], digits = 4), "units", r$tpx[1], "outside", r$outside[1]))
    },
    NULL)
}

# Every T cell of one column: a data frame, one row per case and run
em_run_tcolumn <- function(col, cases = em_terms_cases(), progress = NULL, runs = 1:2) {
  rows <- list()
  for (run in runs) {
    for (case in cases) {
      if (!em_applies(case, col, run)) next
      cell <- em_tcell(col, case, run)
      chk <- if (case$check == "none") NULL else em_check_t(case, col, cell, run)
      rows[[length(rows) + 1]] <- data.frame(
        column = col$id, case = case$id, run = run, se = cell$se, outcome = cell$outcome, code = cell$code,
        notes = paste(cell$note_codes, collapse = ";"),
        message = substr(gsub("[\r\n]+", " ", cell$message), 1, 300),
        warnings = substr(paste(cell$warnings, collapse = " / "), 1, 300),
        check = if (is.null(chk)) "" else if (isTRUE(chk$ok)) "pass" else "miss",
        check_rel = if (is.null(chk)) NA_real_ else chk$rel,
        check_where = if (is.null(chk)) "" else substr(chk$where, 1, 200),
        seconds = round(cell$seconds, 2), stringsAsFactors = FALSE)
      if (!is.null(progress)) progress(rows[[length(rows)]])
    }
  }
  do.call(rbind, rows)
}

# Run the T rows of a column (or one of its runs) and compare every cell
# with tests/testthat/fixtures/edge_matrix_terms_expected.csv: the outcome,
# the rejection code, the codes of the estimator's notes and the check. No
# cell may be ERROR or WARNING whatever the fixture says. A cell whose status
# is "provisional" is one whose outcome differs from Section 12's expected
# outcome (or that Section 12 does not settle) and is the owner's at Stop 2:
# it is recorded as it now is, so any change shows, with its finding named.
em_terms_expected <- function() {
  e <- utils::read.csv(testthat::test_path("fixtures", "edge_matrix_terms_expected.csv"), stringsAsFactors = FALSE,
                       na.strings = "")
  for (k in c("code", "notes", "check", "finding")) e[[k]][is.na(e[[k]])] <- ""
  e
}
em_terms_column_test <- function(id, runs = 1:2) {
  expected <- em_terms_expected()
  col <- em_columns()[[id]]
  got <- em_run_tcolumn(col, runs = runs)
  exp_col <- expected[expected$column == id & expected$run %in% runs, ]
  key <- function(x) paste(x$case, x$run)
  testthat::expect_setequal(key(got), key(exp_col))
  for (i in seq_len(nrow(got))) {
    g <- got[i, ]
    where <- sprintf("%s %s run %d (%s)", id, g$case, g$run, g$se)
    testthat::expect_false(g$outcome %in% c("ERROR", "WARNING"), label = paste(where, "is not ERROR or WARNING"))
    e <- exp_col[key(exp_col) == key(g), ]
    if (nrow(e) != 1) next
    testthat::expect_identical(g$outcome, e$outcome, label = paste(where, "outcome"))
    testthat::expect_identical(g$code, e$code, label = paste(where, "rejection code"))
    testthat::expect_identical(g$notes, e$notes, label = paste(where, "note codes"))
    testthat::expect_identical(g$check, e$check, label = paste(where, "check"))
    if (e$status == "ok") {
      testthat::expect_false(g$outcome %in% c("ERROR", "WARNING", "EMPTY"), label = paste(where, "is an accepted outcome"))
      testthat::expect_false(identical(g$check, "miss"), label = paste(where, "check passes"))
    }
  }
}

# ---- the R3 matrix's test (moved from test-edge-matrix.R, X8: X7-F6) -------
#
# The R3 edge-case matrix (RELEASE_1_0_PLAN.md, Section 4.1 and "R3 result";
# the cells and their checks in helper-edge-matrix.R). Every analysis, run
# headless on its bundled data, on each edge case, at its default standard
# errors and with clustered ones (panel: model-based), must give the
# analysis's own rejection or a result, never an unhandled R error or an R
# warning that escapes; and a result that should equal another run's (renamed
# variables, a rescaled covariate or outcome, a 50-level factor against its
# indicators, an omitted term against the fit without it, a variable in a
# second role against a copy of it) must equal it under the decision rule.
#
# fixtures/edge_matrix_expected.csv records each cell's outcome, the
# estimator's rejection code, and its check. Each cell must match it. A cell
# whose status is "open" is one the owner has still to decide (an R3 stop):
# it is recorded as it now is, so that any change shows, and its finding is
# named. Independently of the fixture, no cell may be ERROR or WARNING.
edge_expected <- function() {
  e <- utils::read.csv(testthat::test_path("fixtures", "edge_matrix_expected.csv"), stringsAsFactors = FALSE,
                       na.strings = "")
  e$code[is.na(e$code)] <- ""
  e$check[is.na(e$check)] <- ""
  e
}

edge_column_test <- function(id) {
  expected <- edge_expected()
  col <- em_columns()[[id]]
  got <- em_run_column(col)
  exp_col <- expected[expected$column == id, ]
  key <- function(x) paste(x$case, x$run)
  expect_setequal(key(got), key(exp_col))
  for (i in seq_len(nrow(got))) {
    g <- got[i, ]
    e <- exp_col[key(exp_col) == key(g), ]
    if (nrow(e) != 1) {
      expect_false(g$outcome %in% c("ERROR", "WARNING"), label = paste(id, g$case, g$run, "is not ERROR or WARNING"))
      next
    }
    where <- sprintf("%s %s run %d (%s)", id, g$case, g$run, g$se)
    # Whatever the fixture says, no cell may end in an unhandled error or
    # leak a warning (the owner's R3 decision 10)
    expect_false(g$outcome %in% c("ERROR", "WARNING"), label = paste(where, "is not ERROR or WARNING"))
    expect_identical(g$outcome, e$outcome, label = paste(where, "outcome"))
    expect_identical(g$code, e$code, label = paste(where, "rejection code"))
    expect_identical(g$check, e$check, label = paste(where, "check"))
    if (e$status == "ok") {
      expect_false(g$outcome %in% c("ERROR", "WARNING", "EMPTY"), label = paste(where, "is an accepted outcome"))
      expect_false(identical(g$check, "miss"), label = paste(where, "check passes"))
    }
  }
}

# ---- 1.2.0's edge rows (DIAGNOSTICS_SPEC.md, Section 13; phase V6) --------
#
# The rows D01 to D20 in every column that has the row's items (of the 18),
# at the analysis's default SEs and clustered (panel: model-based), as the T
# rows. They are kept apart from em_cases() and em_terms_cases(), so the R3
# and T fixtures are unchanged: the test-edge-diag-*.R files run them, each
# on a few columns, against tests/testthat/fixtures/edge_matrix_diag_expected.csv.
# Every cell runs its column's analysis with each new item the column has on
# (em_diag_items()), and records, besides the R3 outcome and rejection code,
# the codes of the notes the jamovi layer words for the new items, the new
# plots' states (em_dcall()) and its time. Its check (em_check_d()) encodes
# Section 13's expected behavior, never the module's own output:
#   d01  no regressors: the regressor tests blank with diag_no_regressors,
#        the normality rows reported, both plots not drawn (cme_unused), no
#        elasticity table;
#   d02  one covariate: its VIF 1, White's df 2, the margins plot drawn;
#   d03  an exact fit: the residual-based tests blank with diag_exact_fit
#        beside 1.0.0's exact_fit WARNING, the Q-Q plot not drawn, the VIF
#        reported;
#   d04  a collinear column: left out of the VIF; White's df the rank of its
#        auxiliary design (Q-L4), computed here from the identified columns;
#   d05  Shapiro-Wilk with sw_range outside 4 to 2,000 rows; the skewness and
#        kurtosis row blank with sk_range below 8;
#   d07  two predicted probabilities: Hosmer-Lemeshow blank with
#        hl_few_groups;
#   d08  failing bootstrap replicates counted (cm_failures), the p-value
#        blank above 5%;
#   d09a the heteroskedastic fit failing: its row blank with het_fit_failed,
#        every other table identical to the run without the failure;
#   d09b a variance predictor that separates: het_fit_failed;
#   d10  Wooldridge's row blank with serial_few_units;
#   d11  the tests undefined with weights blank with diag_weights, the Q-Q
#        and ROC plots not drawn;
#   d12  the margins plot's points at or below 0 left out (grid_log_domain);
#   d13a an absorbed focal or axis variable: every point blank
#        (effect_not_identified), its elasticity blank;
#   d13b an absorbed moderator: the effect plot identified and equal to the
#        Conditional Marginal Effects table; Lines by absorbed: blank;
#   d14  an empty cell: that curve or point blank (effect_not_identified);
#   d15  ey/ex and ey/dx blank with elas_domain, dy/ex shown;
#   d16  a rescaled covariate: invariant results (the R3 rule for 1.1.0's
#        tables; for the new ones, the axis in the covariate's units, its
#        effect and ey/dx divided by the scale, the rest unchanged);
#   d17  both plots drawn with grid_extrapolates;
#   d18  the counts plot not drawn, with its Notice; the link test and GoF
#        shown;
#   d19  50 curves (Lines by) and 50 points (a factor moderator);
#   d20  a result, both plots drawn (first differences: the effect plot).
# Under first differences the margins plot is not drawn (panel_no_levels;
# Section 5.2), so its checks there are that.

em_diag_lines_ok <- function(col) !(col$id %in% em_ord_mn)
em_link_cols <- c("binreg", "ordreg", "fracreg", "poissonreg", "nbreg", "tobitreg", "truncatedreg", "intreg")

# Every new item a column has, on
em_diag_items <- function(col, roles) {
  f <- col$fun
  o <- list(marginsPlot = TRUE, mpVar = roles$cov1, mpTable = TRUE, effectPlot = TRUE, cmeFocal = roles$cov1,
            cmeModerator = roles$cov2, epTable = TRUE, eyex = TRUE, dyex = TRUE, eydx = TRUE)
  if (f == "ols") o <- c(o, list(bpTest = TRUE, whiteTest = TRUE, vif = TRUE, reset = TRUE, normTests = TRUE, qqPlot = TRUE))
  if (f == "binreg") o <- c(o, list(rocArea = TRUE, hlTest = TRUE, hlTable = TRUE, rocPlot = TRUE))
  if (col$id %in% em_link_cols) o$linkTest <- TRUE
  if (f %in% c("poissonreg", "nbreg")) o$countsPlot <- TRUE
  if (f %in% c("tobitreg", "intreg")) o <- c(o, list(hetTest = TRUE, cmTest = TRUE, cmReps = 99L))
  if (f == "panelreg") o$serialTest <- TRUE
  o
}

em_dimage_names <- c("qqPlot", "rocPlot", "countsPlot", "marginsPlot", "effectPlot")
em_dtable_names <- c("hetTests", "vifTable", "resetTable", "normTable", "rocArea", "hlTest", "hlGroupsTable", "linkTest",
                     "hetTest", "cmTest", "mpTable", "epTable", "genElas", "elXb", "elYstar", "elE", "elPr")

# em_call() with the codes the jamovi layer words for the new items recorded
# (its footnotes, table notes and the reasons of plots not drawn), and the
# new plots' visibility and states. `mocks`: further bindings of the
# package, for the cases that make an auxiliary fit fail.
em_dcall <- function(col, args, mocks = list()) {
  rec <- new.env()
  rec$codes <- character(0)
  add <- function(x) rec$codes <- c(rec$codes, as.character(x))
  ns <- asNamespace("raidermetrics")
  o <- lapply(stats::setNames(nm = c("dl_code_text", "dl_plot_text", "dl_plot_notes", "dl_plot_absent", "dl_fill_elas")),
              function(nm) get(nm, envir = ns))
  codes_of <- function(notes) vapply(notes, function(n) as.character(n$code), "")
  wraps <- list(
    dl_code_text = function(self, note, test = NULL) {
      t <- o$dl_code_text(self, note, test)
      if (!is.null(t)) add(note$code)
      t
    },
    dl_plot_text = function(self, note) {
      t <- o$dl_plot_text(self, note)
      if (!is.null(t)) add(note$code)
      t
    },
    dl_plot_notes = function(self, table, notes, notice, kind = "margins") {
      add(intersect(codes_of(notes), "effect_not_identified"))
      o$dl_plot_notes(self, table, notes, notice, kind)
    },
    dl_plot_absent = function(self, image, table, notes, notice, what, info) {
      add(codes_of(notes))
      o$dl_plot_absent(self, image, table, notes, notice, what, info)
    },
    dl_fill_elas = function(self, t, tab, notes, info, scale, notice, df = NULL) {
      if (!is.null(tab) && "reason" %in% names(tab) && any(!tab$ok & tab$reason %in% "effect_not_identified"))
        add("effect_not_identified")
      o$dl_fill_elas(self, t, tab, notes, info, scale, notice, df)
    })
  run <- function() {
    do.call(testthat::local_mocked_bindings, c(wraps, mocks, list(.package = "raidermetrics")))
    em_call(col, args, keep = TRUE)
  }
  out <- run()
  out$dcodes <- sort(unique(rec$codes))
  out$images <- list()
  if (!is.null(out$res)) {
    for (nm in intersect(em_dimage_names, out$res$itemNames)) {
      it <- out$res[[nm]]
      out$images[[nm]] <- list(visible = isTRUE(it$visible), state = it$state)
    }
  }
  out$res <- NULL
  out
}

em_diag_cases <- function() {
  case <- function(id, label, build, check = "none", applies = NULL, weights = FALSE, mocks = NULL) {
    list(id = id, label = label, build = build, check = check, applies = applies, cluster_only = FALSE,
         weights = weights, group = "diag", mocks = mocks)
  }
  same <- function(d, col, roles) list(data = d, roles = roles)
  ns <- asNamespace("raidermetrics")
  all_cols <- names(em_columns())
  lim2 <- c("tobitreg", "intreg")
  levels_cols <- setdiff(all_cols, "panelreg_fd")
  # the CM bootstrap's first k replicates fail (limreg_diag_cm()'s mock hook)
  cm_fail <- function(k) function(col) {
    orig <- get("limreg_diag_cm", envir = ns)
    refit <- get("limreg_cm_refit", envir = ns)
    list(limreg_diag_cm = function(dd, reps = 499L, seed = 12345L, refit_ = NULL)
      orig(dd, reps, seed, refit = function(dd, rows, r) if (r <= k) NULL else refit(dd, rows)))
  }
  het_fail <- function(col) {
    orig <- get("limreg_diag_het", envir = ns)
    list(limreg_diag_het = function(dd, fit_het = NULL) orig(dd, fit_het = function(start) stop("mocked failure")))
  }
  one_cov <- function(roles) {
    roles$covs_override <- roles$cov1
    roles$factors_override <- character(0)
    roles
  }
  rows_case <- function(id, n, big) case(id, sprintf("%s rows, y on x1", format(n, big.mark = ",")), function(d, col, roles) {
    if (big) d <- em_read("sim_diag_ols_big.csv")
    list(data = d[seq_len(n), , drop = FALSE], roles = one_cov(roles), n = n)
  }, check = "d05", applies = "ols")
  outside <- function(x) {
    r <- range(x, na.rm = TRUE)
    c(r[1] - diff(r), r[2] + diff(r))
  }
  list(
    case("D01", "an intercept-only model", function(d, col, roles) {
      roles$covs_override <- character(0)
      roles$factors_override <- character(0)
      # zero inflation: both equations intercept-only
      roles$infl_no_factors <- TRUE
      list(data = d, roles = roles, opts = if (isTRUE(col$fixed$zeroInflated)) list(inflCovs = character(0)))
    }, check = "d01"),
    case("D02", "one covariate", function(d, col, roles) {
      # zero inflation: the inflation equation intercept-only (with x2 it
      # would give the effect plot a moderator; with x1, NB's inflation
      # equation is not identified)
      roles <- one_cov(roles)
      roles$infl_no_factors <- TRUE
      list(data = d, roles = roles, opts = if (isTRUE(col$fixed$zeroInflated)) list(inflCovs = character(0)))
    }, check = "d02"),
    case("D03", "an exact fit (y = 1 + x1 + 2 x2)", function(d, col, roles) {
      d[[roles$dep]] <- 1 + d[[roles$cov1]] + 2 * d[[roles$cov2]]
      list(data = d, roles = roles)
    }, check = "d03", applies = c("ols", em_panel_ids)),
    case("D04", "a collinear column (2 x1) among the covariates", function(d, col, roles) {
      d$x_dup <- 2 * d[[roles$cov1]]
      roles$covs_extra <- "x_dup"
      list(data = d, roles = roles)
    }, check = "d04", applies = "ols"),
    rows_case("D05a", 3, FALSE),
    rows_case("D05b", 7, FALSE),
    rows_case("D05c", 2001, TRUE),
    rows_case("D05d", 6000, TRUE),
    case("D06a", "binary: one outcome class after filtering", function(d, col, roles)
      list(data = d[d[[roles$dep]] == 1, , drop = FALSE], roles = roles), applies = "binreg"),
    case("D06b", "binary: quasi-separation (x_sep = 1 only where the outcome is 1)", function(d, col, roles) {
      d$x_sep <- as.numeric(d[[roles$dep]] == 1 & em_seq01(nrow(d)) < 0.3)
      roles$covs_extra <- "x_sep"
      list(data = d, roles = roles)
    }, applies = "binreg"),
    case("D07", "binary: a single binary predictor (two predicted probabilities)", function(d, col, roles) {
      d$xbin <- as.numeric(d[[roles$cov1]] > stats::median(d[[roles$cov1]]))
      roles$covs_override <- "xbin"
      roles$factors_override <- character(0)
      list(data = d, roles = roles, opts = list(mpVar = "xbin", effectPlot = FALSE, cmeFocal = NULL, cmeModerator = NULL))
    }, check = "d07", applies = "binreg"),
    case("D08a", "the CM bootstrap: 3 of 99 replicates fail (mocked)", function(d, col, roles)
      list(data = d, roles = roles, k = 3L), check = "d08", applies = lim2, mocks = cm_fail(3L)),
    case("D08b", "the CM bootstrap: 9 of 99 replicates fail (mocked)", function(d, col, roles)
      list(data = d, roles = roles, k = 9L), check = "d08", applies = lim2, mocks = cm_fail(9L)),
    case("D09a", "the heteroskedastic fit fails (mocked)", same, check = "d09a", applies = lim2, mocks = het_fail),
    case("D09b", "a variance predictor that separates (one exact row alone in vsep)", function(d, col, roles) {
      # vsep is 1 in one row only: its own mean coefficient fits that row
      # exactly, so the likelihood rises without bound as its variance
      # coefficient goes to minus infinity
      if (col$fun == "intreg") {
        at <- which(is.finite(d[[roles$lo]]) & is.finite(d[[roles$hi]]))[1]
        d[[roles$lo]][at] <- 5
        d[[roles$hi]][at] <- 5
      } else {
        at <- which(d[[roles$dep]] > 0 & d[[roles$dep]] < 15)[1]
      }
      d$vsep <- 0
      d$vsep[at] <- 1
      roles$covs_extra <- "vsep"
      list(data = d, roles = roles)
    }, check = "d09b", applies = lim2),
    case("D10a", "panel: two periods", function(d, col, roles) {
      t2 <- sort(unique(d[[roles$time]]))[1:2]
      list(data = d[d[[roles$time]] %in% t2, , drop = FALSE], roles = roles)
    }, check = "d10", applies = em_panel_ids),
    case("D10b", "panel: gaps, one unit with three consecutive times", function(d, col, roles) {
      # every unit but the first loses every third time, so the time step
      # stays 1 and no other unit has three consecutive times
      u1 <- d[[roles$unit]] == unique(d[[roles$unit]])[1]
      tt <- sort(unique(d[[roles$time]]))
      kept <- d[[roles$time]] %in% tt[seq_along(tt) %% 3 != 0]
      list(data = d[u1 | kept, , drop = FALSE], roles = roles)
    }, check = "d10", applies = em_panel_ids),
    case("D11", "probability weights", same, check = "d11", applies = c("ols", "binreg", lim2, em_panel_ids), weights = TRUE),
    case("D12", "a log axis variable, the custom range from -1", function(d, col, roles) {
      d[[roles$cov1]] <- abs(d[[roles$cov1]]) + 1
      o <- list(transforms = list(list(var = roles$cov1, fn = "log")), mpRange = "custom", mpMin = -1, mpMax = max(d[[roles$cov1]]))
      # zero inflation: the inflation equation intercept-only (with x1 moved
      # to |x1| + 1 NB's inflation equation was not identified, with x1 or
      # with f1)
      if (isTRUE(col$fixed$zeroInflated)) {
        o$inflCovs <- character(0)
        roles$infl_no_factors <- TRUE
      }
      list(data = d, roles = roles, opts = o)
    }, check = "d12"),
    case("D13a", "panel: an absorbed variable as the focal and on the axis", function(d, col, roles) {
      d$tinv <- stats::ave(d[[roles$cov2]], d[[roles$unit]])
      roles$covs_extra <- "tinv"
      list(data = d, roles = roles, opts = list(mpVar = "tinv", cmeFocal = "tinv", cmeModerator = roles$cov1))
    }, check = "d13a", applies = c("panelreg_fe", "panelreg_fd")),
    case("D13b", "panel: an absorbed moderator, and in Lines by", function(d, col, roles) {
      d$tinv <- stats::ave(d[[roles$cov2]], d[[roles$unit]])
      roles$covs_extra <- "tinv"
      r <- range(d$tinv)
      list(data = d, roles = roles,
           opts = c(list(modelTerms = c(em_main(roles), list(c(roles$cov1, "tinv"))), mpVar = roles$cov1, mpLines = "tinv"),
                    em_cme_opts(roles$cov1, "tinv", values = paste(sprintf("%.17g", r), collapse = " "))))
    }, check = "d13b", applies = c("panelreg_fe", "panelreg_fd")),
    case("D14", "an empty cell: Lines by and a factor moderator", function(d, col, roles) {
      d$f2e <- em_f2_empty(d, roles$fac)
      roles$factors_override <- c(roles$fac, "f2e")
      list(data = d, roles = roles,
           opts = list(modelTerms = c(em_main(roles), list(c(roles$fac, "f2e"))), mpLines = if (em_diag_lines_ok(col)) "f2e",
                       cmeFocal = roles$fac, cmeModerator = "f2e"))
    }, check = "d14"),
    case("D15", "predictions at or below 0 (the outcome centered; the Tobit family's latent mean)", function(d, col, roles) {
      if (!(col$fun %in% c("tobitreg", "intreg"))) d[[roles$dep]] <- d[[roles$dep]] - mean(d[[roles$dep]])
      list(data = d, roles = roles)
    }, check = "d15", applies = c("ols", setdiff(em_panel_ids, "panelreg_fd"), lim2)),
    case("D16a", "x1 times 1e8", function(d, col, roles) {
      d[[roles$cov1]] <- d[[roles$cov1]] * 1e8
      list(data = d, roles = roles, scale = 1e8)
    }, check = "d16"),
    case("D16b", "x1 times 1e-8", function(d, col, roles) {
      d[[roles$cov1]] <- d[[roles$cov1]] * 1e-8
      list(data = d, roles = roles, scale = 1e-8)
    }, check = "d16"),
    case("D17", "custom ranges outside the data", function(d, col, roles) {
      a <- outside(d[[roles$cov1]])
      b <- outside(d[[roles$cov2]])
      list(data = d, roles = roles, opts = list(mpRange = "custom", mpMin = a[1], mpMax = a[2], epRange = "custom",
                                                epMin = b[1], epMax = b[2]))
    }, check = "d17"),
    case("D18", "a non-integer Poisson outcome", function(d, col, roles) {
      d[[roles$dep]][1] <- d[[roles$dep]][1] + 0.5
      list(data = d, roles = roles)
    }, check = "d18", applies = "poissonreg"),
    case("D19", "a 50-level factor in Lines by and as the effect plot's moderator (T05's data)", function(d, col, roles) {
      d$f50 <- em_f50(d, col, roles)
      roles$fac <- "f50"
      roles$infl_covs <- c(roles$cov1, roles$cov2)
      roles$infl_no_factors <- TRUE
      # the plotted-values table of 50 lines (2,500 rows) is off: jmvcore
      # 2.7.35's addRow() serializes every row key at each row added, so it
      # takes about 2 minutes to fill (V6's finding; the grid is the item)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c("f50", roles$cov1))),
                                                mpLines = if (em_diag_lines_ok(col)) "f50", mpTable = FALSE,
                                                cmeModerator = "f50"))
    }, check = "d19"),
    case("D20", "every new option on at once, T05's model", function(d, col, roles) {
      d$f50 <- em_f50(d, col, roles)
      roles$fac <- "f50"
      roles$infl_covs <- c(roles$cov1, roles$cov2)
      roles$infl_no_factors <- TRUE
      o <- list(modelTerms = c(em_main(roles), list(c("f50", roles$cov1))), mpRug = TRUE)
      if (em_diag_lines_ok(col)) o$mpLines <- roles$cov2 else o$mpPanels <- TRUE
      list(data = d, roles = roles, opts = o)
    }, check = "d20")
  )
}

# One D cell: the case's data and options, every new item on
em_dcell <- function(col, case, run, build = NULL) {
  d <- em_data(col$data)
  b <- if (is.null(build)) case$build(d, col, col$roles) else build
  se <- em_se(col, run, case$weights)
  opts <- utils::modifyList(em_diag_items(col, b$roles), b$opts %||% list())
  # zero inflation: the inflation equation keeps the column's own two
  # covariates and factor, as em_tcell()
  if (isTRUE(col$fixed$zeroInflated) && is.null(opts$inflCovs)) {
    opts$inflCovs <- c(b$roles$cov1, b$roles$cov2)
    if (!isTRUE(b$roles$infl_no_factors)) opts$inflFactors <- b$roles$fac
  }
  args <- em_args(col, b$data, b$roles, se, use_weights = case$weights, opts = opts)
  if (isTRUE(col$fixed$zeroInflated) && isTRUE(b$roles$infl_no_factors)) args$inflFactors <- NULL
  out <- em_dcall(col, args, mocks = if (is.null(case$mocks)) list() else case$mocks(col))
  out$se <- se
  out$built <- b
  out
}

# ---- the D checks ----------------------------------------------------------

# A value of a visible table's row (NA when the table or row is not shown or
# the cell is blank)
em_dval <- function(cell, tn, key, cn) {
  df <- cell$tables[[tn]]
  if (is.null(df) || !(cn %in% names(df))) return(NA_real_)
  v <- em_as_num(df[[cn]][df$.key == key])
  if (length(v)) v[1] else NA_real_
}
em_drawn <- function(cell, nm) {
  im <- cell$images[[nm]]
  !is.null(im) && isTRUE(im$visible) && !is.null(im$state)
}
em_elas_tables <- c("genElas", "elXb", "elYstar", "elE", "elPr")

em_check_d <- function(case, col, cell, run, base = NULL) {
  if (case$check == "none" || cell$outcome != "RESULT") return(NULL)
  f <- col$fun
  fd <- identical(col$fixed$estimator, "fd")
  cl <- cell$se == "cluster"
  b <- cell$built
  why <- character(0)
  need <- function(cond, msg) if (!isTRUE(cond)) why <<- c(why, msg)
  has <- function(code) code %in% cell$dcodes
  val <- function(tn, key, cn) em_dval(cell, tn, key, cn)
  st <- function(nm) cell$images[[nm]]$state
  margins_fd <- function() need(!em_drawn(cell, "marginsPlot") && has("panel_no_levels"), "margins plot under FD: not panel_no_levels")
  switch(case$check,
    d01 = {
      if (f == "ols") {
        need(is.na(val("hetTests", "bp", "chi2")) && is.na(val("hetTests", "white", "chi2")), "BP or White not blank")
        need(is.na(val("resetTable", "reset", "f")), "RESET not blank")
        need(is.finite(val("normTable", "sk", "chi2")) && is.finite(val("normTable", "sw", "w")), "normality not reported")
        vt <- cell$tables$vifTable
        need(is.null(vt) || !any(is.finite(em_as_num(vt$vif))), "a VIF shown")
        need(has("diag_no_regressors"), "no diag_no_regressors")
      }
      if (col$id %in% em_link_cols) {
        need(is.na(val("linkTest", "_hat", "est")), "link test not blank")
        need(has("diag_no_regressors"), "no diag_no_regressors")
      }
      if (f %in% c("tobitreg", "intreg")) need(is.na(val("hetTest", "het", "chi2")), "heteroskedasticity test not blank")
      need(!em_drawn(cell, "marginsPlot") && !em_drawn(cell, "effectPlot"), "a plot drawn")
      need(has("cme_unused"), "no cme_unused")
      need(!any(em_elas_tables %in% names(cell$tables)), "an elasticity table shown")
    },
    d02 = {
      if (f == "ols") {
        vt <- cell$tables$vifTable
        v <- if (is.null(vt)) NA_real_ else em_as_num(vt$vif)[vt$.key != ".mean"]
        need(length(v) == 1 && isTRUE(abs(v - 1) < 1e-12), paste("VIF", paste(format(v, digits = 15), collapse = " ")))
        if (!cl) need(isTRUE(val("hetTests", "white", "df") == 2), paste("White df", val("hetTests", "white", "df")))
      }
      if (fd) margins_fd() else need(em_drawn(cell, "marginsPlot") && all(st("marginsPlot")$rows$ok), "margins plot not drawn")
      # D02 as amended (the owner, 2026-11-23, V6-F2): the effect plot needs a
      # moderator other than its focal variable
      need(!em_drawn(cell, "effectPlot") && has("cme_unused"), "effect plot drawn, or no cme_unused")
    },
    d03 = {
      if (f == "ols") {
        need(all(is.na(c(val("hetTests", "bp", "chi2"), val("hetTests", "white", "chi2"), val("resetTable", "reset", "f"),
                         val("normTable", "sk", "chi2"), val("normTable", "sw", "w")))), "a residual-based test not blank")
        need(!em_drawn(cell, "qqPlot"), "Q-Q plot drawn")
        vt <- cell$tables$vifTable
        need(!is.null(vt) && any(is.finite(em_as_num(vt$vif))), "VIF not reported")
      } else {
        need(is.na(val("specTests", "serial", "stat")), "Wooldridge's row not blank")
      }
      need(has("diag_exact_fit"), "no diag_exact_fit")
      need(any(grepl("exact linear function of the predictors", cell$notices, fixed = TRUE)), "no exact_fit WARNING")
    },
    d04 = {
      vt <- cell$tables$vifTable
      need(!is.null(vt) && !any(grepl("x_dup", vt$term, fixed = TRUE)), "x_dup among the VIFs")
      if (!cl) {
        d <- b$data
        X <- stats::model.matrix(stats::as.formula(paste("~", b$roles$cov1, "+", b$roles$cov2, "+", b$roles$fac)), d)[, -1, drop = FALSE]
        Z <- X
        for (i in seq_len(ncol(X))) for (j in i:ncol(X)) Z <- cbind(Z, X[, i] * X[, j])
        want <- qr(cbind(1, Z))$rank - 1
        need(isTRUE(val("hetTests", "white", "df") == want),
             paste("White df", val("hetTests", "white", "df"), "expected", want))
      }
    },
    d05 = {
      n <- b$n
      sw <- val("normTable", "sw", "w")
      sk <- val("normTable", "sk", "chi2")
      need(is.finite(sw), "Shapiro-Wilk not shown")
      need(has("sw_range") == (n < 4 || n > 2000), "sw_range")
      need(is.na(sk) == (n < 8) && has("sk_range") == (n < 8), "the skewness and kurtosis row or sk_range")
    },
    d07 = {
      need(is.na(val("hlTest", "hl", "chi2")) && has("hl_few_groups"), "Hosmer-Lemeshow not blank with hl_few_groups")
    },
    d08 = {
      if (cl) {
        need(is.na(val("cmTest", "cm", "p")) && has("cm_cluster"), "CM not blank with cm_cluster")
      } else {
        need(has("cm_failures"), "no cm_failures")
        need(is.finite(val("cmTest", "cm", "p")) == (b$k <= 0.05 * 99), paste("p", val("cmTest", "cm", "p"), "with", b$k, "failures"))
      }
    },
    d09a = {
      need(is.na(val("hetTest", "het", "chi2")) && has("het_fit_failed"), "heteroskedasticity row not blank with het_fit_failed")
      alt <- em_dcell(col, list(weights = FALSE, mocks = NULL), run, build = b)
      keep <- setdiff(names(alt$tables), "hetTest")
      need(setequal(setdiff(names(cell$tables), "hetTest"), keep) && identical(cell$tables[keep], alt$tables[keep]),
           "other tables differ from the run without the failure")
    },
    d09b = {
      need(is.na(val("hetTest", "het", "chi2")) && has("het_fit_failed"), "heteroskedasticity row not blank with het_fit_failed")
    },
    d10 = {
      need(is.na(val("specTests", "serial", "stat")) && has("serial_few_units"), "Wooldridge's row not blank with serial_few_units")
    },
    d11 = {
      if (f == "ols") {
        need(all(is.na(c(val("hetTests", "bp", "chi2"), val("hetTests", "white", "chi2"), val("normTable", "sk", "chi2"),
                         val("normTable", "sw", "w")))), "a test shown with weights")
        need(!em_drawn(cell, "qqPlot"), "Q-Q plot drawn with weights")
      }
      if (f == "binreg") {
        need(is.na(val("rocArea", "area", "area")) && is.na(val("hlTest", "hl", "chi2")), "ROC area or HL shown with weights")
        need(!em_drawn(cell, "rocPlot"), "ROC curve drawn with weights")
      }
      if (f %in% c("tobitreg", "intreg")) need(is.na(val("cmTest", "cm", "p")), "CM shown with weights")
      if (f == "panelreg") need(is.na(val("specTests", "serial", "stat")), "Wooldridge's row shown with weights")
      need(has("diag_weights") || (f %in% c("tobitreg", "intreg") && cl && has("cm_cluster")), "no diag_weights")
    },
    d12 = {
      if (fd) margins_fd() else {
        s <- st("marginsPlot")
        need(em_drawn(cell, "marginsPlot") && all(s$rows$x > 0) && has("grid_log_domain"),
             "margins plot not drawn above 0 with grid_log_domain")
      }
    },
    d13a = {
      s <- st("effectPlot")
      need(em_drawn(cell, "effectPlot") && nrow(s$rows) > 0 && !any(s$rows$ok), "effect plot not drawn blank")
      need(has("effect_not_identified"), "no effect_not_identified")
      if (fd) margins_fd() else need(em_drawn(cell, "marginsPlot") && !any(st("marginsPlot")$rows$ok), "margins plot not drawn blank")
      el <- cell$tables$genElas
      need(!is.null(el) && any(el$variable == "tinv") && all(is.na(em_as_num(el$est[el$variable == "tinv"]))),
           "the absorbed covariate's elasticity not blank")
    },
    d13b = {
      s <- st("effectPlot")
      need(em_drawn(cell, "effectPlot") && all(s$rows$ok), "effect plot not drawn identified")
      cm <- cell$tables$cme
      if (em_drawn(cell, "effectPlot") && !is.null(cm)) {
        r <- s$rows[order(s$rows$x), ]
        ends <- r[c(1, nrow(r)), ]
        est <- em_as_num(cm$est)
        se <- em_as_num(cm$se)
        rel <- if (length(est) == 2) max(abs(c(ends$estimate - est, ends$se - se)) / pmax(abs(c(est, se)), 1e-300)) else Inf
        need(isTRUE(rel < 1e-10), paste("the plot's ends against the CME table:", format(rel, digits = 3)))
      } else {
        need(FALSE, "no CME table")
      }
      if (fd) margins_fd() else need(em_drawn(cell, "marginsPlot") && !any(st("marginsPlot")$rows$ok),
                                     "margins plot with Lines by absorbed not blank")
    },
    d14 = {
      s <- st("effectPlot")
      need(em_drawn(cell, "effectPlot") && any(!s$rows$ok) && any(s$rows$ok), "effect plot: no point blank, or all")
      need(has("effect_not_identified"), "no effect_not_identified")
      if (em_diag_lines_ok(col)) {
        if (fd) margins_fd() else {
          m <- st("marginsPlot")
          bad <- tapply(!m$rows$ok, m$rows$line, all)
          good <- tapply(m$rows$ok, m$rows$line, all)
          need(em_drawn(cell, "marginsPlot") && sum(bad) == 1 && sum(good) == length(good) - 1, "margins plot: not one line blank")
        }
      }
    },
    d15 = {
      tn <- if (f %in% c("tobitreg", "intreg")) "elXb" else "genElas"
      el <- cell$tables[[tn]]
      if (is.null(el)) need(FALSE, paste("no", tn)) else {
        est <- em_as_num(el$est)
        need(all(is.na(est[el$kind %in% c("ey/ex", "ey/dx")])) && all(is.finite(est[el$kind == "dy/ex"])),
             "ey/ex, ey/dx not blank or dy/ex not shown")
      }
      need(has("elas_domain"), "no elas_domain")
    },
    d16 = {
      if (is.null(base) || base$outcome != "RESULT") return(em_ok(FALSE, "no unscaled run"))
      s <- b$scale
      v <- col$roles$cov1
      newt <- intersect(c(em_dtable_names, "specTests"), names(base$tables))
      oldt <- setdiff(names(base$tables), newt)
      old <- em_check(list(check = "scale_cov"), col,
                      list(tables = cell$tables[setdiff(names(cell$tables), newt)], built = b, notices = cell$notices),
                      list(tables = base$tables[oldt]))
      new <- em_compare(base$tables[newt], cell$tables[newt], function(tn, cn, key, lab, x, y, ar, br) {
        if (tn == "mpTable") return(if (cn == "x") y / s else y)
        if (tn == "epTable") return(if (cn %in% c("est", "se", "lower", "upper")) y * s else y)
        # the variable and kind from the row key (Ordered and Multinomial show
        # them in one cell, "x1, ey/ex", with Kind hidden)
        k <- strsplit(key, "|", fixed = TRUE)[[1]]
        if (tn %in% em_elas_tables && identical(k[1], v) && identical(k[2], "eydx") && cn %in% c("est", "se", "lower", "upper"))
          return(y * s)
        y
      })
      need(isTRUE(old$ok), paste("1.1.0's tables:", old$where, format(old$rel, digits = 3)))
      need(isTRUE(new$ok), paste("new tables:", new$where, format(new$rel, digits = 3)))
      return(em_ok(length(why) == 0, paste(why, collapse = "; "), rel = max(old$rel, new$rel)))
    },
    d17 = {
      if (fd) margins_fd() else need(em_drawn(cell, "marginsPlot"), "margins plot not drawn")
      need(em_drawn(cell, "effectPlot"), "effect plot not drawn")
      need(has("grid_extrapolates"), "no grid_extrapolates")
    },
    d18 = {
      need(!em_drawn(cell, "countsPlot") && any(grepl("values that are not whole numbers", cell$notices, fixed = TRUE)),
           "counts plot drawn, or no Notice")
      need(is.finite(val("linkTest", "_hat", "est")), "link test not shown")
      need(!is.null(cell$tables$gof) && em_has_values(list(cell$tables$gof)), "GoF not shown")
    },
    d19 = {
      s <- st("effectPlot")
      need(em_drawn(cell, "effectPlot") && isTRUE(s$moderator_factor) && length(unique(s$rows$x)) == 50, "not 50 points")
      if (em_diag_lines_ok(col)) {
        if (fd) margins_fd() else need(em_drawn(cell, "marginsPlot") && length(unique(st("marginsPlot")$rows$line)) == 50,
                                       "not 50 curves")
      }
    },
    d20 = {
      need(em_drawn(cell, "effectPlot"), "effect plot not drawn")
      if (fd) margins_fd() else need(em_drawn(cell, "marginsPlot"), "margins plot not drawn")
    },
    return(NULL))
  em_ok(length(why) == 0, paste(why, collapse = "; "))
}

# Every D cell of one column: a data frame, one row per case and run. The
# rescaling rows (D16) are compared with the column's run of the same items
# on its own data.
em_run_dcolumn <- function(col, cases = em_diag_cases(), progress = NULL, runs = 1:2) {
  rows <- list()
  for (run in runs) {
    base <- NULL
    for (case in cases) {
      if (!em_applies(case, col, run)) next
      cell <- em_dcell(col, case, run)
      if (case$check == "d16" && is.null(base)) {
        base <- em_dcell(col, list(weights = FALSE, mocks = NULL), run, build = list(data = em_data(col$data), roles = col$roles))
      }
      chk <- em_check_d(case, col, cell, run, base)
      rows[[length(rows) + 1]] <- data.frame(
        column = col$id, case = case$id, run = run, se = cell$se, outcome = cell$outcome, code = cell$code,
        notes = paste(cell$dcodes, collapse = ";"),
        message = substr(gsub("[\r\n]+", " ", cell$message), 1, 300),
        warnings = substr(paste(cell$warnings, collapse = " / "), 1, 300),
        check = if (is.null(chk)) "" else if (isTRUE(chk$ok)) "pass" else "miss",
        check_rel = if (is.null(chk)) NA_real_ else chk$rel,
        check_where = if (is.null(chk)) "" else substr(chk$where, 1, 200),
        seconds = round(cell$seconds, 2), stringsAsFactors = FALSE)
      if (!is.null(progress)) progress(rows[[length(rows)]])
    }
  }
  do.call(rbind, rows)
}

# Run the D rows of a column (or some of its cases) and compare every cell
# with tests/testthat/fixtures/edge_matrix_diag_expected.csv: the outcome,
# the rejection code and the check. No cell may be ERROR or WARNING whatever
# the fixture says. A cell whose status is "finding" is one Section 13 does
# not settle (the owner's at Stop 2): it is recorded as it now is, so any
# change shows, with its finding named.
em_diag_expected <- function() {
  e <- utils::read.csv(testthat::test_path("fixtures", "edge_matrix_diag_expected.csv"), stringsAsFactors = FALSE,
                       na.strings = "")
  for (k in c("code", "check", "finding")) e[[k]][is.na(e[[k]])] <- ""
  e
}
em_diag_column_test <- function(id, cases = NULL, runs = 1:2) {
  expected <- em_diag_expected()
  col <- em_columns()[[id]]
  all_cases <- em_diag_cases()
  sel <- if (is.null(cases)) all_cases else Filter(function(cs) cs$id %in% cases, all_cases)
  got <- em_run_dcolumn(col, sel, runs = runs)
  exp_col <- expected[expected$column == id & expected$run %in% runs, ]
  if (!is.null(cases)) exp_col <- exp_col[exp_col$case %in% cases, ]
  key <- function(x) paste(x$case, x$run)
  testthat::expect_setequal(key(got), key(exp_col))
  for (i in seq_len(nrow(got))) {
    g <- got[i, ]
    where <- sprintf("%s %s run %d (%s)", id, g$case, g$run, g$se)
    testthat::expect_false(g$outcome %in% c("ERROR", "WARNING"), label = paste(where, "is not ERROR or WARNING"))
    e <- exp_col[key(exp_col) == key(g), ]
    if (nrow(e) != 1) next
    testthat::expect_identical(g$outcome, e$outcome, label = paste(where, "outcome"))
    testthat::expect_identical(g$code, e$code, label = paste(where, "rejection code"))
    testthat::expect_identical(g$check, e$check, label = paste(where, "check:", g$check_where))
  }
  invisible(got)
}

# ---- 1.3.0's edge rows (EXTENSIONS_SPEC.md, Section 8.3; phase Y6) --------
#
# The rows Y01 to Y20: Y01 to Y07 in the zero-inflated columns (poissonreg_zi,
# nbreg_zi), Y08 to Y12 in Ordered Regression (ordreg), and Y13 to Y20 in
# Negative Binomial Regression without zero inflation (nbreg), at the
# analysis's default SEs and clustered, as the T rows. The score test's rows
# other than Y16 and Y17 run at the default SEs only: clustered SEs hide the
# test (S0-5), which Y17 checks. The rows are kept apart from the others, so
# the R3, T and D fixtures are unchanged: the test-edge-extensions-*.R files
# run them against tests/testthat/fixtures/edge_matrix_extensions_expected.csv.
# Each cell records the R3 outcome, the rejection code and the codes of the
# estimator's notes (em_tcall()), and its check (em_check_y()), which encodes
# Section 8.3's expected behavior, never the module's own output:
#   y01  the rejection names the product (its key and label);
#   y02  cell_empty in its inflation form (equation "inflate"), naming the
#        empty product's key;
#   y03  hierarchy in its inflation form, for the product's variable whose
#        main effect is absent;
#   y04  the rejection names the logged covariate;
#   y05  term_variable_missing in its inflation form, naming the variable;
#   y06  the inflation square of the 0/1 covariate omitted as collinear;
#   y07  the fit without inflation reported (inflation_boundary): every
#        inflation coefficient blank;
#   y08  the rejection's pairs in the term form (term_key and term_label of
#        the product);
#   y09  vary_component_parallel for each of the product's variables;
#   y10  the rejection names the entry's variables;
#   y11  the rejection names the variable;
#   y12  negative_probabilities, its n the number of negative fitted
#        probabilities;
#   y13  the guard: every statistic shown, every p-value blank;
#   y14  the constant candidate omitted, the test on the other candidates;
#   y15  ziscore_level_degenerate for the level whose rows are all 0;
#   y16, y17  the table hidden, with ziscore_weights or ziscore_se only;
#   y18  NB2 used, with ziscore_nb1_unavailable;
#   y19  the table hidden, with ziscore_boundary;
#   y20  the test on the rows with the candidate observed (ziscore_rows),
#        every other table identical to the run without the test.

em_zi_ids <- c("poissonreg_zi", "nbreg_zi")

# An inflation equation's options: its covariates, factors and terms
em_infl_opts <- function(covs, factors = NULL, terms = NULL) {
  o <- list(inflCovs = covs, inflFactors = factors)
  if (!is.null(terms)) o$inflModelTerms <- terms
  o
}

# The score test's candidates on the count data, as the README example's
em_zs_opts <- function(extra = list()) c(list(ziScore = TRUE, inflCovs = c("x1", "x2", "w"), inflFactors = "f1"), extra)

em_ext_cases <- function() {
  case <- function(id, label, build, check, applies, runs = 1:2, mocks = NULL) {
    list(id = id, label = label, build = build, check = check, applies = applies, runs = runs, cluster_only = FALSE,
         weights = FALSE, group = "extensions", mocks = mocks)
  }
  ns <- asNamespace("raidermetrics")
  # NB1's Newton held to one iteration: it stops short, not converged
  nb1_short <- function(col) {
    orig <- get("countreg_nb1_fit", envir = ns)
    list(countreg_nb1_fit = function(X, y, off, pois, maxIter) orig(X, y, off, pois, 1L))
  }
  list(
    case("Y01", "an inflation product whose column separates the zeros from the positive counts", function(d, col, roles) {
      # za and zb overlap between the zeros and the positive counts; their
      # product is at least 0.5 for every zero and at most 0.15 for every
      # positive count
      s <- ifelse(em_seq01(nrow(d)) < 0.5, -1, 1)
      d$za <- s * (0.5 + em_seq01(nrow(d) + 7)[-(1:7)])
      d$zb <- s * ifelse(d[[roles$dep]] == 0, 1, 0.1)
      list(data = d, roles = roles, opts = em_infl_opts(c("za", "zb"), NULL, list("za", "zb", c("za", "zb"))))
    }, "y01", em_zi_ids),
    case("Y02", "an inflation factor x factor product with an empty cell", function(d, col, roles) {
      d$f2e <- em_f2_empty(d, roles$fac)
      list(data = d, roles = roles,
           opts = em_infl_opts("x2", c(roles$fac, "f2e"), list("x2", roles$fac, "f2e", c(roles$fac, "f2e"))))
    }, "y02", em_zi_ids),
    case("Y03", "an inflation product without its main effects (w's)", function(d, col, roles)
      list(data = d, roles = roles, opts = em_infl_opts(c("x2", "w"), roles$fac, list("x2", roles$fac, c("x2", "w")))),
      "y03", em_zi_ids),
    case("Y04", "an inflation-only covariate set to log with values at or below 0 (2 rows)", function(d, col, roles) {
      d$zlog <- abs(d$x2) + 1
      d$zlog[1:2] <- c(0, -1)
      list(data = d, roles = roles,
           opts = c(em_infl_opts(c("x2", "zlog"), roles$fac), list(transforms = list(list(var = "zlog", fn = "log")))))
    }, "y04", em_zi_ids),
    case("Y05", "an inflModelTerms entry whose variable is not an inflation covariate or factor", function(d, col, roles)
      list(data = d, roles = roles, opts = em_infl_opts("x2", roles$fac, list("x2", roles$fac, c("x2", "w")))),
      "y05", em_zi_ids),
    case("Y06", "the square of a 0/1 inflation covariate", function(d, col, roles) {
      d$treat01 <- as.numeric(d$x2 > stats::median(d$x2))
      list(data = d, roles = roles,
           opts = em_infl_opts("treat01", roles$fac, list("treat01", roles$fac, c("treat01", "treat01"))))
    }, "y06", em_zi_ids),
    case("Y07", "inflation terms on data without excess zeros (y_few, script 50b's draws)", function(d, col, roles) {
      # y_few: the zero-inflation edge reference's draw with fewer zeros than
      # the count model predicts, on these rows (COUNT_SPEC's boundary case,
      # test-countreg-zi-edge.R); late_payments is not enough, since its NB2
      # draws hold excess zeros against Poisson, and ZINB's inflation
      # equation on it has no maximum
      e <- zi_edge_data(read_zi_edge())
      stopifnot(identical(e$x1, d$x1), identical(e$months_observed, d$months_observed))
      d$y_few <- e$y_few
      roles$dep <- "y_few"
      list(data = d, roles = roles, opts = em_infl_opts(c("x2", "w"), roles$fac, list("x2", roles$fac, "w", c("x2", "w"))))
    }, "y07", em_zi_ids),
    case("Y08", "a varying product whose column alone separates the categories at a threshold", function(d, col, roles) {
      # every row in the lowest category has x1 x2 below every other row's
      p <- d[[roles$cov1]] * d[[roles$cov2]]
      d[[roles$dep]] <- ifelse(p < stats::quantile(p, 0.2), 1, ifelse(em_seq01(nrow(d)) < 0.5, 2, 3))
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2))),
                                                varyTerms = list(c(roles$cov1, roles$cov2))))
    }, "y08", "ordreg"),
    case("Y09", "a varying product with parallel components", function(d, col, roles)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2))),
                                                varyTerms = list(c(roles$cov1, roles$cov2)))),
      "y09", "ordreg"),
    case("Y10", "a varyTerms entry not in the model", function(d, col, roles)
      list(data = d, roles = roles, opts = list(modelTerms = em_main(roles), varyTerms = list(c(roles$cov1, roles$cov2)))),
      "y10", "ordreg"),
    case("Y11", "a main effect in varyTerms", function(d, col, roles)
      list(data = d, roles = roles, opts = list(modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2))),
                                                varyTerms = list(roles$cov1))),
      "y11", "ordreg"),
    case("Y12", "varying terms with negative fitted probabilities (Y0's H1 data: the first 300 rows, every column varying)",
         function(d, col, roles)
      list(data = d[1:300, , drop = FALSE], roles = roles,
           opts = list(vary = c(roles$cov1, roles$cov2, roles$fac),
                       modelTerms = c(em_main(roles), list(c(roles$cov1, roles$cov2))),
                       varyTerms = list(c(roles$cov1, roles$cov2)))),
      "y12", "ordreg"),
    case("Y13", "the score test on data with no zeros", function(d, col, roles) {
      d[[roles$dep]][d[[roles$dep]] == 0] <- 1
      list(data = d, roles = roles, opts = em_zs_opts())
    }, "y13", "nbreg", runs = 1),
    case("Y14", "a candidate collinear with the constant", function(d, col, roles) {
      d$zconst <- 2
      list(data = d, roles = roles, opts = em_zs_opts(list(inflCovs = c("x1", "x2", "zconst", "w"))))
    }, "y14", "nbreg", runs = 1),
    case("Y15", "a degenerate inflation level (all 0), Zero-inflated model off", function(d, col, roles) {
      y <- d[[roles$dep]]
      d$g3 <- factor(ifelse(y == 0 & d$x1 > 1.2, "c", ifelse(d$x2 > 0, "a", "b")), levels = c("a", "b", "c"))
      list(data = d, roles = roles, opts = em_zs_opts(list(inflFactors = "g3")))
    }, "y15", "nbreg", runs = 1),
    case("Y16", "the score test with probability weights", function(d, col, roles)
      list(data = d, roles = roles, opts = em_zs_opts(), weights = TRUE), "y16", "nbreg"),
    case("Y17", "the score test with robust (run 1) and with clustered (run 2) SEs", function(d, col, roles)
      list(data = d, roles = roles, opts = em_zs_opts(), robust_run1 = TRUE), "y17", "nbreg"),
    case("Y18", "NB1 not converged (its Newton held to one iteration)", function(d, col, roles)
      list(data = d, roles = roles, opts = em_zs_opts()), "y18", "nbreg", runs = 1, mocks = nb1_short),
    case("Y19", "the chosen baseline at its dispersion boundary (counts 0 to 2, underdispersed)", function(d, col, roles) {
      d[[roles$dep]] <- floor(3 * em_seq01(nrow(d)))
      list(data = d, roles = roles, opts = em_zs_opts())
    }, "y19", "nbreg", runs = 1),
    case("Y20", "a candidate with missing values (w, rows 1 to 5)", function(d, col, roles) {
      d$w[1:5] <- NA
      list(data = d, roles = roles, opts = em_zs_opts())
    }, "y20", "nbreg", runs = 1)
  )
}

em_yapplies <- function(case, col, run) (col$id %in% case$applies) && (run %in% case$runs)

# One Y cell: the case's data and options, with the notes and the last
# rejection's data recorded. The weights row uses weights; Y17's first run
# robust SEs.
em_ycell <- function(col, case, run, build = NULL) {
  d <- em_data(col$data)
  b <- if (is.null(build)) case$build(d, col, col$roles) else build
  weights <- isTRUE(b$weights)
  se <- if (isTRUE(b$robust_run1) && run == 1) "robust" else em_se(col, run, weights)
  args <- em_args(col, b$data, b$roles, se, use_weights = weights, opts = b$opts %||% list())
  if (isTRUE(col$fixed$zeroInflated) && "inflFactors" %in% names(b$opts) && is.null(b$opts$inflFactors)) args$inflFactors <- NULL
  rec <- new.env()
  orig_rm <- get("rm_reject", envir = asNamespace("raidermetrics"))
  run_cell <- function() {
    do.call(testthat::local_mocked_bindings,
            c(list(rm_reject = function(code, ...) {
              rec$data <- list(...)
              orig_rm(code, ...)
            }), if (is.null(case$mocks)) list() else case$mocks(col), list(.package = "raidermetrics")))
    em_tcall(col, args)
  }
  out <- run_cell()
  out$reject_data <- rec$data
  out$se <- se
  out$built <- b
  out$args <- args
  out
}

# ---- the Y checks ----------------------------------------------------------

em_ynote <- function(fit, code) if (is.null(fit)) list() else Filter(function(n) identical(n$code, code), fit$notes)

em_check_y <- function(case, col, cell, run) {
  fit <- cell$fit
  b <- cell$built
  rd <- cell$reject_data
  zs <- if (is.null(fit)) NULL else fit$ziscore
  ztab <- function() if (is.null(zs) || is.null(zs$table)) NULL else zs$table
  hidden <- function(reason, code) {
    if (is.null(fit)) return(NULL)
    codes <- unname(vapply(fit$notes, function(n) as.character(n$code), ""))
    zcodes <- codes[startsWith(codes, "ziscore")]
    em_ok(identical(zs$status, "hidden") && identical(zs$reason, reason) && identical(zcodes, code) &&
            is.null(cell$tables$ziScore),
          paste("status", zs$status, "reason", zs$reason, "codes", paste(zcodes, collapse = ",")))
  }
  switch(case$check,
    y01 = {
      if (is.null(rd)) return(NULL)
      key <- paste0("eq:inflate|", term_key_prod("cov:za", "cov:zb"))
      em_ok(identical(rd$key, key) && identical(rd$term, paste0("za", terms_times, "zb")),
            paste("key", rd$key, "term", rd$term))
    },
    y02 = {
      n <- em_ynote(fit, "cell_empty")
      em_ok(length(n) == 1 && identical(n[[1]]$data$equation, "inflate") &&
              setequal(unlist(n[[1]]$data$factors), c(b$roles$fac, "f2e")),
            paste("cell_empty notes", length(n), if (length(n)) paste(n[[1]]$data$equation, paste(unlist(n[[1]]$data$factors), collapse = ","))))
    },
    y03 = {
      n <- em_ynote(fit, "hierarchy")
      em_ok(length(n) == 1 && identical(n[[1]]$data$equation, "inflate") && identical(n[[1]]$data$variable, "w"),
            paste("hierarchy notes", length(n), if (length(n)) paste(n[[1]]$data$equation, n[[1]]$data$variable)))
    },
    y04 = {
      if (is.null(rd)) return(NULL)
      em_ok(identical(rd$variable, "zlog"), paste("variable", rd$variable))
    },
    y05 = {
      n <- em_ynote(fit, "term_variable_missing")
      em_ok(length(n) == 1 && identical(n[[1]]$data$equation, "inflate") && identical(n[[1]]$data$missing, "w"),
            paste("term_variable_missing notes", length(n), if (length(n)) paste(n[[1]]$data$equation, n[[1]]$data$missing)))
    },
    y06 = {
      r <- em_coef_rows(fit, "eq:inflate|sq:cov:treat01")
      em_ok(!is.null(r) && nrow(r) == 1 && all(r$omitted), paste("inflation square rows", if (is.null(r)) 0 else nrow(r),
                                                               "omitted", if (is.null(r)) 0 else sum(r$omitted)))
    },
    y07 = {
      if (is.null(fit)) return(NULL)
      co <- fit$coefs
      zrows <- co[co$equation == "inflate", , drop = FALSE]
      em_ok(isTRUE(fit$fit$inflation_boundary) && length(em_ynote(fit, "inflation_boundary")) == 1 && nrow(zrows) > 1 &&
              all(is.na(zrows$estimate)),
            paste("boundary", isTRUE(fit$fit$inflation_boundary), "inflation rows", nrow(zrows), "blank", sum(is.na(zrows$estimate))))
    },
    y08 = {
      if (is.null(rd)) return(NULL)
      pr <- rd$pairs
      key <- term_key_prod("cov:x1", "cov:x2")
      em_ok(!is.null(pr) && "term_key" %in% names(pr) && any(pr$term_key %in% key) &&
              any(pr$term_label %in% paste0("x1", terms_times, "x2")),
            paste("pairs", if (is.null(pr)) 0 else nrow(pr), "term keys", paste(unique(pr$term_key), collapse = ",")))
    },
    y09 = {
      n <- em_ynote(fit, "vary_component_parallel")
      v <- sort(vapply(n, function(x) as.character(x$data$variable), ""))
      em_ok(identical(v, c("x1", "x2")), paste("variables", paste(v, collapse = ",")))
    },
    y10 = {
      if (is.null(rd)) return(NULL)
      em_ok(setequal(unlist(rd$variables), c("x1", "x2")), paste("variables", paste(unlist(rd$variables), collapse = ",")))
    },
    y11 = {
      if (is.null(rd)) return(NULL)
      em_ok(identical(rd$variable, "x1"), paste("variable", rd$variable))
    },
    y12 = {
      n <- em_ynote(fit, "negative_probabilities")
      # the rows with a negative fitted probability in some category
      neg <- if (is.null(fit)) NA else if (is.matrix(fit$fitted)) sum(rowSums(fit$fitted < 0) > 0) else sum(fit$fitted < 0)
      em_ok(length(n) == 1 && isTRUE(neg > 0) && identical(as.integer(n[[1]]$data$n), as.integer(neg)),
            paste("notes", length(n), "n", if (length(n)) n[[1]]$data$n, "negative fitted", neg))
    },
    y13 = {
      tab <- ztab()
      if (is.null(tab)) return(em_ok(FALSE, paste("no table; status", zs$status)))
      stat <- c(tab$chi2[tab$type %in% c("joint", "term")], tab$z[tab$type %in% c("intercept", "column")])
      em_ok(isTRUE(zs$guard$fires) && all(is.na(tab$p)) && all(is.finite(stat)) && !is.null(cell$tables$ziScore),
            paste("fires", zs$guard$fires, "n0", zs$guard$n0, "p blank", sum(is.na(tab$p)), "of", nrow(tab)))
    },
    y14 = {
      tab <- ztab()
      if (is.null(tab)) return(em_ok(FALSE, paste("no table; status", zs$status)))
      r <- tab[tab$key == "eq:inflate|cov:zconst", , drop = FALSE]
      rest <- tab[tab$type %in% c("intercept", "column") & tab$key != "eq:inflate|cov:zconst", , drop = FALSE]
      em_ok(nrow(r) == 1 && isTRUE(r$omitted) && is.na(r$z) && nrow(rest) > 0 && all(is.finite(rest$z)) &&
              is.finite(tab$chi2[tab$type == "joint"]),
            paste("zconst rows", nrow(r), "omitted", isTRUE(r$omitted[1]), "other z finite", all(is.finite(rest$z))))
    },
    y15 = {
      n <- em_ynote(fit, "ziscore_level_degenerate")
      em_ok(length(n) == 1 && identical(n[[1]]$data$level, "c") && identical(n[[1]]$data$kind, "all_zero"),
            paste("notes", length(n), if (length(n)) paste(n[[1]]$data$level, n[[1]]$data$kind)))
    },
    y16 = hidden("weights", "ziscore_weights"),
    y17 = hidden("se", "ziscore_se"),
    y18 = {
      n <- em_ynote(fit, "ziscore_nb1_unavailable")
      em_ok(length(n) == 1 && identical(zs$baseline, "nb2") && identical(zs$status, "ok") && !is.null(cell$tables$ziScore),
            paste("notes", length(n), "baseline", zs$baseline, "status", zs$status))
    },
    y19 = hidden("boundary", "ziscore_boundary"),
    y20 = {
      n <- em_ynote(fit, "ziscore_rows")
      if (is.null(cell$tables)) return(NULL)
      a <- cell$args
      a$ziScore <- FALSE
      alt <- em_call(col, a)
      same <- !is.null(alt$tables) && identical(alt$tables, cell$tables[setdiff(names(cell$tables), "ziScore")])
      N <- if (is.null(fit)) NA else fit$fit$n
      em_ok(length(n) == 1 && identical(as.integer(n[[1]]$data$n), as.integer(N - 5L)) && same,
            paste("notes", length(n), "n", if (length(n)) n[[1]]$data$n, "N", N, "other tables identical", same))
    },
    NULL)
}

# Every Y cell of one column: a data frame, one row per case and run
em_run_ycolumn <- function(col, cases = em_ext_cases(), progress = NULL, runs = 1:2) {
  rows <- list()
  for (run in runs) {
    for (case in cases) {
      if (!em_yapplies(case, col, run)) next
      cell <- em_ycell(col, case, run)
      chk <- em_check_y(case, col, cell, run)
      rows[[length(rows) + 1]] <- data.frame(
        column = col$id, case = case$id, run = run, se = cell$se, outcome = cell$outcome, code = cell$code,
        notes = paste(cell$note_codes, collapse = ";"),
        message = substr(gsub("[\r\n]+", " ", cell$message), 1, 300),
        warnings = substr(paste(cell$warnings, collapse = " / "), 1, 300),
        check = if (is.null(chk)) "" else if (isTRUE(chk$ok)) "pass" else "miss",
        check_rel = if (is.null(chk)) NA_real_ else chk$rel,
        check_where = if (is.null(chk)) "" else substr(chk$where, 1, 200),
        seconds = round(cell$seconds, 2), stringsAsFactors = FALSE)
      if (!is.null(progress)) progress(rows[[length(rows)]])
    }
  }
  do.call(rbind, rows)
}

# Run the Y rows of a column and compare every cell with
# tests/testthat/fixtures/edge_matrix_extensions_expected.csv: the outcome,
# the rejection code, the codes of the estimator's notes and the check. No
# cell may be ERROR or WARNING whatever the fixture says, and every check
# must pass.
em_ext_expected <- function() {
  e <- utils::read.csv(testthat::test_path("fixtures", "edge_matrix_extensions_expected.csv"), stringsAsFactors = FALSE,
                       na.strings = "")
  for (k in c("code", "notes", "check", "expected", "settled")) e[[k]][is.na(e[[k]])] <- ""
  e
}
em_ext_column_test <- function(id, runs = 1:2) {
  expected <- em_ext_expected()
  col <- em_columns()[[id]]
  got <- em_run_ycolumn(col, runs = runs)
  exp_col <- expected[expected$column == id & expected$run %in% runs, ]
  key <- function(x) paste(x$case, x$run)
  testthat::expect_setequal(key(got), key(exp_col))
  for (i in seq_len(nrow(got))) {
    g <- got[i, ]
    where <- sprintf("%s %s run %d (%s)", id, g$case, g$run, g$se)
    testthat::expect_false(g$outcome %in% c("ERROR", "WARNING", "EMPTY"), label = paste(where, "is an accepted outcome"))
    e <- exp_col[key(exp_col) == key(g), ]
    if (nrow(e) != 1) next
    testthat::expect_identical(g$outcome, e$outcome, label = paste(where, "outcome"))
    testthat::expect_identical(g$code, e$code, label = paste(where, "rejection code"))
    testthat::expect_identical(g$notes, e$notes, label = paste(where, "note codes"))
    testthat::expect_identical(g$check, "pass", label = paste(where, "check:", g$check_where))
    testthat::expect_identical(g$check, e$check, label = paste(where, "check"))
  }
  invisible(got)
}

# ---- 1.4.0's edge rows (IMPROVEMENTS_SPEC.md, Section 11.2; phase U3) -----
#
# The rows P01 to P08 (D-10), the group "outputs": the drop paths of the
# positions every estimator returns from 1.4.0 (Section 5.5), whose rows the
# Output columns of phase U4 write. They are kept apart from the other
# groups, so every existing fixture is unchanged: the test-edge-outputs-*.R
# files run them against tests/testthat/fixtures/edge_matrix_outputs_expected.csv.
# Each cell runs the analysis (em_tcall(): the fit it calls itself) and
# records, besides the R3 outcome, the rejection code and the codes of the
# estimator's notes, the number of positions and the MD5 of the spreadsheet
# row numbers they map to, rownames(data)[positions], one per line (the row
# numbers an Output writes). U3 recorded them before the analyses had
# Outputs; from U4 each RESULT cell is run again with its Output ticked, and
# the column's row numbers must have the same hash (em_p_out_hash()).
#
# Each case's builder states the rows the sample must leave out (`drop`,
# rows of the case's data), from its own construction; the check
# (em_check_p()) then encodes Section 5.5's behavior, never the module's
# output:
#   - the positions are integers, distinct, and exactly the rows not in
#     `drop` (as a set);
#   - their number plus the n of every note that drops rows is the number
#     of rows;
#   - P06b: the fit without inflation reported (inflation_boundary);
#   - P08: the positions in the order of the sample (each unit's rows
#     together, time increasing), and, for pooled, FE and RE, the per-row
#     values those of the same data in its original order, row by row (so
#     each value is placed in its own row); BE and FD return none.
# Every row runs once, at the analysis's default SEs (with weights, those
# em_se() gives), except P02, which runs at the default SEs (the cluster's
# missing values kept) and clustered (left out). The P rows:
#   P01  missing values in the outcome, a covariate, the factor and the
#        weight, with weights (all 18 columns);
#   P02  the cluster variable with missing values (the 13 columns with a
#        cluster option);
#   P03  a negative and a zero weight (Panel: a unit's), with weights (18);
#   P04  row names that skip (every seventh row filtered out, as jamovi's
#        row numbers under a filter), with a missing outcome (18);
#   P05  a factor level that predicts the outcome perfectly (binary,
#        fractional, ordered, multinomial and its probit, Poisson, NB2, ZIP,
#        ZINB);
#   P06a an inflation factor's level all at 0 (ZIP, ZINB);
#   P06b the inflation boundary (y_few, Y07's data), with missing values in
#        a variable of the inflation equation only (ZIP, ZINB);
#   P07  a level at a limit (Tobit: all at the lower limit; Truncated: all
#        at the truncation point) or open (Interval: no upper bound);
#   P08  the panel's rows in a shuffled order, with a missing time (the five
#        panel columns).

em_p_drop_codes <- c("rows_dropped", "negative_weights_dropped", "zero_weights_dropped", "level_predicts_perfectly",
                     "level_predicts_extreme", "level_predicts_outcome", "inflate_level_all_zero", "level_at_limit",
                     "level_open")
em_p_top <- "High income"
em_p_nonpanel <- c("ols", "binreg", "ordreg", "mnreg", "mnreg_probit", "fracreg", "poissonreg", "poissonreg_zi", "nbreg",
                   "nbreg_zi", "tobitreg", "truncatedreg", "intreg")

# The outcome variables of a cell (both bounds for Interval Regression)
em_p_dep <- function(col, roles) if (col$fun == "intreg") c(roles$lo, roles$hi) else roles$dep

em_p_na <- function(d, vars, r) {
  for (v in vars) d[[v]][r] <- NA
  d
}

em_outputs_cases <- function() {
  case <- function(id, label, build, expected, applies = NULL, runs = 1, weights = FALSE) {
    list(id = id, label = label, build = build, expected = expected, applies = applies, runs = runs,
         weights = weights, group = "outputs")
  }
  list(
    case("P01", "missing values in the outcome, a covariate, the factor and the weight", function(d, col, roles, run) {
      d <- em_p_na(d, em_p_dep(col, roles), 1:3)
      d <- em_p_na(d, roles$cov1, 4:6)
      d <- em_p_na(d, roles$fac, 7:9)
      d <- em_p_na(d, roles$weight, 10:12)
      list(data = d, roles = roles, drop = 1:12)
    }, "the 12 rows with a missing value left out", weights = TRUE),
    case("P02", "the cluster variable with missing values: kept at the default SEs, left out when clustered",
         function(d, col, roles, run) {
      d <- em_p_na(d, roles$cluster, 1:5)
      list(data = d, roles = roles, drop = if (run == 2) 1:5 else integer(0))
    }, "run 1: every row; run 2: the 5 rows with a missing cluster left out", applies = em_p_nonpanel, runs = 1:2),
    case("P03", "a negative and a zero weight", function(d, col, roles, run) {
      if (em_is_panel(col)) {
        un <- unique(d[[roles$unit]])
        d[[roles$weight]][d[[roles$unit]] == un[3]] <- -1
        d[[roles$weight]][d[[roles$unit]] == un[5]] <- 0
        drop <- which(d[[roles$unit]] %in% un[c(3, 5)])
      } else {
        d[[roles$weight]][1:3] <- -1
        d[[roles$weight]][4:6] <- 0
        drop <- 1:6
      }
      list(data = d, roles = roles, drop = drop)
    }, "the rows with a negative or zero weight left out", weights = TRUE),
    case("P04", "row names that skip (every seventh row filtered out), with a missing outcome",
         function(d, col, roles, run) {
      d <- d[-seq(7, nrow(d), by = 7), , drop = FALSE]
      d <- em_p_na(d, em_p_dep(col, roles), 1:3)
      list(data = d, roles = roles, drop = 1:3)
    }, "the 3 rows with a missing outcome left out; the positions name the data's own row names"),
    case("P05", "a factor level that predicts the outcome perfectly", function(d, col, roles, run) {
      lev <- d[[roles$fac]] == em_p_top
      y <- roles$dep
      if (col$fun == "binreg") d[[y]][lev] <- 1
      if (col$fun == "fracreg") d[[y]][lev] <- 0
      if (col$fun == "ordreg") d[[y]][lev] <- min(d[[y]])
      if (col$fun == "mnreg") d[[y]][lev] <- levels(d[[y]])[1]
      if (col$fun %in% c("poissonreg", "nbreg")) d[[y]][lev] <- 0
      list(data = d, roles = roles, drop = which(lev))
    }, "the level's rows left out (level_predicts_*)",
    applies = c("binreg", "fracreg", "ordreg", "mnreg", "mnreg_probit", "poissonreg", "nbreg", "poissonreg_zi", "nbreg_zi")),
    case("P06a", "a level of the inflation equation's factor all at 0 (the factor in that equation only)",
         function(d, col, roles, run) {
      lev <- d[[roles$fac]] == em_p_top
      d[[roles$dep]][lev] <- 0
      roles$factors_override <- character(0)
      list(data = d, roles = roles, opts = em_infl_opts(c(roles$cov1, roles$cov2), roles$fac), drop = which(lev))
    }, "the level's rows left out (inflate_level_all_zero)", applies = em_zi_ids),
    case("P06b", "the inflation boundary (y_few), with missing values in a variable of the inflation equation only",
         function(d, col, roles, run) {
      e <- zi_edge_data(read_zi_edge())
      stopifnot(identical(e$x1, d$x1), identical(e$months_observed, d$months_observed))
      d$y_few <- e$y_few
      roles$dep <- "y_few"
      d <- em_p_na(d, "w", 1:5)
      list(data = d, roles = roles, opts = em_infl_opts(c("x2", "w"), roles$fac), drop = 1:5)
    }, "the fit without inflation (inflation_boundary), its positions every row but the 5 missing", applies = em_zi_ids),
    case("P07", "a level at a limit (Tobit, Truncated) or open above (Interval)", function(d, col, roles, run) {
      lev <- d[[roles$fac]] == em_p_top
      if (col$fun == "tobitreg") d[[roles$dep]][lev] <- col$fixed$lower
      if (col$fun == "truncatedreg") d[[roles$dep]][lev] <- col$fixed$lower
      if (col$fun == "intreg") d[[roles$hi]][lev] <- NA
      list(data = d, roles = roles, drop = which(lev))
    }, "the level's rows left out (level_at_limit, level_open); Truncated: see the cell",
    applies = c("tobitreg", "truncatedreg", "intreg")),
    case("P08", "the panel's rows in a shuffled order, with a missing time", function(d, col, roles, run) {
      d[[roles$time]][40] <- NA
      ord <- order(em_seq01(nrow(d)))
      ds <- d[ord, , drop = FALSE]
      list(data = ds, roles = roles, drop = match(40L, ord), unshuffled = d)
    }, "the row with a missing time left out; the sample's order; the values placed in their own rows",
    applies = em_panel_ids)
  )
}

em_papplies <- function(case, col, run) (is.null(case$applies) || col$id %in% case$applies) && (run %in% case$runs)

# The MD5 of the row numbers the positions map to, one per line
em_p_hash <- function(d, p) unname(tools::md5sum(bytes = charToRaw(paste(rownames(d)[p], collapse = "\n"))))

# 1.4.0, U4 (Section 11.2's note): each P cell's analysis run again with its
# Output column ticked (an Output option is not an argument, so it is set
# through its private option state, as test-outputs.R does), and the MD5 of
# the row numbers the column writes, in rows_hash's form; "" when it writes
# none (Panel's between and first differences, whose positions are not
# written). em_outputs_column_test() compares it with the fixture's
# rows_hash, which U3 recorded from the positions, so the fixture is
# unchanged.
em_p_outputs <- c(ols = "predictOV", binreg = "probOV", fracreg = "predictOV", ordreg = "probsOV", mnreg = "probsOV",
                  poissonreg = "meanOV", nbreg = "meanOV", tobitreg = "xbOV", truncatedreg = "xbOV", intreg = "xbOV",
                  panelreg = "xbOV")
em_p_out_hash <- function(col, args) {
  ns <- asNamespace("raidermetrics")
  name <- em_p_outputs[[col$fun]]
  data <- args$data
  for (v in args$factors) if (v %in% names(data)) data[[v]] <- as.factor(data[[v]])
  o <- do.call(get(paste0(col$fun, "Options"), envir = ns)$new, args[names(args) != "data"])
  p <- o$.__enclos_env__$private
  p$.options[[name]]$value <- list(value = TRUE, synced = list())
  p$.env[[name]] <- TRUE
  a <- get(paste0(col$fun, "Class"), envir = ns)$new(options = o, data = data)
  a$run()
  rn <- a$results[[name]]$.__enclos_env__$private$.rowNums
  if (is.null(rn)) "" else unname(tools::md5sum(bytes = charToRaw(paste(rn, collapse = "\n"))))
}

# One P cell
em_pcell <- function(col, case, run) {
  d <- em_data(col$data)
  b <- case$build(d, col, col$roles, run)
  se <- em_se(col, run, case$weights)
  args <- em_args(col, b$data, b$roles, se, use_weights = case$weights, opts = b$opts %||% list())
  out <- em_tcall(col, args)
  out$se <- se
  out$built <- b
  out$args <- args
  p <- if (is.null(out$fit)) NULL else out$fit$positions
  out$n_pos <- if (is.null(p)) NA_integer_ else length(p)
  out$rows_hash <- if (is.null(p)) "" else em_p_hash(b$data, p)
  out$out_hash <- if (identical(out$outcome, "RESULT")) em_p_out_hash(col, args) else ""
  out
}

# ---- the P checks ----------------------------------------------------------

em_check_p <- function(case, col, cell, run) {
  fit <- cell$fit
  if (is.null(fit) || !(cell$outcome %in% c("RESULT", "EMPTY"))) return(NULL)
  b <- cell$built
  d <- b$data
  p <- fit$positions
  keep <- setdiff(seq_len(nrow(d)), b$drop)
  dropped <- sum(vapply(Filter(function(nt) nt$code %in% em_p_drop_codes, fit$notes), function(nt) as.numeric(nt$data$n), 0))
  ok_int <- is.integer(p) && !anyDuplicated(p)
  ok_set <- setequal(p, keep) && length(p) == length(keep)
  ok_sum <- length(p) + dropped == nrow(d)
  ok <- ok_int && ok_set && ok_sum
  where <- sprintf("positions %d, expected %d, dropped notes %g, rows %d", length(p), length(keep), dropped, nrow(d))
  if (case$id == "P06b") {
    ok <- ok && isTRUE(fit$fit$inflation_boundary)
    where <- paste(where, "boundary", isTRUE(fit$fit$inflation_boundary))
  }
  if (case$id == "P08") {
    u <- d[[b$roles$unit]][p]
    tt <- d[[b$roles$time]][p]
    sorted <- length(rle(u)$values) == length(unique(u)) && all(diff(tt)[u[-1] == u[-length(u)]] > 0)
    vals <- TRUE
    est <- col$fixed$estimator
    if (est %in% c("pooled", "fe", "re")) {
      a0 <- cell$args
      a0$data <- b$unshuffled
      base <- em_tcall(col, a0)$fit
      # the same data row (by its row name) in both runs
      m <- match(rownames(d)[p], rownames(b$unshuffled)[base$positions])
      vals <- !anyNA(m) && isTRUE(all.equal(fit$fitted, base$fitted[m], tolerance = 1e-10)) &&
        isTRUE(all.equal(fit$residuals, base$residuals[m], tolerance = 1e-10))
    } else {
      vals <- is.null(fit$fitted) && is.null(fit$residuals)
    }
    ok <- ok && sorted && vals
    where <- paste(where, "sorted", sorted, "values", vals)
  }
  em_ok(ok, where)
}

# Every P cell of one column: a data frame, one row per case and run
em_run_pcolumn <- function(col, cases = em_outputs_cases(), progress = NULL) {
  rows <- list()
  for (run in 1:2) {
    for (case in cases) {
      if (!em_papplies(case, col, run)) next
      cell <- em_pcell(col, case, run)
      chk <- em_check_p(case, col, cell, run)
      rows[[length(rows) + 1]] <- data.frame(
        column = col$id, case = case$id, run = run, se = cell$se, outcome = cell$outcome, code = cell$code,
        notes = paste(cell$note_codes, collapse = ";"), n = cell$n_pos, rows_hash = cell$rows_hash, out_hash = cell$out_hash,
        message = substr(gsub("[\r\n]+", " ", cell$message), 1, 300),
        warnings = substr(paste(cell$warnings, collapse = " / "), 1, 300),
        check = if (is.null(chk)) "" else if (isTRUE(chk$ok)) "pass" else "miss",
        check_where = if (is.null(chk)) "" else substr(chk$where, 1, 200),
        expected = case$expected, seconds = round(cell$seconds, 2), stringsAsFactors = FALSE)
      if (!is.null(progress)) progress(rows[[length(rows)]])
    }
  }
  do.call(rbind, rows)
}

# Run the P rows of a column and compare every cell with
# tests/testthat/fixtures/edge_matrix_outputs_expected.csv: the outcome, the
# rejection code, the codes of the estimator's notes, the number of
# positions, their row numbers' hash and the check. No cell may be ERROR,
# WARNING or EMPTY whatever the fixture says, and every check must pass.
em_outputs_expected <- function() {
  e <- utils::read.csv(testthat::test_path("fixtures", "edge_matrix_outputs_expected.csv"), stringsAsFactors = FALSE,
                       na.strings = "", colClasses = c(n = "integer"))
  for (k in c("code", "notes", "rows_hash", "check", "expected", "settled")) e[[k]][is.na(e[[k]])] <- ""
  e
}
em_outputs_column_test <- function(id) {
  expected <- em_outputs_expected()
  col <- em_columns()[[id]]
  got <- em_run_pcolumn(col)
  exp_col <- expected[expected$column == id, ]
  key <- function(x) paste(x$case, x$run)
  testthat::expect_setequal(key(got), key(exp_col))
  for (i in seq_len(nrow(got))) {
    g <- got[i, ]
    where <- sprintf("%s %s run %d (%s)", id, g$case, g$run, g$se)
    testthat::expect_false(g$outcome %in% c("ERROR", "WARNING", "EMPTY"), label = paste(where, "is an accepted outcome"))
    e <- exp_col[key(exp_col) == key(g), ]
    if (nrow(e) != 1) next
    testthat::expect_identical(g$outcome, e$outcome, label = paste(where, "outcome"))
    testthat::expect_identical(g$code, e$code, label = paste(where, "rejection code"))
    testthat::expect_identical(g$notes, e$notes, label = paste(where, "note codes"))
    testthat::expect_identical(g$n, e$n, label = paste(where, "number of positions"))
    testthat::expect_identical(g$rows_hash, e$rows_hash, label = paste(where, "row numbers' hash"))
    # U4: the Output column writes exactly the rows the positions name
    # (Panel's between and first differences write none)
    if (g$outcome == "RESULT") {
      none <- (col$fixed$estimator %||% "") %in% c("be", "fd")
      testthat::expect_identical(g$out_hash, if (none) "" else e$rows_hash, label = paste(where, "the Output's row numbers' hash"))
    }
    if (g$outcome == "RESULT") testthat::expect_identical(g$check, "pass", label = paste(where, "check:", g$check_where))
    testthat::expect_identical(g$check, e$check, label = paste(where, "check"))
  }
  invisible(got)
}
