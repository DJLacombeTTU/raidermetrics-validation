// lib/unrequested.mjs
//
// C, the runner's check of unrequested option changes from the panel
// (IMPROVEMENTS_SPEC.md, Section 8.1). It moves into the runner the rule of
// detect_moves.py, the check the 1.3.0 gate's run 4 ran after every item
// file, after run 3's 28.14 fracreg item 19, step 1, where the panel sent a
// second move into Factors (fr1) that the runner never made
// (EXTENSIONS_SPEC.md, Section 16.9; CLAUDE.md, "UI suite", "An unrequested
// second move").
//
// A user change from the panel is an onOptionsChanged message from an
// analysis's options panel to the main window (lib/messages.mjs logs each,
// with the options it carries) that carries an option the module's
// JavaScript never writes. The JavaScript (jamovi/js/terms_helper.js and
// ordreg.js) writes only the suppliers (names ending Supplier), modelTerms,
// inflModelTerms, transforms, and cmeFocal, cmeModerator, mpVar and mpLines
// set to null; varyTerms is set aside with them, as detect_moves.py did.
// Whole-option messages, those carrying `data` (a new analysis's panel
// sending its whole option set at once), are set aside: no user action
// sends `data`.
//
// Echoes are set aside as well (U2's probe of 1.4.0's Outputs and Action):
// an option the panel sends with the value it already holds, the last value
// the main window gave it (initialiseOptions, updateOptions) or it sent
// itself. jamovi fills an Output option's vars and synced and gives them to
// the panel, which sends them back with the value unchanged, and it sets an
// Action back to false once performed, which the panel sends back too. A
// change the user (or a stray input event) makes always sets a value other
// than the one the panel holds, as the fr1 move of run 3 did. PanelTracker
// keeps each panel's values, message by message; an Output option counts as
// the same when its `value` is.
//
// The rule, per step: a step whose panel sent more user changes than the
// runner made (the changes it paced, plus those that sent no request) fails,
// "unrequested option change from the panel: <option> = <value>", naming
// each extra change. The runner (run.mjs) applies it at the end of each step,
// after the option guard, and again to any message of the step read later
// (after its checks, and at the quit). Nothing is retried. Pure functions:
// nothing here reads or writes a file or a page.

export const JS_KEYS = new Set(['modelTerms', 'inflModelTerms', 'varyTerms', 'transforms']);
export const JS_NULLABLE = new Set(['cmeFocal', 'cmeModerator', 'mpVar', 'mpLines']);

// The options panel a message came from, or null: a frame named
// <prefix><analysis> (raidermetrics-fracreg) sending to the main window.
// jamovi's own Data > Weights panel (jmv-weights) is not an analysis's panel.
export function panelOf(direction, prefix = 'raidermetrics-') {
  const m = /^(\S+) -> main$/.exec(String(direction ?? ''));
  return m && m[1].startsWith(prefix) && /^\w+$/.test(m[1].slice(prefix.length)) ? m[1] : null;
}

// The user options a panel message carries, as [name, value] pairs; [] for a
// whole-option message or one that carries only options the JavaScript writes.
// A message whose values cannot be read counts as a user change.
export function userOptions(values) {
  let v = values;
  if (typeof v === 'string') {
    if (v === '') return [];
    try { v = JSON.parse(v); } catch { return [['(unreadable values)', String(values).slice(0, 80)]]; }
  }
  if (!v || typeof v !== 'object' || Array.isArray(v)) return [];
  if ('data' in v) return [];
  return Object.entries(v).filter(([k, x]) => !(k.endsWith('Supplier') || JS_KEYS.has(k) || (JS_NULLABLE.has(k) && x === null)));
}

// A logged message (lib/messages.mjs) as a user change from the panel, or null
export function userChange(m, prefix = 'raidermetrics-') {
  if (m?.type !== 'onOptionsChanged') return null;
  const panel = panelOf(m.direction, prefix);
  if (!panel) return null;
  const options = userOptions(m.values);
  return options.length ? { ms: m.ms, panel, options } : null;
}

const json = x => { try { return JSON.stringify(x); } catch { return String(x); } };
// An Output option's value is an object whose `value` the panel sets and
// whose `vars` and `synced` jamovi fills in, so it is compared by `value`
// (as lib/jamovi.mjs, paced(), compares it)
const same = (a, b) => {
  const out = x => !!x && typeof x === 'object' && !Array.isArray(x) && 'value' in x && ('vars' in x || 'synced' in x);
  return out(a) && out(b) ? json(a.value) === json(b.value) : json(a) === json(b);
};

// Each panel's option values, from the messages in the order they were
// logged: observe(m) returns the message as a user change, its echoed options
// left out (null when none is left), or null for any other message. One
// tracker per launch of jamovi (run.mjs), or per item of an offline trace.
export class PanelTracker {
  constructor(prefix = 'raidermetrics-') { this.prefix = prefix; this.held = {}; }
  observe(m) {
    // The values the main window gives a panel (logged in the panel's frame)
    const to = /^main -> (?:options:)?(\S+)$/.exec(String(m?.direction ?? ''));
    if (to && (m.type === 'initialiseOptions' || m.type === 'updateOptions')) {
      if (!panelOf(`${to[1]} -> main`, this.prefix)) return null;
      let v = m.values;
      if (typeof v === 'string') { try { v = JSON.parse(v); } catch { v = null; } }
      if (v && typeof v === 'object' && !Array.isArray(v)) {
        const held = (this.held[to[1]] ??= {});
        for (const [k, x] of Object.entries(v)) held[k] = x;
      }
      return null;
    }
    const u = userChange(m, this.prefix);
    if (!u) return null;
    const held = (this.held[u.panel] ??= {});
    const options = u.options.filter(([k, x]) => !(k in held && same(held[k], x)));
    for (const [k, x] of u.options) held[k] = x;
    return options.length ? { ...u, options } : null;
  }
}

// A change as text: "factors = ["frn","fr1"]", each user option of the message
export function changeText(u) {
  return u.options.map(([k, x]) => { const s = json(x); return `${k} = ${s.length > 200 ? s.slice(0, 200) + '...' : s}`; }).join(', ');
}

// The rule. users: the step's user changes from the panel, oldest first;
// made: the number of changes the runner made (paced, plus without a
// request); paced: the options each paced change's request changed (one map
// per change), or null when they are not known (an offline trace). Returns
// null when the step passes; otherwise { users, made, extra, text }, where
// extra names the changes no paced change accounts for: those whose user
// options match no paced request, or, without the requests (or when every
// change matches one), the newest changes beyond the number made.
export function unrequested(users, made, paced = null) {
  if (users.length <= made) return null;
  let extra = [];
  if (paced) {
    const left = paced.map(c => c ?? {});
    for (const u of users) {
      const i = left.findIndex(c => c && u.options.every(([k, x]) => k in c && same(c[k], x)));
      if (i >= 0) left[i] = null; else extra.push(u);
    }
  }
  if (!extra.length) extra = users.slice(made);
  return {
    users: users.length, made, extra,
    text: `unrequested option change from the panel: ${extra.map(changeText).join('; ')} (the panel sent ${users.length} change(s), the runner made ${made})`,
  };
}
