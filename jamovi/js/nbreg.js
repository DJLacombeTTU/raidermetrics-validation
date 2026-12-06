// nbreg.js
//
// Event handlers for the Negative Binomial Regression options panel (INTERACTIONS_SPEC.md,
// Section 6.2): those shared by the 1.1.0 panels, in terms_helper.js, which
// keep the Model Builder, the transformation rows and the conditional
// effects' variables in step with the Covariates and Factors boxes. From
// 1.3.0 (EXTENSIONS_SPEC.md, Section 4.2) they also keep the inflation
// model's builder in step with the Inflation covariates and Inflation
// factors boxes, and add the inflation-only covariates' transformation rows.

module.exports = require('./terms_helper').inflationHandlers();
