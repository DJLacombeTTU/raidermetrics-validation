# poissonreg.b.R
#
# The jamovi binding for the Poisson regression analysis (COUNT_SPEC.md,
# Section 3; design A of C1-Q1). It handles options and results only, through
# the layer it shares with the negative binomial analysis (R/nbreg.b.R):
# countreg_layer_init() and countreg_layer_run() in R/countreg_layer.R, with
# the model "poisson". Estimation is countreg_fit() in R/countreg_fit.R
# (CLAUDE.md, hard rule 6).

poissonregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "poissonregClass",
    inherit = poissonregBase,
    private = list(
        .init = function() {
            countreg_layer_init(self, "poisson")
        },

        .run = function() {
            countreg_layer_run(self, "poisson", private$.weightsStatus)
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),
        .countsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("counts", image, theme, ggtheme, ...),

        # Syntax mode: seType always written, inflLink with the zero-inflated
        # model, variables quoted (countreg_layer_sourcify()); the rest is left
        # to jmvcore, which leaves out options at their defaults
        .sourcifyOption = function(option) {
            source <- countreg_layer_sourcify(option, self$options)
            if (!is.null(source))
                return(source)
            source <- tl_sourcify(self, option)
            if (!is.null(source))
                return(source)
            super$.sourcifyOption(option)
        })
)
