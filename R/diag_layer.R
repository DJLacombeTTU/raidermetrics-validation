# diag_layer.R
#
# The jamovi layer of 1.2.0 (DIAGNOSTICS_SPEC.md, Sections 3 to 8; phase
# V5a), shared by the eleven analyses: the new options read into the
# diagnostics of R/ols_diag.R, R/limreg_diag.R, R/binreg_diag.R,
# R/panelreg_diag.R and R/diag_link.R, the plots of R/plot_grid.R and
# R/plot_render.R and the elasticities of R/elasticities.R; the new tables
# filled; Section 8's wordings; the plot states; the render functions'
# wrappers. Every user-facing string is wrapped in .(), which looks up
# `self` in its caller, so each function takes the analysis as `self` (as
# R/layer_common.R and R/terms_layer.R do). Non-ASCII characters are written
# as escapes (\u03c7 chi, \u00b2 a superscript 2, \u2013 an en dash, \u03c3
# sigma, \u2212 minus, \u2264 at most). The estimators and the diagnostics
# return codes and numbers (hard rule 6).
#
# Each analysis calls dl_init(self, kind) from .init() and, after its fit,
# dl_run(self, kind, fit, data, args, notice, info) from .run(). kind is
# "ols", "binreg", "fracreg", "ordreg", "mnreg", "count", "limreg" or
# "panel"; args are the named arguments of its *_fit() call (the data
# apart), from which the design rebuilds and the plot contexts are built,
# only when an option needs them, and at most once a run; info carries the
# labels the layer needs (the outcome's name, the event, the categories, the
# statistics shown).
#
# Recomputation (Section 4.2, "Recomputation"; Section 5.8): the CM test's
# bootstrap is kept in its table's state, and each plot's values in its
# image's state, which jamovi keeps while no option of the item's clearWith
# changes; they are computed only when the state is absent. A plot's
# display flags (band, rug, panels) are in its image's clearWith (not its
# table's), so a toggle clears the image and its values are computed again
# and drawn. Until 2026-11-24 they were rewritten in the stored state
# instead, which jmvcore 2.7.35 never redraws while the image's file path
# is set (V7-F1, DIAGNOSTICS_SPEC.md Section 16.7).
#
# 1.4.0 (IMPROVEMENTS_SPEC.md, Sections 5 to 7) adds three things here,
# shared by the eleven analyses: the images are sized with setSize2() in
# dl_init(), the panels M and the legend's strip B (Section 7); the Action
# beside each table of plotted values opens the plot's state as a data set,
# inside jamovi only (dl_action(), dl_plot_data(), dl_in_jamovi(),
# dl_open_action(); Section 6); and the Output columns write the estimator's
# per-row values in the rows of its final sample, rownames(self$data)[fit$
# positions], last in dl_run() (dl_run_outputs(); Section 5).

# ------------------------------------------------------------------ options

dl_get <- function(self, name) if (self$options$has(name)) self$options$get(name) else NULL
dl_on <- function(self, name) isTRUE(dl_get(self, name))
dl_kinds <- function(self) el_kinds[vapply(el_kinds, function(k) dl_on(self, k), TRUE)]

# The arguments of a function among `args` (all of them for a function with
# `...`)
dl_args_for <- function(fun, args) {
  f <- names(formals(fun))
  if ("..." %in% f) return(args)
  args[names(args) %in% f]
}

# The design rebuild and plot context of an analysis, built once a run and
# only when asked for
dl_context <- function(kind, fit, data, args) {
  env <- new.env()
  dd_fun <- switch(kind, ols = ols_diag_design, binreg = binreg_diag_design, fracreg = fracreg_diag_design,
                   ordreg = ordreg_diag_design, count = countreg_diag_design, limreg = limreg_diag_design,
                   panel = panelreg_diag_design, NULL)
  pc_fun <- switch(kind, ols = ols_plot_context, binreg = binreg_plot_context, fracreg = fracreg_plot_context,
                   ordreg = ordreg_plot_context, mnreg = mnreg_plot_context, count = countreg_plot_context,
                   limreg = limreg_plot_context, panel = panelreg_plot_context)
  pc_args <- if (is.null(dd_fun) || !("..." %in% names(formals(pc_fun)))) dl_args_for(pc_fun, args) else
    dl_args_for(dd_fun, args)
  if (kind == "ordreg") {
    pc_args$vary <- args$vary
    pc_args$varyTerms <- args$varyTerms
  }
  list(
    dd = function() {
      if (is.null(env$dd)) env$dd <- list(value = do.call(dd_fun, c(list(fit, data), dl_args_for(dd_fun, args))))
      env$dd$value
    },
    pc = function(stats = NULL) {
      key <- paste(c("pc", stats), collapse = "|")
      if (is.null(env[[key]])) {
        a <- c(list(fit, data), pc_args)
        if (kind == "limreg") a$stats <- stats
        env[[key]] <- do.call(pc_fun, a)
      }
      env[[key]]
    })
}

# ------------------------------------------------------------------- notes

# The text of a diagnostic footnote code (Section 8), or NULL
dl_code_text <- function(self, note, test = NULL) {
  d <- note$data
  switch(note$code,
    diag_transformed_outcome = jmvcore::format(.("Computed from the residuals of {}({}), the model fitted."),
                                               if (identical(d$transform, "log")) "ln" else "asinh", d$dep),
    diag_exact_fit = .("Not computed: the model fits the data exactly, so the residuals are all zero."),
    diag_no_regressors = .("Not computed: the test needs at least one predictor."),
    sw_range = jmvcore::format(.("The normal approximation behind the Shapiro\u2013Wilk p-value is most reliable for 4 to 2,000 observations and is stated for up to 5,000; this model has {}."),
                               format(d$n, big.mark = ",")),
    sk_range = jmvcore::format(.("The skewness and kurtosis test needs at least 8 observations; this model has {}."), d$n),
    sw_too_few = .("Shapiro\u2013Wilk needs at least 3 residuals."),
    reset_powers_collinear = .("RESET not computed: the powers of the fitted values are collinear with the model's predictors."),
    diag_cluster = .("Not shown with clustered standard errors: the test assumes the observations are independent."),
    diag_weights = jmvcore::format(.("Not shown with probability weights: {} is defined for unweighted data."),
                                   if (is.null(test)) .("the test") else test),
    vif_terms = .("Products, squares and factor-by-covariate terms are correlated with their own main effects, so their VIFs are large by construction. This reflects the terms, not a data problem; centering a covariate lowers them without changing the fit."),
    het_fit_failed = .("The test is not available: the model with \u03c3 varying with the predictors could not be estimated. The results above are unaffected."),
    # the model converged, but its robust variance is not of full rank
    # (D3f-S1-42)
    het_rank = jmvcore::format(.("The test is not available: the robust variance of the {} coefficients that let \u03c3 vary has rank {}, so their Wald test cannot be formed. The results above are unaffected."),
                               d$q, d$rank),
    cm_failures = if (isTRUE(d$blank))
        jmvcore::format(.("The p-value is not shown: {} of {} bootstrap replicates could not be estimated."), d$k, d$B)
      else
        jmvcore::format(.("{} of {} bootstrap replicates could not be estimated and were left out."), d$k, d$B),
    cm_cluster = .("Not shown with clustered standard errors: the bootstrap draws each row independently."),
    cm_no_grid = .("Not computed: with two bound variables, the rows' intervals do not form one grid of cut points, so the bootstrap cannot turn each draw into an interval."),
    hl_few_groups = .("Not computed: the predicted probabilities form fewer than three groups."),
    serial_few_units = if (isTRUE(d$blank))
        jmvcore::format(.("Not computed: {} units have three consecutive times; the test needs at least two."), d$units)
      else
        jmvcore::format(.("{} units without three consecutive times were left out."), d$left_out),
    link_fit_failed = .("The link test is not available: the model on the linear predictor and its square could not be estimated."),
    wald_rank = jmvcore::format(.("The test is not available: with {} clusters the clustered variance matrix of the tested coefficients has rank {}, less than the {} coefficients tested."),
                                d$G, d$rank, d$q),
    NULL)
}

# Add each note of `notes` with a wording as a footnote of a table's row
dl_footnotes <- function(self, table, key, col, notes, test = NULL) {
  for (nt in notes) {
    text <- dl_code_text(self, nt, test)
    if (!is.null(text)) table$addFootnote(rowKey = key, col = col, text)
  }
}

# The text of a plot or elasticity note code, or NULL
dl_plot_text <- function(self, note) {
  d <- note$data
  switch(note$code,
    grid_extrapolates = jmvcore::format(.("The range {} to {} extends beyond the observed values of {} ({} to {}). The curve there extrapolates beyond the data."),
                                        tl_num(d$min), tl_num(d$max), d$variable, tl_num(d$a), tl_num(d$b)),
    grid_log_domain = jmvcore::format(.("Points of the range at or below 0 are left out: ln({}) is not defined there."), d$variable),
    effect_band_pointwise = jmvcore::format(.("The band is pointwise: where it excludes zero, a test at that value of {} rejects a zero effect at the band's level. It is not a band for the curve as a whole, and points found by scanning the curve overstate the evidence."),
                                            d$moderator),
    elas_factors = .("Factors have no elasticity and are not listed."),
    elas_domain = jmvcore::format(.("Elasticities that divide by the prediction (ey/ex, ey/dx) are not shown: {} predictions are at or below 0. dy/ex is shown."),
                                  format(d$k, big.mark = ",")),
    elas_no_levels = .("Under first differences there is no predicted level, so ey/ex and ey/dx are not shown; dy/ex is."),
    NULL)
}

# ------------------------------------------------------------------- .init()

# .init(): the images' sizes (Section 5.8), the confidence intervals'
# titles, the elasticity tables' titles and columns, and the rows of the
# tables whose rows depend on options only. info$J: the number of
# categories (Ordered, Multinomial) from the outcome's levels, or NULL
dl_init <- function(self, kind, info = list()) {
  r <- self$results
  ciTitle <- jmvcore::format(.("{}% Confidence Interval"), self$options$ciWidth)
  multi <- kind %in% c("ordreg", "mnreg")
  # the categories from the outcome's levels; a numeric outcome has none on
  # zero rows, and Ordered and Multinomial then size their images for five
  # categories (the owner's decision on V6's A.2, 2026-11-23)
  J <- if (!is.null(info$J)) as.integer(info$J) else if (multi) 5L else 1L
  for (nm in c("genElas", "elXb", "elYstar", "elE", "elPr", "rocArea", "mpTable", "epTable")) {
    if (!(nm %in% r$itemNames)) next
    t <- r[[nm]]
    t$getColumn("lower")$setSuperTitle(ciTitle)
    t$getColumn("upper")$setSuperTitle(ciTitle)
  }
  # the images: one panel, or one per category, and the legend's strip below
  # the plot (V6 Part 0): its entries counted from what .init() knows, the
  # largest the run can draw. From 1.4.0 (IMPROVEMENTS_SPEC.md, Section 7)
  # sized with setSize2(): M the panels, B the strip, so a resize scales the
  # panels and keeps the strip; M + B is plot_image_size(), the size before
  size <- function(img, panels, legend = character(0), title = FALSE) {
    s <- plot_image_size(panels, length(legend), title, max(nchar(legend), 0L))
    b <- plot_legend_px(length(legend), title, max(nchar(legend), 0L))
    img$setSize2(s[["width"]], s[["height"]] - b, 0L, b)
  }
  mpPanels <- multi && dl_on(self, "mpPanels")
  mpLines <- dl_get(self, "mpLines")
  depv <- dl_get(self, "dep")
  levs <- if (multi && !is.null(info$J)) levels(self$data[[depv]]) else rep("00", J)
  cats <- if (multi && J > 1 && !mpPanels) paste0(depv, " = ", levs) else character(0)
  size(r$marginsPlot, if (mpPanels) J else 1L, legend = if (multi) cats else dl_init_lines(self, mpLines),
       title = !multi && !is.null(mpLines))
  focal <- dl_get(self, "cmeFocal")
  size(r$effectPlot, if (multi) J else 1L, legend = if (!is.null(focal) && focal %in% dl_get(self, "factors"))
    levels(self$data[[focal]])[-1] else character(0))
  for (nm in c("qqPlot", "rocPlot")) if (nm %in% r$itemNames) size(r[[nm]], 1L)
  if ("countsPlot" %in% r$itemNames) size(r$countsPlot, 1L, legend = c(.("Observed"), .("Predicted")))
  # the elasticity tables: "Average Elasticities" or "Elasticities at the
  # Means" (Section 6.2); in the Tobit family one per statistic, named as its
  # marginal-effects table
  means <- identical(dl_get(self, "elasAt"), "means")
  if ("genElas" %in% r$itemNames) r$genElas$setTitle(if (means) .("Elasticities at the Means") else .("Average Elasticities"))
  if (kind == "limreg") dl_init_el_titles(self, means)
  for (nm in intersect(c("genElas", "elXb", "elYstar", "elE", "elPr"), r$itemNames)) {
    t <- r[[nm]]
    if (multi) {
      t$getColumn("eq")$setTitle(.("Outcome"))
      t$getColumn("eq")$setVisible(TRUE)
      # Variable and Kind in one column, "x1, ey/ex" (the owner's decision on
      # V6's Part 0 (c)): the table fits the results pane beside Outcome
      t$getColumn("kind")$setVisible(FALSE)
    }
  }
  if (multi) {
    for (nm in c("mpTable", "epTable")) {
      r[[nm]]$getColumn("eq")$setTitle(.("Outcome"))
      r[[nm]]$getColumn("eq")$setVisible(TRUE)
    }
  }
  # the fixed rows
  if ("hetTests" %in% r$itemNames) {
    if (dl_on(self, "bpTest")) r$hetTests$addRow(rowKey = "bp", values = list(test = .("Breusch\u2013Pagan")))
    if (dl_on(self, "whiteTest")) r$hetTests$addRow(rowKey = "white", values = list(test = .("White")))
    r$resetTable$addRow(rowKey = "reset", values = list(test = .("RESET")))
    r$normTable$addRow(rowKey = "sk", values = list(test = .("Skewness and kurtosis")))
    r$normTable$addRow(rowKey = "sw", values = list(test = .("Shapiro\u2013Wilk")))
  }
  if ("linkTest" %in% r$itemNames) {
    r$linkTest$addRow(rowKey = "_hat", values = list(term = .("Linear predictor")))
    r$linkTest$addRow(rowKey = "_hatsq", values = list(term = .("Linear predictor\u00b2")))
  }
  if ("rocArea" %in% r$itemNames) {
    r$rocArea$addRow(rowKey = "area", values = list())
    r$hlTest$addRow(rowKey = "hl", values = list())
  }
  if ("hetTest" %in% r$itemNames) {
    r$hetTest$addRow(rowKey = "het", values = list(test = ""))
    r$cmTest$addRow(rowKey = "cm", values = list(test = .("Conditional moment: skewness and kurtosis")))
  }
  dl_init_notes(self, kind)
}

# The Tobit family's elasticity titles, with the formula of each statistic
# as its marginal-effects table writes it (limreg_layer_scale_labels())
dl_init_el_titles <- function(self, means) {
  opts <- self$options
  model <- if (opts$has("boundsMode")) "interval" else if (opts$has("meYstar")) "tobit" else "truncated"
  dep <- if (model == "interval") "y" else if (is.null(opts$dep)) .("y") else opts$dep
  lab <- limreg_layer_scale_labels(self, model, dep, limreg_layer_limits(opts, model))
  r <- self$results
  set <- function(nm, avg, mns, l) r[[nm]]$setTitle(jmvcore::format(if (means) mns else avg, l))
  set("elXb", .("Average Elasticities of the Latent Mean, {}"), .("Elasticities at the Means of the Latent Mean, {}"), lab$xb)
  if (model == "truncated") {
    set("elE", .("Average Elasticities of the Mean in the Truncated Population, {}"),
        .("Elasticities at the Means of the Mean in the Truncated Population, {}"), lab$e)
    set("elPr", .("Average Elasticities of the Probability of Being in the Sample, {}"),
        .("Elasticities at the Means of the Probability of Being in the Sample, {}"), lab$pr)
  } else {
    set("elYstar", .("Average Elasticities of the Observed Mean, {}"), .("Elasticities at the Means of the Observed Mean, {}"), lab$ystar)
    set("elE", .("Average Elasticities of the Mean Between the Limits, {}"), .("Elasticities at the Means of the Mean Between the Limits, {}"),
        lab$e)
    set("elPr", .("Average Elasticities of the Probability Between the Limits, {}"),
        .("Elasticities at the Means of the Probability Between the Limits, {}"), lab$pr)
  }
}

# The footnotes that depend on options only
dl_init_notes <- function(self, kind) {
  r <- self$results
  if ("hetTests" %in% r$itemNames) {
    r$hetTests$setNote("lm", .("LM form, n R\u00b2 of the squared residuals: it does not assume normal errors."), init = TRUE)
    r$hetTests$setNote("plan", .("Robust and clustered standard errors are valid whether or not this test rejects."), init = TRUE)
    if (dl_on(self, "bpTest"))
      r$hetTests$setNote("vars", if (identical(dl_get(self, "bpVars"), "rhs")) .("Breusch\u2013Pagan on the predictors.")
                         else .("Breusch\u2013Pagan on the fitted values."), init = TRUE)
    r$vifTable$setNote("plan", .("Each VIF is how much collinearity inflates that coefficient's variance. No cutoff is a test."), init = TRUE)
    r$resetTable$setNote("powers", .("Powers 2 to 4 of the fitted values added to the model."), init = TRUE)
    r$resetTable$setNote("plan", .("A general check of functional form, not a test of any one alternative."), init = TRUE)
    r$normTable$setNote("plan", .("In large samples, inference on the coefficients does not rely on normal errors."), init = TRUE)
  }
  if ("hlTest" %in% r$itemNames)
    r$hlTest$setNote("plan", .("The result depends on the number of groups, and the test has low power: a large p-value is weak evidence of fit."),
                     init = TRUE)
  if ("linkTest" %in% r$itemNames)
    r$linkTest$setNote("plan", .("The model refitted on its linear predictor and its square. A small p-value for the square suggests a misspecified link or omitted terms; it is a general check, not a test of any one alternative."),
                       init = TRUE)
  if ("hetTest" %in% r$itemNames) {
    r$hetTest$setNote("plan", jmvcore::format(.("Against \u03c3 varying with the predictors, \u03c3\u1d62 = \u03c3 exp(z\u1d62\u2032\u03b3). Unlike linear regression, {} estimates are inconsistent when \u03c3 is not constant."),
                                              dl_model_word(self)), init = TRUE)
    r$cmTest$setNote("plan2", jmvcore::format(.("Unlike linear regression, {} estimates are inconsistent when the errors are not normal."),
                                              dl_model_word(self)), init = TRUE)
  }
  for (nm in intersect(c("genElas", "elXb", "elYstar", "elE", "elPr"), r$itemNames)) {
    t <- r[[nm]]
    t$setNote("kinds", .("ey/ex: the percentage change in the prediction for a 1% change in x. dy/ex: divided by 100, the change in the prediction for a 1% change in x. ey/dx: times 100, the percentage change in the prediction for a one-unit change in x. Delta-method standard errors."),
              init = TRUE)
    t$setNote("at", if (identical(dl_get(self, "elasAt"), "means"))
      .("At the means of the covariates and the proportions of each factor level, with x at its mean.")
      else .("Averaged over the rows used."), init = TRUE)
  }
}

# The model's word in the Tobit family's notes ("Tobit", "interval
# regression")
dl_model_word <- function(self) {
  if (self$options$has("boundsMode")) .("interval regression") else .("Tobit")
}

# ------------------------------------------------------------------- .run()

# info: dep (the outcome's label for the plots), scaleLabels (one label per
# scale, for the tables), plotLabels (for the plots' panels and legends),
# ylab (the margins plot's y-axis), effectOn (the effect plot's scale, for
# its y-axis), stats (the Tobit family's statistics shown), depTransform,
# nolev (first differences)
dl_run <- function(self, kind, fit, data, args, notice, info = list()) {
  cx <- dl_context(kind, fit, data, args)
  dl_run_tests(self, kind, cx, fit, notice, info)
  dl_run_elas(self, kind, cx, fit, notice, info)
  dl_run_plots(self, kind, cx, fit, notice, info)
  # 1.4.0: the Output columns, last, so that a rejection above writes none
  # (IMPROVEMENTS_SPEC.md, Section 5.8)
  dl_run_outputs(self, kind, fit, data, args, notice, info)
}

# ------------------------------------------------------------------- tests

dl_run_tests <- function(self, kind, cx, fit, notice, info) {
  r <- self$results
  if (kind == "ols") dl_ols_tests(self, cx, r)
  if (kind == "binreg") dl_binreg_tests(self, cx, r)
  if (kind == "limreg" && "hetTest" %in% r$itemNames) dl_limreg_tests(self, cx, r)
  if ("linkTest" %in% r$itemNames && dl_on(self, "linkTest")) dl_link(self, kind, cx, fit, r, notice, info)
  if (kind == "panel" && dl_on(self, "serialTest") && dl_on(self, "specTests")) dl_serial(self, cx, r)
}

dl_chi2_values <- function(x) list(chi2 = blank_cell(x$stat), df = blank_cell(x$df), p = blank_cell(x$p))

dl_ols_tests <- function(self, cx, r) {
  if (dl_on(self, "bpTest") || dl_on(self, "whiteTest")) {
    dd <- cx$dd()
    if (dl_on(self, "bpTest")) {
      bp <- ols_diag_bp(dd, dl_get(self, "bpVars"))
      r$hetTests$setRow(rowKey = "bp", values = dl_chi2_values(bp))
      dl_footnotes(self, r$hetTests, "bp", "chi2", bp$notes, .("Breusch\u2013Pagan"))
    }
    if (dl_on(self, "whiteTest")) {
      wh <- ols_diag_white(dd)
      r$hetTests$setRow(rowKey = "white", values = dl_chi2_values(wh))
      dl_footnotes(self, r$hetTests, "white", "chi2", wh$notes, .("White's test"))
    }
  }
  if (dl_on(self, "vif")) {
    v <- ols_diag_vif(cx$dd())
    t <- r$vifTable
    for (i in seq_len(nrow(v$rows))) {
      t$addRow(rowKey = v$rows$key[i], values = list(term = v$rows$label[i], vif = v$rows$vif[i], tol = v$rows$inv_vif[i]))
    }
    t$addRow(rowKey = ".mean", values = list(term = .("Mean VIF"), vif = blank_cell(v$mean), tol = ""))
    for (nt in v$notes) {
      if (nt$code == "vif_terms") t$setNote("terms", dl_code_text(self, nt), init = FALSE)
      else t$addFootnote(rowKey = ".mean", col = "vif", dl_code_text(self, nt))
    }
  }
  if (dl_on(self, "reset")) {
    re <- ols_diag_reset(cx$dd())
    r$resetTable$setRow(rowKey = "reset", values = list(f = blank_cell(re$stat), df1 = blank_cell(re$df1), df2 = blank_cell(re$df2),
                                                        p = blank_cell(re$p)))
    dl_footnotes(self, r$resetTable, "reset", "f", re$notes, .("RESET"))
  }
  if (dl_on(self, "normTests")) {
    nm <- ols_diag_normality(cx$dd())
    sk <- nm$sk
    sw <- nm$sw
    r$normTable$setRow(rowKey = "sk", values = list(chi2 = blank_cell(sk$chi2), df = blank_cell(sk$df), w = "", z = "",
                                                    pSkew = blank_cell(sk$p_skew), pKurt = blank_cell(sk$p_kurt), p = blank_cell(sk$p)))
    r$normTable$setRow(rowKey = "sw", values = list(chi2 = "", df = "", w = blank_cell(sw$W), z = blank_cell(sw$z), pSkew = "", pKurt = "",
                                                    p = blank_cell(sw$p)))
    dl_footnotes(self, r$normTable, "sk", "chi2", sk$notes, .("the skewness and kurtosis test"))
    dl_footnotes(self, r$normTable, "sw", "w", sw$notes, .("Shapiro\u2013Wilk"))
  }
}

dl_binreg_tests <- function(self, cx, r) {
  if (dl_on(self, "rocArea")) {
    ro <- binreg_diag_roc(cx$dd(), self$options$ciWidth)
    r$rocArea$setRow(rowKey = "area", values = list(area = blank_cell(ro$area), se = blank_cell(ro$se), lower = blank_cell(ro$lower),
                                                    upper = blank_cell(ro$upper)))
    dl_footnotes(self, r$rocArea, "area", "area", ro$notes, .("the ROC area"))
    if (!is.na(ro$area))
      r$rocArea$setNote("counts", jmvcore::format(.("{} events and {} non-events. DeLong, DeLong and Clarke-Pearson's standard error; the interval is clipped to 0 and 1."),
                                                  format(ro$n1, big.mark = ","), format(ro$n0, big.mark = ",")), init = FALSE)
  }
  if (dl_on(self, "hlTest")) {
    hl <- binreg_diag_hl(cx$dd(), self$options$hlGroups)
    r$hlTest$setRow(rowKey = "hl", values = list(chi2 = blank_cell(hl$stat), df = blank_cell(hl$df), p = blank_cell(hl$p),
                                                 groups = blank_cell(hl$groups)))
    dl_footnotes(self, r$hlTest, "hl", "chi2", hl$notes, .("Hosmer\u2013Lemeshow"))
    if (dl_on(self, "hlTable")) {
      tb <- hl$table
      for (i in seq_len(nrow(tb))) {
        r$hlGroupsTable$addRow(rowKey = as.character(tb$group[i]), values = list(
          group = tb$group[i], cutoff = tb$cutoff[i], obs1 = tb$obs1[i], exp1 = tb$exp1[i], obs0 = tb$obs0[i], exp0 = tb$exp0[i],
          total = tb$total[i]))
      }
      if (nrow(tb) == 0) r$hlGroupsTable$setVisible(FALSE)
    }
  }
}

dl_limreg_tests <- function(self, cx, r) {
  if (dl_on(self, "hetTest")) {
    h <- limreg_diag_het(cx$dd())
    r$hetTest$setRow(rowKey = "het", values = c(list(test = if (identical(h$test, "lr")) .("Likelihood ratio") else .("Wald")),
                                                dl_chi2_values(h)))
    dl_footnotes(self, r$hetTest, "het", "chi2", h$notes, .("the heteroskedasticity test"))
  }
  if (dl_on(self, "cmTest")) {
    # the bootstrap, kept in the table's state while no option of its
    # clearWith changes (Section 4.2, "Recomputation")
    cm <- r$cmTest$state
    if (is.null(cm)) {
      cm <- limreg_diag_cm(cx$dd(), self$options$cmReps, self$options$cmSeed)
      r$cmTest$setState(cm)
    }
    r$cmTest$setRow(rowKey = "cm", values = list(cm = blank_cell(cm$stat), reps = cm$B, p = blank_cell(cm$p)))
    dl_footnotes(self, r$cmTest, "cm", if (any(vapply(cm$notes, function(n) n$code == "cm_failures", TRUE))) "p" else "cm", cm$notes,
                 .("the conditional-moment test"))
    if (!is.na(cm$stat))
      r$cmTest$setNote("plan", jmvcore::format(.("Third and fourth moments of the errors against the normal model. The p-value is from a parametric bootstrap with {} replicates (seed {}); the asymptotic \u03c7\u00b2 p-value rejects too often in samples of ordinary size."),
                                               cm$B, cm$seed), init = FALSE)
  }
}

# The link test: the generalized ordered model (vary or varyTerms set:
# ordreg_vary_keys()) has none (the INFO link_vary_thresholds)
dl_link <- function(self, kind, cx, fit, r, notice, info) {
  t <- r$linkTest
  if (kind == "ordreg" && length(ordreg_vary_keys(NULL, NULL, dl_get(self, "vary"), dl_get(self, "varyTerms"))) > 0) {
    t$setVisible(FALSE)
    notice(jmvcore::NoticeType$INFO, .("The link test is not available when coefficients vary across thresholds: the model has no single linear predictor."))
    return(invisible())
  }
  dd <- cx$dd()
  lk <- switch(kind, binreg = binreg_diag_link(dd), fracreg = fracreg_diag_link(dd), count = countreg_diag_link(dd),
               ordreg = ordreg_diag_link(dd), limreg = limreg_diag_link(dd))
  if (is.null(lk)) {
    t$setVisible(FALSE)
    if (kind == "count")
      notice(jmvcore::NoticeType$INFO, .("The link test is not available with zero inflation: the model has two equations, not a single linear predictor."))
    return(invisible())
  }
  for (k in c("_hat", "_hatsq")) {
    row <- lk$rows[lk$rows$term == k, ]
    t$setRow(rowKey = k, values = list(est = blank_cell(row$estimate), se = blank_cell(row$se), z = blank_cell(row$z), p = blank_cell(row$p)))
  }
  dl_footnotes(self, t, "_hat", "est", lk$notes)
}

# Wooldridge's test, a row of Specification Tests (Section 4.4)
dl_serial <- function(self, cx, r) {
  s <- panelreg_diag_serial(cx$dd())
  t <- r$specTests
  # the 1.1.0 layer hides the table when it has no row of its own (fixed
  # effects with clustered SEs, the default): the Wooldridge row shows it
  t$setVisible(TRUE)
  tl_set_row(t, "serial", list(test = .("Wooldridge test: no serial correlation"), stat = blank_cell(s$stat), df1 = blank_cell(s$df1),
                               df2 = blank_cell(s$df2), p = blank_cell(s$p)))
  dl_footnotes(self, t, "serial", "stat", s$notes, .("Wooldridge's test"))
  t$addFootnote(rowKey = "serial", col = "test",
                .("Tests the idiosyncratic errors for first-order serial correlation. Cluster-robust standard errors, the default, are valid whether or not there is serial correlation."))
}

# ------------------------------------------------------------- elasticities

dl_el_kind_label <- function(self, k) switch(k, eyex = "ey/ex", dyex = "dy/ex", eydx = "ey/dx")

dl_run_elas <- function(self, kind, cx, fit, notice, info) {
  kinds <- dl_kinds(self)
  if (length(kinds) == 0) return(invisible())
  r <- self$results
  at <- dl_get(self, "elasAt")
  if (kind == "limreg") {
    stats <- info$stats
    names_of <- c(xb = "elXb", ystar = "elYstar", e = "elE", pr = "elPr")
    # a statistic ticked but not computed (interval regression without a
    # valid limit, whose Notice me_limits_none the fit gives): no table
    for (s in setdiff(names(names_of), stats)) if (names_of[[s]] %in% r$itemNames) r[[names_of[[s]]]]$setVisible(FALSE)
    if (length(stats) == 0) {
      notice(jmvcore::NoticeType$INFO, .("Elasticities are computed for the statistics ticked under Marginal Effects. Tick at least one to see them."))
      return(invisible())
    }
    pc <- cx$pc(stats)
    res <- el_compute(pc, kinds, at, pc$df)
    for (s in stats) {
      tab <- res$table
      dl_fill_elas(self, r[[names_of[[s]]]], if (is.null(tab)) NULL else tab[tab$scale == s, ], res$notes, info, s, notice, pc$df)
    }
    return(invisible())
  }
  pc <- cx$pc()
  res <- el_compute(pc, kinds, at, pc$df)
  t <- r$genElas
  if (is.null(res$table) && any(vapply(res$notes, function(n) n$code == "elas_transformed_outcome", TRUE))) {
    nt <- Filter(function(n) n$code == "elas_transformed_outcome", res$notes)[[1]]$data
    t$setVisible(FALSE)
    notice(jmvcore::NoticeType$INFO, jmvcore::format(
      .("With {}({}) as the outcome, elasticities are in the {} table; general elasticities of the transformed outcome are not shown."),
      if (nt$transform == "log") "ln" else "asinh", info$depName,
      if (nt$transform == "log") .("Percentage Effects") else .("Elasticities")))
    return(invisible())
  }
  if (kind == "panel" && identical(dl_get(self, "estimator"), "fe"))
    t$setNote("pmAverageUnit", .("Levels for the average unit: the intercept is the average of the unit intercepts over the rows."), init = FALSE)
  dl_fill_elas(self, t, res$table, res$notes, info, NULL, notice, pc$df)
}

# Fill an elasticity table from el_compute()'s rows (one scale, or every
# category); `scale` the Tobit family's statistic
dl_fill_elas <- function(self, t, tab, notes, info, scale, notice, df = NULL) {
  if (is.null(tab) || nrow(tab) == 0) {
    t$setVisible(FALSE)
    if (any(vapply(notes, function(n) n$code == "elas_factors", TRUE)) || length(notes) == 0)
      notice(jmvcore::NoticeType$INFO, .("Elasticities need a covariate in the model; factors have none."))
    return(invisible())
  }
  t$getColumn("stat")$setTitle(if (is.null(df)) "z" else "t")
  # Ordered and Multinomial: Variable and Kind in one cell, Kind hidden by
  # dl_init() (its cells kept)
  merged <- !isTRUE(t$getColumn("kind")$visible)
  for (i in seq_len(nrow(tab))) {
    row <- tab[i, ]
    key <- paste(row$variable, row$kind, row$scale, sep = "|")
    kind <- dl_el_kind_label(self, row$kind)
    values <- list(variable = if (merged) paste0(row$variable, ", ", kind) else row$variable, kind = kind,
                   eq = if (is.null(info$scaleLabels)) "" else info$scaleLabels[[row$scale]])
    if (row$ok) {
      values <- c(values, list(est = row$estimate, se = blank_cell(row$se), stat = blank_cell(row$stat), p = blank_cell(row$p),
                               lower = blank_cell(row$lower), upper = blank_cell(row$upper)))
    } else {
      values <- c(values, list(est = "", se = "", stat = "", p = "", lower = "", upper = ""))
    }
    tl_set_row(t, key, values)
    if (!row$ok && identical(row$reason, "effect_not_identified")) t$addFootnote(rowKey = key, col = "est", tl_omit_text(self, "effect_not_identified"))
  }
  for (nt in notes) {
    if (nt$code == "elas_domain" && !is.null(scale) && !identical(nt$data$scale, scale)) next
    text <- dl_plot_text(self, nt)
    if (!is.null(text)) t$setNote(nt$code, text, init = FALSE)
  }
}

# ------------------------------------------------------------------- plots

# Store a plot's state: computed only when absent, with the display flags
# set from the options (Section 5.8; see the header). The flags are in the
# image's clearWith, so a stored state always has the current flags.
dl_plot_state <- function(image, compute, flags = list()) {
  st <- image$state
  if (!is.null(st)) return(st)
  st <- compute()
  if (is.null(st)) return(NULL)
  for (f in names(flags)) st[[f]] <- flags[[f]]
  image$setState(st)
  st
}

# The margins plot's lines, as .init() knows them for the legend's size (V6
# Part 0): a factor's levels; a covariate's typed values, or 1.1.0's default
# values, at most three (te_moderator_values()), each counted as eight
# characters; none without Lines by
dl_init_lines <- function(self, lines) {
  if (is.null(lines)) return(character(0))
  if (lines %in% dl_get(self, "factors")) return(levels(self$data[[lines]]))
  v <- tryCatch(dl_num_values(self, dl_get(self, "mpLineValues")), error = function(e) numeric(0))
  rep("00000000", if (length(v)) length(v) else 3L)
}

dl_num_values <- function(self, txt) {
  if (is.null(txt) || !nzchar(trimws(txt))) return(numeric(0))
  tok <- strsplit(trimws(txt), "[,;[:space:]]+")[[1]]
  tok <- tok[nzchar(tok)]
  v <- suppressWarnings(as.numeric(tok))
  bad <- is.na(v) | !is.finite(v)
  if (any(bad)) rm_reject("mp_value_unreadable", entry = tok[which(bad)[1]])
  v
}

dl_run_plots <- function(self, kind, cx, fit, notice, info) {
  r <- self$results
  if ("qqPlot" %in% r$itemNames && dl_on(self, "qqPlot")) dl_qq(self, cx, r, notice, info)
  if ("rocPlot" %in% r$itemNames && dl_on(self, "rocPlot")) dl_roc(self, cx, r, notice)
  if ("countsPlot" %in% r$itemNames && dl_on(self, "countsPlot")) dl_counts(self, fit, r, notice, info)
  if (dl_on(self, "marginsPlot")) dl_margins(self, kind, cx, r, notice, info)
  if (dl_on(self, "effectPlot")) dl_effect(self, kind, cx, r, notice, info)
}

dl_qq <- function(self, cx, r, notice, info) {
  dd <- cx$dd()
  st <- dl_plot_state(r$qqPlot, function() {
    s <- plot_qq_state(dd)
    if (is.null(s)) return(NULL)
    s$xlab <- .("Normal quantiles")
    s$ylab <- if (identical(dd$depTransform, "none")) .("Residuals") else
      jmvcore::format(.("Residuals of {}({})"), if (dd$depTransform == "log") "ln" else "asinh", dd$dep)
    s
  })
  if (is.null(st)) {
    r$qqPlot$setVisible(FALSE)
    codes <- vapply(ols_diag_qq(dd)$notes, function(n) n$code, "")
    notice(jmvcore::NoticeType$INFO, if ("diag_weights" %in% codes)
      .("The normal Q-Q plot is not drawn with probability weights: it is defined for unweighted data.")
      else .("The normal Q-Q plot is not drawn: the model fits the data exactly, so the residuals are all zero."))
  }
}

dl_roc <- function(self, cx, r, notice) {
  dd <- cx$dd()
  st <- dl_plot_state(r$rocPlot, function() {
    s <- plot_roc_state(dd)
    if (is.null(s)) return(NULL)
    s$xlab <- .("1 \u2212 specificity")
    s$ylab <- .("Sensitivity")
    s$caption <- jmvcore::format(.("Area under the ROC curve = {}"), format(round(s$area, 4), nsmall = 4))
    s
  })
  if (is.null(st)) {
    r$rocPlot$setVisible(FALSE)
    notice(jmvcore::NoticeType$INFO, .("The ROC curve is not drawn with probability weights: it is defined for unweighted data."))
  }
}

dl_counts <- function(self, fit, r, notice, info) {
  st <- dl_plot_state(r$countsPlot, function() {
    plot_counts_state(fit, xlab = .("Count"), ylab = .("Share of rows"), legend = c(.("Observed"), .("Predicted")))
  })
  if (is.null(st)) {
    r$countsPlot$setVisible(FALSE)
    notice(jmvcore::NoticeType$INFO, jmvcore::format(.("The plot of observed and predicted counts is not drawn: '{}' has values that are not whole numbers."),
                                                     info$depName))
  }
}

# The notes of a plot: as footnotes of its table, and as an INFO Notice for
# those that warn (a range beyond the data; Section 5.2)
dl_plot_notes <- function(self, table, notes, notice, kind = "margins") {
  for (nt in notes) {
    if (nt$code == "effect_not_identified") {
      table$setNote(nt$code, .("Some points set rows into a combination of levels with no observations, or move a variable that does not vary within units. They are not identified and are left out."),
                    init = FALSE)
      next
    }
    text <- dl_plot_text(self, nt)
    if (is.null(text)) next
    table$setNote(nt$code, text, init = FALSE)
    if (nt$code %in% c("grid_extrapolates", "effect_band_pointwise")) notice(jmvcore::NoticeType$INFO, text)
  }
}

# A plot not drawn: hidden with its table, and the reason as an INFO Notice
dl_plot_absent <- function(self, image, table, notes, notice, what, info) {
  image$setVisible(FALSE)
  table$setVisible(FALSE)
  for (nt in notes) {
    text <- switch(nt$code,
      cme_unused = if (what == "margins")
          .("The margins plot needs a covariate of the model on the horizontal axis, and in Lines by a factor or another covariate of the model, or nothing.")
        else .("The effect plot needs a focal variable and a moderator from the model, different from each other: choose them under Marginal Effects."),
      panel_no_levels = .("Taking first differences removes the levels, so there is no predicted level and the margins plot is not drawn. The effect plot does not depend on the level and is drawn."),
      NULL)
    if (!is.null(text)) {
      notice(jmvcore::NoticeType$INFO, text)
      return(invisible())
    }
  }
}

# The statistic of a Tobit-family plot, and whether it can be drawn (interval
# regression's last three need the Marginal Effects limits)
dl_plot_stat <- function(self, kind, opt, info, notice) {
  if (kind != "limreg") return(list(ok = TRUE, stats = NULL))
  s <- dl_get(self, opt)
  if (!is.null(info$validStats) && !(s %in% info$validStats)) {
    if (!isTRUE(info$limitsNoticed))
      notice(jmvcore::NoticeType$INFO, .("Tick Lower limit, Upper limit or both under Marginal Effects to see the effects on E(y), E(y | a < y < b) and Pr(a < y < b)."))
    return(list(ok = FALSE, stats = s))
  }
  list(ok = TRUE, stats = s)
}

dl_margins <- function(self, kind, cx, r, notice, info) {
  img <- r$marginsPlot
  tbl <- r$mpTable
  x <- dl_get(self, "mpVar")
  if (is.null(x)) {
    img$setVisible(FALSE)
    tbl$setVisible(FALSE)
    notice(jmvcore::NoticeType$INFO, .("Choose a covariate for the margins plot's horizontal axis."))
    return(invisible())
  }
  ps <- dl_plot_stat(self, kind, "mpStat", info, notice)
  if (!ps$ok) {
    img$setVisible(FALSE)
    tbl$setVisible(FALSE)
    return(invisible())
  }
  multi <- kind %in% c("ordreg", "mnreg")
  lines <- dl_get(self, "mpLines")
  custom <- identical(dl_get(self, "mpRange"), "custom")
  notes <- list()
  # values that cannot be read reject the analysis, as 1.1.0's moderator
  # values do (cme_value_unreadable; Section 5.2: "as 1.1.0's cmeValues")
  lv <- tryCatch(dl_num_values(self, dl_get(self, "mpLineValues")), raidermetrics_reject = function(e) e)
  if (inherits(lv, "raidermetrics_reject")) layer_stop(dl_reject_message(self, lv$code, lv$data))
  st <- dl_plot_state(img, function() {
    pc <- cx$pc(ps$stats)
    out <- plot_margins_state(pc, x, at = dl_get(self, "mpAt"), lines = lines, lineValues = lv,
                              range = if (custom) "custom" else "data", min = dl_get(self, "mpMin"), max = dl_get(self, "mpMax"),
                              xlab = x, ylab = if (kind == "limreg") info$plotLabels[[ps$stats]] else info$ylab, lineLabel = lines)
    notes <<- out$notes
    if (is.null(out$state)) return(NULL)
    s <- out$state
    s$notes <- out$notes
    s$scale_labels <- if (is.null(info$plotLabels)) NULL else unname(unlist(info$plotLabels[s$scales]))
    s
  }, flags = list(band = dl_on(self, "mpBand"), rug = dl_on(self, "mpRug"), panels = multi && dl_on(self, "mpPanels")))
  if (is.null(st)) {
    dl_plot_absent(self, img, tbl, notes, notice, "margins", info)
    return(invisible())
  }
  dl_plot_notes(self, tbl, st$notes, notice)
  if (dl_on(self, "mpTable")) dl_plot_table(self, tbl, st, x, if (is.null(lines)) NULL else lines, info)
  dl_action(self, "mpOpen", "margins", st, x, if (is.null(lines)) NULL else lines, info, notice)
}

dl_effect <- function(self, kind, cx, r, notice, info) {
  img <- r$effectPlot
  tbl <- r$epTable
  focal <- dl_get(self, "cmeFocal")
  mod <- dl_get(self, "cmeModerator")
  ps <- dl_plot_stat(self, kind, "epStat", info, notice)
  if (!ps$ok) {
    img$setVisible(FALSE)
    tbl$setVisible(FALSE)
    return(invisible())
  }
  custom <- identical(dl_get(self, "epRange"), "custom")
  notes <- list()
  st <- dl_plot_state(img, function() {
    pc <- cx$pc(ps$stats)
    on <- if (kind == "limreg") info$plotLabels[[ps$stats]] else info$effectOn
    out <- plot_effect_state(pc, focal, mod, range = if (custom) "custom" else "data", min = dl_get(self, "epMin"),
                             max = dl_get(self, "epMax"), xlab = if (is.null(mod)) "" else mod,
                             ylab = if (is.null(on)) jmvcore::format(.("Effect of {}"), focal) else jmvcore::format(.("Effect of {} on {}"), focal, on))
    notes <<- out$notes
    if (is.null(out$state)) return(NULL)
    s <- out$state
    s$notes <- out$notes
    s$scale_labels <- if (is.null(info$plotLabels)) NULL else unname(unlist(info$plotLabels[s$scales]))
    s
  }, flags = list(band = dl_on(self, "epBand")))
  if (is.null(st)) {
    dl_plot_absent(self, img, tbl, notes, notice, "effect", info)
    return(invisible())
  }
  dl_plot_notes(self, tbl, st$notes, notice, "effect")
  linename <- if (length(unique(st$rows$line)) > 1 || any(nzchar(st$rows$line))) focal else NULL
  if (dl_on(self, "epTable")) dl_plot_table(self, tbl, st, mod, linename, info)
  dl_action(self, "epOpen", "effect", st, mod, linename, info, notice, focal = focal)
}

# A table of plotted values (Section 5.7): the plot's rows exactly, read
# from its state
dl_plot_table <- function(self, tbl, st, xname, linename, info) {
  rows <- st$rows
  tbl$getColumn("x")$setTitle(xname)
  if (is.null(linename)) {
    tbl$getColumn("line")$setVisible(FALSE)
  } else {
    tbl$getColumn("line")$setTitle(linename)
  }
  for (i in seq_len(nrow(rows))) {
    rw <- rows[i, ]
    key <- paste(i)
    values <- list(line = rw$line, x = if (is.character(rw$x)) rw$x else rw$x,
                   eq = if (is.null(info$scaleLabels)) "" else info$scaleLabels[[rw$scale]])
    values <- c(values, if (rw$ok) list(est = rw$estimate, se = blank_cell(rw$se), lower = blank_cell(rw$lower), upper = blank_cell(rw$upper))
                else list(est = "", se = "", lower = "", upper = ""))
    tbl$addRow(rowKey = key, values = values)
  }
}

# ----------------------------------------------------------------- renders

# The render functions' wrappers: each reads only image$state (CLAUDE.md,
# "R code"; R/plot_render.R)
dl_render <- function(kind, image, theme = NULL, ggtheme = NULL, ...) {
  switch(kind,
    margins = plot_render_margins(image, theme = theme, ggtheme = ggtheme, ...),
    effect = plot_render_effect(image, theme = theme, ggtheme = ggtheme, ...),
    counts = plot_render_counts(image, theme = theme, ggtheme = ggtheme, ...),
    qq = plot_render_qq(image, theme = theme, ggtheme = ggtheme, ...),
    roc = plot_render_roc(image, theme = theme, ggtheme = ggtheme, ...),
    FALSE)
}

# The rejection message of the margins plot's line values, or NULL
dl_reject_message <- function(self, code, d) {
  switch(code,
    mp_value_unreadable = jmvcore::format(
      .("Under Plots, the line values must be numbers, but '{}' is not one. Enter numbers separated by commas or spaces, or leave the box empty for the defaults."),
      d$entry),
    NULL)
}

# ------------------------------------------------------- 1.4.0: the Actions

# Whether the analysis runs inside jamovi: OptionAction$perform() needs
# jamovi's session folder, which only jamovi sets, so in plain R
# .getSessionTemp() fails (IMPROVEMENTS_SPEC.md, Section 6.3)
dl_in_jamovi <- function(self) {
  tryCatch({
    self$.getSessionTemp()
    TRUE
  }, error = function(e) FALSE)
}

# Perform an Action: jamovi opens `df` as a new data set titled `title`. One
# helper, so that tests can replace it (Section 11.1)
dl_open_action <- function(self, name, df, title) {
  self$options$option(name)$perform(function(action) list(data = df, title = title))
}

# The Action beside a table of plotted values (Section 6): with the plot
# drawn and the option TRUE, the state's rows open as a data set inside
# jamovi; in plain R the call runs as without the option, with an INFO (W18).
# Nothing is recomputed: the rows are the image's state, as its table's
dl_action <- function(self, name, what, st, xname, linename, info, notice, focal = NULL) {
  if (!dl_on(self, name)) return(invisible())
  if (!dl_in_jamovi(self)) {
    notice(jmvcore::NoticeType$INFO, if (what == "margins")
      .("The plotted values open as a new data set only in jamovi. In R they are in the table of plotted values (mpTable = TRUE).")
      else .("The plotted values open as a new data set only in jamovi. In R they are in the table of plotted values (epTable = TRUE)."))
    return(invisible())
  }
  df <- dl_plot_data(self, what, st, xname, linename, info, focal)
  title <- jmvcore::format(if (what == "margins") .("Plotted values: Margins Plot, {}") else .("Plotted values: Effect Plot, {}"),
                           self$results$title)
  dl_open_action(self, name, df, title)
}

# A plot's data set (Section 6.2): the state's rows in their order, with Line
# (when the table has a line column), the axis variable, Outcome (Ordered and
# Multinomial), the estimate, its SE and interval, missing where a point is
# not identified; text as factors (Nominal), each column's description in the
# attribute jmv-desc (W17). A variable named as a fixed column takes the
# suffix " (variable)"
dl_plot_data <- function(self, what, st, xname, linename, info, focal = NULL) {
  rows <- st$rows
  ok <- rows$ok
  num <- function(v) {
    v <- as.numeric(v)
    v[!ok] <- NA_real_
    v
  }
  txt <- function(v) factor(as.character(v), levels = unique(as.character(v)))
  est <- if (what == "margins") .("Estimate") else .("Effect")
  fixed <- c(.("Outcome"), est, .("SE"), .("Lower"), .("Upper"))
  vname <- function(v) if (v %in% fixed) paste0(v, " (variable)") else v
  cols <- list()
  descs <- list()
  add <- function(name, values, desc) {
    cols[[name]] <<- values
    descs[[name]] <<- desc
  }
  if (!is.null(linename))
    add(vname(linename), txt(rows$line), if (what == "margins") jmvcore::format(.("Lines by {}"), linename)
        else jmvcore::format(.("Level of {}"), linename))
  add(vname(xname), if (is.character(rows$x) || is.factor(rows$x)) txt(rows$x) else as.numeric(rows$x),
      jmvcore::format(.("Horizontal axis: {}"), xname))
  if (!is.null(info$scaleLabels))
    add(.("Outcome"), txt(vapply(rows$scale, function(s) info$scaleLabels[[s]], "")),
        jmvcore::format(.("The category of {}"), info$depName))
  add(est, num(rows$estimate), if (what == "margins") jmvcore::format(.("The margin, {}"), st$ylab)
      else jmvcore::format(.("The effect of {}"), focal))
  add(.("SE"), num(rows$se), .("Delta-method standard error"))
  ci <- self$options$ciWidth
  add(.("Lower"), num(rows$lower), jmvcore::format(.("{}% confidence interval, lower bound"), ci))
  add(.("Upper"), num(rows$upper), jmvcore::format(.("{}% confidence interval, upper bound"), ci))
  df <- as.data.frame(cols, check.names = FALSE, stringsAsFactors = FALSE)
  for (nm in names(cols)) attr(df[[nm]], "jmv-desc") <- descs[[nm]]
  df
}

# ------------------------------------------------------- 1.4.0: the Outputs

dl_output_names <- c("predictOV", "residsOV", "probOV", "probsOV", "meanOV", "xbOV")

# The outcome's label in the columns' titles: ln(y) or asinh(y) with
# Transformation of the outcome (Section 15)
dl_dep_label <- function(dep, transform) {
  if (identical(transform, "log")) paste0("ln(", dep, ")") else if (identical(transform, "ihs")) paste0("asinh(", dep, ")") else dep
}

# One Output column (Section 5.5): the values in the spreadsheet rows `rows`
# (rownames(self$data)[fit$positions]), written only while the column is not
# filled. Its clearWith holds the fit's options (Section 5.2), so another
# option leaves the values as they are. The title and description are set at
# every run: a single column takes them from the element (its varTitle)
# whenever the analysis is created again, not from the stored results
dl_output1 <- function(self, name, rows, values, title, description) {
  if (!(name %in% self$results$itemNames) || !dl_on(self, name)) return(invisible())
  out <- self$results[[name]]
  out$setTitle(title)
  out$setDescription(description)
  if (!out$isNotFilled()) return(invisible())
  out$setRowNums(rows)
  out$setValues(as.numeric(values))
}

# One column per category (Section 5.7): keys "1" to "J", the titles and
# descriptions through set() (jmvcore 2.7.35's setTitle() with a key does
# nothing for an existing key), one row mapping for all the columns
dl_output_multi <- function(self, name, rows, values, titles, descriptions) {
  if (!(name %in% self$results$itemNames) || !dl_on(self, name)) return(invisible())
  out <- self$results[[name]]
  if (!out$isNotFilled()) return(invisible())
  keys <- as.character(seq_len(ncol(values)))
  out$set(keys, unname(titles), unname(descriptions), rep("continuous", length(keys)))
  out$setRowNums(rows)
  for (j in seq_along(keys)) out$setValues(as.numeric(values[, j]), key = keys[j])
}

# The Output columns of every analysis (Section 5.4), from the estimator's
# per-row values and positions (hard rule 6); titles and descriptions W3 to
# W11. Called last in dl_run(), so a rejection writes nothing
dl_run_outputs <- function(self, kind, fit, data, args, notice, info) {
  on <- Filter(function(n) n %in% self$results$itemNames && dl_on(self, n), dl_output_names)
  if (length(on) == 0) return(invisible())
  an <- self$results$title
  rows <- rownames(self$data)[fit$positions]
  if (kind == "panel") return(dl_outputs_panel(self, fit, args, rows, an, notice))
  dep <- args$dep
  if (kind %in% c("ordreg", "mnreg")) {
    cats <- as.character(fit$fit$categories)
    dl_output_multi(self, "probsOV", rows, fit$fitted,
                    vapply(cats, function(k) jmvcore::format(.("Predicted probability of {} ({})"), k, dep), ""),
                    vapply(cats, function(k) jmvcore::format(.("{}: the predicted probability that {} is {}"), an, dep, k), ""))
    return(invisible())
  }
  if (kind == "ols") {
    y <- dl_dep_label(dep, args$depTransform)
    dl_output1(self, "predictOV", rows, fit$fitted, jmvcore::format(.("Predicted values ({})"), y),
               jmvcore::format(.("{}: the fitted values x\u2032b, on the scale of {}"), an, y))
    dl_output1(self, "residsOV", rows, fit$residuals, jmvcore::format(.("Residuals ({})"), y),
               jmvcore::format(.("{}: the residuals, {} minus the fitted value"), an, y))
  } else if (kind == "fracreg") {
    dl_output1(self, "predictOV", rows, fit$fitted, jmvcore::format(.("Predicted values ({})"), dep),
               jmvcore::format(.("{}: the predicted mean, G(x\u2032b)"), an))
    # the residual from the outcome as converted for the fit (Section 5.4)
    dl_output1(self, "residsOV", rows, as.numeric(data[[dep]][fit$positions]) - fit$fitted,
               jmvcore::format(.("Residuals ({})"), dep), jmvcore::format(.("{}: the residuals, {} minus the predicted mean"), an, dep))
  } else if (kind == "binreg") {
    ev <- as.character(fit$fit$event$level)
    dl_output1(self, "probOV", rows, fit$fitted, jmvcore::format(.("Predicted probability of {} ({})"), ev, dep),
               jmvcore::format(.("{}: the predicted probability that {} is {}"), an, dep, ev))
  } else if (kind == "count") {
    desc <- if (isTRUE(args$zeroInflated)) jmvcore::format(.("{}, zero-inflated: the expected count, (1 \u2212 \u03c0)\u03bc"), an)
      else if (!is.null(args$offset)) jmvcore::format(.("{}: the expected count, exp(x\u2032b + offset)"), an)
      else if (!is.null(args$exposure)) jmvcore::format(.("{}: the expected count, exp(x\u2032b), at the row's exposure"), an)
      else jmvcore::format(.("{}: the expected count, exp(x\u2032b)"), an)
    dl_output1(self, "meanOV", rows, fit$fitted, jmvcore::format(.("Predicted mean ({})"), dep), desc)
  } else if (kind == "limreg") {
    title <- if (args$model != "interval") jmvcore::format(.("Linear prediction ({})"), dep)
      else if (!is.null(args$bracketCode)) jmvcore::format(.("Linear prediction ({})"), args$bracketCode)
      else jmvcore::format(.("Linear prediction ({}, {})"), args$lowerBound, args$upperBound)
    desc <- if (args$model == "truncated") jmvcore::format(.("{}: x\u2032b, the mean of the outcome without truncation"), an)
      else jmvcore::format(.("{}: x\u2032b, the mean of the latent outcome"), an)
    dl_output1(self, "xbOV", rows, fit$fitted, title, desc)
  }
  invisible()
}

# Panel Regression's columns (Section 5.4, D-3, D-9): the pooled, FE and RE
# estimators' linear prediction and residuals; between and first differences
# have no value per row, so the columns are left without values, with an
# INFO (W12)
dl_outputs_panel <- function(self, fit, args, rows, an, notice) {
  est <- args$estimator
  y <- dl_dep_label(args$dep, args$depTransform)
  if (!(est %in% c("pooled", "fe", "re"))) {
    notice(jmvcore::NoticeType$INFO,
           .("Linear prediction and residuals are saved for the pooled, fixed-effects and random-effects estimators only, so the columns are left empty."))
    # the columns keep their titles, with no values
    for (nm in c("xbOV", "residsOV")) {
      if (dl_on(self, nm))
        self$results[[nm]]$setTitle(jmvcore::format(if (nm == "xbOV") .("Linear prediction ({})") else .("Residuals ({})"), y))
    }
    return(invisible())
  }
  e <- switch(est, pooled = .("Pooled OLS"), fe = .("Fixed effects (within)"), re = .("Random effects (GLS)"))
  dl_output1(self, "xbOV", rows, fit$fitted, jmvcore::format(.("Linear prediction ({})"), y),
             if (est == "fe") jmvcore::format(.("{}, {}: x\u2032b, with the average of the unit intercepts"), an, e)
             else jmvcore::format(.("{}, {}: x\u2032b"), an, e))
  dl_output1(self, "residsOV", rows, fit$residuals, jmvcore::format(.("Residuals ({})"), y),
             if (est == "pooled") jmvcore::format(.("{}, {}: {} minus x\u2032b"), an, e, y)
             else jmvcore::format(.("{}, {}: {} minus x\u2032b and the unit's effect"), an, e, y))
  invisible()
}
