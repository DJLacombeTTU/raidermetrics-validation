# diag_r_lib.R
#
# The R references' shared machinery for 1.2.0's plot grids and elasticities
# (DIAGNOSTICS_SPEC.md, Sections 5, 6 and 11.2; pipelines 92 and 93): every
# family, model and case of pipeline 85's Part A (85b_r_transform.R), fitted
# by the 1.0.0 and 1.1.0 validation libraries' own Newton fits, on script
# 74a's terms data with a model of every term kind of Section 11.1,
#   x1 x2 i.f1 i.f2 lninc ihsw c.x1#c.x2 i.f1#c.x2 i.f1#i.f2 c.lninc#c.x1
#   c.ihsw#c.ihsw
# (lninc = ln(income), ihsw = asinh(wealth) inside the design, terms_r_lib.R's
# tvars, so that a value set on income or wealth recomputes every column
# containing it and every derivative is per unit of the base variable).
# Validation-only; sourced from the repository root after r_validation_lib.R,
# count_r_lib.R, zi_r_lib.R, limreg_r_lib.R, panel_r_lib.R, terms_r_lib.R and
# mc_parallel.R. Written from the definitions in DIAGNOSTICS_SPEC.md; it
# shares no code with the package and none with Stata. Not a pipeline step,
# so not numbered.
#
# dg_each(cb, script)  fits every model and case and calls cb(ctx) after
#     each, ctx a list: m (terms_r_lib.R's model), th, V, spec, st (the
#     estimation sample's state), w, d (the estimation sample), eqs (the
#     scales), nolev (TRUE under first differences: no predicted levels,
#     V0-E), cnt (the count models' per-row means, inflation probabilities
#     and alpha, or NULL); the rows' family, model and case are set by
#     dg_key(). The multinomial jobs of mn_models run through mc_parallel.R's
#     mc_run() (dg_mn_run()), put back in their serial order (85b's
#     arrangement); 92b and 93b run the logit's, 92d_r_mnprobit.R the
#     probit's (the owner's decision of 2026-11-21). Returns
#     every row. The Tobit cases are 85's, nzlow_oim (a nonzero lower limit
#     with an upper one: max(ycens, 1) censored at 1 and 4) and nzlower_oim
#     (the same censored at 1 only).
# dg_each_bundled(cb)  the bundled-data cases (the owner's decision of
#     2026-11-21): each analysis's README example at the model-based SEs and
#     its default SE type; spec bundled; ctx$c1, ctx$c2 and ctx$covs the
#     first, the second and every covariate.
# Items (each list(term, col, fun(th) -> a vector over the scales, jac)):
#   dg_item_pr(m, st, term, col)      the average prediction in a state
#   tm_item_cov(), tm_item_dc()       terms_r_lib.R's, unchanged
#   dg_item_el(m, st, v, kind, term, col)  an elasticity of base covariate v:
#       the average of x s / P (eyex), x s (dyex) or s / P (eydx), s the
#       derivative through every column containing v (Section 6.1), x the
#       state's v on its own scale
# cb92, cb92b, cb93, cb93b  the callbacks of the grids and the elasticities
#     (the terms data and the bundled data), dg_cnt the count models' shares
# dg_block(name, ctx, items)  the estimates and their delta-method SEs
#     (terms_r_lib.R's tm_block: the analytic Jacobians where the model has
#     them, numDeriv's Richardson Jacobian otherwise), posted as b and se
# dg_lim_model(spec, keep, w, stats, a, b)  the Tobit family's model,
#     terms_r_lib.R's tm_lim_model() with analytic Jacobians (jac_avg,
#     jac_cov, jac_el; the owner's decision of 2026-11-22), which every Tobit,
#     truncated and interval case uses; the multinomial probit's are
#     terms_r_lib.R's, and every other model's SEs use numDeriv's
# The rows (dg_put, dg_collect) are terms_r_lib.R's long form, family model
# case spec block eq term col quantity value, accumulated by block.

dg_terms <- c("x1", "x2", "i.f1", "i.f2", "lninc", "ihsw", "c.x1#c.x2", "i.f1#c.x2", "i.f1#i.f2", "c.lninc#c.x1", "c.ihsw#c.ihsw")
dg_tvars <- list(lninc = list(base = "income", fn = "log"), ihsw = list(base = "wealth", fn = "ihs"))
dg_vars <- c("x1", "x2", "f1", "f2", "income", "wealth")

# ---------------------------------------------------------------- rows
dg_rows <- new.env()
dg_rows$keys <- list(family = "", model = "", case = "", spec = "dg")
dg_rows$out <- list()
dg_key <- function(family, model, case, spec = "dg") dg_rows$keys <- list(family = family, model = model, case = case, spec = spec)
dg_put <- function(block, eq, term, col, quantity, value) {
  k <- dg_rows$keys
  n <- max(length(eq), length(term), length(col), length(quantity), length(value))
  dg_rows$out[[length(dg_rows$out) + 1]] <- data.frame(family = rep(k$family, n), model = k$model, case = k$case, spec = k$spec,
    block = block, eq = eq, term = term, col = col, quantity = quantity, value = unname(value), stringsAsFactors = FALSE)
}
dg_collect <- function() { x <- do.call(rbind, dg_rows$out); dg_rows$out <- list(); x }
dg_g <- function(k) sprintf("g%02d", k)

# ---------------------------------------------------------------- items
dg_item_pr <- function(m, st, term, col = "") {
  Xs <- m$designs(st)
  w <- if (st$n == 1) 1 else m$w
  list(term = term, col = col, fun = function(th) tm_avg(m, th, st, Xs),
       jac = if (!is.null(m$jac_avg)) function(th) m$jac_avg(th, Xs, w))
}
dg_item_el <- function(m, st, v, kind, term, col = "") {
  Xs <- m$designs(st); Ds <- m$ders(st, v)
  w <- if (st$n == 1) 1 else m$w
  x <- st$cov[[v]]
  list(term = term, col = col, fun = function(th) {
    P <- m$P(th, Xs); dP <- m$dP(th, Xs); di <- m$idx(th, Xs, Ds)
    s <- 0
    for (k in seq_along(dP)) if (!is.null(di[[k]])) s <- s + dP[[k]] * di[[k]]
    val <- switch(kind, eyex = x * s / P, dyex = x * s, eydx = s / P)
    colSums(w * matrix(val, nrow = nrow(P))) / sum(w)
  },
  # the Tobit family (the model with jac_el, dg_lim_model()): its own
  # analytic Jacobian. Otherwise the multinomial probit (the model with
  # jac_avg): the analytic Jacobian
  # from terms_r_lib.R's tm_mnp_d2(), as its margins' (the owner's decision
  # of 2026-11-15: numDeriv's Jacobians of the probit take hours); for
  # outcome j and the column c of equation l, grad P_j = dP_j/d eta_l X_c
  # and grad s_j = (sum_k d2P_j/d eta_k d eta_l d_k) X_c + dP_j/d eta_l D_c,
  # then the quotient rule
  jac = if (!is.null(m$jac_el)) function(th) m$jac_el(th, Xs, Ds, w, x, kind) else if (!is.null(m$jac_avg)) function(th) {
    X <- Xs$X; D <- Ds$X; k <- ncol(X); J <- length(th) / k + 1
    B <- tm_mn_B(th, k, J); P <- tm_mnp_all(B, X, need_d = FALSE)$P; dd <- tm_mnp_d2(B, X)
    dk <- lapply(2:J, function(kk) drop(D %*% B[, kk]))
    s <- 0
    for (kk in seq_len(J - 1)) s <- s + dd$dP[[kk]] * dk[[kk]]
    W <- sum(w)
    do.call(cbind, lapply(seq_len(J - 1), function(ll) t(vapply(1:J, function(j) {
      a <- numeric(nrow(X))
      for (kk in seq_len(J - 1)) a <- a + dd$d2P[[kk]][[ll]][, j] * dk[[kk]]
      gs <- a * X + dd$dP[[ll]][, j] * D
      gm <- dd$dP[[ll]][, j] * X
      pj <- P[, j]; sj <- s[, j]
      g <- switch(kind, eyex = x * (gs / pj - (sj / pj^2) * gm), dyex = x * gs, eydx = gs / pj - (sj / pj^2) * gm)
      colSums(w * g) / W
    }, numeric(k)))))
  })
}
# a block: b and se of each item and scale (eq), the scales within items
dg_block <- function(name, ctx, items) {
  B <- tm_block(ctx$m, ctx$th, ctx$V, items)
  S <- B$S; se <- sqrt(pmax(diag(B$V), 0))
  terms <- vapply(items, `[[`, "", "term"); cols <- vapply(items, `[[`, "", "col")
  for (s in seq_len(S)) {
    ix <- (seq_along(items) - 1) * S + s
    dg_put(name, ctx$eqs[s], terms, cols, "b", B$est[ix])
    dg_put(name, ctx$eqs[s], terms, cols, "se", se[ix])
  }
}
# the grid of a covariate over the estimation sample (Section 5.1)
dg_grid <- function(x) { lo <- min(x); hi <- max(x); lo + (0:49) * (hi - lo) / 49 }

# ---------------------------------------------------------------- fits
dg_se <- function(cs) if (grepl("cluster", cs)) "cluster" else if (grepl("robust", cs)) "robust" else "oim"
dg_rd <- function(f) as.data.frame(haven::zap_labels(haven::read_dta(file.path("validation/data", paste0("sim_terms_", f, ".dta")))))
dg_prep <- function(d, yv, case, extra = character(0)) {
  wtd <- grepl("pw", case)
  d <- d[complete.cases(d[, unique(c(yv, dg_vars, "cluster_id", extra, if (wtd) "w"))]), , drop = FALSE]
  list(d = d, w = if (wtd) d$w else rep(1, nrow(d)))
}
dg_design <- function(d, cons = TRUE) {
  spec <- tm_spec(dg_terms, d, tvars = dg_tvars, cons = cons)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, if (cons) Xall else cbind(Xall, `_cons` = 1))
  keep <- if (cons) idn$keep else setdiff(idn$keep, "_cons")
  list(spec = spec, st = st, X = Xall[, keep, drop = FALSE], keep = keep)
}
dg_ctx <- function(m, th, V, spec, st, w, d, eqs, nolev = FALSE, cnt = NULL, c1 = "x1", c2 = "x2", covs = c("x1", "x2"))
  list(m = m, th = th, V = V, spec = spec, st = st, w = w, d = d, eqs = eqs, nolev = nolev, cnt = cnt, c1 = c1, c2 = c2, covs = covs)

# The Tobit family's model with analytic Jacobians (V1, the owner's decision
# of 2026-11-22: numDeriv's Richardson Jacobian of the elasticities on the xb
# scale was up to 1% off where a prediction nears 0, 93c's 16 failures at
# the weighted Tobit cases). terms_r_lib.R's tm_lim_model(), unchanged, with
# jac_avg (the average prediction), jac_cov (a covariate's average effect)
# and jac_el (an elasticity, dg_item_el()), from limreg_r_lib.R's lim_stat()
# derivatives in mu = x'b and ln sigma (m_mu, m_s, m_mumu, m_mus); th =
# (b, ln sigma). Per row, with d = D_v b: grad P = (m_mu x, m_s) and
# grad s = (m_mumu d x + m_mu D_v, m_mus d), then the quotient rule.
dg_lim_model <- function(spec, keep, w, stats, a, b) {
  m <- tm_lim_model(spec, keep, w, stats, a, b)
  k <- length(keep)
  qs <- function(th, X) {
    mu <- drop(X %*% th[seq_len(k)]); sig <- exp(th[[k + 1]])
    lapply(stats, function(s) lim_stat(s, mu, sig, a, b))
  }
  m$jac_avg <- function(th, Xs, wv) {
    X <- Xs$X; W <- sum(wv)
    do.call(rbind, lapply(qs(th, X), function(q) c(colSums(wv * q$m_mu * X), sum(wv * q$m_s)) / W))
  }
  m$jac_cov <- function(th, Xs, Ds, wv) {
    X <- Xs$X; D <- Ds$X; W <- sum(wv); dv <- drop(D %*% th[seq_len(k)])
    do.call(rbind, lapply(qs(th, X), function(q)
      c(colSums(wv * (q$m_mumu * dv * X + q$m_mu * D)), sum(wv * q$m_mus * dv)) / W))
  }
  m$jac_el <- function(th, Xs, Ds, wv, x, kind) {
    X <- Xs$X; D <- Ds$X; W <- sum(wv); dv <- drop(D %*% th[seq_len(k)])
    do.call(rbind, lapply(qs(th, X), function(q) {
      P <- q$m; s <- q$m_mu * dv
      gsb <- q$m_mumu * dv * X + q$m_mu * D; gss <- q$m_mus * dv
      qb <- gsb / P - (s / P^2) * (q$m_mu * X); qq <- gss / P - (s / P^2) * q$m_s
      gb <- switch(kind, eyex = x * qb, dyex = x * gsb, eydx = qb)
      gl <- switch(kind, eyex = x * qq, dyex = x * gss, eydx = qq)
      c(colSums(wv * gb), sum(wv * gl)) / W
    }))
  }
  m
}

# the multinomial jobs (mc_run's replications)
dg_mn_jobs <- expand.grid(cs = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"), model = c("mlogit", "mprobit"),
                          stringsAsFactors = FALSE)[, c("model", "cs")]
dg_mn_job <- function(r, cb, jobs = dg_mn_jobs) {
  dg_rows$out <- list()
  model <- jobs$model[r]; cs <- jobs$cs[r]
  link <- if (model == "mlogit") "logit" else "probit"
  p <- dg_prep(dg_rd("multinomial"), "ymn", cs); d <- p$d; w <- p$w; D <- dg_design(d)
  f <- tm_mn_fit(D$X, d$ymn, w, link)
  V <- tm_ml_vcov(f$Hi, f$S, dg_se(cs), d$cluster_id)
  dg_key("multinomial", model, cs)
  cb(dg_ctx(tm_mn_model(D$spec, D$keep, w, link, 3), f$th, V, D$spec, D$st, w, d, paste0("out", 1:3)))
  list(rows = dg_collect())
}

# the multinomial jobs of the models named, through mc_parallel.R's mc_run():
# each job fits its model and case and calls cb; the rows come back in the
# jobs' serial order, whatever the number of workers
dg_mn_run <- function(cb, script, models) {
  jobs <- dg_mn_jobs[dg_mn_jobs$model %in% models, , drop = FALSE]
  setup <- function() {
    source("validation/r_validation_lib.R")
    source("validation/count_r_lib.R")
    source("validation/zi_r_lib.R")
    source("validation/limreg_r_lib.R")
    source("validation/panel_r_lib.R")
    source("validation/terms_r_lib.R")
    source("validation/diag_r_lib.R")
    validation_lib_use(paste(script, "worker"), c("haven", "numDeriv"))
  }
  res <- mc_run(seq_len(nrow(jobs)), function(r) dg_mn_job(r, cb, jobs), seed = function(r) 92000 + r, setup = setup,
                export = c("cb", "script", "jobs"), script = paste0(script, ", multinomial"))
  res$rows
}

# panel fits, 85b's panel_fit (rows: the rows the margins average over)
dg_panel_fit <- function(est, cs, y, X, d) {
  se <- sub("^[^_]*_", "", cs); vt <- if (se == "model") "model" else "cluster"
  wv <- if (se == "pw") d$w else NULL; id <- d$id
  allw <- function() if (is.null(wv)) rep(1, nrow(d)) else wv
  if (est == "pool") { f <- pr_pool(y, X, id, wv); return(list(b = f$b, V = f$V[[vt]], rows = seq_len(nrow(d)), w = allw())) }
  if (est == "fe") {
    f <- pr_fe(y, X[, colnames(X) != "_cons", drop = FALSE], id, wv)
    return(list(b = f$b, V = f$V[[vt]], rows = seq_len(nrow(d)), w = allw()))
  }
  if (est == "fd") {
    lc <- setdiff(colnames(X), "_cons")
    fdd <- pr_fd_data(y, X, id, d$t, 1, lc); wfd <- if (is.null(wv)) NULL else wv[fdd$keep]
    f <- pr_pool(fdd$y, fdd$X, fdd$id, wfd)
    b <- f$b; names(b) <- sub("^D\\.", "", names(b)); V <- f$V[[vt]]; dimnames(V) <- list(names(b), names(b))
    kp <- which(fdd$keep)
    prev <- match(paste(id[kp], d$t[kp] - 1), paste(id, d$t))
    ent <- sort(unique(c(kp, prev[!is.na(prev)])))
    return(list(b = b, V = V, rows = ent, w = if (is.null(wv)) rep(1, length(ent)) else wv[ent]))
  }
  if (est == "be") { f <- pr_be(y, X, id); return(list(b = f$b, V = f$V$model, rows = seq_len(nrow(d)), w = rep(1, nrow(d)))) }
  f <- pr_re(y, X, id)
  list(b = f$b, V = f$V[[vt]], rows = seq_len(nrow(d)), w = rep(1, nrow(d)))
}

dg_each <- function(cb, script, mn_models = c("mlogit", "mprobit")) {
  # linear (75)
  d0 <- dg_rd("ols")
  for (cs in c("classical", "hc1", "hc3", "cluster", "pw_hc1", "pw_cluster")) {
    p <- dg_prep(d0, "y", cs); d <- p$d; w <- p$w; D <- dg_design(d)
    f <- tm_ols_fit(D$X, d$y, w, cs, d$cluster_id)
    dg_key("linear", "ols", cs)
    cb(dg_ctx(tm_lin_model(D$spec, D$keep, w), f$b, f$V, D$spec, D$st, w, d, ""))
  }
  cat("linear done\n")
  # binary and fractional (76, 79)
  for (fam in c("binary", "fractional")) {
    d0 <- dg_rd(fam); yv <- if (fam == "binary") "ybin" else "yfrac"
    for (link in c("logit", "probit")) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      p <- dg_prep(d0, yv, cs); d <- p$d; w <- p$w; D <- dg_design(d)
      f <- tm_bern_fit(D$X, d[[yv]], w, link)
      V <- tm_ml_vcov(f$Hi, f$S, dg_se(cs), d$cluster_id)
      dg_key(fam, link, cs)
      cb(dg_ctx(tm_bern_model(D$spec, D$keep, w, link), f$th, V, D$spec, D$st, w, d, ""))
    }
  }
  cat("binary, fractional done\n")
  # ordered (77): proportional odds and the generalized model (x1 varying)
  d0 <- dg_rd("ordinal")
  for (model in c("ologit", "oprobit", "genlogit", "genprobit")) for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
    link <- if (grepl("logit", model)) "logit" else "probit"; po <- !startsWith(model, "gen")
    p <- dg_prep(d0, "yord", cs); d <- p$d; w <- p$w; D <- dg_design(d, cons = FALSE)
    f <- tm_ord_fit(D$X, d$yord, w, link, po = po, vary = if (po) character(0) else "x1")
    V <- tm_ml_vcov(f$Hi, f$S, dg_se(cs), d$cluster_id)
    dg_key("ordinal", model, cs)
    cb(dg_ctx(tm_ord_model(D$spec, D$keep, w, link, f$mp), f$th, V, D$spec, D$st, w, d, paste0("out", 1:4)))
  }
  cat("ordered done\n")
  # multinomial (78): the jobs of the models named (the multinomial probit's
  # run by 92d_r_mnprobit.R) through mc_run, in their serial order
  kept <- dg_rows$out
  dg_rows$out <- c(kept, list(dg_mn_run(cb, script, mn_models)))
  cat("multinomial done\n")
  # count (80) and zero inflation (81)
  for (model in c("poisson", "nb2", "zip", "zinb")) {
    zi <- model %in% c("zip", "zinb"); fam <- if (zi) "zi" else "count"
    d0 <- dg_rd(fam); yv <- if (zi) "yzi" else "ycnt"
    for (cs in c("oim", "robust", "cluster", "pw_robust", "pw_cluster")) {
      p <- dg_prep(d0, yv, cs, "months"); d <- p$d; w <- p$w; off <- log(d$months)
      dg_key(fam, model, cs)
      if (!zi) {
        D <- dg_design(d)
        f <- tm_cnt_fit(D$X, d[[yv]], off, w, model)
        V <- cnt_vcov(f, dg_se(cs), d$cluster_id)
        names(f$th) <- c(D$keep, if (model == "nb2") "lnalpha"); dimnames(V) <- list(names(f$th), names(f$th))
        mu <- exp(drop(D$X %*% f$th[D$keep]) + off)
        cnt <- list(kind = model, mu = mu, pi = 0, alpha = if (model == "nb2") exp(f$th[["lnalpha"]]))
        cb(dg_ctx(tm_cnt_model(D$spec, D$keep, w, off), f$th, V, D$spec, D$st, w, d, "", cnt = cnt))
      } else {
        spec <- tm_spec(dg_terms, d, tvars = dg_tvars); specZ <- tm_spec(c("x2", "i.f1"), d)
        st <- tm_state_multi(list(spec, specZ), d)
        Xall <- tm_X(spec, st); keep <- tm_ident(spec, Xall)$keep
        Zall <- tm_X(specZ, st); keepZ <- tm_ident(specZ, Zall)$keep
        X <- Xall[, keep, drop = FALSE]; Z <- Zall[, keepZ, drop = FALSE]
        f <- tm_zi_fit(X, Z, d$yzi, off, w, model)
        V <- zi_vcov(f, dg_se(cs), d$cluster_id)
        th <- f$theta
        kx <- length(keep); kz <- length(keepZ)
        mu <- exp(drop(X %*% th[seq_len(kx)]) + off); pz <- plogis(drop(Z %*% th[kx + seq_len(kz)]))
        cnt <- list(kind = if (model == "zip") "poisson" else "nb2", mu = mu, pi = pz, alpha = if (model == "zinb") exp(th[[kx + kz + 1]]))
        m <- tm_zi_model(spec, keep, specZ, keepZ, w, off, eff_bases = union(spec$bases, specZ$bases))
        cb(dg_ctx(m, th, V, spec, st, w, d, "", cnt = cnt))
      }
    }
  }
  cat("count done\n")
  # Tobit, truncated (82) and interval (83)
  for (model in c("tobit", "truncated", "intreg")) {
    d0 <- dg_rd(if (model == "intreg") "interval" else "tobit")
    cases <- switch(model, tobit = c("two_oim", "two_robust", "two_cluster", "two_pw_robust", "two_pw_cluster", "lower_oim", "upper_oim", "nzlow_oim", "nzlower_oim"),
                    truncated = c("lower_oim", "lower_robust", "lower_cluster", "lower_pw_robust", "lower_pw_cluster"),
                    intreg = c("oim", "robust", "cluster", "pw_robust", "pw_cluster"))
    for (cs in cases) {
      yv <- switch(model, tobit = "ycens", truncated = "ytr", intreg = "x1")
      p <- dg_prep(d0, yv, cs); d <- p$d; w <- p$w
      lim <- sub("_.*$", "", cs)
      if (model == "tobit") {
        # nzlow: a nonzero lower limit with an upper one, max(ycens, 1)
        # censored at 1 and 4; nzlower: the same censored at 1 only
        nz <- lim %in% c("nzlow", "nzlower")
        lov <- if (nz) 1 else 0
        a <- if (lim == "upper") -Inf else lov; b <- if (lim %in% c("lower", "nzlower")) Inf else 4
        yt <- if (nz) pmax(d$ycens, 1) else d$ycens
        rows <- lim_rows(yt, "tobit", lower = if (is.finite(a)) a, upper = if (is.finite(b)) b, w = w); stats <- c("xb", "pr", "e", "ystar")
      } else if (model == "truncated") {
        a <- 0; b <- Inf; rows <- lim_rows(d$ytr, "truncated", lower = 0, w = w); stats <- c("xb", "pr", "e")
      } else {
        a <- 0; b <- 4; rows <- lim_rows(NULL, "interval", w = w, lo = d$ylo, hi = d$yhi); stats <- c("xb", "pr", "e", "ystar")
      }
      D <- dg_design(d)
      f <- tm_lim_fit(D$X, rows)
      V <- lim_vcov(f, dg_se(cs), d$cluster_id)
      dg_key(if (model == "intreg") "interval" else "limreg", model, cs)
      cb(dg_ctx(dg_lim_model(D$spec, D$keep, w, stats, a, b), f$th, V, D$spec, D$st, w, d, stats))
    }
  }
  cat("Tobit family done\n")
  # panel (84)
  d0 <- dg_rd("panel"); d0 <- d0[order(d0$id, d0$t), ]
  D <- dg_design(d0)
  for (cs in c("pool_model", "pool_cluster", "pool_pw", "fe_model", "fe_cluster", "fe_pw", "fd_model", "fd_cluster", "fd_pw",
               "be_model", "re_model", "re_cluster")) {
    est <- sub("_.*$", "", cs)
    f <- dg_panel_fit(est, cs, d0$y, D$X, d0)
    dg_key("panel", est, cs)
    ds <- d0[f$rows, ]; sts <- tm_state(D$spec, ds)
    cb(dg_ctx(tm_lin_model(D$spec, names(f$b), f$w), f$b, f$V, D$spec, sts, f$w, ds, "", nolev = est == "fd"))
  }
  cat("panel done\n")
  dg_collect()
}

# ------------------------------------------------- the bundled-data cases
# Each analysis's README example (the owner's decision of 2026-11-21,
# Section 11.2), main effects only, its default model and link, at the
# model-based SEs and at the default SE type when that differs; spec
# bundled. ctx$c1 and ctx$c2 are the first and second covariates, ctx$covs
# every covariate. The data: validation/data/sim_<analysis>.dta.
dg_rdb <- function(f) as.data.frame(haven::zap_labels(haven::read_dta(file.path("validation/data", paste0("sim_", f, ".dta")))))
dg_designb <- function(d, terms, cons = TRUE) {
  spec <- tm_spec(terms, d, cons = cons)
  st <- tm_state(spec, d)
  Xall <- tm_X(spec, st)
  idn <- tm_ident(spec, if (cons) Xall else cbind(Xall, `_cons` = 1))
  keep <- if (cons) idn$keep else setdiff(idn$keep, "_cons")
  list(spec = spec, st = st, X = Xall[, keep, drop = FALSE], keep = keep)
}
dg_each_bundled <- function(cb) {
  bt <- c("x1", "x2", "i.f1")
  cc <- function(d, v) d[complete.cases(d[, v]), , drop = FALSE]
  # linear: classical and Robust (HC1)
  d <- cc(dg_rdb("ols"), c("y", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  for (cs in c("classical", "hc1")) {
    f <- tm_ols_fit(D$X, d$y, w, cs, d$cluster_id)
    dg_key("linear", "ols", cs, "bundled")
    cb(dg_ctx(tm_lin_model(D$spec, D$keep, w), f$b, f$V, D$spec, D$st, w, d, ""))
  }
  # binary logit, model-based
  d <- cc(dg_rdb("binary"), c("ybin", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  f <- tm_bern_fit(D$X, d$ybin, w, "logit")
  dg_key("binary", "logit", "oim", "bundled")
  cb(dg_ctx(tm_bern_model(D$spec, D$keep, w, "logit"), f$th, tm_ml_vcov(f$Hi, f$S, "oim"), D$spec, D$st, w, d, ""))
  # fractional logit, model-based and robust
  d <- cc(dg_rdb("fractional"), c("stock_share", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  f <- tm_bern_fit(D$X, d$stock_share, w, "logit")
  for (cs in c("oim", "robust")) {
    dg_key("fractional", "logit", cs, "bundled")
    cb(dg_ctx(tm_bern_model(D$spec, D$keep, w, "logit"), f$th, tm_ml_vcov(f$Hi, f$S, cs), D$spec, D$st, w, d, ""))
  }
  # ordered logit, five categories, model-based
  d <- cc(dg_rdb("ordinal"), c("y_ord", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt, cons = FALSE)
  f <- tm_ord_fit(D$X, d$y_ord, w, "logit")
  dg_key("ordinal", "ologit", "oim", "bundled")
  cb(dg_ctx(tm_ord_model(D$spec, D$keep, w, "logit", f$mp), f$th, tm_ml_vcov(f$Hi, f$S, "oim"), D$spec, D$st, w, d, paste0("out", 1:5)))
  # multinomial logit, mode_code (base 1), model-based
  d <- cc(dg_rdb("multinomial"), c("mode_code", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  f <- tm_mn_fit(D$X, d$mode_code, w, "logit")
  dg_key("multinomial", "mlogit", "oim", "bundled")
  cb(dg_ctx(tm_mn_model(D$spec, D$keep, w, "logit", 4), f$th, tm_ml_vcov(f$Hi, f$S, "oim"), D$spec, D$st, w, d, paste0("out", 1:4)))
  # count: Poisson and ZIP model-based and robust; NB2 and ZINB model-based
  d0 <- dg_rdb("count")
  for (model in c("poisson", "nb2", "zip", "zinb")) {
    zi <- model %in% c("zip", "zinb"); fam <- if (zi) "zi" else "count"
    yv <- if (zi) "late_payments_zi" else "late_payments"
    d <- cc(d0, c(yv, "x1", "x2", "f1", "months_observed")); w <- rep(1, nrow(d)); off <- log(d$months_observed)
    cases <- if (model %in% c("poisson", "zip")) c("oim", "robust") else "oim"
    if (!zi) {
      D <- dg_designb(d, bt)
      f <- tm_cnt_fit(D$X, d[[yv]], off, w, model)
      names(f$th) <- c(D$keep, if (model == "nb2") "lnalpha")
      mu <- exp(drop(D$X %*% f$th[D$keep]) + off)
      cnt <- list(kind = model, mu = mu, pi = 0, alpha = if (model == "nb2") exp(f$th[["lnalpha"]]))
      for (cs in cases) {
        V <- cnt_vcov(f, cs, d$cluster_id); dimnames(V) <- list(names(f$th), names(f$th))
        dg_key(fam, model, cs, "bundled")
        cb(dg_ctx(tm_cnt_model(D$spec, D$keep, w, off), f$th, V, D$spec, D$st, w, d, "", cnt = cnt))
      }
    } else {
      spec <- tm_spec(bt, d); specZ <- tm_spec(c("x2", "i.f1"), d)
      st <- tm_state_multi(list(spec, specZ), d)
      Xall <- tm_X(spec, st); keep <- tm_ident(spec, Xall)$keep
      Zall <- tm_X(specZ, st); keepZ <- tm_ident(specZ, Zall)$keep
      X <- Xall[, keep, drop = FALSE]; Z <- Zall[, keepZ, drop = FALSE]
      f <- tm_zi_fit(X, Z, d[[yv]], off, w, model)
      th <- f$theta; kx <- length(keep); kz <- length(keepZ)
      mu <- exp(drop(X %*% th[seq_len(kx)]) + off); pz <- plogis(drop(Z %*% th[kx + seq_len(kz)]))
      cnt <- list(kind = if (model == "zip") "poisson" else "nb2", mu = mu, pi = pz, alpha = if (model == "zinb") exp(th[[kx + kz + 1]]))
      m <- tm_zi_model(spec, keep, specZ, keepZ, w, off, eff_bases = union(spec$bases, specZ$bases))
      for (cs in cases) {
        dg_key(fam, model, cs, "bundled")
        cb(dg_ctx(m, th, zi_vcov(f, cs, d$cluster_id), spec, st, w, d, "", cnt = cnt))
      }
    }
  }
  # the Tobit family, model-based
  st4 <- c("xb", "pr", "e", "ystar")
  d <- cc(dg_rdb("tobit"), c("contrib_pct", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  f <- tm_lim_fit(D$X, lim_rows(d$contrib_pct, "tobit", lower = 0, upper = 15, w = w))
  dg_key("limreg", "tobit", "oim", "bundled")
  cb(dg_ctx(dg_lim_model(D$spec, D$keep, w, st4, 0, 15), f$th, lim_vcov(f, "oim"), D$spec, D$st, w, d, st4))
  d <- cc(dg_rdb("truncated"), c("assets_k", "x1", "x2", "f1")); w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  f <- tm_lim_fit(D$X, lim_rows(d$assets_k, "truncated", lower = 250, w = w))
  dg_key("limreg", "truncated", "oim", "bundled")
  cb(dg_ctx(dg_lim_model(D$spec, D$keep, w, st4[1:3], 250, Inf), f$th, lim_vcov(f, "oim"), D$spec, D$st, w, d, st4[1:3]))
  d <- dg_rdb("tobit"); d <- d[!(is.na(d$contrib_lo) & is.na(d$contrib_hi)), ]; d <- cc(d, c("x1", "x2", "f1"))
  w <- rep(1, nrow(d)); D <- dg_designb(d, bt)
  f <- tm_lim_fit(D$X, lim_rows(NULL, "interval", w = w, lo = d$contrib_lo, hi = d$contrib_hi))
  dg_key("interval", "intreg", "oim", "bundled")
  cb(dg_ctx(dg_lim_model(D$spec, D$keep, w, st4, 0, 15), f$th, lim_vcov(f, "oim"), D$spec, D$st, w, d, st4))
  # panel: fixed effects, model-based and clustered by unit
  d <- dg_rdb("panel"); d <- d[order(d$household, d$year), ]
  D <- dg_designb(d, c("income_k", "debt_ratio", "educ_yrs", "i.employment", "i.region"))
  f <- pr_fe(d$savings_pct, D$X[, colnames(D$X) != "_cons", drop = FALSE], d$household)
  w <- rep(1, nrow(d))
  for (cs in c("fe_model", "fe_cluster")) {
    dg_key("panel", "fe", cs, "bundled")
    cb(dg_ctx(tm_lin_model(D$spec, names(f$b), w), f$b, f$V[[if (cs == "fe_model") "model" else "cluster"]], D$spec, D$st, w, d, "",
              c1 = "income_k", c2 = "debt_ratio", covs = c("income_k", "debt_ratio", "educ_yrs")))
  }
  dg_collect()
}

# ---------------------------------------------------------- callbacks
# 92b's and 92d's (the plot grids) and 93b's and 93d's (the elasticities)
# the count models' predicted shares: P(y = k) and P(y >= k), averaged
dg_cnt <- function(ctx) {
  if (is.null(ctx$cnt)) return(invisible())
  cn <- ctx$cnt; w <- ctx$w
  for (k in 0:20) {
    if (cn$kind == "poisson") {
      pk <- dpois(k, cn$mu); gek <- if (k == 0) rep(1, length(cn$mu)) else ppois(k - 1, cn$mu, lower.tail = FALSE)
    } else {
      sz <- 1 / cn$alpha
      pk <- dnbinom(k, size = sz, mu = cn$mu); gek <- if (k == 0) rep(1, length(cn$mu)) else pnbinom(k - 1, size = sz, mu = cn$mu, lower.tail = FALSE)
    }
    pk <- cn$pi * (k == 0) + (1 - cn$pi) * pk
    gek <- if (k == 0) rep(1, length(cn$mu)) else (1 - cn$pi) * gek
    dg_put("cnt", "", as.character(k), "pr", "b", sum(w * pk) / sum(w))
    dg_put("cnt", "", as.character(k), "ge", "b", sum(w * gek) / sum(w))
  }
}
# the bundled-data cases (Section 11.2): the margins plot on the first
# covariate, averaged and at the means (mp, mpm), the effect plot of the
# first covariate across the second (ep), the grids, the count models' shares
cb92b <- function(ctx) {
  m <- ctx$m; st <- ctx$st; w <- ctx$w; d <- ctx$d
  G <- list(dg_grid(d[[ctx$c1]]), dg_grid(d[[ctx$c2]])); names(G) <- c(ctx$c1, ctx$c2)
  for (v in names(G)) dg_put("grid", "", dg_g(1:50), v, "x", G[[v]])
  dg_block("mp", ctx, lapply(1:50, function(k) dg_item_pr(m, tm_set(st, ctx$c1, G[[1]][k]), dg_g(k))))
  sm <- tm_means(ctx$spec, st, w)
  dg_block("mpm", ctx, lapply(1:50, function(k) dg_item_pr(m, tm_set(sm, ctx$c1, G[[1]][k]), dg_g(k))))
  dg_block("ep", ctx, lapply(1:50, function(k) tm_item_cov(m, tm_set(st, ctx$c2, G[[2]][k]), ctx$c1, dg_g(k))))
  dg_cnt(ctx)
}
cb92 <- function(ctx) {
  m <- ctx$m; st <- ctx$st; w <- ctx$w; d <- ctx$d
  G <- list(x1 = dg_grid(d$x1), x2 = dg_grid(d$x2), income = dg_grid(d$income))
  for (v in names(G)) dg_put("grid", "", dg_g(1:50), v, "x", G[[v]])
  dv <- tm_moderator(d$x2, w)
  dg_put("mod_x2", "", "x2", paste0("at", 1:3), "value", dv)
  lv <- ctx$spec$facs$f1
  gk <- function(f) unlist(lapply(1:50, f), recursive = FALSE)
  if (!ctx$nolev) {
    dg_block("mp_x1", ctx, lapply(1:50, function(k) dg_item_pr(m, tm_set(st, "x1", G$x1[k]), dg_g(k))))
    sm <- tm_means(ctx$spec, st, w)
    dg_block("mpm_x1", ctx, lapply(1:50, function(k) dg_item_pr(m, tm_set(sm, "x1", G$x1[k]), dg_g(k))))
    dg_block("mpf_x1", ctx, gk(function(k) lapply(lv, function(l)
      dg_item_pr(m, tm_set(tm_set(st, "x1", G$x1[k]), "f1", l), dg_g(k), paste0(l, ".f1")))))
    dg_block("mpz_x1", ctx, gk(function(k) lapply(1:3, function(j)
      dg_item_pr(m, tm_set(tm_set(st, "x1", G$x1[k]), "x2", dv[j]), dg_g(k), paste0("at", j)))))
    dg_block("mp_inc", ctx, lapply(1:50, function(k) dg_item_pr(m, tm_set(st, "income", G$income[k]), dg_g(k))))
  }
  dg_block("ep_x1_x2", ctx, lapply(1:50, function(k) tm_item_cov(m, tm_set(st, "x2", G$x2[k]), "x1", dg_g(k))))
  dg_block("ep_x1_inc", ctx, lapply(1:50, function(k) tm_item_cov(m, tm_set(st, "income", G$income[k]), "x1", dg_g(k))))
  dg_block("ep_f1_x2", ctx, gk(function(k) lapply(lv[-1], function(l)
    tm_item_dc(m, tm_set(st, "x2", G$x2[k]), "f1", l, lv[1], dg_g(k), paste0(l, ".f1")))))
  dg_block("ep_x2_f1", ctx, lapply(lv, function(l) tm_item_cov(m, tm_set(st, "f1", l), "x2", "x2", paste0(l, ".f1"))))
  dg_cnt(ctx)
}

cb93 <- function(ctx) {
  kinds <- if (ctx$nolev) "dyex" else c("eyex", "dyex", "eydx")
  sm <- tm_means(ctx$spec, ctx$st, ctx$w)
  for (mode in c("avg", "means")) {
    s0 <- if (mode == "avg") ctx$st else sm
    items <- unlist(lapply(c("x1", "x2", "income", "wealth"), function(v) lapply(kinds, function(kd)
      dg_item_el(ctx$m, s0, v, kd, v, kd))), recursive = FALSE)
    dg_block(paste0("el_", mode), ctx, items)
  }
}

# the bundled-data cases (Section 11.2): every covariate's elasticities
cb93b <- function(ctx) {
  sm <- tm_means(ctx$spec, ctx$st, ctx$w)
  for (mode in c("avg", "means")) {
    s0 <- if (mode == "avg") ctx$st else sm
    items <- unlist(lapply(ctx$covs, function(v) lapply(c("eyex", "dyex", "eydx"), function(kd)
      dg_item_el(ctx$m, s0, v, kd, v, kd))), recursive = FALSE)
    dg_block(paste0("el_", mode), ctx, items)
  }
}
