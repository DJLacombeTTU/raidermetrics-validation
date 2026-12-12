// manual_shots.mjs
//
// The user manual's screenshot driver (MANUAL_SPEC.md, Section 3.4, MD-11;
// phase D2). It reads manual/shots.yaml and, for each shot, launches jamovi
// 2.7.41, opens the shot's bundled data set, runs its steps in the item
// files' step vocabulary with the UI suite's pacing, expands the named panel
// sections, scrolls as the shot says, waits for the results and plots to
// settle, saves the window's PNG (manual/images/raw/<id>.png) and writes the
// box of each marked element, read from the page, to <id>.json. The PNG is
// never edited: the markers and any crop are drawn at build time
// (manual/R/markers.R).
//
// It reuses lib/jamovi.mjs (launch, quit, the panel, the results, the
// pacing, the focus) and lib/session.mjs (the session rules) unchanged, and
// changes nothing that run.mjs uses. It takes no snapshot of %APPDATA%\jamovi:
// the phase snapshots the folder before the first launch and restores it at
// the end (uitest\run.mjs --restore <folder>). Before each launch it empties
// jamovi's Recent list (settings.json, backstage.recents), which names files
// outside the bundled data sets; the restore puts the list back.
//
// Usage, from the repository root, jamovi closed, on the console, the
// computer not used:
//   node uitest/manual_shots.mjs --log <folder outside the repository>
//        [--only id,id,...] [--out manual/images/raw] [--shots manual/shots.yaml]
// A shot that fails is retried once from a fresh launch; a second failure is
// recorded and the run goes on. The run record (run.csv, run.json, run.log)
// goes to the log folder. Exit status: 0 when every shot was taken, 1 when
// any failed, 3 when the session rules stopped the run.
//
// Clean mode (D6, MANUAL_SPEC.md Section 15, "The clean mode of the
// screenshot driver"): on when shots.yaml sets `clean: true` at its top, or
// with --clean. After a shot's steps and scrolling, and just before its
// screenshot: (1) every scroll bar drawn in any frame is made transparent at
// its own measured thickness, so that nothing moves (::-webkit-scrollbar on
// the marked elements only; jamovi's own hidden scroll bars stay hidden); (2) the focus is taken from every
// frame, text selections are removed and spell checking is turned off in
// every field (a shot with keep_focus keeps its focus); (3) every list's
// selection is cleared with the list's own clearSelection() (keep_selection
// keeps it); (4) the pointer is moved off the page and the driver waits for
// hover effects to end, then checks that no element in any frame matches
// :hover (keep_hover keeps the pointer where the steps left it). The client
// size of every scroll container in every frame, and the box of every marked
// element, are read before and after: a difference fails the shot, as does an
// analysis request or option change sent during these steps, or a privacy
// hit. The box of every visible element is written to <log>/<id>.rects.json,
// and, for a shot with a crop, those an edge of the crop cuts through to
// <log>/<id>.edges.json. Without clean mode the driver behaves as in D2 and
// D3e.
//
// The welcome view (D6b; the owner's decision 3 on D6): in clean mode a shot
// fails when its crop meets the results pane's empty view, the jamovi logo
// and its version line over an empty results pane, read from the page's
// elements (welcomeBoxes()). The same test over a finished run's box files:
//   node uitest/manual_shots.mjs --log <folder> --welcome-check <folder of
//        <id>.rects.json files> [--only id,...]
// writes <log>/welcome_check.json and .csv; it launches nothing, needs no
// installed module, and exits 1 when any crop meets the view.

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { Jamovi, SERIES, StepError, sleep, shows } from './lib/jamovi.mjs';
import { Session } from './lib/session.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..');
const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const shotsFile = path.resolve(ROOT, opt('--shots', 'manual/shots.yaml'));
const outDir = path.resolve(ROOT, opt('--out', 'manual/images/raw'));
const logDir = opt('--log', null);
const only = opt('--only', null) ? new Set(opt('--only').split(',')) : null;
if (!logDir) { console.error('--log <folder> is required (outside the repository)'); process.exit(2); }
fs.mkdirSync(logDir, { recursive: true });
fs.mkdirSync(outDir, { recursive: true });

const logFile = path.join(logDir, 'run.log');
const stamp = () => new Date().toISOString().replace('T', ' ').slice(0, 19);
function log(s) { const l = `${stamp()} ${s}`; console.log(l); fs.appendFileSync(logFile, l + '\n'); }

// ---- the shot list --------------------------------------------------------

// shots.yaml read with R's yaml package (the UI suite has no YAML reader of
// its own; expected.R reads the item files the same way)
function readShots(file) {
  const r = 'C:\\Program Files\\R\\R-4.5.3\\bin\\Rscript.exe';
  const code = 'x <- yaml::read_yaml(commandArgs(TRUE)[1]); cat(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", digits = NA))';
  return JSON.parse(execFileSync(r, ['-e', code, file], { encoding: 'utf8', maxBuffer: 64 << 20 }));
}
const spec = readShots(shotsFile);
const arr = x => Array.isArray(x) ? x : [x];
const CLEAN = args.includes('--clean') || spec.clean === true;

// ---- the results pane's welcome view (D6b) ---------------------------------
//
// With no analysis, jamovi 2.7.41's results pane (the jmv-results element)
// is empty but for its placeholder, ResultsView's div.icon-info-box: the
// jamovi logo, an svg of 75 x 67.5 px, a separator and div.version-text
// ("version 2.7.41"), in a box 400 px wide centred in the pane. The box gains
// the class hidden once an analysis is created, and showWelcome() hides it
// too while its div.jmv-welcome-panel, which fills the pane, is shown (read
// from 2.7.41's client, assets/main-BVyb4k5N.js and main-DwzI-07U.css). A
// shot's crop must not show the placeholder where it is drawn, nor a welcome
// panel (the owner's decision 3 on D6). A crop that takes in part of the
// empty pane without the placeholder is reported, not failed: the owner's
// own scan of D6's images found the logo inside a crop only in
// formula-filter, and accepted the empty pane's edge in the others
function boxesInCrop(boxes, crop) {
  const c = crop ?? { x: 0, y: 0, width: 1e9, height: 1e9 };
  const X0 = c.x, Y0 = c.y, X1 = c.x + c.width, Y1 = c.y + c.height;
  return boxes.filter(b => b.r[0] < X1 && b.r[2] > X0 && b.r[1] < Y1 && b.r[3] > Y0);
}

// Live: the boxes of the welcome view, clipped by their scrolling ancestors
// and the window, in the main window's CSS pixels. The placeholder's parts
// (the logo, the separator and the version line) count only where they are
// drawn on top: a grid of points over each is hit-tested with
// elementFromPoint while every element takes pointer events (a style added
// for the test and removed), since elementFromPoint passes through an
// element with pointer-events: none, and a dialog over the empty pane (the
// library, in D6's install shots) can be drawn above the logo yet not be
// hit. Each part's box is kept only from its points that are drawn. The
// empty pane is returned too, marked info, for the record
async function welcomeBoxes(j) {
  const w = await j.mainWindow();
  return w.evaluate(() => {
    const st = document.createElement('style');
    st.textContent = '* { pointer-events: auto !important; }';
    document.head.appendChild(st);
    try {
    const visible = e => !!e && e.checkVisibility?.({ checkOpacity: true, checkVisibilityCSS: true, opacityProperty: true, visibilityProperty: true });
    const clip = e => {
      const r = e.getBoundingClientRect();
      let x0 = r.left, y0 = r.top, x1 = r.right, y1 = r.bottom;
      for (let p = e.parentElement; p; p = p.parentElement) {
        const s = getComputedStyle(p);
        if (/(hidden|auto|scroll|clip)/.test(s.overflowX + s.overflowY)) {
          const q = p.getBoundingClientRect();
          x0 = Math.max(x0, q.left); y0 = Math.max(y0, q.top); x1 = Math.min(x1, q.right); y1 = Math.min(y1, q.bottom);
        }
      }
      x0 = Math.max(x0, 0); y0 = Math.max(y0, 0); x1 = Math.min(x1, innerWidth); y1 = Math.min(y1, innerHeight);
      return x1 - x0 < 1 || y1 - y0 < 1 ? null : [x0, y0, x1, y1].map(v => +v.toFixed(1));
    };
    // the drawn part of an element: the box of its grid points (7 x 5) at
    // which it, or an element inside it, is the topmost element
    const drawn = e => {
      const r = clip(e);
      if (!r) return null;
      let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
      for (let a = 0; a < 7; a++) for (let b = 0; b < 5; b++) {
        const x = r[0] + (r[2] - r[0]) * (a + 0.5) / 7, y = r[1] + (r[3] - r[1]) * (b + 0.5) / 5;
        const h = document.elementFromPoint(x, y);
        if (h && (h === e || e.contains(h))) { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); }
      }
      return x0 === Infinity ? null : [x0, y0, x1, y1].map(v => +v.toFixed(1));
    };
    const out = [];
    for (const e of document.querySelectorAll('.icon-info-box')) {
      if (e.classList.contains('hidden') || !visible(e)) continue;
      for (const [sel, what] of [['svg', 'the logo'], ['.version-separator', 'the version line\'s separator'], ['.version-text', 'the version line']])
        for (const p of e.querySelectorAll(sel)) {
          const r = visible(p) ? drawn(p) : null;
          if (r) out.push({ what, r });
        }
      const pane = e.closest('jmv-results');
      const q = visible(pane) ? clip(pane) : null;
      if (q) out.push({ what: 'the empty results pane', r: q, info: true });
    }
    for (const e of document.querySelectorAll('.jmv-welcome-panel')) {
      if (e.classList.contains('jmv-welcome-panel-hidden') || !visible(e)) continue;
      const r = drawn(e);
      if (r) out.push({ what: 'the welcome panel', r });
    }
    return out;
    } finally { st.remove(); }
  });
}

// From a run's box files (<id>.rects.json, visibleRects()), which record the
// placeholder's version line (div.version-text) and its logo (the svg of
// 75 x 67.5 px) but not the pane, which has no text of its own. The empty
// pane holds nothing but the placeholder, so any other recorded element that
// overlaps a part of it is drawn over it (a dialog or a menu): such a part is
// counted covered. The box files' own drawn-on-top test used elementFromPoint
// without forcing pointer events, so it cannot be trusted for this. The pane
// is placed from the placeholder, for the record only: the logo, separator
// and version line form a group 250 px wide centred in the pane, whose right
// edge is the window's, so the pane starts at twice the group's centre less
// the window's width
function welcomeFromRects(rects, width = 1280) {
  const isLogo = x => x.tag === 'svg' && Math.abs((x.f[2] - x.f[0]) - 75) < 0.6 && Math.abs((x.f[3] - x.f[1]) - 67.5) < 0.6;
  const isText = x => /^(version-text|icon-version|icon-info-box|jmv-welcome)/.test(x.cls);
  const inside = (a, b) => a[0] >= b[0] - 0.5 && a[2] <= b[2] + 0.5 && a[1] >= b[1] - 0.5 && a[3] <= b[3] + 0.5;
  const lines = rects.filter(isText);
  // the version number's own span, inside a version line
  const isNum = x => x.tag === 'span' && lines.some(l => l !== x && inside(x.f, l.f));
  const parts = rects.filter(x => isLogo(x) || isText(x) || isNum(x));
  const others = rects.filter(x => !parts.includes(x));
  const over = (a, b) => a[0] < b[2] && a[2] > b[0] && a[1] < b[3] && a[3] > b[1];
  const els = [], covered = [];
  const coverOf = x => others.filter(o => over(o.r, x.r));
  for (const x of parts) {
    const what = isLogo(x) ? 'the logo' : `the ${x.cls ? x.cls.split('.')[0] : x.tag} element ("${x.text}")`;
    // the version number's span is covered with the line that holds it
    const line = isNum(x) ? lines.find(l => inside(x.f, l.f)) : null;
    const by = line && coverOf(line).length ? coverOf(line) : coverOf(x);
    (by.length ? covered : els).push({ what, r: x.r, by: by.slice(0, 3).map(o => `${o.cls || o.tag} "${o.text.slice(0, 24)}"`) });
  }
  const logo = parts.find(isLogo);
  const pane = logo ? { what: 'the empty results pane (placed from the logo)', r: [Math.max(0, 2 * (logo.f[0] + 125) - width), 0, width, 1e9] } : null;
  return { els, covered, pane };
}

if (opt('--welcome-check', null)) {
  const dir = path.resolve(opt('--welcome-check'));
  const ids = (spec.shots ?? []).filter(s => !only || only.has(s.id));
  const rows = [];
  let bad = 0;
  for (const s of ids) {
    const f = path.join(dir, `${s.id}.rects.json`);
    if (!fs.existsSync(f)) { rows.push({ id: s.id, result: 'no box file' }); bad++; continue; }
    const { rects } = JSON.parse(fs.readFileSync(f, 'utf8'));
    const { els, covered, pane } = welcomeFromRects(rects, 1280);
    const hitEls = boxesInCrop(els, s.crop), hitCov = boxesInCrop(covered, s.crop), hitPane = pane ? boxesInCrop([pane], s.crop) : [];
    const result = hitEls.length ? 'FAIL' : 'pass';
    if (result !== 'pass') bad++;
    rows.push({ id: s.id, result, placeholder: els.length + covered.length > 0, crop: s.crop ?? null,
      elements: hitEls.map(b => `${b.what} [${b.r.join(', ')}]`).join('; '),
      covered: hitCov.map(b => `${b.what} [${b.r.join(', ')}] under ${b.by.join(', ')}`).join('; '),
      pane: hitPane.map(b => `${b.what} from x = ${b.r[0].toFixed(1)}`).join('; ') });
  }
  fs.writeFileSync(path.join(logDir, 'welcome_check.json'), JSON.stringify(rows, null, 1) + '\n');
  const q = v => `"${String(v ?? '').replace(/"/g, '""')}"`;
  fs.writeFileSync(path.join(logDir, 'welcome_check.csv'), ['id,result,placeholder,crop,elements,covered,pane',
    ...rows.map(r => [r.id, r.result, r.placeholder, r.crop ? `${r.crop.x} ${r.crop.y} ${r.crop.width} ${r.crop.height}` : '', r.elements, r.covered, r.pane].map(q).join(','))].join('\n') + '\n');
  const nPh = rows.filter(r => r.placeholder).length;
  console.log(`welcome check: ${rows.length} shots; ${nPh} with the placeholder in the window; ${bad} failed (the placeholder drawn inside the crop, or no box file); ` +
    `${rows.filter(r => r.covered).length} with a covered part of it inside the crop; ${rows.filter(r => r.pane).length} whose crop takes in part of the empty pane (reported only)`);
  for (const r of rows.filter(r => r.result !== 'pass' || r.placeholder))
    console.log(`  ${r.id}: ${r.result}${r.elements ? ' | drawn: ' + r.elements : ''}${r.covered ? ' | covered: ' + r.covered : ''}${r.pane ? ' | ' + r.pane : ''}`);
  process.exit(bad ? 1 : 0);
}

// The installed module's version must be the shot list's
const installedVersion = (() => {
  const d = fs.readFileSync(path.join(process.env.APPDATA, 'jamovi/modules/raidermetrics/R/raidermetrics/DESCRIPTION'), 'utf8');
  return /^Version:\s*(\S+)/m.exec(d)?.[1];
})();
if (installedVersion !== spec.version) {
  console.error(`the installed raidermetrics is ${installedVersion}, not shots.yaml's ${spec.version}`);
  process.exit(2);
}

// ---- jamovi's Recent list ---------------------------------------------------

// jamovi lists recent files in its file menu (settings.json,
// backstage.recents); they name files outside the bundled data sets, so the
// list is emptied before each launch (jamovi closed). The phase's restore
// of %APPDATA%\jamovi puts it back
const SETTINGS = path.join(process.env.APPDATA, 'jamovi', 'settings.json');
function emptyRecents() {
  if (!fs.existsSync(SETTINGS)) return;
  const s = JSON.parse(fs.readFileSync(SETTINGS, 'utf8'));
  if (s.backstage?.recents?.length) { s.backstage.recents = []; fs.writeFileSync(SETTINGS, JSON.stringify(s)); }
}

// ---- privacy ---------------------------------------------------------------

// Text a public screenshot must not show: the Windows user name, a user
// folder path, the computer name, an e-mail address. Read from the
// environment, never written into this file or the run's outputs (a hit is
// recorded by its kind only)
const PRIVATE = [
  ['user name', new RegExp(process.env.USERNAME.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i')],
  ['computer name', new RegExp(process.env.COMPUTERNAME.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i')],
  ['user folder path', /[A-Z]:[\\/]Users[\\/]/i],
  ['e-mail address', /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/],
];
// The visible text of the window and of every frame in it (what a reader
// of the image could read, and more: text scrolled out of view counts too)
async function privacyHits(j) {
  const w = await j.mainWindow();
  const texts = [await w.title().catch(() => '')];
  for (const f of w.frames()) texts.push(await f.evaluate(() => document.body?.innerText ?? '').catch(() => ''));
  const all = texts.join('\n');
  return PRIVATE.filter(([, re]) => re.test(all)).map(([k]) => k);
}

// ---- the pacing (run.mjs's pace(), for the driver) ---------------------------

async function pace(j, ctx, what, change, { expectRequest = true, actionReset = false, requestFromChange = false } = {}) {
  const p = await j.paced(change, { requestWithin: expectRequest ? 5000 : 1500, actionReset, requestFromChange });
  ctx.pacing.ms += p.ms;
  if (p.untracked) { ctx.pacing.untracked++; return; }
  if (p.none) { ctx.pacing.none++; if (expectRequest) log(`  pacing: no analysis request followed ${what}`); return; }
  if (p.timeout) throw new StepError(`option change not answered: ${what} (revision ${p.rev}): no final results within 120 s`);
  ctx.pacing.n++;
  if (p.lost.length) throw new StepError(`option change lost by jamovi: ${what}; ${p.lost.join('; ')}`);
}

// ---- the steps -----------------------------------------------------------------
//
// The item files' vocabulary (run.mjs, runAction()), for what the shots use,
// with the same pacing; and a few steps of the driver's own that leave a
// menu, dialog or editor open for the shot.

const INFL_BUILDER = { supplier: 'Inflation predictors', terms: 'Inflation Model Terms' };
const exact = s => new RegExp(`^\\s*${String(s).replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}\\s*$`);

async function until(test, timeout, what) {
  const end = Date.now() + timeout;
  while (Date.now() < end) { if (await test()) return; await sleep(100); }
  throw new StepError(`${what} (not within ${timeout / 1000} s)`);
}

async function runStep(j, a, ctx) {
  const [key] = Object.keys(a);
  const v = a[key];
  switch (key) {
    case 'open_library': return j.openLibrary(v);
    case 'analysis': await j.openAnalysis('Econometrics', v); ctx.analysis = j.currentAnalysis; return;
    case 'edit_analysis': await j.editAnalysis(v); ctx.analysis = v; return;
    case 'assign': for (const [box, vars] of Object.entries(v)) await pace(j, ctx, `the move of ${arr(vars).join(', ')} into "${box}"`, () => j.assign(box, arr(vars))); return;
    case 'assign_from': return pace(j, ctx, `the move of ${arr(v.vars).join(', ')} into "${v.box}"`, () => j.assignFrom(v.supplier, v.box, arr(v.vars)));
    case 'unassign': for (const [box, vars] of Object.entries(v)) await pace(j, ctx, `the move of ${arr(vars).join(', ')} out of "${box}"`, () => j.unassign(box, arr(vars))); return;
    case 'interaction': return pace(j, ctx, `the interaction ${arr(v).join(' x ')}`, () => j.interaction(arr(v)));
    case 'square': return pace(j, ctx, `the square of ${v}`, () => j.square(v));
    case 'infl_interaction': return pace(j, ctx, `the inflation interaction ${arr(v).join(' x ')}`, () => j.interaction(arr(v), INFL_BUILDER));
    case 'infl_square': return pace(j, ctx, `the inflation square of ${v}`, () => j.square(v, INFL_BUILDER));
    case 'transform':
      for (const [x, fn] of Object.entries(v)) {
        if ((await j.transformValue(x)) === String(fn)) await j.transform(x, fn);
        else await pace(j, ctx, `the transformation of ${x} = ${fn}`, () => j.transform(x, fn));
      }
      return;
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
    // A panel section closed with one click on its title bar (D6, for the
    // Tobit family's -panel-filled shots); ready signal: the section reports
    // itself collapsed
    case 'collapse': {
      const o = await j.options();
      const b = o.locator('button.silky-options-collapse-button').filter({ hasText: exact(v) }).first();
      await b.scrollIntoViewIfNeeded();
      if ((await b.getAttribute('aria-expanded')) === 'true') await b.click();
      await until(async () => (await b.getAttribute('aria-expanded')) !== 'true', 10000, `the section "${v}" did not close`);
      await sleep(800);
      return;
    }
    case 'syntax_mode': return j.syntaxMode(v === true || v === 'true');
    case 'compute': return j.compute(v.name, v.formula);
    case 'filter': return j.filter(v);
    case 'measure': for (const [c, t] of Object.entries(v)) await j.measure(c, t); return;
    case 'open_data': {
      const before = j.dataWindows();
      await pace(j, ctx, `the Action "${v.button}"`, () => j.clickAction(v.button), { actionReset: true });
      await j.waitDataWindow(before, v.title);
      return;
    }
    case 'resize_image': {
      const right = Number(v.right ?? v.keys ?? 0), down = Number(v.down ?? v.keys ?? 0);
      // Ready signal: the plot is drawn (the image check's wait, run.mjs)
      await until(async () => { const im = await j.image(v.image, ctx.analysis); return im.found && im.visible && !im.busy && im.status === 200; }, 60000, `resize_image: ${v.image} was not drawn`);
      await pace(j, ctx, `the resize of ${v.image}`, () => j.resizeImage(v.image, ctx.analysis, right, down), { requestFromChange: true });
      return;
    }
    // ---- the driver's own steps ----
    // A view of the main window: variables, data or analyses (the ribbon's tabs)
    case 'view': {
      const w = await j.mainWindow();
      await w.locator(`#tab-${v}`).click();
      await until(async () => (await w.locator(`#tab-${v}`).getAttribute('aria-selected')) === 'true'
        || /selected/.test(await w.locator(`#tab-${v}`).getAttribute('class') ?? ''), 5000, `the ${v} tab was not selected`);
      await sleep(600);
      return;
    }
    // A ribbon menu left open (the Econometrics menu, Modules)
    case 'open_menu': {
      const w = await j.mainWindow();
      await w.locator('#tab-analyses').click();
      const b = w.locator('jmv-ribbon-modulemenu, .jmv-ribbon-button').filter({ hasText: exact(v) }).filter({ visible: true }).first();
      for (let k = 0; k < 3 && (await b.getAttribute('aria-expanded')) !== 'true'; k++) {
        await b.click();
        await until(async () => (await b.getAttribute('aria-expanded')) === 'true', 3000, 'menu').catch(() => {});
      }
      if ((await b.getAttribute('aria-expanded')) !== 'true') throw new StepError(`the menu "${v}" did not open`);
      await sleep(500);
      return;
    }
    // A menu item clicked in the open menu
    case 'menu_item': {
      const w = await j.mainWindow();
      await w.locator('button.jmv-ribbon-menu-item, [role=menuitem]').filter({ hasText: exact(v) }).filter({ visible: true }).first().click();
      await sleep(500);
      return;
    }
    // The module library (Modules > jamovi library), on one of its tabs;
    // ready signal: the tab's content drawn and still
    case 'modules': {
      await runStep(j, { open_menu: 'Modules' }, ctx);
      await runStep(j, { menu_item: 'jamovi library' }, ctx);
      const w = await j.mainWindow();
      // The tab is the first match: a module's own "Installed" label, in the
      // Available list, comes later in the page
      const tab = w.locator('.jmv-store-tab, [role=tab], button, div').filter({ hasText: exact(v.tab ?? v) }).filter({ visible: true }).first();
      await tab.click();
      await sleep(2500);
      if (v.show) {
        const t = w.locator('.jmv-store-body').filter({ visible: true }).getByText(v.show, { exact: false }).filter({ visible: true }).first();
        await until(async () => (await t.count()) > 0, 30000, `the library tab never showed "${v.show}"`);
        await t.evaluate(e => e.scrollIntoView({ block: 'start' }));
        await sleep(800);
      }
      return;
    }
    // File > Open > Data Library, left open at the raidermetrics folder
    case 'file_library': await j.showLibrary(); await sleep(800); return;
    // The options panel hidden with its arrow, leaving the data in view
    case 'hide_panel': {
      const o = await j.options();
      const b = o.locator('button.silky-sp-back-button').filter({ visible: true }).first();
      if (await b.count()) await b.click();
      else {
        const w = await j.mainWindow();
        const mb = w.locator('button.silky-sp-back-button, .jmv-analyses-options-hide, [aria-label*="Hide options" i], [aria-label*="Close" i][class*="option"]').filter({ visible: true }).first();
        if (!(await mb.count())) throw new StepError('no hide arrow for the options panel');
        await mb.click();
      }
      await until(async () => !(await j.inView(o)), 10000, 'the options panel did not hide');
      j.currentAnalysis = null;
      await sleep(800);
      return;
    }
    // The results given the window's whole width (D3e): with the options
    // panel hidden, the window splitter between the data and the results is
    // dragged to the window's left edge. Hiding the panel alone leaves the
    // results pane at its width (about 664 of 1280 px), and a wide table
    // stays cut off at its edge. Ready signal: the results pane is wider than
    // 1,000 px. jamovi keeps no splitter position between launches, so the
    // next shot opens with the usual layout
    case 'widen_results': {
      const w = await j.mainWindow();
      const sp = w.locator('div.silky-splitpanel-splitter[aria-label="Window Splitter"]').filter({ visible: true }).first();
      const b = await sp.boundingBox();
      if (!b) throw new StepError('no window splitter to drag');
      const x = b.x + b.width / 2, y = b.y + b.height / 2;
      await w.mouse.move(x, y);
      await w.mouse.down();
      await w.mouse.move(x - 200, y, { steps: 10 });
      await w.mouse.move(Number(v.to ?? 40), y, { steps: 20 });
      await w.mouse.up();
      await until(async () => ((await w.locator('jmv-resultspanel').first().boundingBox())?.width ?? 0) > 1000, 5000, 'the results pane did not widen');
      await sleep(800);
      return;
    }
    // The data given the window's whole width (D6b, the owner's decision 3
    // on D6): the window splitter between the data and the results dragged
    // to the window's right edge, so that the results pane closes and the
    // spreadsheet fills the window. Ready signal: the splitter itself within
    // 30 px of the window's right edge, or the results pane narrower than
    // 2 px, or gone (in D6b's first take the pane closed while the first
    // jmv-resultspanel's box stayed wider)
    case 'widen_data': {
      const w = await j.mainWindow();
      const sp = w.locator('div.silky-splitpanel-splitter[aria-label="Window Splitter"]').filter({ visible: true }).first();
      const b = await sp.boundingBox();
      if (!b) throw new StepError('no window splitter to drag');
      const x = b.x + b.width / 2, y = b.y + b.height / 2;
      const W = await w.evaluate(() => innerWidth);
      await w.mouse.move(x, y);
      await w.mouse.down();
      await w.mouse.move(x + 200, y, { steps: 10 });
      await w.mouse.move(Number(v.to ?? W - 2), y, { steps: 20 });
      await w.mouse.up();
      await until(async () => {
        const s = await sp.boundingBox().catch(() => null);
        if (s && s.x >= W - 30) return true;
        return ((await w.locator('jmv-resultspanel').first().boundingBox().catch(() => null))?.width ?? 0) < 2;
      }, 5000, 'the results pane did not close');
      await sleep(800);
      return;
    }
    // A computed variable made with the suite's compute(), then its editor
    // reopened (Data > Setup), showing the name and the formula; with
    // functions, the editor's list of functions opened too
    case 'compute_open': {
      await j.compute(v.name, v.formula);
      const ed = await j.setup(v.name);
      if (v.functions) {
        // The fx button has no name or label of its own: it is clicked at its
        // place, at the formula box's left, level with its middle
        const w = await j.mainWindow();
        const fb = await ed.locator('div.formula').filter({ visible: true }).first().boundingBox();
        if (!fb) throw new StepError('no formula box in the variable editor');
        const before = await w.evaluate(() => document.querySelectorAll('*').length);
        await w.mouse.click(fb.x - 14, fb.y + Math.min(fb.height / 2, 20));
        await until(async () => (await w.evaluate(() => document.querySelectorAll('*').length)) !== before
          || (await w.getByText('Functions', { exact: true }).filter({ visible: true }).count()) > 0, 5000, 'the list of functions did not open');
        await sleep(1200);
      }
      await sleep(600);
      return;
    }
    // The row filter's editor left open with a formula
    case 'filter_open': {
      const before = await j.statusCounts();
      await j.gridHome();
      const ed = await j.filterEditor(true);
      const w = await j.mainWindow();
      await (await j.onScreen(ed.locator('.formula'))).click();
      await w.keyboard.type(v);
      await w.keyboard.press('Enter');
      await until(async () => (await j.statusCounts()).filtered !== before.filtered, 30000, `the filter ${v} excluded no rows`);
      await sleep(800);
      return;
    }
    // jamovi's application menu (the menu button at the top left) left open, as
    // Jamovi.syntaxMode() opens it; ready signal: its Syntax mode box shown
    case 'app_menu': {
      const w = await j.mainWindow();
      await w.locator('jmv-appmenu').first().click();
      await w.locator('#syntaxMode').waitFor({ state: 'visible', timeout: 10000 });
      await sleep(800);
      return;
    }
    // Data > Transform on a column: the transform editor left open
    case 'transform_open': {
      await j.selectCell(v.column, 0);
      const w = await j.mainWindow();
      await w.locator('#tab-data').click();
      await w.locator('button[data-name="transform"]').filter({ visible: true }).first().click();
      await until(async () => (await w.getByText('Source variable', { exact: false }).filter({ visible: true }).count()) > 0, 10000, 'the transform editor did not open');
      await sleep(1000);
      return;
    }
    // A column selected, so the grid shows it (and its header highlighted)
    case 'select_column': await j.selectCell(v, 0); await sleep(400); return;
    case 'wait': await sleep(Number(v)); return;
    default: throw new Error(`unknown step "${key}"`);
  }
}

// ---- settling ------------------------------------------------------------------

// Every visible plot drawn: not busy, its PNG's URL set and loaded
async function imagesDrawn(j, timeout = 60000) {
  const end = Date.now() + timeout;
  while (Date.now() < end) {
    let pending = 0;
    for (const f of await j.resultsFrames()) {
      pending += await f.evaluate(() => [...document.querySelectorAll('jmv-results-image')].filter(e => e.checkVisibility()).filter(e => {
        const i = e.querySelector('.jmv-results-image-image');
        const bg = i ? getComputedStyle(i).backgroundImage : 'none';
        return /jmv-results-status-(inited|running)/.test(String(e.className)) || !/^url\(/.test(bg);
      }).length).catch(() => 1);
    }
    if (!pending) return true;
    await sleep(250);
  }
  return false;
}

// Two animation frames of the main window, so what was changed is painted
async function painted(j) {
  const w = await j.mainWindow();
  await w.evaluate(() => new Promise(r => { requestAnimationFrame(() => requestAnimationFrame(() => r(true))); setTimeout(() => r(false), 1500); }));
}

// ---- elements: the markers' selectors and the scroll targets ---------------------
//
//   box:<label>          a variable box of the options panel
//   section:<name>       a collapsible section's header in the panel
//   control:<label>      the panel's label (a checkbox, a text box's or select's label)
//   field:<label>        the text box or select box a label names
//   radio:<opt>_<value>  a radio button's label
//   panel-text:<text>    any panel text, exact
//   table:<name>         a results table by its results name
//   image:<name>         a results plot by its results name
//   note:<table>         the first footnote of a results table
//   notice               the first Notice shown in the results
//   results:<css>        an element of the results
//   results-text:<text>  any results text, exact
//   main:<css>           an element of the main window
//   main-text:<text>     any main-window text, exact
//   main-has:<text>      the main-window element whose text contains it
// The first visible match is used. Its box is in the main window's CSS
// pixels (Playwright's boundingBox()), the window being 1280 x 800, or 1280 x 860 for a shot with window_height 860.

const b64 = s => Buffer.from(s).toString('base64');
async function inResults(j, sel) {
  const frames = await j.resultsFrames();
  for (const f of frames.reverse()) {
    const l = f.locator(sel).filter({ visible: true });
    if (await l.count().catch(() => 0)) return l.first();
  }
  return null;
}
async function inResultsText(j, text) {
  const frames = await j.resultsFrames();
  for (const f of frames.reverse()) {
    const l = f.getByText(text, { exact: true }).filter({ visible: true });
    if (await l.count().catch(() => 0)) return l.first();
  }
  return null;
}
async function locate(j, selector) {
  const i = selector.indexOf(':');
  const kind = i < 0 ? selector : selector.slice(0, i), arg = i < 0 ? '' : selector.slice(i + 1);
  const panel = async () => j.options();
  switch (kind) {
    case 'box': { const o = await panel(); const b = await j.box(o, arg); return (await b.count()) ? b.first() : null; }
    case 'section': { const o = await panel(); const b = o.locator('button.silky-options-collapse-button').filter({ hasText: exact(arg) }).first(); return (await b.count()) ? b : null; }
    case 'control': { const o = await panel(); const b = o.locator('label').filter({ hasText: exact(arg) }).filter({ visible: true }).first(); return (await b.count()) ? b : null; }
    case 'field': { const o = await panel(); const b = await j.labelled(o, arg).catch(() => null); return b && (await b.count()) ? b.first() : null; }
    case 'radio': { const o = await panel(); const b = o.locator(`label:has(#${arg})`).first(); return (await b.count()) ? b : null; }
    case 'panel': { const o = await panel(); const b = o.locator(arg).filter({ visible: true }).first(); return (await b.count()) ? b : null; }
    case 'panel-text': { const o = await panel(); const b = o.getByText(arg, { exact: true }).filter({ visible: true }).first(); return (await b.count()) ? b : null; }
    case 'table': return inResults(j, `jmv-results-table[data-name="${b64(arg)}"]`);
    case 'image': return inResults(j, `jmv-results-image[data-name="${b64(arg)}"]`);
    case 'note': return inResults(j, `jmv-results-table[data-name="${b64(arg)}"] td.table-note`);
    case 'notice': return inResults(j, 'jmv-results-notice');
    case 'results': return inResults(j, arg);
    case 'results-text': return inResultsText(j, arg);
    case 'main': { const w = await j.mainWindow(); const b = w.locator(arg).filter({ visible: true }).first(); return (await b.count()) ? b : null; }
    case 'main-text': { const w = await j.mainWindow(); const b = w.getByText(arg, { exact: true }).filter({ visible: true }).first(); return (await b.count()) ? b : null; }
    case 'main-has': { const w = await j.mainWindow(); const b = w.getByText(arg, { exact: false }).filter({ visible: true }).first(); return (await b.count()) ? b : null; }
    default: throw new StepError(`unknown selector kind in "${selector}"`);
  }
}

// Clean mode (D6): how far the content must move down so that nothing the
// pane shows straddles its top edge `top` (in the frame's coordinates):
// a control, label, list item, table cell or bordered box cut by the edge
function straddleAtTop(top) {
  const atomic = new Set(['TD', 'TH', 'LABEL', 'BUTTON', 'INPUT', 'SELECT', 'TEXTAREA', 'IMG', 'CANVAS', 'LI', 'H1', 'H2', 'H3', 'H4', 'P']);
  let need = 0, up = 0;
  for (const e of document.querySelectorAll('body *')) {
    const r = e.getBoundingClientRect();
    if (!(r.top < top - 0.5 && r.bottom > top + 0.5) || r.width < 1) continue;
    if (!e.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true, opacityProperty: true, visibilityProperty: true })) continue;
    const cls = String(e.className?.baseVal ?? e.className);
    const own = [...e.childNodes].some(n => n.nodeType === 3 && n.textContent.trim());
    const st = getComputedStyle(e);
    const bordered = r.height < 300 && ((px => px(st.borderTopWidth) > 0 && st.borderTopStyle !== 'none')(v => parseFloat(v) || 0));
    if (!(atomic.has(e.tagName) || own || e.tagName === 'svg' || /silky-list-item|jmv-results-image-image/.test(cls) || bordered)) continue;
    need = Math.max(need, top - r.top + 2);
    up = Math.max(up, r.bottom - top + 2);
  }
  return [need, up];
}

// Scroll a pane so that an element's top sits `offset` px below the pane's
// top (results: the main window's results panel; options: the element's
// scrolling ancestor in the panel's frame), or to the pane's top. In clean
// mode the pane's top edge is then moved up into a gap, so that nothing is
// cut there (at most 12 moves and 250 px; the crop check reports the rest)
async function scrollTo(j, s) {
  const w = await j.mainWindow();
  const offset = Number(s.offset ?? 12);
  if (s.pane === 'results') {
    const panelEl = w.locator('jmv-resultspanel').first();
    if (s.to === 'top' || !s.to) await panelEl.evaluate(e => { e.scrollTop = 0; });
    else {
      const el = await locate(j, s.to);
      if (!el) throw new StepError(`scroll: no element "${s.to}"`);
      const eb = await el.boundingBox(), pb = await panelEl.boundingBox();
      await panelEl.evaluate((e, d) => { e.scrollTop += d; }, eb.y - pb.y - offset);
      if (CLEAN) {
        let moved = 0;
        for (let k = 0; k < 12 && moved < 250; k++) {
          await sleep(150);
          const top = (await panelEl.boundingBox()).y;
          let need = 0, up = 0;
          for (const f of w.frames()) {
            if (f === w.mainFrame()) continue;
            const fb = await (await f.frameElement().catch(() => null))?.boundingBox().catch(() => null);
            if (!fb || fb.y >= top || fb.y + fb.height <= top) continue;
            const iw = await f.evaluate(() => innerWidth).catch(() => 0);
            if (!iw) continue;
            const sc = fb.width / iw;
            const [dn, u] = await f.evaluate(straddleAtTop, (top - fb.y) / sc).catch(() => [0, 0]);
            need = Math.max(need, dn * sc); up = Math.max(up, u * sc);
          }
          if (need <= 0) break;
          // the smaller move, as in the options pane
          const room = (await el.boundingBox()).y - top - 4;
          const delta = up < need && up <= room ? Math.ceil(up) : -Math.ceil(need);
          const d = await panelEl.evaluate((e, d) => { const b = e.scrollTop; e.scrollTop += d; return Math.abs(e.scrollTop - b); }, delta);
          if (!d) break;
          moved += d;
        }
        if (moved) log(`  scroll snap: results pane moved ${Math.round(moved)} px so that nothing is cut at its top`);
      }
    }
  } else if (s.pane === 'options') {
    const o = await j.options();
    if (s.to === 'top' || !s.to) await o.evaluate(() => { for (const e of document.querySelectorAll('*')) if (e.scrollTop) e.scrollTop = 0; document.scrollingElement.scrollTop = 0; });
    else {
      const el = await locate(j, s.to);
      if (!el) throw new StepError(`scroll: no element "${s.to}"`);
      await el.evaluate((e, offset) => {
        let p = e.parentElement;
        while (p && !(p.scrollHeight > p.clientHeight + 2 && /auto|scroll/.test(getComputedStyle(p).overflowY))) p = p.parentElement;
        p = p ?? document.scrollingElement;
        p.scrollTop += e.getBoundingClientRect().top - p.getBoundingClientRect().top - offset;
      }, offset);
      if (CLEAN) {
        let moved = 0;
        for (let k = 0; k < 12 && moved < 250; k++) {
          await sleep(150);
          const need = await el.evaluate(e => {
            let p = e.parentElement;
            while (p && !(p.scrollHeight > p.clientHeight + 2 && /auto|scroll/.test(getComputedStyle(p).overflowY))) p = p.parentElement;
            p = p ?? document.scrollingElement;
            const top = p === document.scrollingElement ? 0 : p.getBoundingClientRect().top + (parseFloat(getComputedStyle(p).borderTopWidth) || 0);
            const atomic = new Set(['TD', 'TH', 'LABEL', 'BUTTON', 'INPUT', 'SELECT', 'TEXTAREA', 'IMG', 'CANVAS', 'LI', 'H1', 'H2', 'H3', 'H4', 'P']);
            let need = 0, up = 0;
            for (const c of p.querySelectorAll('*')) {
              const r = c.getBoundingClientRect();
              if (!(r.top < top - 0.5 && r.bottom > top + 0.5) || r.width < 1) continue;
              if (!c.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true, opacityProperty: true, visibilityProperty: true })) continue;
              const cls = String(c.className?.baseVal ?? c.className);
              const own = [...c.childNodes].some(n => n.nodeType === 3 && n.textContent.trim());
              const st = getComputedStyle(c);
              const bordered = r.height < 300 && (parseFloat(st.borderTopWidth) || 0) > 0 && st.borderTopStyle !== 'none';
              if (!(atomic.has(c.tagName) || own || c.tagName === 'svg' || /silky-list-item/.test(cls) || bordered)) continue;
              need = Math.max(need, top - r.top + 2);
              up = Math.max(up, r.bottom - top + 2);
            }
            if (!(need > 0)) return 0;
            // the smaller move: reveal what is cut, or scroll it out of view
            // above the edge while the target stays 4 px clear of it
            const room = e.getBoundingClientRect().top - top - 4;
            const before = p.scrollTop;
            if (up < need && up <= room) p.scrollTop += Math.ceil(up); else p.scrollTop -= Math.ceil(need);
            return Math.abs(before - p.scrollTop);
          });
          if (!need) break;
          moved += need;
        }
        if (moved) log(`  scroll snap: options pane moved ${moved} px so that nothing is cut at its top`);
      }
    }
  } else if (s.pane === 'data') {
    await w.evaluate(() => { for (const e of document.querySelectorAll('.jmv-table-container, .jmv-table-body')) { e.scrollTop = 0; e.scrollLeft = 0; } });
  } else throw new StepError(`scroll: unknown pane "${s.pane}"`);
  // jamovi's main page itself can scroll by a few pixels; keep it at its top
  await w.evaluate(() => { document.scrollingElement.scrollTop = 0; document.scrollingElement.scrollLeft = 0; });
  await sleep(400);
}

// ---- clean mode (D6) -------------------------------------------------------------
//
// Step 1, in each frame: every element whose scroll bar is drawn now (its
// offset size exceeds its client size and borders), and, when the shot has a
// crop, that lies at least partly inside it, is marked, with the
// thickness measured, and only those get a transparent scroll bar, thumb,
// track and corner, with no arrow buttons, through ::-webkit-scrollbar at
// that same thickness, so no pane reflows. Scroll bars jamovi already hides
// (::-webkit-scrollbar { display: none }, scrollbar-width: none) are not
// touched: the D6 trial found that scrollbar-color, which overrides
// ::-webkit-scrollbar, made three such hidden bars appear.
function markScrollbars(crop) {
  let n = 0;
  const marked = [];
  const px = v => parseFloat(v) || 0;
  // The frame's native scroll-bar thickness, from a probe element
  const probe = document.createElement('div');
  probe.style.cssText = 'position:absolute;top:-500px;left:-500px;width:100px;height:100px;overflow:scroll;';
  document.body.appendChild(probe);
  const T = probe.offsetWidth - probe.clientWidth;
  probe.remove();
  if (!(T > 0)) return { n: 0, T, marked };
  // on screen and on top: the element, or one inside it, is what the page
  // shows at the center of its visible part (jamovi keeps hidden views, such
  // as the Variables tab, laid out behind the one shown)
  const onScreen = e => {
    const r = e.getBoundingClientRect();
    if (!(r.width > 0 && r.height > 0 && r.right > 0 && r.bottom > 0 && r.left < innerWidth && r.top < innerHeight)) return false;
    const x = (Math.max(r.left, 0) + Math.min(r.right, innerWidth)) / 2, y = (Math.max(r.top, 0) + Math.min(r.bottom, innerHeight)) / 2;
    const h = document.elementFromPoint(x, y);
    return !!h && (h === e || e.contains(h));
  };
  for (const e of [document.documentElement, ...document.querySelectorAll('body, body *')]) {
    const s = getComputedStyle(e);
    let w, h;
    if (e === document.documentElement) {
      if (crop && (innerWidth <= crop.x || 0 >= crop.x + crop.width || innerHeight <= crop.y || 0 >= crop.y + crop.height)) continue;
      w = innerWidth - e.clientWidth; h = innerHeight - e.clientHeight;
    }
    else {
      if (!e.checkVisibility() || !onScreen(e)) continue;
      // with a crop, only the bars it can show
      if (crop) { const r = e.getBoundingClientRect(); if (r.right <= crop.x || r.left >= crop.x + crop.width || r.bottom <= crop.y || r.top >= crop.y + crop.height) continue; }
      w = /auto|scroll/.test(s.overflowY) ? e.offsetWidth - e.clientWidth - px(s.borderLeftWidth) - px(s.borderRightWidth) : 0;
      h = /auto|scroll/.test(s.overflowX) ? e.offsetHeight - e.clientHeight - px(s.borderTopWidth) - px(s.borderBottomWidth) : 0;
    }
    // a bar is drawn where the difference is the native thickness (within
    // the rounding of offset sizes)
    const vw = Math.abs(w - T) <= 2, vh = Math.abs(h - T) <= 2;
    if (vw || vh) {
      e.setAttribute('data-rm-sb', '');
      e.style.setProperty('--rm-sbw', (vw ? T : 0) + 'px');
      e.style.setProperty('--rm-sbh', (vh ? T : 0) + 'px');
      n++; marked.push(`${e.tagName.toLowerCase()}.${String(e.className?.baseVal ?? e.className).trim().split(/\s+/).slice(0, 2).join('.')} w${w} h${h}`);
    }
  }
  const st = document.createElement('style');
  st.textContent = '[data-rm-sb]::-webkit-scrollbar { width: var(--rm-sbw) !important; height: var(--rm-sbh) !important; background: transparent !important; } ' +
    '[data-rm-sb]::-webkit-scrollbar-thumb, [data-rm-sb]::-webkit-scrollbar-track, [data-rm-sb]::-webkit-scrollbar-track-piece, [data-rm-sb]::-webkit-scrollbar-corner { background: transparent !important; border: none !important; } ' +
    '[data-rm-sb]::-webkit-scrollbar-button { display: none !important; }';
  document.head.appendChild(st);
  return { n, T, marked };
}

// The frames, children before the main frame (a child's focused control is
// blurred before the frame element that holds it)
async function framesInnerFirst(j) {
  const w = await j.mainWindow();
  const all = w.frames();
  return [...all.filter(f => f !== w.mainFrame()).reverse(), w.mainFrame()];
}

// The client size of every element that scrolls, or could, in every frame:
// a scroll bar that changed thickness changes its element's client size
async function layoutSignature(j) {
  const out = [];
  for (const f of await framesInnerFirst(j)) {
    // (only elements drawn on screen: jamovi keeps hidden views, such as the
    // Variables tab, laid out at a few pixels' width)
    out.push(await f.evaluate(() => [...document.querySelectorAll('*')]
      .filter(e => {
        const r = e.getBoundingClientRect();
        if (!(e.checkVisibility() && r.width > 0 && r.height > 0 && r.right > 0 && r.bottom > 0 && r.left < innerWidth && r.top < innerHeight)) return false;
        const x = (Math.max(r.left, 0) + Math.min(r.right, innerWidth)) / 2, y = (Math.max(r.top, 0) + Math.min(r.bottom, innerHeight)) / 2;
        const h = document.elementFromPoint(x, y);
        return !!h && (h === e || e.contains(h));
      })
      .filter(e => e.clientWidth > 0 && (e.scrollHeight > e.clientHeight + 1 || e.scrollWidth > e.clientWidth + 1))
      .map(e => `${e.tagName.toLowerCase()}${e.id ? '#' + e.id : ''}.${String(e.className?.baseVal ?? e.className).trim().split(/\s+/).slice(0, 2).join('.')} ${e.clientWidth}x${e.clientHeight}`))
      .catch(() => ['(frame not readable)']));
  }
  return out;
}

async function markerBoxes(j, shot) {
  const o = {};
  for (const s of [...new Set((shot.markers ?? []).map(m => m.selector).filter(Boolean))]) {
    const el = await locate(j, s).catch(() => null);
    const b = el ? await el.boundingBox().catch(() => null) : null;
    o[s] = b ? [b.x, b.y, b.width, b.height].map(x => x.toFixed(1)).join(',') : null;
  }
  return o;
}

// Analysis requests and option changes seen by the main window so far
// (lib/messages.mjs's tap, which launch() installs)
async function optionTraffic(j) {
  const w = await j.mainWindow();
  return w.evaluate(() => ({
    requests: window.__uitestRev?.reqs?.length ?? null,
    changes: (window.__uitestMsgs ?? []).filter(m => m.type === 'onOptionsChanged').length,
  })).catch(() => ({ requests: null, changes: null }));
}

async function cleanUp(j, shot) {
  const w = await j.mainWindow();
  const rec = { frames: 0, css: 0, blurred: 0, deselected: 0, focusLeft: [], selectedLeft: 0, hovered: [] };
  const sig0 = await layoutSignature(j), box0 = await markerBoxes(j, shot), t0 = await optionTraffic(j);
  const frames = await framesInnerFirst(j);
  rec.frames = frames.length;
  // 1. The scroll bars
  rec.bars = 0;
  for (const f of frames) {
    // a shot's crop, in the frame's own coordinates (D6: restyling a bar
    // outside the crop, such as the spreadsheet's beside a results crop, can
    // make jamovi lay its pane out again)
    let crop = null;
    if (shot.crop) {
      let ox = 0, oy = 0;
      if (f !== w.mainFrame()) { const b = await (await f.frameElement()).boundingBox().catch(() => null); if (b) { ox = b.x; oy = b.y; } }
      crop = { x: shot.crop.x - ox, y: shot.crop.y - oy, width: shot.crop.width, height: shot.crop.height };
    }
    const m = await f.evaluate(markScrollbars, crop).catch(() => null);
    if (m !== null) { rec.css++; rec.bars += m.n; (rec.marked ??= []).push(`T${m.T}: ${m.marked.join(', ')}`); }
  }
  // 2. The focus, text selections and spell checking
  for (const f of frames) {
    rec.blurred += await f.evaluate(keep => {
      for (const e of document.querySelectorAll('input, textarea, [contenteditable]')) e.setAttribute('spellcheck', 'false');
      let n = 0;
      if (!keep) {
        const a = document.activeElement;
        if (a && a !== document.body && a !== document.documentElement && a.tagName !== 'IFRAME') { a.blur(); n = 1; }
        getSelection()?.removeAllRanges();
      }
      return n;
    }, !!shot.keep_focus).catch(() => 0);
  }
  // 3. The lists' selections, cleared by each list's own clearSelection()
  if (!shot.keep_selection) {
    for (const f of frames) {
      rec.deselected += await f.evaluate(() => {
        let n = 0;
        for (const e of document.querySelectorAll('*')) {
          if (typeof e.clearSelection === 'function' && Array.isArray(e._selectedCells) && e._selectedCells.length) { e.clearSelection(); n++; }
        }
        return n;
      }).catch(() => 0);
    }
  }
  // 4. The pointer off the page, then hover effects allowed to end
  if (!shot.keep_hover) await w.mouse.move(-5, -5);
  await sleep(300);
  await painted(j);
  await sleep(300);
  await painted(j);
  for (const f of frames) {
    const r = await f.evaluate(() => ({
      // an iframe element keeps the focus its document holds; its own
      // control is what draws a ring, and that frame is read too
      // (a focused element that cannot be seen, such as the spreadsheet's
      // hidden keyboard input, which jamovi focuses again at once, is
      // recorded apart: it draws nothing)
      focus: [...document.querySelectorAll(':focus-visible')].filter(e => e.tagName !== 'IFRAME').filter(e => {
        const r = e.getBoundingClientRect();
        if (!e.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true }) || r.width < 2 || r.height < 2) return false;
        const h = document.elementFromPoint(Math.min(Math.max(r.left + r.width / 2, 0), innerWidth - 1), Math.min(Math.max(r.top + r.height / 2, 0), innerHeight - 1));
        return !!h && (h === e || e.contains(h));
      }).map(e => e.tagName.toLowerCase() + (e.id ? '#' + e.id : '')),
      focusUnseen: [...document.querySelectorAll(':focus-visible')].filter(e => e.tagName !== 'IFRAME').map(e => e.tagName.toLowerCase() + (e.id ? '#' + e.id : '')),
      selected: document.querySelectorAll('.silky-layout-cell.selected').length,
      hovered: [...document.querySelectorAll(':hover')].map(e => e.tagName.toLowerCase() + (e.id ? '#' + e.id : '')),
    })).catch(() => ({ focus: [], focusUnseen: [], selected: 0, hovered: [] }));
    rec.focusLeft.push(...r.focus);
    (rec.focusAny ??= []).push(...r.focusUnseen);
    rec.selectedLeft += r.selected;
    rec.hovered.push(...r.hovered);
  }
  const sig1 = await layoutSignature(j), box1 = await markerBoxes(j, shot), t1 = await optionTraffic(j);
  const moved = [];
  sig0.forEach((s, i) => { const a = new Set(s), b = new Set(sig1[i] ?? []); for (const x of a) if (!b.has(x)) moved.push(`frame ${i}: ${x}`); for (const x of b) if (!a.has(x)) moved.push(`frame ${i}: now ${x}`); });
  for (const k of Object.keys(box0)) if (box0[k] !== box1[k]) moved.push(`${k}: ${box0[k]} -> ${box1[k]}`);
  if (moved.length) throw new StepError(`clean mode changed the layout: ${moved.slice(0, 6).join('; ')} [marked: ${(rec.marked ?? []).join(' | ')}]`);
  if (t0.requests !== t1.requests || t0.changes !== t1.changes) throw new StepError(`clean mode sent an option change: requests ${t0.requests} -> ${t1.requests}, changes ${t0.changes} -> ${t1.changes}`);
  if (!shot.keep_focus && rec.focusLeft.length) throw new StepError(`clean mode: focus left on ${rec.focusLeft.join(', ')}`);
  if (!shot.keep_selection && rec.selectedLeft) throw new StepError(`clean mode: ${rec.selectedLeft} list item(s) still selected`);
  if (!shot.keep_hover && rec.hovered.length) throw new StepError(`clean mode: still hovered: ${rec.hovered.join(', ')}`);
  return rec;
}

// The visible elements of the window (D6; MANUAL_SPEC.md Section 15, clean
// mode, step 5): table cells, labels, buttons, fields, list items, plots and
// any element with text of its own, clipped to what their scrolling
// ancestors show, in the main window's CSS pixels. Written for every shot
// to <log>/<id>.rects.json, so that any crop can be checked afterwards
async function visibleRects(j) {
  const w = await j.mainWindow();
  const rects = [];
  for (const f of w.frames()) {
    let ox = 0, oy = 0, sc = 1;
    if (f !== w.mainFrame()) {
      const fb = await (await f.frameElement().catch(() => null))?.boundingBox().catch(() => null);
      if (!fb) continue;
      const iw = await f.evaluate(() => innerWidth).catch(() => 0);
      if (!iw) continue;
      ox = fb.x; oy = fb.y; sc = fb.width / iw;
    }
    const rs = await f.evaluate(() => {
      const atomic = new Set(['TD', 'TH', 'LABEL', 'BUTTON', 'INPUT', 'SELECT', 'TEXTAREA', 'IMG', 'CANVAS', 'LI', 'H1', 'H2', 'H3', 'H4', 'P']);
      const out = [];
      for (const e of document.querySelectorAll('body *')) {
        if (!e.checkVisibility?.({ checkOpacity: true, checkVisibilityCSS: true, opacityProperty: true, visibilityProperty: true })) continue;
        const own = [...e.childNodes].some(n => n.nodeType === 3 && n.textContent.trim());
        const cls = String(e.className?.baseVal ?? e.className);
        if (!(atomic.has(e.tagName) || own || e.tagName === 'svg' || /silky-list-item|jmv-results-image-image|silky-layout-cell/.test(cls))) continue;
        let r = e.getBoundingClientRect();
        const full = [r.left, r.top, r.right, r.bottom];
        let x0 = r.left, y0 = r.top, x1 = r.right, y1 = r.bottom;
        for (let p = e.parentElement; p; p = p.parentElement) {
          const s = getComputedStyle(p);
          if (/(hidden|auto|scroll|clip)/.test(s.overflowX + s.overflowY)) {
            const q = p.getBoundingClientRect();
            x0 = Math.max(x0, q.left); y0 = Math.max(y0, q.top); x1 = Math.min(x1, q.right); y1 = Math.min(y1, q.bottom);
          }
        }
        x0 = Math.max(x0, 0); y0 = Math.max(y0, 0); x1 = Math.min(x1, innerWidth); y1 = Math.min(y1, innerHeight);
        if (x1 - x0 < 1 || y1 - y0 < 1) continue;
        // drawn on top at the center of its visible part (D6: a closed menu's
        // items and the welcome page behind the results are laid out too)
        const h = document.elementFromPoint((x0 + x1) / 2, (y0 + y1) / 2);
        if (!h || !(h === e || e.contains(h) || h.contains(e))) continue;
        out.push({ tag: e.tagName.toLowerCase(), cls: cls.trim().split(/\s+/).slice(0, 2).join('.'), text: (own ? e.textContent : e.getAttribute('aria-label') ?? '').trim().replace(/\s+/g, ' ').slice(0, 50), r: [x0, y0, x1, y1], f: full });
      }
      return out;
    }).catch(() => []);
    const map = q => [ox + q[0] * sc, oy + q[1] * sc, ox + q[2] * sc, oy + q[3] * sc].map(v => +v.toFixed(1));
    for (const x of rs) rects.push({ ...x, r: map(x.r), f: map(x.f) });
  }
  return rects;
}

// The rects an edge of the crop cuts through
function cropCuts(rects, crop) {
  const X0 = crop.x, Y0 = crop.y, X1 = crop.x + crop.width, Y1 = crop.y + crop.height, e = 0.5;
  const cut = [];
  for (const x of rects) {
    const [a, b, c, d] = x.r;
    const inY = b < Y1 && d > Y0, inX = a < X1 && c > X0;
    if (inY && a < X0 - e && c > X0 + e) cut.push({ edge: 'left', ...x });
    if (inY && a < X1 - e && c > X1 + e) cut.push({ edge: 'right', ...x });
    if (inX && b < Y0 - e && d > Y0 + e) cut.push({ edge: 'top', ...x });
    if (inX && b < Y1 - e && d > Y1 + e) cut.push({ edge: 'bottom', ...x });
  }
  return cut;
}

// ---- one shot -------------------------------------------------------------------

const session = new Session(log);
class NotRun extends Error {}

// A taller window for a shot whose content cannot fit at 1280 x 800: the
// main BrowserWindow's content set to 1280 x h, and the page's own size read
// back until it shows it (5 s at most), then a moment for jamovi to lay out.
// The window's outer size is then held (its minimum and maximum set to it):
// in the first trial (D6, run6) a window set to 860 at launch had grown to
// 863 by the shot. Called at launch and again once the steps are done, each
// call logging the size it found
async function setWindowHeight(j, h, when) {
  const w = await j.mainWindow();
  const was = await w.evaluate(() => `${innerWidth} x ${innerHeight}`);
  await j.app.evaluate(({ BrowserWindow }, h) => {
    const b = BrowserWindow.getAllWindows().filter(b => !b.isDestroyed() && b.webContents.getURL().startsWith('http'))
      .sort((x, y) => x.id - y.id).at(-1);
    if (!b) return;
    b.setMinimumSize(0, 0); b.setMaximumSize(0, 0);
    b.setContentSize(1280, h);
    const [ow, oh] = b.getSize();
    b.setMinimumSize(ow, oh); b.setMaximumSize(ow, oh);
  }, h);
  const end = Date.now() + 5000;
  let v;
  while (Date.now() < end) {
    v = await w.evaluate(() => ({ width: innerWidth, height: innerHeight }));
    if (v.width === 1280 && v.height === h) { log(`  window set to 1280 x ${h} ${when} (it was ${was})`); await sleep(800); return; }
    await sleep(100);
  }
  throw new StepError(`the window could not be set to 1280 x ${h}: it shows ${v?.width} x ${v?.height}`);
}

async function takeShot(shot) {
  const j = new Jamovi(SERIES['2.7.41'], s => log('  ' + s));
  const ctx = { analysis: null, pacing: { n: 0, ms: 0, none: 0, untracked: 0 } };
  const rec = { id: shot.id };
  let why = await session.check();
  if (why) throw new NotRun(why);
  emptyRecents();
  // The window's height in CSS pixels: jamovi's own 800, or 860 for a shot
  // whose content cannot fit at 1280 x 800 (window_height; the owner, D6,
  // MANUAL_SPEC.md Section 15). The width stays 1280
  const H = shot.window_height ?? 800;
  try {
    await j.launch();
    if (H !== 800) await setWindowHeight(j, H, 'at launch');
    // Where the ribbon's file tab sits in a fresh window: the page must be
    // back at that place for the shot (a keyboard resize scrolls the page)
    const tabTop = async () => (await j.mainWindow()).evaluate(() => document.querySelector('button.file-tab')?.getBoundingClientRect().top ?? null);
    const top0 = await tabTop();
    if (shot.data) {
      const title = DATA_TITLES[shot.data];
      if (!title) throw new StepError(`no Data Library title for ${shot.data}`);
      await j.openLibrary(title);
      await j.ready();
    }
    // The option guard (run.mjs, verifyOptions()): every radio button,
    // checkbox, text box and select box a step set still shows its value.
    // It reads the panel, so a shot that hides the panel is checked just
    // before its hide_panel step, once the results have settled (D3e)
    const guard = async steps => {
      const reverted = [];
      for (const st of steps) {
        const [k] = Object.keys(st), v = st[k];
        if (!['radio', 'checkbox', 'text', 'select'].includes(k)) continue;
        for (const [o, val] of Object.entries(v)) {
          let ok;
          if (k === 'radio') ok = await j.radioChecked(o, val);
          else if (k === 'checkbox') ok = (await j.checkboxChecked(o)) === (val === true || val === 'true');
          else if (k === 'text') ok = shows(await j.textValue(o), val);
          else ok = (await j.selected(o)) === String(val);
          if (!ok) reverted.push(`${o} (set to ${val})`);
        }
      }
      if (reverted.length) throw new StepError(`option reverted: ${reverted.join('; ')}`);
    };
    const steps = shot.steps ?? [];
    for (const [k, step] of steps.entries()) {
      why = await session.check();
      if (why) throw new NotRun(why);
      if (await j.ensureFocus()) log('  focus: the jamovi window was brought back');
      if ('hide_panel' in step && j.currentAnalysis && ctx.analysis && !steps.slice(0, k).some(st => 'open_data' in st)) {
        if (!(await j.settle({ timeout: 120000 }))) throw new StepError('the results did not settle within 120 s');
        await guard(steps.slice(0, k));
        ctx.guarded = true;
      }
      await j.markAll();
      await runStep(j, step, ctx);
    }
    for (const s of shot.sections ?? []) await j.expand(s);
    if (!(await j.settle({ timeout: 120000 }))) throw new StepError('the results did not settle within 120 s');
    if (!(await imagesDrawn(j))) throw new StepError('a plot was not drawn within 60 s');
    if (j.currentAnalysis && ctx.analysis && !steps.some(st => 'open_data' in st || 'hide_panel' in st)) await guard(steps);
    if (H !== 800) {
      await setWindowHeight(j, H, 'after the steps');
      if (!(await j.settle({ timeout: 120000 }))) throw new StepError('the results did not settle within 120 s');
    }
    for (const s of arr(shot.scroll ?? [])) await scrollTo(j, s);
    // Unless the shot leaves the menu open, move the mouse to the window's
    // bottom-right corner so no hover state or tooltip shows
    const w = await j.mainWindow();
    await w.evaluate(() => { window.scrollTo(0, 0); for (const e of [document.documentElement, document.body, document.scrollingElement]) if (e) { e.scrollTop = 0; e.scrollLeft = 0; } });
    if (CLEAN) {
      // Clean mode (D6): the window as the steps left it, then cleaned
      if (!shot.keep_hover) await w.mouse.move(1279, H - 1);
      await sleep(700);
      await painted(j);
      rec.clean = await cleanUp(j, shot);
    } else {
      if (!shot.keep_hover) await w.mouse.move(1279, H - 1);
      await sleep(700);
      await painted(j);
    }
    why = await session.check();
    if (why) throw new NotRun(why);
    const top1 = await tabTop();
    if (top0 !== null && top1 !== null && Math.abs(top1 - top0) > 0.5) throw new StepError(`the page has moved: the ribbon's file tab is at ${top1} px, not ${top0} px`);
    const errors = ctx.analysis ? await j.errors(ctx.analysis).catch(() => []) : [];
    if (errors.length && !shot.error_expected) throw new StepError(`the results show an error: ${errors[0].slice(0, 200)}`);
    // Each marked element's box; and each marker's own position, which must
    // lie in the window (manual/R/markers.R, rm_marker_positions(): the
    // anchor on the box, moved by dx and dy). The element may run past the
    // window's edge; the marker may not
    const boxes = {}, missing = [], outside = [];
    for (const m of shot.markers ?? []) {
      if (!m.selector || m.selector in boxes) continue;
      const el = await locate(j, m.selector);
      const b = el ? await el.boundingBox() : null;
      if (!b) { missing.push(m.selector); continue; }
      boxes[m.selector] = { x: +b.x.toFixed(1), y: +b.y.toFixed(1), width: +b.width.toFixed(1), height: +b.height.toFixed(1) };
    }
    for (const m of shot.markers ?? []) {
      const b = boxes[m.selector];
      if (m.selector && !b) continue;
      const a = m.anchor ?? 'center', h = a.replace(/^(top|bottom)-?/, ''), v = a.replace(/-?(left|right)$/, '');
      const x = m.x ?? ((h === 'left' ? b.x : h === 'right' ? b.x + b.width : b.x + b.width / 2) + (m.dx ?? 0));
      const y = m.y ?? ((v === 'top' ? b.y : v === 'bottom' ? b.y + b.height : b.y + b.height / 2) + (m.dy ?? 0));
      if (x < 12 || y < 12 || x > 1268 || y > H - 12) outside.push(`${m.selector ?? 'x/y'} (marker at ${Math.round(x)}, ${Math.round(y)})`);
    }
    if (missing.length) throw new StepError(`marked element not found: ${missing.join('; ')}`);
    if (outside.length) throw new StepError(`marker outside the window: ${outside.join('; ')}`);
    const view = await w.evaluate(() => ({ width: innerWidth, height: innerHeight, scale: devicePixelRatio }));
    if (view.width !== 1280 || view.height !== H) throw new StepError(`the window is ${view.width} x ${view.height}, not 1280 x ${H}`);
    const pngPath = path.join(outDir, `${shot.id}.png`);
    await w.screenshot({ path: pngPath });
    const png = fs.readFileSync(pngPath);
    Object.assign(rec, {
      size: { width: view.width, height: view.height }, scale: view.scale,
      png: { width: png.readUInt32BE(16), height: png.readUInt32BE(20) },
      sha256: crypto.createHash('sha256').update(png).digest('hex'),
      boxes, title: await w.title(), privacy: await privacyHits(j), pacing: ctx.pacing, pageErrors: j.pageErrors.length,
    });
    if (j.pageErrors.length) throw new StepError(`page error: ${j.pageErrors[0].text}`);
    // Clean mode: a privacy hit fails the shot (MANUAL_SPEC.md Section 15,
    // clean mode, step 6); the elements the crop's edges cut through, for
    // the crop's review (step 5)
    if (CLEAN && rec.privacy.length) throw new StepError(`privacy: the window shows a ${rec.privacy.join(', ')}`);
    // Clean mode: a crop that meets the results pane's welcome view fails
    // the shot (D6b; welcomeBoxes())
    if (CLEAN) {
      rec.welcome = await welcomeBoxes(j);
      const info = boxesInCrop(rec.welcome.filter(b => b.info), shot.crop);
      if (info.length) log(`  welcome view (reported only): the crop takes in ${info.map(b => `${b.what} [${b.r.join(', ')}]`).join('; ')}`);
      const hit = boxesInCrop(rec.welcome.filter(b => !b.info), shot.crop);
      if (hit.length) throw new StepError(`welcome view: the crop meets ${hit.map(b => `${b.what} [${b.r.join(', ')}]`).join('; ')}`);
    }
    if (CLEAN) {
      const rects = await visibleRects(j).catch(e => { log('  rects: ' + e.message); return null; });
      if (rects) {
        fs.writeFileSync(path.join(logDir, `${shot.id}.rects.json`), JSON.stringify({ id: shot.id, rects }) + '\n');
        if (shot.crop) {
          rec.edges = cropCuts(rects, shot.crop);
          fs.writeFileSync(path.join(logDir, `${shot.id}.edges.json`), JSON.stringify({ id: shot.id, crop: shot.crop, cut: rec.edges }, null, 1) + '\n');
        }
      }
    }
    fs.writeFileSync(path.join(outDir, `${shot.id}.json`), JSON.stringify({
      id: shot.id, size: rec.size, png: rec.png, scale: rec.scale, jamovi: spec.jamovi, raidermetrics: spec.version,
      taken: new Date().toISOString().slice(0, 19) + 'Z', boxes,
    }, null, 1) + '\n');
    return rec;
  } catch (e) {
    try { await j.screenshot(path.join(logDir, `${shot.id}_failed_${Date.now()}.png`)); } catch { /* closed */ }
    throw e;
  } finally {
    try { rec.quit = await j.quit(); } catch (e) { log('  quit: ' + e.message); }
  }
}

// The Data Library's titles of the bundled data sets (jamovi/0000.yaml)
const DATA_TITLES = {
  sim_ols: 'Simulated OLS data', sim_binary: 'Simulated binary data', sim_ordinal: 'Simulated ordinal data',
  sim_multinomial: 'Simulated multinomial data', sim_fractional: 'Simulated stock shares', sim_count: 'Simulated late payments',
  sim_tobit: 'Simulated 401(k) contributions', sim_truncated: 'Simulated advisory clients',
  sim_panel: 'Simulated household panel', sim_panel_unbal: 'Simulated unbalanced household panel',
};

// ---- the quick starts in jamovi (D3e) ---------------------------------------------
//
// --quickstart <folder outside the repository>: for each analysis of
// manual/quickstart.yaml, the quick start's minimum steps carried out in
// jamovi with the chapter's worked-example variables, and the results
// checked (MANUAL_SPEC.md Section 15, "The quick starts in jamovi"). The
// quick start's text is rendered by the manual's own helper
// (manual/R/quickstart.R), so the menu path and the labels checked are the
// words the reader sees: the analysis is opened from Analyses > <menuGroup>
// > <title>, and every box and checkbox a step uses must be named, in bold,
// in the quick start's Minimum steps. Passed: the steps were taken, the
// results show no error, and the Coefficients table and the table the quick
// start says to read first are drawn with rows. One PNG per analysis, the
// record in quickstart.json and quickstart.csv; nothing is written to the
// repository.

// The worked-example variables, put where the Minimum steps say (the boxes
// as jamovi labels them), and the limits of the Tobit family's third step
const QS_STEPS = {
  ols: [{ assign: { 'Dependent Variable': ['y'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  binreg: [{ assign: { 'Dependent Variable': ['ybin_f'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  ordreg: [{ assign: { 'Dependent Variable': ['y_ord_f'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  mnreg: [{ assign: { 'Dependent Variable': ['mode'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  fracreg: [{ assign: { 'Dependent Variable (between 0 and 1)': ['stock_share'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  poissonreg: [{ assign: { 'Dependent Variable (a count)': ['late_payments'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  nbreg: [{ assign: { 'Dependent Variable (a count)': ['late_payments'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  tobitreg: [{ assign: { 'Dependent Variable': ['contrib_pct'], Covariates: ['x1', 'x2'], Factors: ['f1'] } },
             { checkbox: { 'Upper limit': true } }, { text: { 'Upper value': 15 } }],
  truncatedreg: [{ assign: { 'Dependent Variable': ['assets_k'], Covariates: ['x1', 'x2'], Factors: ['f1'] } },
                 { checkbox: { 'Lower truncation limit': true } }, { text: { 'Lower value': 250 } }],
  intreg: [{ assign: { 'Lower Bound (Bounds in two variables)': ['contrib_lo'], 'Upper Bound (Bounds in two variables)': ['contrib_hi'], Covariates: ['x1', 'x2'], Factors: ['f1'] } }],
  panelreg: [{ assign: { 'Dependent Variable': ['savings_pct'], Unit: ['household'], Time: ['year'], Covariates: ['income_k', 'debt_ratio', 'educ_yrs'], Factors: ['employment', 'region'] } }],
};

function readQuickstarts() {
  const r = 'C:\\Program Files\\R\\R-4.5.3\\bin\\Rscript.exe';
  // One line, statements joined by semicolons: Rscript -e on Windows does
  // not take a multi-line argument
  const code = [
    'rm_repo <- normalizePath("..")', 'source("R/quickstart.R")',
    'out <- lapply(names(rm_qs("catalog")), function(a) { e <- rm_qs_entry(a); y <- rm_qs("a", a); ' +
      'rf <- sub("^\\\\{table:([A-Za-z0-9_]+)\\\\}.*$", "\\\\1", e$read_first); ' +
      'list(analysis = a, data = e$data, menuGroup = y$menuGroup, title = rm_qs_title(a), ' +
      'steps = vapply(e$steps, rm_qs_fill, "", analysis = a), readFirst = rf) })',
    'cat(jsonlite::toJSON(out, auto_unbox = TRUE))',
  ].join('; ');
  return JSON.parse(execFileSync(r, ['-e', code], { cwd: path.join(ROOT, 'manual'), encoding: 'utf8', maxBuffer: 16 << 20 }));
}

async function quickstart(qs, dir) {
  const j = new Jamovi(SERIES['2.7.41'], s => log('  ' + s));
  const ctx = { analysis: null, pacing: { n: 0, ms: 0, none: 0, untracked: 0 } };
  const rec = { analysis: qs.analysis, menu: `Analyses > ${qs.menuGroup} > ${qs.title}`, data: qs.data };
  const steps = QS_STEPS[qs.analysis];
  if (!steps) throw new StepError(`no click-through steps for ${qs.analysis}`);
  // Every box and checkbox used is named in the quick start's steps, as the
  // reader sees it (a box's label without its closing note in parentheses)
  const named = steps.flatMap(st => Object.keys(Object.values(st)[0]).map(l => [Object.keys(st)[0], l]))
    .filter(([k]) => k !== 'text').map(([, l]) => l.replace(/ \([^)]*\)$/, ''));
  const text = qs.steps.join(' ');
  rec.unnamed = named.filter(l => !text.includes(`**${l}**`));
  if (rec.unnamed.length) throw new StepError(`the quick start's steps do not name ${rec.unnamed.join(', ')}`);
  let why = await session.check();
  if (why) throw new NotRun(why);
  emptyRecents();
  try {
    await j.launch();
    await j.openLibrary(DATA_TITLES[qs.data]);
    await j.ready();
    await j.openAnalysis(qs.menuGroup, qs.title);
    ctx.analysis = j.currentAnalysis;
    for (const step of steps) {
      why = await session.check();
      if (why) throw new NotRun(why);
      if (await j.ensureFocus()) log('  focus: the jamovi window was brought back');
      await j.markAll();
      await runStep(j, step, ctx);
    }
    if (!(await j.settle({ timeout: 120000 }))) throw new StepError('the results did not settle within 120 s');
    rec.errors = await j.errors(ctx.analysis).catch(() => []);
    rec.notices = (await j.notices(ctx.analysis).catch(() => [])).map(n => `${n.type}: ${n.text.slice(0, 160)}`);
    rec.tables = {};
    for (const t of [...new Set(['coefs', qs.readFirst])]) {
      const tb = await j.table(t, ctx.analysis);
      rec.tables[t] = tb ? { title: tb.title, rows: tb.body.length, firstRow: (tb.body[0] ?? []).join(' | ').slice(0, 160) } : null;
    }
    await (await j.mainWindow()).mouse.move(1279, 799);
    await sleep(500);
    await j.screenshot(path.join(dir, `${qs.analysis}.png`));
    rec.pageErrors = j.pageErrors.length;
    const missing = Object.entries(rec.tables).filter(([, t]) => !t || !t.rows).map(([k]) => k);
    if (rec.errors.length) throw new StepError(`the results show an error: ${rec.errors[0].slice(0, 200)}`);
    if (missing.length) throw new StepError(`no rows in ${missing.join(', ')}`);
    if (j.pageErrors.length) throw new StepError(`page error: ${j.pageErrors[0].text}`);
    return rec;
  } catch (e) {
    try { await j.screenshot(path.join(dir, `${qs.analysis}_failed_${Date.now()}.png`)); } catch { /* closed */ }
    throw e;
  } finally {
    try { await j.quit(); } catch (e) { log('  quit: ' + e.message); }
  }
}

const qsDir = opt('--quickstart', null);
if (qsDir) {
  fs.mkdirSync(qsDir, { recursive: true });
  const all = readQuickstarts().filter(q => !only || only.has(q.analysis));
  log(`quick starts: ${all.length} (raidermetrics ${spec.version}, jamovi ${spec.jamovi}); out ${qsDir}`);
  await session.start();
  const blocked = await session.check();
  if (blocked) { log(`RESULT: NOT RUN (${blocked})`); session.stop(); process.exit(3); }
  const out = [];
  let stop = null;
  for (const q of all) {
    const r = { analysis: q.analysis, attempts: 0, ok: false, failures: [] };
    for (let a = 1; a <= 2 && !r.ok && !stop; a++) {
      r.attempts = a;
      log(`quick start ${q.analysis}, attempt ${a}`);
      try {
        Object.assign(r, await quickstart(q, qsDir), { ok: true });
        r.time = stamp();
        log(`  passed: ${Object.entries(r.tables).map(([k, t]) => `${k} "${t.title}" ${t.rows} rows`).join('; ')}; notices ${r.notices.length}`);
      } catch (e) {
        if (e instanceof NotRun) { stop = e.message; log(`  NOT RUN: ${e.message}`); break; }
        const msg = String(e instanceof StepError ? e.message : (e.stack || e)).split('\n').slice(0, 7).join(' | ');
        r.failures.push(msg);
        log(`  FAILED: ${msg}`);
      }
    }
    out.push(r);
    if (stop) break;
  }
  session.stop();
  fs.writeFileSync(path.join(qsDir, 'quickstart.json'), JSON.stringify({ results: out, notRun: stop, helperGaps: session.gaps }, null, 1));
  fs.writeFileSync(path.join(qsDir, 'quickstart.csv'), ['analysis,status,attempts,time,menu,tables,notices,failures']
    .concat(out.map(r => [r.analysis, r.ok ? 'passed' : 'FAILED', r.attempts, r.time ?? '', JSON.stringify(r.menu ?? ''),
      JSON.stringify(Object.entries(r.tables ?? {}).map(([k, t]) => `${k}: ${t?.title} (${t?.rows} rows)`).join('; ')),
      JSON.stringify((r.notices ?? []).join(' || ')), JSON.stringify(r.failures.join(' || '))].join(','))).join('\n') + '\n');
  const failed = out.filter(r => !r.ok);
  log(`quick starts passed ${out.length - failed.length} of ${all.length}; failed ${failed.length}${failed.length ? ' (' + failed.map(r => r.analysis).join(', ') + ')' : ''}; helper gaps ${session.gaps.length}`);
  log(stop ? `RESULT: NOT RUN (${stop})` : failed.length ? 'RESULT: FAIL' : 'RESULT: PASS');
  process.exit(stop ? 3 : failed.length ? 1 : 0);
}

// ---- the run --------------------------------------------------------------------

const shots = spec.shots.filter(s => !only || only.has(s.id));
log(`manual shots: ${shots.length} of ${spec.shots.length} (raidermetrics ${spec.version}, jamovi ${spec.jamovi}${CLEAN ? ', clean mode' : ''}); out ${outDir}`);
await session.start();
const startBlock = await session.check();
if (startBlock) { log(`RESULT: NOT RUN (${startBlock})`); session.stop(); process.exit(3); }
const results = [];
let notRun = null;
for (const shot of shots) {
  const r = { id: shot.id, chapter: shot.chapter, attempts: 0, ok: false, failures: [] };
  for (let a = 1; a <= 2 && !r.ok && !notRun; a++) {
    r.attempts = a;
    const t0 = Date.now();
    log(`shot ${shot.id} (${shot.chapter}), attempt ${a}`);
    try {
      Object.assign(r, await takeShot(shot), { ok: true });
      r.time = stamp(); r.seconds = +((Date.now() - t0) / 1000).toFixed(1);
      log(`  taken: ${r.png.width} x ${r.png.height}, sha256 ${r.sha256.slice(0, 16)}, boxes ${Object.keys(r.boxes).length}, ${r.seconds} s${r.privacy.length ? ', PRIVACY: ' + r.privacy.join(', ') : ''}`);
      if (r.clean) log(`  clean: ${r.clean.bars} scroll bars hidden in ${r.clean.css} of ${r.clean.frames} frames, blurred ${r.clean.blurred}, lists cleared ${r.clean.deselected}, layout unchanged; crop edges cut ${r.edges ? r.edges.length : 'n/a'}`);
    } catch (e) {
      if (e instanceof NotRun) { notRun = e.message; log(`  NOT RUN: ${e.message}`); break; }
      const msg = String(e instanceof StepError ? e.message : (e.stack || e)).split('\n').slice(0, 7).join(' | ');
      r.failures.push(msg);
      log(`  FAILED: ${msg}`);
    }
  }
  results.push(r);
  if (notRun) break;
}
session.stop();

// Duplicate images fail the run (CLAUDE.md, "Screenshots for a report")
const byHash = {};
for (const r of results.filter(r => r.ok)) (byHash[r.sha256] ??= []).push(r.id);
const dups = Object.values(byHash).filter(v => v.length > 1);
const csv = ['id,chapter,status,attempts,time,seconds,png_width,png_height,css_width,css_height,scale,sha256,boxes,privacy,failures'];
for (const r of results) csv.push([r.id, r.chapter, r.ok ? 'taken' : 'FAILED', r.attempts, r.time ?? '', r.seconds ?? '', r.png?.width ?? '', r.png?.height ?? '',
  r.size?.width ?? '', r.size?.height ?? '', r.scale ?? '', r.sha256 ?? '', Object.keys(r.boxes ?? {}).length, (r.privacy ?? []).join(' '),
  JSON.stringify(r.failures.join(' || '))].join(','));
fs.writeFileSync(path.join(logDir, 'run.csv'), csv.join('\n') + '\n');
fs.writeFileSync(path.join(logDir, 'run.json'), JSON.stringify({ results, duplicates: dups, notRun, helperGaps: session.gaps }, null, 1));
const failed = results.filter(r => !r.ok), priv = results.filter(r => r.privacy?.length);
log(`taken ${results.length - failed.length} of ${shots.length}; failed ${failed.length}${failed.length ? ' (' + failed.map(r => r.id).join(', ') + ')' : ''}; duplicates ${dups.length}; privacy hits ${priv.length}; helper gaps ${session.gaps.length}`);
log(notRun ? `RESULT: NOT RUN (${notRun})` : failed.length || dups.length || priv.length ? 'RESULT: FAIL' : 'RESULT: PASS');
process.exit(notRun ? 3 : failed.length || dups.length || priv.length ? 1 : 0);
