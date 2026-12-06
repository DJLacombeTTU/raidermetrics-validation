# test-terms-guards.R
#
# The folded-in guards of 1.1.0 (INTERACTIONS_SPEC.md, Sections 5.1 and 5.2;
# phase X4), the estimator side (X6 adds the check of rejectInf: false in
# every .a.yaml and the Notices' wording):
#   - an infinite value (+Inf or -Inf) in any variable an analysis uses is
#     treated as missing before listwise deletion, with the INFO
#     infinite_as_missing naming the variable and the number of rows, and
#     rows_dropped counting every row dropped: the outcome, a covariate, a
#     factor coded by numbers, the weight, the cluster variable, the
#     exposure and the offset, the panel's time, in every analysis;
#   - interval bounds: -Inf in a lower bound and +Inf in an upper bound are
#     open, with the INFO; +Inf in a lower bound or -Inf in an upper bound is
#     rejected (interval_bound_infinite);
#   - Poisson with a non-integer outcome: fitted, with the INFO
#     dep_not_integer; NB2, ZIP and ZINB refuse it (1.0.0's rule, unchanged).

# Put Inf (or -Inf) in rows `rows` of column v
with_inf <- function(d, v, rows = 1:2, sign = c(1, -1)) {
  d[[v]][rows] <- rep_len(sign, length(rows)) * Inf
  d
}
inf_note <- function(fit, v) {
  n <- Filter(function(x) x$code == "infinite_as_missing" && identical(x$data$variable, v), fit$notes)
  if (length(n)) n[[1]]$data$n else NA_integer_
}

test_that("an infinite value is treated as missing in every variable of the cross-sectional analyses", {
  d <- terms_read_data("binary")
  d$f9 <- as.numeric(d$f1)
  base <- binreg_fit(d, "ybin", c("x1", "x2"), "f1")
  for (v in c("ybin", "x1", "f9", "w", "cluster_id")) {
    di <- with_inf(d, v)
    fit <- binreg_fit(di, "ybin", c("x1", "x2"), if (v == "f9") "f9" else "f1", seType = if (v %in% c("w", "cluster_id")) "cluster" else "oim",
                      cluster = if (v %in% c("w", "cluster_id")) "cluster_id", weights = if (v == "w") "w")
    expect_identical(inf_note(fit, v), 2L, info = v)
    expect_identical(fit$fit$n, nrow(d) - 2L, info = v)
    expect_identical(get_note(fit, "rows_dropped")$data$n, 2L, info = v)
  }
  expect_false("infinite_as_missing" %in% note_codes(base))
  # the other cross-sectional analyses, through the shared sample
  dl <- terms_read_data("ols")
  expect_identical(inf_note(ols_fit(with_inf(dl, "y"), "y", c("x1", "x2"), "f1"), "y"), 2L)
  expect_identical(inf_note(ols_fit(with_inf(dl, "x2"), "y", c("x1", "x2"), "f1"), "x2"), 2L)
  df <- terms_read_data("fractional")
  expect_identical(inf_note(fracreg_fit(with_inf(df, "yfrac"), "yfrac", c("x1", "x2"), "f1"), "yfrac"), 2L)
  dor <- terms_read_data("ordinal")
  expect_identical(inf_note(ordreg_fit(with_inf(dor, "yord"), "yord", c("x1", "x2"), "f1"), "yord"), 2L)
  dm <- terms_read_data("multinomial")
  expect_identical(inf_note(mnreg_fit(with_inf(dm, "x1"), "ymn", c("x1", "x2"), "f1", baseLevel = "1"), "x1"), 2L)
  dt <- terms_read_data("tobit")
  expect_identical(inf_note(limreg_fit(with_inf(dt, "x1"), "ycens", c("x1", "x2"), "f1", lower = 0, upper = 4), "x1"), 2L)
})

test_that("an infinite count outcome, exposure or offset is treated as missing; Poisson, NB2 and zero inflation", {
  d <- terms_read_data("count")
  d$lnm <- log(d$months)
  for (model in c("poisson", "nb2")) {
    expect_identical(inf_note(countreg_fit(with_inf(d, "ycnt", 1, 1), "ycnt", c("x1", "x2"), "f1", model = model), "ycnt"), 1L)
    expect_identical(inf_note(countreg_fit(with_inf(d, "months", 1, 1), "ycnt", c("x1", "x2"), "f1", exposure = "months",
                                           model = model), "months"), 1L)
    fo <- countreg_fit(with_inf(d, "lnm", 1:3), "ycnt", c("x1", "x2"), "f1", offset = "lnm", model = model)
    expect_identical(inf_note(fo, "lnm"), 3L)
    expect_identical(fo$fit$n, nrow(d) - 3L)
  }
  dz <- terms_read_data("zi")
  fz <- countreg_fit(with_inf(dz, "x2"), "yzi", c("x1", "x2"), "f1", zeroInflated = TRUE, inflCovs = "x2")
  expect_identical(inf_note(fz, "x2"), 2L)
})

test_that("the panel's time and its other variables: an infinite value is treated as missing", {
  d <- terms_read_data("panel")
  for (v in c("t", "y", "x1", "w")) {
    di <- with_inf(d, v, 3)
    fit <- panelreg_fit(di, "y", "id", "t", c("x1", "x2"), "f1", estimator = "pooled", weights = if (v == "w") "w")
    expect_identical(inf_note(fit, v), 1L, info = v)
    expect_identical(fit$fit$n, nrow(d) - 1L, info = v)
  }
})

test_that("interval bounds: -Inf below and +Inf above are open; +Inf below or -Inf above is rejected", {
  d <- terms_read_data("interval")
  lo_open <- which(!is.na(d$ylo))[1:2]
  hi_open <- which(!is.na(d$yhi))[1:2]
  di <- d
  di$ylo[lo_open] <- -Inf
  di$yhi[hi_open] <- Inf
  fit <- limreg_fit(di, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "ylo", upperBound = "yhi")
  expect_identical(inf_note(fit, "ylo"), 2L)
  expect_identical(inf_note(fit, "yhi"), 2L)
  # the same fit as with those bounds missing
  dn <- d
  dn$ylo[lo_open] <- NA
  dn$yhi[hi_open] <- NA
  fn <- limreg_fit(dn, NULL, c("x1", "x2"), "f1", model = "interval", lowerBound = "ylo", upperBound = "yhi")
  expect_identical(fit$coefs$estimate, fn$coefs$estimate)
  # a lower bound of +Inf, an upper bound of -Inf: rejected, naming the bound
  dl <- d
  dl$ylo[lo_open] <- Inf
  r <- expect_reject(limreg_fit(dl, NULL, "x1", model = "interval", lowerBound = "ylo", upperBound = "yhi"), "interval_bound_infinite")
  expect_identical(r$data, list(variable = "ylo", bound = "lower", n = 2L))
  du <- d
  du$yhi[hi_open[1]] <- -Inf
  r <- expect_reject(limreg_fit(du, NULL, "x1", model = "interval", lowerBound = "ylo", upperBound = "yhi"), "interval_bound_infinite")
  expect_identical(r$data, list(variable = "yhi", bound = "upper", n = 1L))
})

test_that("Poisson fits a non-integer outcome with the INFO; NB2, ZIP and ZINB refuse it", {
  d <- terms_read_data("count")
  fp <- countreg_fit(d, "ynonint", c("x1", "x2"), "f1", exposure = "months")
  expect_identical(get_note(fp, "dep_not_integer")$data$n, sum(d$ynonint != floor(d$ynonint)))
  expect_reject(countreg_fit(d, "ynonint", c("x1", "x2"), "f1", model = "nb2"), "dep_not_integer")
  expect_reject(countreg_fit(d, "ynonint", c("x1", "x2"), "f1", zeroInflated = TRUE, inflCovs = "x2"), "dep_not_integer")
  expect_reject(countreg_fit(d, "ynonint", c("x1", "x2"), "f1", model = "nb2", zeroInflated = TRUE, inflCovs = "x2"),
                "dep_not_integer")
})

# jamovi's option check refuses a variable with an infinite value before the
# analysis runs unless the option says rejectInf: false (Section 5.1), so
# every Variable and Variables option of every analysis says it, the
# transformation rows' variable included. Read from the files as text: each
# option is a block from its "- name:" line, and a block whose own type is
# Variable or Variables has rejectInf: false at the same indentation
test_that("every Variable and Variables option of every .a.yaml has rejectInf: false", {
  files <- list.files(file.path(testthat::test_path(), "..", "..", "jamovi"), pattern = "[.]a[.]yaml$", full.names = TRUE)
  expect_length(files, 11)
  for (f in files) {
    lines <- readLines(f, warn = FALSE)
    starts <- grep("^\\s*- name:", lines)
    n_var <- 0
    for (i in seq_along(starts)) {
      end <- if (i < length(starts)) starts[i + 1] - 1 else length(lines)
      ind <- nchar(sub("- name:.*$", "", lines[starts[i]])) + 2
      key <- function(k) paste0("^", strrep(" ", ind), k, ":\\s*")
      block <- lines[starts[i]:end]
      type <- sub(key("type"), "", grep(key("type"), block, value = TRUE))
      if (length(type) && trimws(type[1]) %in% c("Variable", "Variables")) {
        n_var <- n_var + 1
        expect_true(any(grepl(paste0(key("rejectInf"), "false\\s*$"), block)),
                    info = paste(basename(f), sub("^\\s*- name:\\s*", "", lines[starts[i]])))
      }
    }
    expect_gte(n_var, 4)
  }
})
