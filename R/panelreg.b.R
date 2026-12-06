# panelreg.b.R
#
# The jamovi binding for the panel regression analysis (PANEL_SPEC.md,
# Section 3). It handles options and results only, through the layer in
# R/panelreg_layer.R: panelreg_layer_init() and panelreg_layer_run().
# Estimation is panelreg_fit() in R/panelreg_fit.R (CLAUDE.md, hard rule 6).

panelregClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "panelregClass",
    inherit = panelregBase,
    private = list(
        .init = function() {
            panelreg_layer_init(self)
        },

        .run = function() {
            panelreg_layer_run(self, private$.weightsStatus)
        },

        # 1.2.0's plots: drawn only from the stored state (R/plot_render.R)
        .marginsPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("margins", image, theme, ggtheme, ...),
        .effectPlot = function(image, theme = NULL, ggtheme = NULL, ...) dl_render("effect", image, theme, ggtheme, ...),

        # Syntax mode: the estimator always written, the variables quoted
        # (panelreg_layer_sourcify()); the rest is left to jmvcore, which
        # leaves out options at their defaults
        .sourcifyOption = function(option) {
            source <- panelreg_layer_sourcify(self, option)
            if (!is.null(source))
                return(source)
            super$.sourcifyOption(option)
        })
)
