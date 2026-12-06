// terms_helper.js
//
// The shared handlers of the 1.1.0 options panels (INTERACTIONS_SPEC.md,
// Section 6.2; OD-16 (a)), modeled on jmv's linreg.js. Each analysis's own
// file (jamovi/js/<analysis>.js) requires this one; the jamovi compiler
// copies jamovi/js to build/js and browserify bundles the two together.
// With jus 3.0 jamovi calls the handlers by name (<control>_<event>) and
// provides utils and FormatDef as globals, as for ordreg.js.
//
// From 1.3.0 (EXTENSIONS_SPEC.md, Section 4.2) it serves a list of Model
// Builders, each a supplier, a terms list and its variable boxes: the count
// model's (modelSupplier, modelTerms; covs and factors) in every analysis,
// and in Poisson and Negative Binomial Regression the inflation model's
// (inflModelSupplier, inflModelTerms; inflCovs and inflFactors). A builder
// whose controls are absent is skipped. They keep, as the boxes change:
//   - each builder's supplier listing its boxes' variables;
//   - each builder's terms: a removed variable's terms dropped, an added
//     variable appended as a main effect. With no terms yet (a new
//     analysis, or a file saved before the builder existed) the main effects
//     are set. jamovi's View of jus 2.0 had findChanges() for the
//     comparison; jus 3.0's utils has none, so the previous variables are
//     kept here, per panel and builder, from the panel's first update (so
//     opening a file changes nothing it saved);
//   - one transformation row per covariate (transforms): Covariates in box
//     order, then the Inflation covariates that are not Covariates (D-3); an
//     existing row kept, a new one "none";
//   - the conditional effects' supplier (cmeSupplier) and, from 1.2.0, the
//     margins plot's (mpSupplier) listing the count model's variables, then
//     the inflation-only ones (D-4); the focal variable and the moderator,
//     the margins plot's axis and Lines by (mpVar, mpLines), cleared when
//     their variable leaves both.
// Headless and syntax calls have no panel: the .b.R and the engine accept
// NULL terms (the main effects) and NULL or "none" transformations.

const previous = new WeakMap();

const BUILDERS = [
    { supplier: 'modelSupplier', terms: 'modelTerms', covs: 'covs', factors: 'factors' },
    { supplier: 'inflModelSupplier', terms: 'inflModelTerms', covs: 'inflCovs', factors: 'inflFactors' }
];

const boxValues = function(ui, name) {
    return ui[name] ? utils.clone(ui[name].value(), []) : [];
};

const builderVars = function(ui, b) {
    return boxValues(ui, b.covs).concat(boxValues(ui, b.factors));
};

const modelVars = function(ui) {
    return builderVars(ui, BUILDERS[0]);
};

// The count model's variables, then the inflation-only ones
const allVars = function(ui) {
    let vars = modelVars(ui);
    for (let v of builderVars(ui, BUILDERS[1])) {
        if ( ! vars.includes(v))
            vars.push(v);
    }
    return vars;
};

const fillSuppliers = function(ui) {
    for (let b of BUILDERS) {
        if (ui[b.supplier])
            ui[b.supplier].setValue(utils.valuesToItems(builderVars(ui, b), FormatDef.variable));
    }
    let vars = allVars(ui);
    if (ui.cmeSupplier)
        ui.cmeSupplier.setValue(utils.valuesToItems(vars, FormatDef.variable));
    if (ui.mpSupplier)
        ui.mpSupplier.setValue(utils.valuesToItems(vars, FormatDef.variable));
};

const isMain = function(term, v) {
    return Array.isArray(term) && term.length === 1 && term[0] === v;
};

const updateTerms = function(ui, b, first) {
    if ( ! ui[b.terms] || ! ui[b.covs])
        return;
    let vars = builderVars(ui, b);
    let store = previous.get(ui);
    if ( ! store) {
        store = {};
        previous.set(ui, store);
    }
    let prev = b.terms in store ? store[b.terms] : null;
    store[b.terms] = vars;
    let terms = ui[b.terms].value();
    if (terms === null || terms === undefined) {
        ui[b.terms].setValue(vars.map(v => [v]));
        return;
    }
    if (first || prev === null)
        return;
    let removed = prev.filter(v => ! vars.includes(v));
    let added = vars.filter(v => ! prev.includes(v));
    if (removed.length === 0 && added.length === 0)
        return;
    let out = utils.clone(terms, []).filter(t => t !== null && ! t.some(v => removed.includes(v)));
    for (let a of added) {
        if ( ! out.some(t => isMain(t, a)))
            out.push([a]);
    }
    ui[b.terms].setValue(out);
};

const updateTransforms = function(ui) {
    if ( ! ui.transforms)
        return;
    let covs = boxValues(ui, 'covs');
    for (let v of boxValues(ui, 'inflCovs')) {
        if ( ! covs.includes(v))
            covs.push(v);
    }
    let cur = utils.clone(ui.transforms.value(), []);
    let rows = covs.map(c => {
        let found = cur.find(r => r !== null && r.var === c);
        return found ? found : { var: c, fn: 'none' };
    });
    if (JSON.stringify(rows) !== JSON.stringify(cur))
        ui.transforms.setValue(rows);
};

const updateCme = function(ui) {
    let vars = allVars(ui);
    for (let name of ['cmeFocal', 'cmeModerator', 'mpVar', 'mpLines']) {
        if ( ! ui[name])
            continue;
        let v = ui[name].value();
        if (v !== null && v !== undefined && ! vars.includes(v))
            ui[name].setValue(null);
    }
};

const update = function(ui, first) {
    fillSuppliers(ui);
    for (let b of BUILDERS)
        updateTerms(ui, b, first);
    updateTransforms(ui);
    updateCme(ui);
};

// The handlers an analysis's file exports, alone or merged with its own
const handlers = function() {
    return {
        view_updated: function(ui) { update(ui, true); },
        covs_changed: function(ui) { update(ui, false); },
        factors_changed: function(ui) { update(ui, false); },
        modelSupplier_updated: function(ui) { fillSuppliers(ui); },
        cmeSupplier_updated: function(ui) { fillSuppliers(ui); },
        mpSupplier_updated: function(ui) { fillSuppliers(ui); }
    };
};

// With the inflation model's builder (Poisson and Negative Binomial
// Regression only): the shared handlers and those of its boxes and supplier
const inflationHandlers = function() {
    return Object.assign(handlers(), {
        inflCovs_changed: function(ui) { update(ui, false); },
        inflFactors_changed: function(ui) { update(ui, false); },
        inflModelSupplier_updated: function(ui) { fillSuppliers(ui); }
    });
};

module.exports = { handlers: handlers, inflationHandlers: inflationHandlers, update: update, fillSuppliers: fillSuppliers,
                   modelVars: modelVars };
