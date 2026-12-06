// ordreg.js
//
// Event handlers for the Ordered Regression options panel (ORDINAL_SPEC.md,
// Section 3). The Vary across thresholds box takes its variables from a
// Supplier that lists the model's predictors, Covariates then Factors, as
// jmv's analyses fill a supplier from their model (modelSupplier_updated in
// jmv's anova). A variable removed from Covariates or Factors is removed from
// Vary across thresholds too, with utils.checkValue() as jmv uses it for a
// list option (depth true, which checkValue() reads as 1). Headless and
// syntax calls have no panel, so ordreg.b.R also rejects a Vary variable that
// is in neither box.
//
// The panel is jus 3.0: jamovi takes the handlers from this file, named
// <control>_<event> (view_updated for the panel itself), and gives them the
// helpers as utils.
//
// From 1.1.0 the handlers shared by the 1.1.0 panels (terms_helper.js;
// INTERACTIONS_SPEC.md, Section 6.2) run first on the same events: they keep
// the Model Builder, the transformation rows and the conditional effects'
// variables in step with Covariates and Factors.
//
// From 1.3.0 (EXTENSIONS_SPEC.md, Section 5.2) the Vary across thresholds
// (terms) box takes its terms from a second Supplier, listing the products
// and squares of Model Terms (the entries with two names) in their order,
// and is kept to them with utils.checkValue() and FormatDef.term, so a term
// removed from Model Terms leaves it too. ordreg_fit() rejects an entry that
// is not a product or square of the model (vary_term_not_in_model,
// vary_term_main) for headless and syntax calls.

const terms = require('./terms_helper').handlers();

module.exports = Object.assign({}, terms, {

    view_updated: function(ui) {
        terms.view_updated(ui);
        updateVarySupplier(ui);
        updateVaryTermsSupplier(ui);
    },

    covs_changed: function(ui) {
        terms.covs_changed(ui);
        updateVarySupplier(ui);
        updateVaryTermsSupplier(ui);
    },

    factors_changed: function(ui) {
        terms.factors_changed(ui);
        updateVarySupplier(ui);
        updateVaryTermsSupplier(ui);
    },

    modelTerms_changed: function(ui) {
        updateVaryTermsSupplier(ui);
    },

    varySupplier_updated: function(ui) {
        updateVarySupplier(ui);
    },

    varySupplier_changed: function(ui) {
        let values = utils.itemsToValues(ui.varySupplier.value());
        utils.checkValue(ui.vary, true, values, FormatDef.variable);
    },

    varyTermsSupplier_updated: function(ui) {
        updateVaryTermsSupplier(ui);
    },

    varyTermsSupplier_changed: function(ui) {
        let values = utils.itemsToValues(ui.varyTermsSupplier.value());
        utils.checkValue(ui.varyTerms, true, values, FormatDef.term);
    }
});

// The model's predictors as the Supplier's items, and Vary across
// thresholds kept to them
let updateVarySupplier = function(ui) {
    let variableList = utils.clone(ui.covs.value(), []);
    variableList = variableList.concat(utils.clone(ui.factors.value(), []));
    ui.varySupplier.setValue(utils.valuesToItems(variableList, FormatDef.variable));
    utils.checkValue(ui.vary, true, variableList, FormatDef.variable);
};

// The model's products and squares (the terms with two names) as the second
// Supplier's items, and Vary across thresholds (terms) kept to them
let updateVaryTermsSupplier = function(ui) {
    if ( ! ui.varyTermsSupplier)
        return;
    let termList = utils.clone(ui.modelTerms.value(), []).filter(t => Array.isArray(t) && t.length === 2);
    ui.varyTermsSupplier.setValue(utils.valuesToItems(termList, FormatDef.term));
    utils.checkValue(ui.varyTerms, true, termList, FormatDef.term);
};
