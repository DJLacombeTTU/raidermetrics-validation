# test-image-clearwith.R
#
# 1.4.0, phase U4 (IMPROVEMENTS_SPEC.md, Sections 9.2 to 9.4; decision 10,
# D-6 (a), D-7 (a)): every image's clearWith, read from the results object the
# generated header builds (private$.clearWith, the anchors expanded):
#   1. every image's list holds its analysis's fit options, the options of
#      its *_fit() call that change the fit or its sample (Section 5.2): a
#      plot's state is computed from the fit, so an image whose list lacked
#      one kept a stale picture when it changed (the counts plot from 1.2.0
#      to 1.3.0; the Q-Q plot and the ROC curve with a cluster variable that
#      has missing values);
#   2. every margins, effect and counts image's list holds its table's (the
#      plot draws that table's values: mpTable, epTable, freqTable). The Q-Q
#      plot and the ROC curve are checked by 1 only: their tables' lists
#      hold the tables' own options (normTests; ciWidth), which the plots do
#      not read (D-7).
# The fit options are also the Output columns' clearWith (Section 5.2), which
# is checked against the same lists.

ic_fit <- list(
  ols = c("dep", "depTransform", "covs", "modelTerms", "transforms", "factors", "seType", "cluster", "weights"),
  binreg = c("dep", "eventLevel", "covs", "modelTerms", "transforms", "factors", "link", "seType", "cluster", "weights"),
  fracreg = c("dep", "covs", "modelTerms", "transforms", "factors", "link", "seType", "cluster", "weights"),
  ordreg = c("dep", "covs", "modelTerms", "transforms", "factors", "vary", "varyTerms", "link", "seType", "cluster", "weights"),
  mnreg = c("dep", "covs", "modelTerms", "transforms", "factors", "link", "seType", "cluster", "weights"),
  poissonreg = c("dep", "covs", "modelTerms", "transforms", "factors", "exposure", "offset", "seType", "cluster", "weights",
                 "zeroInflated", "inflCovs", "inflFactors", "inflModelTerms", "inflLink"),
  nbreg = c("dep", "covs", "modelTerms", "transforms", "factors", "exposure", "offset", "seType", "cluster", "weights",
            "zeroInflated", "inflCovs", "inflFactors", "inflModelTerms", "inflLink"),
  tobitreg = c("dep", "covs", "modelTerms", "transforms", "factors", "lowerOn", "lower", "upperOn", "upper", "seType", "cluster", "weights"),
  truncatedreg = c("dep", "covs", "modelTerms", "transforms", "factors", "lowerOn", "lower", "upperOn", "upper", "seType", "cluster", "weights"),
  intreg = c("boundsMode", "lowerBound", "upperBound", "bracketCode", "cutPoints", "bracketLowOpen", "bracketHighOpen", "covs", "modelTerms",
             "transforms", "factors", "seType", "cluster", "weights"),
  panelreg = c("dep", "depTransform", "unit", "time", "covs", "modelTerms", "transforms", "factors", "estimator", "timeEffects", "mundlak",
               "seType", "weights"))

ic_outputs <- list(ols = c("predictOV", "residsOV"), binreg = "probOV", fracreg = c("predictOV", "residsOV"), ordreg = "probsOV",
                   mnreg = "probsOV", poissonreg = "meanOV", nbreg = "meanOV", tobitreg = "xbOV", truncatedreg = "xbOV", intreg = "xbOV",
                   panelreg = c("xbOV", "residsOV"))

ic_results <- function(an) {
  o <- get(paste0(an, "Options"))$new()
  get(paste0(an, "Results"))$new(options = o)
}
ic_cw <- function(el) unlist(el$.__enclos_env__$private$.clearWith)

test_that("every image's clearWith holds its analysis's fit options, and the plots of a table hold its list (Section 9.4)", {
  n_img <- 0L
  for (an in names(ic_fit)) {
    r <- ic_results(an)
    imgs <- Filter(function(it) inherits(it, "Image"), r$items)
    for (img in imgs) {
      n_img <- n_img + 1L
      cw <- ic_cw(img)
      expect_true(all(ic_fit[[an]] %in% cw), label = paste(an, img$name, "lacks", paste(setdiff(ic_fit[[an]], cw), collapse = ", ")))
      tab <- switch(img$name, marginsPlot = "mpTable", effectPlot = "epTable", countsPlot = "freqTable", NULL)
      if (!is.null(tab)) {
        tcw <- ic_cw(r[[tab]])
        expect_true(all(tcw %in% cw), label = paste(an, img$name, "lacks", tab, "'s", paste(setdiff(tcw, cw), collapse = ", ")))
      }
    }
    # the Output columns: exactly the fit options (Section 5.2)
    for (nm in ic_outputs[[an]]) expect_setequal(ic_cw(r[[nm]]), ic_fit[[an]])
  }
  # Section 9.2's 27 images
  expect_identical(n_img, 27L)
})

test_that("the three images 1.4.0 fixes: the counts plot (decision 10), the Q-Q plot and the ROC curve (D-6)", {
  for (an in c("poissonreg", "nbreg")) expect_setequal(ic_cw(ic_results(an)$countsPlot), ic_fit[[an]])
  expect_true(all(c("seType", "cluster") %in% ic_cw(ic_results("ols")$qqPlot)))
  expect_true(all(c("seType", "cluster") %in% ic_cw(ic_results("binreg")$rocPlot)))
})
