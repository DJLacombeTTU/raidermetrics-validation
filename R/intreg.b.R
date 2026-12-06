# intreg.b.R
#
# The jamovi binding for the interval regression analysis (TOBIT_SPEC.md,
# Section 3, "Interval Regression (I1)"). It handles options and results
# only, through the layer it shares with Tobit and truncated regression:
# limreg_layer_init() and limreg_layer_run() in R/limreg_layer.R, with the
# model "interval". Estimation is limreg_fit() in R/limreg_fit.R (CLAUDE.md,
# hard rule 6).

intregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "intregClass",
    inherit = intregBase,
    private = list(
        .init = function() {
            limreg_layer_init(self, "interval")
        },

        .run = function() {
            limreg_layer_run(self, "interval", private$.weightsStatus)
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        # Syntax mode: the margins' limits written with their checkboxes,
        # variables quoted (limreg_layer_sourcify_interval()); the rest is
        # left to jmvcore, which leaves out options at their defaults
        .sourcifyOption = function(option) {
            source <- limreg_layer_sourcify_interval(self, option)
            if (!is.null(source))
                return(source)
            super$.sourcifyOption(option)
        })
)
