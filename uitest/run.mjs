// run.mjs
//
// The UI suite: runs the click-through items of uitest/clickthrough_*.yaml
// in a real jamovi, records pass or fail for every check, and saves a
// screenshot of every step and another of every failed check, taken once
// the check has failed. Writes results.csv (LF line endings) and
// contact_sheet.html to uitest/results/<series>_<date>/ (git-ignored).
// A screenshot that cannot be saved fails the run: it is the evidence for
// its checks. The run exits with status 1 when a check fails, a screenshot
// is missing or the restore is not identical, and 0 otherwise.
//
// The suite copies and pastes through the system clipboard, so the computer
// must not be used while it runs. For the length of the run it holds a
// display-required and system-required request (lib/session.mjs), so the
// display stays on and the session does not lock. A run needs one unbroken,
// unlocked, active session, the console or an RDP session: the session is
// recorded at the start (ID, state, protocol, station), and every launch and
// step first checks, and every step afterwards checks, that it has not
// changed (a connect, disconnect or reconnect), is not locked (the clipboard
// is unavailable then), and that jamovi's window has not stopped drawing for
// more than 10 s (an RDP window minimized). Any of these stops the run,
// which then counts as not run (RESULT: NOT RUN, exit status 3), not as
// failed checks. A monitor row goes to monitor.csv every 5 s (frames,
// visibility, focus, window state, CPU, the lock state and the session).
//
// The option guard: every option a step sets (radio button, checkbox, text
// box, select box, the variables in a box) is read back from the panel once
// the step has settled, before its checks. One that no longer shows what the
// step set fails the step, "option reverted: <name>", with its screenshot;
// nothing is retried. messages.csv logs every option message between the
// main window, its frames and the server (lib/messages.mjs), so a revert
// carries its own trace.
//
// The pacing: every option change an action makes (a radio button,
// checkbox, text box or select box set to a new value, a move of variables)
// waits for jamovi's answer to it before anything else is done: the final
// results of that change's revision, or a later one, whose options carry
// the new value (lib/jamovi.mjs, paced()). One that comes back without it
// was lost by jamovi and fails the step at once, "option change lost by
// jamovi: ..."; it is never made again. Added after the P6 gate, where the
// answer to one checkbox overtook the next, clicked 138 ms later, and lost
// it (PANEL_SPEC Section 6, the P6 result). Each step's line in run.log
// gives the changes paced and the time they took.
//
// The check of unrequested option changes (C; IMPROVEMENTS_SPEC.md, Section
// 8.1, lib/unrequested.mjs): every option change the step's options panel
// sends, other than those the module's JavaScript makes and whole-option
// messages, is counted against the changes the runner made (paced, or sent
// without a request). A step with more fails, "unrequested option change from
// the panel: <option> = <value>", naming each extra change: at its end after
// the option guard, or, for a message read after its checks or at the quit,
// by failing its checks then (a step with no checks gains one failed row).
// Added after the 1.3.0 gate's run 3, where the panel moved fr1 into Factors
// after the runner's move of frn (28.14 fracreg item 19, step 1).
//
// 1.4.0's checks (IMPROVEMENTS_SPEC.md, Sections 8.3 to 8.5): a spreadsheet
// column read by row (column), the Action's new window (open_data,
// close_data, row_count), and a resized image (resize_image, image_size).
//
// It launches and quits jamovi itself, one item per launch, and refuses to
// start while any jamovi process runs (jamovi is a single instance). Before
// the first launch it snapshots %APPDATA%\jamovi outside the modules folder,
// and afterwards restores it and confirms it matches byte for byte. Data
// edits are made on the open copy of the data, and files are saved only to
// a temporary folder outside the repository.
//
// Usage, from the repository root or uitest/:
//   node run.mjs --series 2.7.41|28.14 [--only ols|binreg|ordreg|mnreg|fracreg|poissonreg|nbreg|tobitreg|truncatedreg|intreg|panelreg] [--items 1,9,15]
//   node run.mjs --series 2.7.41|28.14 --file <item file>   (one item file from anywhere, e.g. a scratch test)
//   node run.mjs --restore <snapshot folder>   (after an interrupted run)
//   node run.mjs --dry [--only <analysis> | --file <item file>]   (no jamovi:
//     evaluates the sources, checks every action and check is one the runner
//     knows, and counts the items, checks and image checks per item file)
// UITEST_BREAK_SHOT=<file name> (for example ols_1_1.png) makes that one
// screenshot fail, to test the failure path. UITEST_REVERT_RADIO=<option>:
// <value> (for example link:logit) clicks that radio button, untracked,
// after the actions of every step that set the option, to test the guard.

import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Jamovi, StepError, SERIES, assertNotRunning, shows, sleep } from './lib/jamovi.mjs';
import * as appdata from './lib/appdata.mjs';
import { Session } from './lib/session.mjs';
import { MESSAGE_COLS, messageLine } from './lib/messages.mjs';
import { PanelTracker, unrequested } from './lib/unrequested.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..');
const RSCRIPT = 'C:\\Program Files\\R\\R-4.5.3\\bin\\Rscript.exe';
const TEMP_ROOT = path.join(process.env.TEMP, 'raidermetrics-uitest');
const PENDING = path.join(TEMP_ROOT, 'PENDING_RESTORE');

const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const arr = x => x === undefined || x === null ? [] : Array.isArray(x) ? x : [x];
const flat = x => arr(x).flatMap(a => Array.isArray(a) ? flat(a) : [a]);

// ---- an interrupted run's snapshot ------------------------------------------

if (opt('--restore')) {
  assertNotRunning();
  const r = appdata.restore(opt('--restore'));
  console.log(JSON.stringify(r, null, 1));
  if (r.identical) fs.rmSync(PENDING, { force: true });
  process.exit(r.identical ? 0 : 1);
}
// Every action and check the runner knows (runAction() and runCheck() below;
// --dry checks the item files against them)
const ACTION_KEYS = ['open_library', 'show_library', 'analysis', 'edit_analysis', 'assign', 'assign_from', 'unassign', 'interaction', 'square',
  'infl_interaction', 'infl_square', 'transform', 'try_assign', 'radio', 'checkbox', 'text', 'select', 'expand', 'syntax_mode', 'data_weights',
  'clear_cells', 'set_cells', 'fill_column', 'compute', 'copy_to_data', 'rename', 'add_rows', 'delete_column', 'filter', 'filter_active',
  'relabel', 'reorder_levels', 'missing_values', 'measure', 'datatype', 'new_file', 'save_as', 'reopen', 'open_fixture', 'open_generated',
  'open_legacy', 'open_data', 'close_data', 'resize_image'];
const CHECK_KEYS = ['number', 'text', 'table_title', 'note', 'notice', 'no_notice', 'notices', 'notice_count', 'error', 'no_error', 'visible',
  'hidden', 'column_visible', 'column_hidden', 'radio_checked', 'enabled', 'disabled', 'radio_enabled', 'radio_disabled', 'supplier', 'box',
  'selected', 'select_options', 'collapsed', 'expanded', 'timing', 'syntax', 'syntax_run', 'title_contains', 'library',
  'library_description', 'columns', 'levels', 'measure', 'no_blank', 'blanked', 'image_drawn', 'image_changed', 'image_absent', 'empty',
  'column', 'row_count', 'image_size', 'references'];
// The members of a check that are not its kind (expected.R fills expected,
// expected_text and expected_rows; link, follow and before belong to the
// references check, 1.5.0)
const CHECK_MEMBERS = ['source', 'expected', 'equals', 'contains', 'type', 'kept', 'text_source', 'expected_text', 'expected_rows',
  'link', 'follow', 'before'];
const checkKind = chk => Object.keys(chk).find(k => !CHECK_MEMBERS.includes(k));

// ---- --dry: the item files parsed and counted, without jamovi --------------
//
// expected.R evaluates every source into a plan in a temporary folder; each
// action and check must be one the runner knows, and each source must
// evaluate. Prints, per item file, the items, checks and image checks (the
// counts a full run records), and exits 1 on any unknown key or source error.
if (args.includes('--dry')) {
  const files = opt('--file') ? [path.resolve(opt('--file'))]
    : fs.readdirSync(HERE).filter(f => /^clickthrough_.*\.yaml$/.test(f)).filter(f => !opt('--only') || f === `clickthrough_${opt('--only')}.yaml`).sort().map(f => `uitest/${f}`);
  const dir = path.join(TEMP_ROOT, `dry_${Date.now()}`);
  fs.mkdirSync(path.join(dir, 'files'), { recursive: true });
  const out = execFileSync(RSCRIPT, ['uitest/expected.R', path.join(dir, 'plan.json'), ...files], { cwd: ROOT, encoding: 'utf8' }).trim();
  console.log(out);
  const plan = JSON.parse(fs.readFileSync(path.join(dir, 'plan.json'), 'utf8'));
  fs.rmSync(dir, { recursive: true, force: true });
  let bad = /[1-9]\d* source error/.test(out) ? 1 : 0;
  const tot = { items: 0, checks: 0, images: 0 };
  for (const spec of plan) {
    let items = 0, checks = 0, images = 0;
    const kinds = {};
    for (const item of spec.items) {
      items++;
      for (const [si, step] of item.steps.entries()) {
        for (const a of flat(step.do)) {
          const k = Object.keys(a)[0];
          if (!ACTION_KEYS.includes(k)) { bad++; console.log(`  ${spec.file} item ${item.id} step ${si + 1}: unknown action "${k}"`); }
        }
        for (const c of arr(step.check)) {
          const k = checkKind(c);
          checks++;
          if (/^image_/.test(k)) images++;
          kinds[k] = (kinds[k] ?? 0) + 1;
          if (!CHECK_KEYS.includes(k)) { bad++; console.log(`  ${spec.file} item ${item.id} step ${si + 1}: unknown check "${k}"`); }
          for (const [r, e] of Object.entries(c.expected_rows ?? {}))
            if (e?.error) { bad++; console.log(`  ${spec.file} item ${item.id} step ${si + 1}: column row ${r}: ${e.error}`); }
        }
      }
    }
    tot.items += items; tot.checks += checks; tot.images += images;
    const fresh = ['column', 'row_count', 'image_size'].filter(k => kinds[k]).map(k => `${k} ${kinds[k]}`);
    console.log(`${spec.file}: ${items} items, ${checks} checks, ${images} image checks${fresh.length ? `; 1.4.0 checks: ${fresh.join(', ')}` : ''}`);
  }
  console.log(`total: ${tot.items} items, ${tot.checks} checks, ${tot.images} image checks; ${bad ? `${bad} problem(s)` : 'no unknown action or check, no source error'}`);
  process.exit(bad ? 1 : 0);
}

if (fs.existsSync(PENDING)) {
  console.error(`An earlier run did not restore %APPDATA%\\jamovi. Its snapshot is in\n  ${fs.readFileSync(PENDING, 'utf8').trim()}\nRestore it with: node run.mjs --restore "<that folder>"`);
  process.exit(2);
}

const series = opt('--series');
if (!SERIES[series]) { console.error('Usage: node run.mjs --series 2.7.41|28.14 [--only ols|binreg|ordreg|mnreg|fracreg|poissonreg|nbreg|tobitreg|truncatedreg|intreg|panelreg] [--items 1,2] [--file <item file>]'); process.exit(2); }
assertNotRunning();

// ---- folders ------------------------------------------------------------

const date = new Date().toISOString().slice(0, 10);
let outDir = path.join(HERE, 'results', `${series}_${date}`);
for (let n = 2; fs.existsSync(outDir); n++) outDir = path.join(HERE, 'results', `${series}_${date}_${n}`);
const shotDir = path.join(outDir, 'png');
fs.mkdirSync(shotDir, { recursive: true });
const msgFile = path.join(outDir, 'messages.csv');
fs.writeFileSync(msgFile, MESSAGE_COLS.join(',') + '\n');
const tmp = path.join(TEMP_ROOT, path.basename(outDir) + '_' + Date.now());
fs.mkdirSync(path.join(tmp, 'files'), { recursive: true });
const logFile = path.join(outDir, 'run.log');
const log = (...a) => { const s = `${new Date().toISOString().slice(11, 19)} ${a.join(' ')}`; console.log(s); fs.appendFileSync(logFile, s + '\n'); };

// ---- expected values ----------------------------------------------------

const only = opt('--only');
const itemPaths = opt('--file') ? [path.resolve(opt('--file'))]
  : fs.readdirSync(HERE).filter(f => /^clickthrough_.*\.yaml$/.test(f))
    .filter(f => !only || f === `clickthrough_${only}.yaml`).sort().reverse()   // truncatedreg, tobitreg, poissonreg, panelreg, ordreg, ols, nbreg, mnreg, intreg, fracreg, then binreg
    .map(f => `uitest/${f}`);
const planFile = path.join(tmp, 'plan.json');
log('expected values:', execFileSync(RSCRIPT, ['uitest/expected.R', planFile, ...itemPaths], { cwd: ROOT, encoding: 'utf8' }).trim());
const plan = JSON.parse(fs.readFileSync(planFile, 'utf8'));
const onlyItems = opt('--items') ? new Set(opt('--items').split(',')) : null;

// ---- checks -------------------------------------------------------------

// The displayed number equals the full-precision value rounded to the
// digits shown: |shown - value| <= half a unit in the last digit shown.
// "< .001" passes when the value is below .001.
function numberRule(displayed, value) {
  const s = displayed.trim().replace(/\u2212/g, '-').replace(/,/g, '').replace(/%$/, '');
  const lt = s.match(/^<\s*(-?\d*\.?\d+)$/);
  if (lt) return { pass: value < Number(lt[1]), rule: `value < ${lt[1]}` };
  const m = s.match(/^(-?)(\d*)(?:\.(\d+))?(?:e([-+]?\d+))?$/i);
  if (!m || (m[2] === '' && m[3] === undefined)) return { pass: false, rule: 'not a number' };
  const decimals = (m[3] ?? '').length - Number(m[4] ?? 0);
  const half = 0.5 * 10 ** -decimals;
  const shown = Number(s);
  return { pass: Math.abs(shown - value) <= half * (1 + 1e-9), rule: `|${shown} - ${value}| <= ${half}` };
}

function cellOf(t, row, col) {
  if (!t) return { error: 'table not found' };
  const head = t.head.at(-1) ?? [];
  const c = head.indexOf(String(col));
  if (c < 0) return { error: `no column "${col}" (columns: ${head.join(' | ')})` };
  let r;
  if (row === undefined || row === null || typeof row === 'number') r = t.body[(row ?? 1) - 1];
  // The last row, for a table whose number of rows depends on the data (the
  // count analyses' frequency table, whose last row is "K or more")
  else if (row === 'last') r = t.body.at(-1);
  else if (Array.isArray(row)) {
    // [term, second]: the first row of the term's group (combineBelow
    // leaves the term only on that row) and then the first row from there
    // holding the second value (a threshold, an outcome, or a level)
    const start = t.body.findIndex(cells => cells.includes(String(row[0])));
    if (start >= 0) r = t.body.slice(start).find(cells => cells.includes(String(row[1])));
  }
  else r = t.body.find(cells => cells.includes(String(row)));
  if (!r) return { error: `no row "${row}"` };
  // A combined first column (combineBelow) leaves later rows one cell short
  const offset = head.length - r.length;
  return { text: r[c - offset] ?? '' };
}

async function runCheck(j, chk, ctx) {
  const key = checkKind(chk);
  let v = chk[key];
  const res = (pass, expected, displayed, detail = '') => ({ kind: key, target: typeof v === 'object' ? JSON.stringify(v) : String(v), pass, expected, displayed, detail });
  // A text check whose expected text comes from R (text_source, evaluated by
  // expected.R), for messages that hold counts or values from the data: the
  // text replaces the check's own value (error, notice, no_notice) or its
  // equals (note, text)
  if (chk.text_source !== undefined) {
    const t = chk.expected_text ?? {};
    if (t.text === undefined) return res(false, chk.text_source, '', 'text source failed: ' + (t.error ?? 'not evaluated'));
    if (['error', 'notice', 'no_notice'].includes(key)) v = t.text;
    else chk = { ...chk, equals: t.text };
  }
  switch (key) {
    case 'number': {
      const exp = chk.expected ?? {};
      if (exp.error) return res(false, chk.source, '', 'source failed: ' + exp.error);
      const t = await j.table(v.table, v.analysis ?? ctx.analysis);
      const c = cellOf(t, v.row, v.col);
      if (c.error) return res(false, exp.value, '', c.error);
      const fr = await j.fresh(v.table, v.analysis ?? ctx.analysis);
      const r = numberRule(c.text, exp.value);
      // kept: the table is expected to keep its values through the step (an
      // option it does not depend on changed), so it need not be recomputed;
      // the step's no_blank watch checks that it never went blank
      if (chk.kept) return res(r.pass, exp.value, c.text, `${chk.source}; ${r.rule}; kept (table ${fr.fresh ? 'recomputed or changed' : 'unchanged'}: ${fr.why})`);
      return res(r.pass && fr.fresh, exp.value, c.text, `${chk.source}; ${r.rule}; table ${fr.fresh ? 'fresh' : 'STALE'} (${fr.why})`);
    }
    case 'text': {
      const c = cellOf(await j.table(v.table, v.analysis ?? ctx.analysis), v.row, v.col);
      const fr = c.error ? { fresh: false, why: '' } : await j.fresh(v.table, v.analysis ?? ctx.analysis);
      return res(!c.error && c.text === chk.equals && fr.fresh, chk.equals, c.text ?? '', c.error ?? `table ${fr.fresh ? 'fresh' : 'STALE'} (${fr.why})`);
    }
    case 'table_title': {
      // A table's title (one that names its statistic): {table_title: name, equals: text}
      const t = await j.table(v, ctx.analysis);
      return res(!!t && t.title === chk.equals, chk.equals, t ? t.title : 'table not found');
    }
    case 'note': {
      const t = await j.table(v, ctx.analysis);
      const notes = t?.notes ?? [];
      const pass = chk.equals !== undefined ? notes.includes(chk.equals) : notes.some(n => n.includes(chk.contains));
      return res(pass, chk.equals ?? chk.contains, notes.join(' || '));
    }
    case 'notice': {
      const ns = await j.notices(ctx.analysis);
      const hit = ns.find(n => n.text === v);
      return res(!!hit && (!chk.type || hit.type === chk.type), `${chk.type ?? ''}: ${v}`, ns.map(n => `${n.type}: ${n.text}`).join(' || '));
    }
    case 'no_notice': {
      const ns = await j.notices(ctx.analysis);
      return res(!ns.some(n => n.text === v), 'absent', ns.map(n => `${n.type}: ${n.text}`).join(' || '));
    }
    case 'notices': {
      const want = arr(v);
      const ns = await j.notices(ctx.analysis);
      const pass = ns.length === want.length && want.every((w, i) => ns[i].text === w.text && ns[i].type === w.type);
      return res(pass, want.map(n => `${n.type}: ${n.text}`).join(' || '), ns.map(n => `${n.type}: ${n.text}`).join(' || '));
    }
    case 'notice_count': {
      const ns = await j.notices(ctx.analysis);
      return res(ns.length === v, v, ns.length, ns.map(n => n.text).join(' || '));
    }
    case 'error': {
      const es = await j.errors(ctx.analysis);
      return res(es.includes(v), v, es.join(' || '));
    }
    case 'no_error': {
      const es = await j.errors(ctx.analysis);
      return res(es.length === 0, 'no error', es.join(' || '));
    }
    case 'references': {
      // {references: <text a line contains>, link: <href>, follow: true}
      // (1.5.0; MANUAL_SPEC.md Sections 7 and 26.2): the References section
      // lists an entry containing the text, with a link whose href is
      // `link`; with follow, clicking it asks jamovi to open exactly that URL
      // in the system's browser (recorded, not opened)
      const r = await j.references(chk.follow ? chk.link : null);
      const line = r.lines.find(s => s.includes(v));
      const link = r.links.find(a => a.href === chk.link);
      const opened = !chk.follow || (r.opened.length === 1 && r.opened[0] === chk.link);
      // before: <text> (D5c, MD-24): the entry's line comes before the line
      // holding <text>, so that the guide is listed first
      const order = !chk.before || (r.lines.findIndex(s => s.includes(v)) >= 0 &&
        r.lines.findIndex(s => s.includes(v)) < r.lines.findIndex(s => s.includes(chk.before)));
      return res(r.found && !!line && !!link && opened && order, `${v} | ${chk.link}${chk.follow ? ' (opened)' : ''}${chk.before ? ` | before "${chk.before}"` : ''}`,
        r.found ? `${r.lines.join(' || ')} | links: ${r.links.map(a => a.href).join(', ')}${chk.follow ? ` | opened: ${r.opened.join(', ')}` : ''}` : 'no References section');
    }
    case 'visible': case 'hidden': {
      const t = await j.table(v, ctx.analysis);
      const shown = !!t && t.visible;
      return res(key === 'visible' ? shown : !shown, key, shown ? 'visible' : 'hidden');
    }
    case 'column_visible': case 'column_hidden': {
      const t = await j.table(v.table, v.analysis ?? ctx.analysis);
      const head = t?.head.at(-1) ?? [];
      const shown = head.includes(v.col);
      return res(key === 'column_visible' ? shown : !shown, key.replace('column_', ''), head.join(' | '));
    }
    case 'radio_checked': {
      const [o, val] = Object.entries(v)[0];
      const got = await j.radioChecked(o, val);
      return res(got, `${o}: ${val} selected`, got ? 'selected' : 'not selected');
    }
    case 'enabled': case 'disabled': {
      const d = await j.checkboxDisabled(v);
      return res(key === 'disabled' ? d : !d, key, d ? 'disabled' : 'enabled');
    }
    case 'radio_enabled': case 'radio_disabled': {
      // {radio_disabled: {seType: model}}: whether a radio button is disabled
      // (an enable: rule), added in P5 (PANEL_SPEC.md, Section 7)
      const [o, val] = Object.entries(v)[0];
      const d = await j.radioDisabled(o, val);
      return res(key === 'radio_disabled' ? d : !d, `${o}: ${val} ${key.replace('radio_', '')}`, d ? 'disabled' : 'enabled');
    }
    case 'supplier': {
      const got = await j.supplierContents(v);
      const want = arr(chk.equals);
      return res(JSON.stringify(got) === JSON.stringify(want), want.join(', '), got.join(', '));
    }
    case 'box': {
      const got = await j.boxContents(v);
      const want = arr(chk.equals);
      return res(JSON.stringify(got) === JSON.stringify(want), want.join(', '), got.join(', '));
    }
    case 'selected': {
      const got = await j.selected(v);
      return res(got === chk.equals, chk.equals, got);
    }
    case 'select_options': {
      const got = await j.selectOptions(v);
      const want = arr(chk.equals);
      return res(JSON.stringify(got) === JSON.stringify(want), want.join(', '), got.join(', '));
    }
    case 'collapsed': case 'expanded': {
      const open = await j.isExpanded(v);
      return res(key === 'expanded' ? open : !open, key, open ? 'expanded' : 'collapsed');
    }
    case 'timing': {
      // The step's time from its last action (the click) to results settled
      // and the status bar at Ready: recorded, not judged
      const t = ctx.timing;
      return res(!!t && t.ready, 'recorded', t ? `${t.ms} ms` : 'not timed', t ? `${v}; from the step's last action to settled and Ready (polling every 250 ms)` : 'the step has no timed: true');
    }
    case 'syntax': {
      const s = await j.syntax(ctx.analysis);
      ctx.syntax = s;
      const pass = !!s && s.includes(v) && (!chk.contains || s.includes(chk.contains));
      return res(pass, `${v} ... ${chk.contains ?? ''}`, (s ?? '').replace(/\s+/g, ' '));
    }
    case 'syntax_run': return syntaxRun(j, v, ctx, res);
    case 'title_contains': {
      const t = await j.title();
      return res(t.includes(v), v, t);
    }
    case 'library': {
      const got = await j.libraryEntries();
      await j.closeFileMenu();
      return res(arr(v).every(x => got.includes(x)), arr(v).join(', '), got.join(', '));
    }
    case 'library_description': {
      const got = await j.libraryDescription(v);
      await j.closeFileMenu();
      return res(got.includes(chk.contains), chk.contains, got);
    }
    case 'columns': {
      const got = (await j.columns()).map(c => c.name);
      return res(JSON.stringify(got) === JSON.stringify(arr(v)), arr(v).join(', '), got.join(', '));
    }
    case 'levels': {
      const got = await j.levels(v);
      return res(JSON.stringify(got) === JSON.stringify(arr(chk.equals)), arr(chk.equals).join(', '), got.join(', '));
    }
    case 'measure': {
      const c = (await j.columns()).find(c => c.name === v);
      return res(c?.measuretype === chk.equals, chk.equals, c?.measuretype ?? 'no column');
    }
    case 'no_blank': {
      const st = ctx.watch ?? {};
      const blanked = arr(v).filter(n => !st[n] || st[n].blanked);
      return res(blanked.length === 0, 'no table went blank', blanked.length ? 'blanked: ' + blanked.join(', ') : 'none blanked', st.error ?? '');
    }
    case 'blanked': {
      // The watched tables did go blank during the step (their clearWith
      // names the option the step changed)
      const st = ctx.watch ?? {};
      const kept = arr(v).filter(n => !st[n] || !st[n].blanked);
      return res(kept.length === 0, 'every table went blank', kept.length ? 'not blanked: ' + kept.join(', ') : 'all blanked', st.error ?? '');
    }
    // V7's image checks (DIAGNOSTICS_SPEC.md, Section 14): a plot drawn (its
    // element shown, not busy or in error, its PNG loaded with a nonzero size
    // and some pixels not transparent), changed (drawn, and its bytes differ
    // from the image before the step's actions), or absent (not shown). Each
    // waits up to 60 s for the image; its detail gives the time it took
    case 'image_drawn': case 'image_changed': {
      const t0 = Date.now();
      const im = await waitImage(j, v, ctx.analysis);
      const ms = Date.now() - t0;
      const drawn = imageDrawn(im);
      const desc = imageText(im);
      if (key === 'image_drawn') return res(drawn, 'drawn', desc, `${ms} ms`);
      const before = ctx.images?.[v];
      if (!before?.sha256) return res(false, 'changed', desc, `no image before the step (${before ? imageText(before) : 'not recorded'}); ${ms} ms`);
      const changed = drawn && im.sha256 !== before.sha256;
      return res(changed, 'changed', desc, `before ${before.sha256.slice(0, 12)}, after ${(im.sha256 ?? '').slice(0, 12)}; ${ms} ms`);
    }
    case 'image_absent': {
      const im = await j.image(v, ctx.analysis);
      const shown = im.found && im.visible;
      return res(!shown, 'absent', shown ? 'shown' : (im.found ? 'hidden' : 'not in the results'));
    }
    case 'empty': {
      // R3 part 2: each named table shows no numbers (the instruction state,
      // or results cleared by an error): it is hidden, or no body cell reads
      // as a number ("" and "." are blank; labels are not numbers). A table
      // that is not found fails
      const shown = [];
      for (const name of arr(v)) {
        const t = await j.table(name, ctx.analysis);
        if (!t) return res(false, 'no numbers', `${name}: table not found`);
        const nums = t.visible ? t.body.flat().filter(c => /^[<>]? ?[−-]?[0-9]*[.]?[0-9]+(e[+−-]?[0-9]+)?$/i.test(c)) : [];
        if (nums.length) shown.push(`${name}: ${nums.slice(0, 6).join(' | ')}`);
      }
      return res(shown.length === 0, 'no numbers', shown.length ? shown.join('; ') : 'none shown');
    }
    // 1.4.0 (IMPROVEMENTS_SPEC.md, Section 8.3): a spreadsheet column by row
    case 'column': return columnCheck(j, v, chk, res);
    // The open window's number of rows (the status bar's row count) against
    // a source: {row_count: <what>, source: <R expression>}
    case 'row_count': {
      const exp = chk.expected ?? {};
      if (exp.error) return res(false, chk.source, '', 'source failed: ' + exp.error);
      const n = await j.rowCount();
      return res(n === exp.value, exp.value, n, chk.source);
    }
    // Section 8.5: a drawn image's size against M x scale + B, with M and B
    // named in the item and the scales those jamovi sent for the image
    // ({image_size: {image: <name>, m: [w, h], b: [w, h]}}, b defaulting to
    // 0 x 0): the element's size equals it, and the PNG's decoded size equals
    // it times the display's device pixel ratio (within a pixel)
    case 'image_size': {
      const t0 = Date.now();
      const im = await waitImage(j, v.image, ctx.analysis);
      const sc = await j.imageScales(v.image);
      const [mw, mh] = arr(v.m).map(Number), [bw, bh] = (v.b === undefined ? [0, 0] : arr(v.b)).map(Number);
      const ew = Math.round(mw * sc.width + bw), eh = Math.round(mh * sc.height + bh);
      const dpr = im?.dpr ?? 1, box = im?.box ?? [0, 0];
      const png = Math.abs((im?.width ?? 0) - ew * dpr) < 1 && Math.abs((im?.height ?? 0) - eh * dpr) < 1;
      return res(imageDrawn(im) && box[0] === ew && box[1] === eh && png,
        `${ew}x${eh} (M ${mw}x${mh}, scales ${sc.width} and ${sc.height}, B ${bw}x${bh}); PNG ${ew * dpr}x${eh * dpr} at device pixel ratio ${dpr}`,
        `element ${box[0]}x${box[1]}; ${imageText(im)}`, `${sc.found ? 'scales from the resize request' : 'no resize request: scales 1'}; ${Date.now() - t0} ms`);
    }
    default:
      return res(false, '', '', `unknown check "${key}"`);
  }
}

// Item 15 (and PILOT 11 and 21): the call from syntax mode, run with Rscript
// ---- the image checks (V7) ---------------------------------------------------

function imageDrawn(im) {
  return !!im && im.found && im.visible && !im.busy && !im.error && im.status === 200 && im.width > 0 && im.height > 0 && im.inked > 0;
}
function imageText(im) {
  if (!im?.found) return 'not in the results';
  if (!im.visible) return 'hidden';
  return [im.busy ? 'busy' : null, im.error ? 'error' : null, im.url ? null : 'no image', im.status && im.status !== 200 ? `HTTP ${im.status}` : null,
          im.fetchError ? `fetch: ${im.fetchError}` : null, im.width ? `${im.width}x${im.height}` : null,
          im.inked !== undefined ? `${im.inked} px drawn` : null, im.sha256 ? `sha256 ${im.sha256.slice(0, 12)}` : null].filter(Boolean).join(', ');
}
// The image once drawn, or as it is after 60 s
async function waitImage(j, name, analysis, timeout = 60000) {
  const end = Date.now() + timeout;
  let im = null;
  while (Date.now() < end) {
    im = await j.image(name, analysis);
    if (imageDrawn(im)) return im;
    await sleep(500);
  }
  return im;
}

// ---- the column check (1.4.0) ---------------------------------------------
//
// {column: {name: <title>, rows: {<row>: <source>, ...}, empty: [<row>, ...]}}:
// the spreadsheet column whose name is the title (an Output's varTitle, or a
// column of the Action's data set), its cells read by row (1-based, as
// jamovi numbers them; lib/jamovi.mjs, columnCells()). Each listed row
// against its source, which expected.R evaluates (a value placed by the
// fit's positions: expected.R, per_row() and at_row()), at the digits the
// grid shows (numberRule()); a source that gives NA (a row outside the
// sample) and every `empty` row must be blank. {column: {name: <title>,
// absent: true}} passes when no column has the name (an Output unticked: its
// column is removed). The column is written with the results, so the check
// reads it until it holds what is expected, at most 30 s, and the detail
// gives the time; a source that failed fails the check at once.
async function columnCheck(j, v, chk, res) {
  const t0 = Date.now(), end = t0 + 30000;
  if (v.absent) {
    let names = [];
    do {
      names = (await j.columns()).map(c => c.name);
      if (!names.includes(v.name)) return res(true, 'absent', 'absent', `${Date.now() - t0} ms`);
      await sleep(1000);
    } while (Date.now() < end);
    return res(false, 'absent', 'present', `columns: ${names.join(' | ')}`);
  }
  const want = chk.expected_rows ?? {};
  const failed = Object.entries(want).filter(([, e]) => e?.error);
  if (failed.length) return res(false, 'sources', '', 'source failed: ' + failed.map(([r, e]) => `row ${r}: ${e.error}`).join('; '));
  const blank = new Set(arr(v.empty).map(Number));
  for (const [r, e] of Object.entries(want)) if (e?.blank) blank.add(Number(r));
  const rows = [...new Set([...Object.keys(want).map(Number), ...blank])].sort((a, b) => a - b);
  if (!rows.length) return res(false, 'rows', '', 'the check names no row');
  let got = null, verdict = [];
  do {
    got = await j.columnCells(v.name, rows);
    if (got.found) {
      verdict = rows.map(r => {
        const text = got.cells[r] ?? '';
        if (blank.has(r)) return { r, pass: shows(text, ''), text, want: 'blank' };
        const nr = numberRule(text, want[r].value);
        return { r, pass: nr.pass, text, want: want[r].value, rule: nr.rule };
      });
      if (verdict.every(x => x.pass)) break;
    }
    await sleep(1000);
  } while (Date.now() < end);
  if (!got.found) return res(false, `column "${v.name}"`, 'no column', `columns: ${got.columns.join(' | ')}`);
  const ok = verdict.every(x => x.pass);
  const show = xs => xs.map(x => `${x.r}: ${x.text === '' ? '(blank)' : x.text}`).join(', ');
  return res(ok, rows.map(r => `${r}: ${blank.has(r) ? '(blank)' : want[r].value}`).join(', '), show(verdict),
    `${ok ? 'every row' : 'failing rows: ' + verdict.filter(x => !x.pass).map(x => `${x.r} (${x.rule ?? 'not blank'})`).join(', ')}; ${Date.now() - t0} ms`);
}

async function syntaxRun(j, v, ctx, res) {
  const s = ctx.syntax ?? await j.syntax(ctx.analysis);
  if (!s) return res(false, 'syntax', '', 'no syntax shown');
  const base = path.join(tmp, `syntax_${ctx.tag}`);
  fs.writeFileSync(base + '.R', s, 'utf8');
  fs.writeFileSync(base + '_renames.json', JSON.stringify(v.rename ?? {}), 'utf8');
  let out;
  try {
    out = execFileSync(RSCRIPT, ['uitest/run_syntax.R', base + '.R', path.join(ROOT, v.data), base + '_renames.json', base + '.json'], { cwd: ROOT, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
  } catch (e) {
    return res(false, 'the call runs', '', String(e.stderr || e.message).slice(0, 400));
  }
  const tables = JSON.parse(fs.readFileSync(base + '.json', 'utf8'));
  const rows = [];
  for (const n of arr(v.numbers)) {
    const tab = tables[n.table] ?? [];
    const r = typeof n.row === 'number' ? tab[n.row - 1] : tab.find(x => Object.values(x).includes(n.row));
    const got = r?.[n.col];
    const want = n.expected?.value;
    // Same estimator and data: equal to 1e-8, relative
    const ok = typeof got === 'number' && typeof want === 'number' && Math.abs(got - want) <= 1e-8 * Math.max(1, Math.abs(want));
    rows.push({ ok, text: `${n.table}/${n.row}/${n.col}: ${got} vs ${want}` });
  }
  return res(rows.every(r => r.ok), 'Rscript result equals the source (relative 1e-8)', rows.map(r => r.text).join(' || '), out.trim());
}

// ---- the option guard -----------------------------------------------------
//
// After each action, what the panel should keep showing: a radio button,
// checkbox, text box or select box is expected to keep the value its own
// action set, the last one in the step. A move of variables re-reads every
// box the step has moved variables in, since a move can change other boxes
// (jamovi/js/ordreg.js), and drops the select boxes, whose levels follow the
// variables. Any other action (a data edit, another analysis or panel, a
// file opened) can change the panel, so it clears what is expected.

const KEEPS = new Set(['radio', 'checkbox', 'text', 'select', 'expand', 'syntax_mode', 'transform', 'resize_image']);
const MOVES = new Set(['assign', 'assign_from', 'unassign', 'try_assign', 'interaction', 'square', 'infl_interaction', 'infl_square']);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

async function expectAfter(j, a, exp) {
  const [key] = Object.keys(a);
  const v = a[key];
  const on = x => x === true || x === 'true';
  if (key === 'radio')
    for (const [o, val] of Object.entries(v)) exp.set(`radio ${o}`, { name: `${o} (set to ${val})`, read: () => j.radioChecked(o, val), want: true, ok: (got, want) => got === want, show: got => got ? 'selected' : 'not selected' });
  else if (key === 'checkbox')
    for (const [l, val] of Object.entries(v)) exp.set(`checkbox ${l}`, { name: `${l} (set ${on(val) ? 'on' : 'off'})`, read: () => j.checkboxChecked(l), want: on(val), ok: (got, want) => got === want, show: got => got ? 'on' : 'off' });
  else if (key === 'text')
    for (const [l, val] of Object.entries(v)) exp.set(`text ${l}`, { name: `${l} (set to ${val})`, read: () => j.textValue(l), want: String(val), ok: (got, want) => shows(got, want), show: got => got });
  else if (key === 'select')
    for (const [l, val] of Object.entries(v)) exp.set(`select ${l}`, { name: `${l} (set to ${val})`, read: () => j.selected(l), want: String(val), ok: (got, want) => got === want, show: got => got });
  else if (key === 'transform')
    for (const [x, val] of Object.entries(v)) exp.set(`transform ${x}`, { name: `the transformation of ${x} (set to ${val})`, read: () => j.transformValue(x), want: String(val), ok: (got, want) => got === want, show: got => got });
  else if (MOVES.has(key)) {
    for (const k of [...exp.keys()]) if (k.startsWith('select ')) exp.delete(k);
    const boxes = new Set([...exp.keys()].filter(k => k.startsWith('box ')).map(k => k.slice(4)));
    if (key === 'assign_from') boxes.add(v.box);
    else if (key === 'interaction' || key === 'square') boxes.add('Model Terms');
    else if (key === 'infl_interaction' || key === 'infl_square') boxes.add('Inflation Model Terms');
    else for (const b of Object.keys(v)) boxes.add(b);
    for (const b of boxes) {
      const now = await j.boxContents(b);
      exp.set(`box ${b}`, { name: `${b} (set to ${now.join(', ') || 'empty'})`, read: () => j.boxContents(b), want: now, ok: same, show: got => got.join(', ') || 'empty' });
    }
  } else if (!KEEPS.has(key)) exp.clear();
}

// The options that no longer show what the step set, as failure texts
async function verifyOptions(exp) {
  const out = [];
  for (const e of exp.values()) {
    let got;
    try { got = await e.read(); } catch (err) { out.push(`option reverted: ${e.name}; the panel could not be read (${String(err.message).split('\n')[0]})`); continue; }
    if (!e.ok(got, e.want)) out.push(`option reverted: ${e.name}; the panel shows ${e.show(got)}`);
  }
  return out;
}

// ---- the pacing of option changes -----------------------------------------
//
// One option change, made through Jamovi.paced(): it returns once jamovi
// has answered it. A change jamovi lost, or never answered, fails the step.
// A change that sends no request is counted (none), and logged when one was
// expected; on a page whose socket is not tapped it is counted (untracked).
const pacingTotal = { n: 0, ms: 0, none: 0, untracked: 0 };
// jamovi's own client exceptions during the run (jamovi.mjs, launch)
const pageErrors = [];
async function pace(j, ctx, what, change, { expectRequest = true, actionReset = false, requestFromChange = false } = {}) {
  const p = await j.paced(change, { requestWithin: expectRequest ? 5000 : 1500, actionReset, requestFromChange });
  const s = ctx.pacing;
  s.ms += p.ms; pacingTotal.ms += p.ms;
  if (p.untracked) { s.untracked++; pacingTotal.untracked++; return; }
  if (p.none) { s.none++; pacingTotal.none++; if (expectRequest) log(`  pacing: no analysis request followed ${what}`); return; }
  if (p.timeout) throw new StepError(`option change not answered: ${what} (revision ${p.rev}): no final results within 120 s`);
  s.n++; pacingTotal.n++;
  // The options its request changed, for the check of unrequested changes
  s.changes.push(p.changed ?? {});
  if (p.lost.length) throw new StepError(`option change lost by jamovi: ${what}; ${p.lost.join('; ')}`);
}

// ---- actions ------------------------------------------------------------

const INFL_BUILDER = { supplier: 'Inflation predictors', terms: 'Inflation Model Terms' };

async function runAction(j, a, ctx) {
  const [key] = Object.keys(a);
  const v = a[key];
  switch (key) {
    case 'open_library': return j.openLibrary(v);
    case 'show_library': return j.showLibrary();
    case 'analysis': await j.openAnalysis(ctx.menu, v); ctx.analysis = v; return;
    case 'edit_analysis': await j.editAnalysis(v); ctx.analysis = v; return;
    case 'assign': for (const [box, vars] of Object.entries(v)) await pace(j, ctx, `the move of ${arr(vars).join(', ')} into "${box}"`, () => j.assign(box, arr(vars))); return;
    case 'assign_from': return pace(j, ctx, `the move of ${arr(v.vars).join(', ')} into "${v.box}"`, () => j.assignFrom(v.supplier, v.box, arr(v.vars)));
    case 'unassign': for (const [box, vars] of Object.entries(v)) await pace(j, ctx, `the move of ${arr(vars).join(', ')} out of "${box}"`, () => j.unassign(box, arr(vars))); return;
    // 1.1.0's Model Builder (X8): an interaction of predictors, a square
    // through the power box, and a covariate's row of Transformations
    case 'interaction': return pace(j, ctx, `the interaction ${arr(v).join(' x ')}`, () => j.interaction(arr(v)));
    case 'square': return pace(j, ctx, `the square of ${v}`, () => j.square(v));
    // 1.3.0's inflation Model Builder (EXTENSIONS_SPEC.md, Section 4.2)
    case 'infl_interaction': return pace(j, ctx, `the inflation interaction ${arr(v).join(' x ')}`, () => j.interaction(arr(v), INFL_BUILDER));
    case 'infl_square': return pace(j, ctx, `the inflation square of ${v}`, () => j.square(v, INFL_BUILDER));
    case 'transform':
      for (const [x, fn] of Object.entries(v)) {
        if ((await j.transformValue(x)) === String(fn)) await j.transform(x, fn);
        else await pace(j, ctx, `the transformation of ${x} = ${fn}`, () => j.transform(x, fn));
      }
      return;
    case 'try_assign':
      for (const [box, vars] of Object.entries(v)) {
        let placed = false;
        await pace(j, ctx, `the move of ${arr(vars).join(', ')} into "${box}"`, async () => { placed = await j.tryAssign(box, arr(vars)); }, { expectRequest: false });
        log(`  try_assign ${arr(vars).join(', ')} to "${box}": the arrow was ${placed ? 'enabled' : 'disabled'}`);
      }
      return;
    // A control already showing the value is set without pacing: jamovi
    // sends nothing for it
    case 'radio':
      for (const [o, val] of Object.entries(v)) {
        if (await j.radioChecked(o, val)) await j.radio(o, val);
        else await pace(j, ctx, `${o} = ${val}`, () => j.radio(o, val));
      }
      return;
    case 'checkbox':
      for (const [l, on] of Object.entries(v)) {
        const want = on === true || on === 'true';
        if ((await j.checkboxChecked(l)) === want) await j.checkbox(l, want);
        else await pace(j, ctx, `"${l}" ${want ? 'on' : 'off'}`, () => j.checkbox(l, want));
      }
      return;
    case 'text':
      for (const [l, val] of Object.entries(v)) {
        if (shows(await j.textValue(l), val)) await j.text(l, val);
        else await pace(j, ctx, `"${l}" = ${val}`, () => j.text(l, val));
      }
      return;
    case 'select':
      for (const [l, val] of Object.entries(v)) {
        if ((await j.selected(l)) === String(val)) await j.select(l, val);
        else await pace(j, ctx, `"${l}" = ${val}`, () => j.select(l, val));
      }
      return;
    case 'expand': return j.expand(v);
    case 'syntax_mode': return j.syntaxMode(v === true || v === 'true');
    case 'data_weights': return j.dataWeights(v === 'none' ? null : v);
    case 'clear_cells': return j.clearCells(v.column, arr(v.rows));
    case 'set_cells': return j.setCells(v.column, arr(v.rows), v.value);
    case 'fill_column': return j.fillColumn(v.column, v.value);
    case 'compute': return j.compute(v.name, v.formula);
    case 'copy_to_data': return j.copyToData(v.from, v.name, v.measure);
    case 'rename': for (const [from, to] of Object.entries(v)) await j.rename(from, to); return;
    // R3 part 2: rows typed below the last one, a column deleted, a row filter
    case 'add_rows': return j.addRows(arr(v));
    case 'delete_column': for (const c of arr(v)) await j.deleteColumn(c); return;
    case 'filter': return j.filter(v);
    case 'filter_active': return j.filterActive(v === true || v === 'true');
    case 'relabel': return j.relabel(v.column, v.levels);
    case 'reorder_levels': return j.reorderLevels(v.column, arr(v.order));
    case 'missing_values': return j.missingValues(v.column, arr(v.values));
    case 'measure': for (const [c, t] of Object.entries(v)) await j.measure(c, t); return;
    case 'datatype': for (const [c, t] of Object.entries(v)) await j.dataType(c, t); return;
    case 'new_file': return j.newFile();
    case 'save_as': return j.saveAs(path.join(tmp, 'files', v));
    case 'reopen': {
      await j.quit();
      await j.launch(path.join(tmp, 'files', v));
      return;
    }
    case 'open_fixture': {
      // A fixture in uitest/ (a CSV to import), opened from a copy in the
      // temporary folder; the original is only read
      const src = path.resolve(ROOT, ctx.fixtures[v]);
      const copy = path.join(tmp, 'files', path.basename(src));
      fs.copyFileSync(src, copy);
      await j.quit();
      await j.launch(copy);
      return;
    }
    case 'open_generated': {
      // A data set expected.R wrote to the temporary folder from an R
      // expression (the item file's generated section), imported from there
      const file = path.join(tmp, 'files', `generated_${v}.csv`);
      if (!fs.existsSync(file)) throw new StepError(`generated data "${v}" was not written by expected.R`);
      await j.quit();
      await j.launch(file);
      return;
    }
    case 'open_legacy': {
      // A copy in the temporary folder; the original is only read
      const src = path.resolve(ROOT, ctx.legacy[v]);
      const copy = path.join(tmp, 'files', `legacy_${v}${path.extname(src)}`);
      fs.copyFileSync(src, copy);
      await j.quit();
      await j.launch(copy);
      return;
    }
    // 1.4.0's Action (IMPROVEMENTS_SPEC.md, Section 8.4):
    // {open_data: {button: <label>, title: <the data set's title>}} clicks the
    // Action button ("<label>#2" for the second so labelled), paced, since the
    // click is the option change on which jamovi performs the action; then
    // waits for the new window with that title and its data drawn, which the
    // checks that follow read (mainWindow() is the newest window).
    // close_data closes it and returns to the window before it, whose focus
    // is then confirmed as before every action
    case 'open_data': {
      const before = j.dataWindows();
      // jamovi answers the click with the option set back to false once the
      // action is performed (lib/jamovi.mjs, paced(), actionReset)
      await pace(j, ctx, `the Action "${v.button}"`, () => j.clickAction(v.button), { actionReset: true });
      await j.waitDataWindow(before, v.title);
      return;
    }
    case 'close_data':
      await j.closeDataWindow();
      if (await j.ensureFocus()) log(`  focus: the jamovi window was not in front after close_data (foreground: ${session.lock?.foreground || 'none'}); brought back`);
      return;
    // Section 8.5: {resize_image: {image: <name>, keys: <n>}} focuses the
    // image and presses Ctrl+Right and Ctrl+Down n times each (right: and
    // down: set them apart; a negative number shrinks), paced, since jamovi
    // sends the image's new scales as an analysis request; ready signal: the
    // image drawn again with other bytes, within 60 s. A key sequence that no
    // analysis request follows is sent once more and logged (the owner, U5 of
    // 1.4.0, 2026-12-04; lib/jamovi.mjs, resizeImage())
    case 'resize_image': {
      const right = Number(v.right ?? v.keys ?? 0), down = Number(v.down ?? v.keys ?? 0);
      const before = await j.image(v.image, ctx.analysis);
      const none = ctx.pacing.none;
      let info = {};
      await pace(j, ctx, `the resize of ${v.image}`, async () => { info = await j.resizeImage(v.image, ctx.analysis, right, down); }, { requestFromChange: true });
      if (info.refocused) log(`  resize_image: ${v.image} had lost the focus 300 ms after the click (${info.refocused}); focused again before the keys`);
      if (info.retried) log(`  resize_image retry: no analysis request followed the keys within 5 s (${info.retried}); the keys sent once more`);
      if (ctx.pacing.none > none) throw new StepError(`resize_image: no analysis request followed the keys${info.retried ? ', sent twice' : ''} (the image's scales were not sent)${info.noRequest ? `; ${info.noRequest}` : ''}`);
      const end = Date.now() + 60000;
      let im = null;
      while (Date.now() < end) {
        im = await j.image(v.image, ctx.analysis);
        if (imageDrawn(im) && im.sha256 !== before.sha256) return;
        await sleep(500);
      }
      throw new StepError(`resize_image: ${v.image} was not drawn again within 60 s (${imageText(im)})`);
    }
    default: throw new Error(`unknown action "${key}"`);
  }
}

// ---- the run ------------------------------------------------------------

const rows = [];
const sheet = [];
const shotFailures = [];

// Save a screenshot into png/, and confirm the file was written. A failure
// is logged and recorded, and fails the run (writeOutputs()).
async function shoot(j, file) {
  try {
    if (process.env.UITEST_BREAK_SHOT === file) throw new Error('broken on purpose (UITEST_BREAK_SHOT)');
    await j.screenshot(path.join(shotDir, file));
    if (!(fs.statSync(path.join(shotDir, file)).size > 0)) throw new Error('the file is empty');
    return `png/${file}`;
  } catch (e) {
    const msg = String(e.message).replace(/\u001b\[\d+m/g, '').split('\n').filter(l => l.trim())[0] ?? 'unknown error';
    shotFailures.push({ file, error: msg });
    log(`  SCREENSHOT FAILED ${file}: ${msg}`);
    return null;
  }
}
// Append the option messages logged since the last call to messages.csv,
// and keep each user change from the panel under the step it is written
// with (C; lib/unrequested.mjs)
async function logMessages(j) {
  const ms = await j.drainMessages().catch(() => []);
  if (ms.length) fs.appendFileSync(msgFile, ms.map(m => messageLine(m, where)).join('\n') + '\n');
  for (const m of ms) {
    const u = tracker?.observe(m);
    if (u) (panelUsers[where] ??= []).push(u);
  }
}

// C after a step's own verdict (its checks recorded): a user change from the
// panel read after the checks, or at the quit, that takes the step past the
// changes the runner made fails the step's checks then, or adds one failed
// row to a step that has none. st: the step's record (stepC())
const unrequestedSteps = [];
function lateC(st, when) {
  const c = unrequested(panelUsers[st.tag] ?? [], st.made, st.changes);
  if (!c || c.users <= st.flagged) return;
  st.flagged = c.users;
  const text = `${c.text} (read ${when})`;
  if (!unrequestedSteps.includes(st.tag)) unrequestedSteps.push(st.tag);
  log(`  UNREQUESTED ${st.tag}: ${text}`);
  if (!st.rows.length) {
    const row = { ...st.base, check: 0, kind: 'unrequested', target: '', pass: false, expected: '', displayed: '', detail: text, screenshot: st.shot ?? 'NOT SAVED', result: 'fail' };
    rows.push(row);
    st.rows.push(row);
  }
  for (const r of st.rows) {
    if (r.pass) { r.pass = false; r.result = 'fail'; r.screenshot = r.screenshot ?? st.shot ?? 'NOT SAVED'; }
    r.detail = r.detail ? `${r.detail}; ${text}` : text;
  }
  st.card.failure = st.card.failure ? `${st.card.failure}; ${text}` : text;
}

let current = null;    // the jamovi being driven, for the interrupt handler
let where = 'start';   // the item and step, for the monitor
let prefix = 'raidermetrics-';   // the options panels' frame names (an item file's `module`)
const panelUsers = {};           // C: the user changes from the panel, by step
let tracker = null;              // C: the panels' option values (lib/unrequested.mjs, PanelTracker)
const snapDir = path.join(tmp, 'appdata_snapshot');
let restoreResult = null;
let notRun = null;     // why the run stopped before its end, if it did

// A locked session (or a session helper that stopped reporting while the
// runner was responsive; lib/session.mjs, check()) stops the run: the steps
// after it are not run, and no check is recorded as failed
class NotRun extends Error {}

log(`series ${series}: ${SERIES[series]}`);
log(`output: ${outDir}`);
log(`temporary folder: ${tmp}`);
const session = new Session(log);
await session.start();
const startBlock = await session.check();
if (startBlock) {
  log(`RESULT: NOT RUN (${startBlock})`);
  session.stop();
  process.exit(3);
}
session.monitor(path.join(outDir, 'monitor.csv'), () => ({ jamovi: current?.app ? current : null, where }));
const manifest = appdata.snapshot(snapDir);
fs.writeFileSync(PENDING, snapDir);
log(`snapshot of ${appdata.APPDATA_JAMOVI} outside modules: ${Object.keys(manifest.files).length} files`);
// The snapshot holds the event loop, so the session state is read afresh
// before the first check
await session.fresh();

// Ctrl+C or a closed console: quit jamovi, restore, and write what there
// is. A hard kill runs no handler; the PENDING_RESTORE marker then makes
// the next run refuse to start until --restore has been run.
let stopping = false;
for (const sig of ['SIGINT', 'SIGTERM', 'SIGBREAK', 'SIGHUP']) {
  process.on(sig, async () => {
    if (stopping) return;
    stopping = true;
    log(`${sig}: stopping`);
    try { if (current) await current.quit(); } catch (e) { log('quit on interrupt: ' + e.message); }
    finish();
    process.exit(130);
  });
}

try {
  for (const spec of plan) {
    const stem = spec.file.replace(/^clickthrough_|\.yaml$/g, '');
    for (const item of spec.items) {
      if (onlyItems && !onlyItems.has(item.id)) continue;
      const j = new Jamovi(SERIES[series], s => log('  ' + s));
      j.onPageError = (t, win) => pageErrors.push({ step: where, window: win, text: t });
      current = j;
      // The module whose options panels the items drive: raidermetrics, or
      // the item file's `module` (a probe module in a scratch item file)
      prefix = spec.module ? `${spec.module}-` : 'raidermetrics-';
      j.prefix = prefix;
      // Each panel's option values, for C's echoes (one tracker per launch)
      tracker = new PanelTracker(prefix);
      const ctx = { menu: spec.menu, legacy: spec.legacy ?? {}, fixtures: spec.fixtures ?? {}, analysis: spec.analysis };
      const card = { file: spec.file, id: item.id, title: item.title, steps: [] };
      let lastStep = null;   // C's record of the item's latest step (lateC())
      log(`${stem} item ${item.id}: ${item.title}`);
      where = `${stem}_${item.id}_launch`;
      try {
        let why = await session.check();
        if (why) throw new NotRun(why);
        await j.launch();
        for (const [si, step] of item.steps.entries()) {
          ctx.tag = `${stem}_${item.id}_${si + 1}`;
          where = ctx.tag;
          why = await session.check();
          if (why) throw new NotRun(why);
          const lockEvents = session.lockEvents;
          ctx.syntax = null;
          const shot = `${ctx.tag}.png`;
          const stepRows = [];
          let failure = null;
          ctx.timing = null;
          ctx.pacing = { n: 0, ms: 0, none: 0, untracked: 0, changes: [] };
          try {
            let stopWatch = null;
            let t0 = null;
            await j.beginStep(ctx.tag);
            // The plots this step checks as changed: their images before the
            // step's actions (V7's image check)
            ctx.images = {};
            for (const c of arr(step.check)) if (c.image_changed) ctx.images[c.image_changed] = await j.image(c.image_changed, ctx.analysis).catch(() => null);
            const actions = flat(step.do);
            const exp = new Map();   // the option guard's expectations
            for (const [ai, a] of actions.entries()) {
              await j.markAll();
              if (step.watch && !stopWatch && !('analysis' in a) && !('open_library' in a) && ctx.analysis && (await j.resultsFrames()).length)
                stopWatch = await j.watchTables(arr(step.watch), ctx.analysis).catch(() => null);
              if (step.timed && ai === actions.length - 1) t0 = Date.now();
              // The jamovi window in front, with the focus (jamovi.mjs, ensureFocus)
              if (await j.ensureFocus())
                log(`  focus: the jamovi window was not in front (foreground: ${session.lock?.foreground || 'none'}); brought back before ${Object.keys(a)[0]}`);
              await runAction(j, a, ctx);
              // A timed action is followed by nothing until it has settled
              if (t0 === null) { await expectAfter(j, a, exp); await logMessages(j); }
            }
            if (process.env.UITEST_REVERT_RADIO) {
              const [o, val] = process.env.UITEST_REVERT_RADIO.split(':');
              if (exp.has(`radio ${o}`)) { log(`  UITEST_REVERT_RADIO: clicking ${o} = ${val}, untracked`); await j.radio(o, val); }
            }
            await j.settle();
            if (t0 !== null) {
              const ready = await j.statusReady().catch(() => false);
              ctx.timing = { ms: Date.now() - t0, ready };
              log(`  timed: ${ctx.timing.ms} ms from the last action to settled${ready ? ' and Ready' : ' (status bar NOT at Ready)'}`);
              await expectAfter(j, actions.at(-1), exp);
            }
            ctx.watch = stopWatch ? await stopWatch() : null;
            const reverted = await verifyOptions(exp);
            if (reverted.length) failure = reverted.join('; ');
          } catch (e) {
            // Keep Playwright's call log, which says what the action waited for
            failure = e instanceof StepError ? e.message : 'action failed: ' + String(e.message).replace(/\u001b\[\d+m/g, '').split('\n').filter(l => l.trim()).slice(0, 6).join(' / ');
          }
          // C (IMPROVEMENTS_SPEC.md, Section 8.1): the step's user changes
          // from the panel so far, after the option guard, against the
          // changes the runner made (paced, or without a request)
          await logMessages(j);
          const stC = { tag: ctx.tag, made: ctx.pacing.n + ctx.pacing.none, changes: ctx.pacing.changes, flagged: 0, rows: stepRows, shot: null, card: null,
                        base: { series, file: spec.file, item: item.id, step: si + 1, step_name: step.name } };
          const cNow = unrequested(panelUsers[ctx.tag] ?? [], stC.made, stC.changes);
          if (cNow) {
            stC.flagged = cNow.users;
            if (!unrequestedSteps.includes(ctx.tag)) unrequestedSteps.push(ctx.tag);
            log(`  UNREQUESTED ${ctx.tag}: ${cNow.text}`);
            failure = failure ? `${failure}; ${cNow.text}` : cNow.text;
          }
          // A session locked at any time during the step: its checks are not
          // recorded, and the run stops
          why = await session.check();
          if (why || session.lockEvents !== lockEvents)
            throw new NotRun(why ?? 'session locked during the step: the clipboard was unavailable');
          const stepShot = await shoot(j, shot);
          for (const [ci, chk] of arr(step.check).entries()) {
            let r;
            if (failure) r = { kind: Object.keys(chk)[0], target: JSON.stringify(Object.values(chk)[0]), pass: false, expected: '', displayed: '', detail: failure };
            else {
              try { r = await runCheck(j, chk, ctx); } catch (e) { r = { kind: Object.keys(chk)[0], target: '', pass: false, expected: '', displayed: '', detail: 'check failed: ' + String(e.message).split('\n')[0] }; }
            }
            // A failed check's own screenshot, of the window as the check saw it
            if (!r.pass) r.screenshot = await shoot(j, `${ctx.tag}_check${ci + 1}_fail.png`) ?? 'NOT SAVED';
            const row = { series, file: spec.file, item: item.id, step: si + 1, step_name: step.name, check: ci + 1, ...r, result: r.pass ? 'pass' : 'fail' };
            rows.push(row);
            stepRows.push(row);
            if (!r.pass) log(`  FAIL ${item.id}.${si + 1}.${ci + 1} ${r.kind} ${r.target}: expected ${r.expected} | displayed ${r.displayed} | ${r.detail}`);
          }
          // C's failure in a step that has no checks: one failed row, so the
          // run counts it as it counts a failed check
          if (cNow && !stepRows.length) {
            const row = { ...stC.base, check: 0, kind: 'unrequested', target: '', pass: false, expected: '', displayed: '', detail: failure, screenshot: stepShot ?? 'NOT SAVED', result: 'fail' };
            rows.push(row);
            stepRows.push(row);
            log(`  FAIL ${item.id}.${si + 1} unrequested: ${failure}`);
          }
          const cardStep = { name: step.name, shot: stepShot, rows: stepRows, failure };
          card.steps.push(cardStep);
          Object.assign(stC, { shot: stepShot, card: cardStep });
          lastStep = stC;
          // C again, for the messages read during the checks
          await logMessages(j);
          lateC(stC, 'after the checks');
          failure = cardStep.failure;
          const pc = ctx.pacing;
          const paced = pc.n || pc.none || pc.untracked ? `; paced ${pc.n} change(s) in ${(pc.ms / 1000).toFixed(1)} s${pc.none ? `, ${pc.none} without a request` : ''}${pc.untracked ? `, ${pc.untracked} untracked` : ''}` : '';
          log(`  step ${si + 1} (${step.name}): ${stepRows.filter(r => r.pass).length}/${stepRows.length} passed${paced}${failure ? ' - ' + failure : ''}`);
        }
      } catch (e) {
        if (e instanceof NotRun) throw e;
        log(`  item failed: ${String(e.message).split('\n')[0]}`);
        card.error = String(e.message).split('\n')[0];
      } finally {
        try { const q = await j.quit(); log(`  quit: ${q.clean ? 'clean' : 'NOT clean'} (${q.ms} ms)`); card.quit = q; } catch (e) { log('  quit error: ' + e.message); card.quit = { clean: false, error: e.message }; }
        await logMessages(j);
        // C for the messages read at the quit, which count to the last step
        if (lastStep && where === lastStep.tag) lateC(lastStep, 'at the quit');
      }
      sheet.push(card);
    }
  }
} catch (e) {
  if (!(e instanceof NotRun)) throw e;
  notRun = e.message;
  log(`STOPPED: ${notRun}`);
} finally {
  if (!stopping) finish();
}

// Restore %APPDATA%\jamovi (once jamovi is confirmed gone) and write the outputs
function finish() {
  try {
    assertNotRunning();
    restoreResult = appdata.restore(snapDir);
    log(`restore: ${restoreResult.written} files written back, ${restoreResult.removed} removed; byte for byte identical: ${restoreResult.identical}; modules folder changed: ${restoreResult.modulesChanged.length ? restoreResult.modulesChanged.join(', ') : 'no'}`);
    if (!restoreResult.identical) log('  differ: ' + restoreResult.differ.concat(restoreResult.dirsDiffer).join(', '));
    if (restoreResult.identical) fs.rmSync(PENDING, { force: true });
  } catch (e) {
    log('RESTORE FAILED: ' + e.message + `\n  snapshot kept in ${snapDir}; run: node run.mjs --restore "${snapDir}"`);
  }
  session.stop();
  writeOutputs();
}

// ---- outputs ------------------------------------------------------------

function writeOutputs() {
  const cols = ['series', 'file', 'item', 'step', 'step_name', 'check', 'kind', 'target', 'expected', 'displayed', 'result', 'detail', 'screenshot'];
  const q = x => { const s = String(x ?? ''); return /[",\n\r]/.test(s) ? `"${s.replace(/"/g, '""').replace(/\r?\n/g, ' ')}"` : s; };
  fs.writeFileSync(path.join(outDir, 'results.csv'), [cols.join(','), ...rows.map(r => cols.map(c => q(r[c])).join(','))].join('\n') + '\n', 'utf8');
  const pass = rows.filter(r => r.pass).length;
  const summary = { series, exe: SERIES[series], date, checks: rows.length, passed: pass, failed: rows.length - pass, items: sheet.length,
                    screenshot_failures: shotFailures, restore: restoreResult, not_run: notRun,
                    pacing: { changes: pacingTotal.n, seconds: Math.round(pacingTotal.ms / 100) / 10, without_request: pacingTotal.none, untracked: pacingTotal.untracked },
                    helper_gaps: session?.gaps ?? [], helper_read_late: session?.readLate ?? [], page_errors: pageErrors,
                    unrequested_changes: { steps: unrequestedSteps.length, where: unrequestedSteps,
                      panel_user_changes: Object.values(panelUsers).reduce((a, u) => a + u.length, 0) },
                    image_checks: { checks: rows.filter(r => /^image_/.test(r.kind)).length, passed: rows.filter(r => /^image_/.test(r.kind) && r.pass).length } };
  fs.writeFileSync(path.join(outDir, 'summary.json'), JSON.stringify(summary, null, 1) + '\n');
  fs.writeFileSync(path.join(outDir, 'contact_sheet.html'), contactSheet(summary));
  log(`checks: ${rows.length}, passed ${pass}, failed ${rows.length - pass}`);
  log(`page errors (jamovi's client): ${pageErrors.length}`);
  log(`pacing: ${pacingTotal.n} option changes paced in ${(pacingTotal.ms / 1000).toFixed(1)} s; ${pacingTotal.none} without a request, ${pacingTotal.untracked} untracked`);
  log(`unrequested option changes from the panel: ${unrequestedSteps.length} step(s)${unrequestedSteps.length ? ' (' + unrequestedSteps.join(', ') + ')' : ''}; user changes from the panel: ${Object.values(panelUsers).reduce((a, u) => a + u.length, 0)}`);
  log(`session helper gaps over 2 s: ${session?.gaps?.length ?? 0}${session?.gaps?.length ? ' (' + session.gaps.map(g => `${g.end_utc} ${g.helper_s} s`).join(', ') + ')' : ''}; lines read late (the runner held): ${session?.readLate?.length ?? 0}`);
  if (shotFailures.length)
    log(`SCREENSHOTS NOT SAVED: ${shotFailures.length} (${shotFailures.map(s => `${s.file}: ${s.error}`).join('; ')})`);
  const itemErrors = sheet.filter(c => c.error).length;
  if (notRun) {
    log(`RESULT: NOT RUN (${notRun}; the checks recorded before it are kept, the rest were not run)`);
    log(`wrote ${path.join(outDir, 'results.csv')} and contact_sheet.html`);
    process.exitCode = 3;
    return;
  }
  const ok = rows.length > 0 && pass === rows.length && !shotFailures.length && !itemErrors && restoreResult?.identical;
  log(`RESULT: ${ok ? 'PASS' : 'FAIL'}${ok ? '' : ` (${[pass < rows.length ? `${rows.length - pass} checks failed` : '', shotFailures.length ? `${shotFailures.length} screenshots not saved` : '', itemErrors ? `${itemErrors} items stopped early` : '', restoreResult?.identical ? '' : 'restore not identical'].filter(Boolean).join(', ')})`}`);
  log(`wrote ${path.join(outDir, 'results.csv')} and contact_sheet.html`);
  process.exitCode = ok ? 0 : 1;
}

function contactSheet(summary) {
  const esc = s => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const cards = sheet.map(c => {
    const all = c.steps.flatMap(s => s.rows);
    const bad = all.filter(r => !r.pass).length;
    const failShot = r => r.screenshot && r.screenshot !== 'NOT SAVED' ? ` <a href="${esc(r.screenshot)}">screenshot</a>` : ' <strong>screenshot NOT SAVED</strong>';
    const steps = c.steps.map(s => `
      <figure class="step">
        ${s.shot ? `<a href="${esc(s.shot)}"><img src="${esc(s.shot)}" alt="${esc(c.file)} item ${esc(c.id)}, step ${esc(s.name)}" loading="lazy"></a>` : '<p class="bad"><strong>Screenshot NOT SAVED</strong> (the run fails)</p>'}
        <figcaption><strong>${esc(s.name)}</strong> ${s.rows.filter(r => r.pass).length}/${s.rows.length}${s.failure ? ` <span class="bad">${esc(s.failure)}</span>` : ''}
          <ul>${s.rows.map(r => `<li class="${r.pass ? 'ok' : 'bad'}">${r.pass ? 'pass' : 'FAIL'} ${esc(r.kind)} ${esc(r.target)}${r.pass ? '' : `: expected ${esc(r.expected)}, shown ${esc(r.displayed)} ${esc(r.detail)}${failShot(r)}`}</li>`).join('')}</ul>
        </figcaption>
      </figure>`).join('');
    return `<section class="item ${bad || c.error ? 'has-bad' : ''}">
      <h2>${esc(c.file.replace(/^clickthrough_|\.yaml$/g, ''))} ${esc(c.id)}. ${esc(c.title)} <span class="count">${all.length - bad}/${all.length}</span></h2>
      ${c.error ? `<p class="bad">${esc(c.error)}</p>` : ''}${c.quit && !c.quit.clean ? '<p class="bad">jamovi did not quit cleanly</p>' : ''}
      <div class="steps">${steps}</div></section>`;
  }).join('\n');
  const r = summary.restore;
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>UI suite ${esc(summary.series)} ${esc(summary.date)}</title>
<style>
:root { --bg: #fafaf8; --fg: #1d1d1b; --muted: #6b6b66; --card: #ffffff; --line: #e2e1dc; --ok: #2f6b3a; --bad: #b3261e; }
@media (prefers-color-scheme: dark) { :root { --bg: #1a1a19; --fg: #ecebe6; --muted: #a3a29c; --card: #242423; --line: #3a3a38; --ok: #7fc28a; --bad: #ff8a80; } }
body { margin: 0; padding: 24px 16px; background: var(--bg); color: var(--fg); font: 14px/1.45 system-ui, sans-serif; }
header, section { max-width: 1400px; margin: 0 auto 20px; }
h1 { font-size: 20px; margin: 0 0 6px; } h2 { font-size: 16px; margin: 0 0 10px; }
.meta { color: var(--muted); }
section.item { background: var(--card); border: 1px solid var(--line); border-radius: 8px; padding: 14px; }
section.has-bad { border-color: var(--bad); }
.count { color: var(--muted); font-weight: normal; }
.steps { display: grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap: 14px; }
figure { margin: 0; } img { width: 100%; height: auto; border: 1px solid var(--line); border-radius: 4px; }
figcaption ul { margin: 6px 0 0; padding-left: 18px; font-size: 12px; max-height: 220px; overflow: auto; }
.ok { color: var(--ok); } .bad { color: var(--bad); }
</style></head><body>
<header><h1>raidermetrics UI suite: jamovi ${esc(summary.series)}</h1>
<p class="meta">${esc(summary.date)} · ${esc(summary.exe)} · ${summary.items} items · ${summary.checks} checks: ${summary.passed} passed, <span class="${summary.failed ? 'bad' : 'ok'}">${summary.failed} failed</span>${summary.screenshot_failures.length ? ` · <span class="bad"><strong>${summary.screenshot_failures.length} screenshots NOT SAVED; the run fails</strong></span>` : ''}</p>
${summary.not_run ? `<p class="bad"><strong>NOT RUN: ${esc(summary.not_run)}.</strong> The checks below were recorded before it; the rest were not run.</p>` : ''}
<p class="meta">%APPDATA%\\jamovi restored:${r ? (r.identical ? 'identical to the snapshot, byte for byte' : 'NOT identical') + `; modules folder changed: ${r.modulesChanged.length ? esc(r.modulesChanged.join(', ')) : 'no'}` : 'restore did not run'}</p></header>
${cards}
</body></html>
`;
}
