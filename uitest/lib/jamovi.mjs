// lib/jamovi.mjs
//
// Driving jamovi under Playwright: the single-instance guard, launch, the
// current main window, frames of any origin, the options panel, results
// tables, Notices and errors, data edits, syntax mode, Save As, and a clean
// quit. Used by run.mjs and probe.mjs. Selectors were found by probing
// jamovi 2.7.41 (Stage A and B).

import { _electron } from 'playwright-core';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import { messageTap } from './messages.mjs';

export const sleep = ms => new Promise(r => setTimeout(r, ms));

// "Label#2": the label's text and which of the controls so labelled (1-based)
function nthLabel(label) {
  const m = /^(.*)#(\d+)$/.exec(String(label));
  return m ? { text: m[1], n: Number(m[2]) } : { text: String(label), n: 1 };
}

// A step failure whose message is the whole report (run.mjs records it as
// it is, without the "action failed:" prefix and Playwright's call log)
export class StepError extends Error {}

// A PNG's SHA-256, size and number of pixels not fully transparent (V7's
// image check). Decodes 8-bit, non-interlaced PNGs (R's png() and jamovi's
// plots): the IDAT data inflated, each scanline unfiltered (PNG filters 0 to
// 4), the alpha channel counted. Without an alpha channel every pixel
// counts as drawn.
export function pngInfo(buf) {
  const out = { bytes: buf.length, sha256: crypto.createHash('sha256').update(buf).digest('hex') };
  if (buf.length < 33 || buf.readUInt32BE(0) !== 0x89504e47) return { ...out, decodeError: 'not a PNG' };
  let p = 8, idat = [], w = 0, h = 0, depth = 0, type = 0, interlace = 0, trns = null;
  while (p + 8 <= buf.length) {
    const len = buf.readUInt32BE(p), kind = buf.toString('ascii', p + 4, p + 8), data = buf.subarray(p + 8, p + 8 + len);
    if (kind === 'IHDR') { w = data.readUInt32BE(0); h = data.readUInt32BE(4); depth = data[8]; type = data[9]; interlace = data[12]; }
    else if (kind === 'tRNS') trns = data;
    else if (kind === 'IDAT') idat.push(data);
    else if (kind === 'IEND') break;
    p += 12 + len;
  }
  Object.assign(out, { width: w, height: h });
  const chans = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[type];
  const ok = interlace === 0 && chans && (depth === 8 || (type === 3 && [1, 2, 4].includes(depth)));
  if (!ok) return { ...out, inked: w * h, decodeNote: `depth ${depth}, type ${type}, interlace ${interlace}: not decoded` };
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = Math.ceil(w * chans * depth / 8), bpp = Math.max(1, chans * depth / 8);
  let prev = Buffer.alloc(stride), inked = 0;
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)], src = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)), cur = Buffer.alloc(stride);
    for (let x = 0; x < stride; x++) {
      const a = x >= bpp ? cur[x - bpp] : 0, b = prev[x], c = x >= bpp ? prev[x - bpp] : 0;
      let v = src[x];
      if (f === 1) v += a;
      else if (f === 2) v += b;
      else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) { const q = a + b - c, pa = Math.abs(q - a), pb = Math.abs(q - b), pc = Math.abs(q - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      cur[x] = v & 255;
    }
    if (type === 6 || type === 4) { for (let x = bpp - 1; x < stride; x += bpp) if (cur[x] > 0) inked++; }
    else if (type === 3) {
      // a palette index per pixel, its alpha from tRNS (255 past its end)
      for (let x = 0; x < w; x++) {
        const bit = x * depth, idx = (cur[bit >> 3] >> (8 - depth - (bit & 7))) & ((1 << depth) - 1);
        if (!trns || idx >= trns.length || trns[idx] > 0) inked++;
      }
    }
    else inked += w;
    prev = cur;
  }
  return { ...out, inked };
}

// Wait until an element is visible and its box has stopped moving (the same
// over three polls 100 ms apart): the ready signal for views and editors
// that slide in or out
async function settledBox(locator, timeout = 10000) {
  const end = Date.now() + timeout;
  let last = null, same = 0;
  while (Date.now() < end) {
    const b = await locator.boundingBox().catch(() => null);
    const key = b ? [b.x, b.y, b.width, b.height].map(Math.round).join(',') : null;
    same = key && key === last ? same + 1 : 0;
    last = key;
    if (same >= 2) return;
    await sleep(100);
  }
  throw new Error('the element did not settle within ' + timeout + ' ms');
}

// Wait until a condition holds (polled every 100 ms, up to a timeout)
async function w_until(test, timeout = 10000) {
  const end = Date.now() + timeout;
  while (Date.now() < end) { if (await test()) return; await sleep(100); }
  throw new Error('condition not met within ' + timeout + ' ms');
}
// Does a data cell show this value? The grid shows a Decimal column to its
// decimals (0 reads 0.000), so numbers are compared as numbers; a cleared
// cell reads ""
export function shows(text, value) {
  const t = (text ?? '').trim(), v = String(value).trim();
  if (v === '' || t === '') return t === v;
  const a = Number(t), b = Number(v);
  return Number.isFinite(a) && Number.isFinite(b) ? a === b : t === v;
}
const escape = s => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
const exact = s => new RegExp(`^\\s*${escape(s)}\\s*$`);

export const SERIES = {
  '2.7.41': 'C:\\Program Files\\jamovi 2.7.41.0\\bin\\jamovi.exe',
  '28.14': 'C:\\Program Files\\jamovi 28.14.0.0\\bin\\jamovi.exe',
};

// Every process run from a jamovi install folder, in any series: the
// Electron shell, the engines and the bundled Python server
export function jamoviProcesses() {
  const ps = 'Get-Process | Where-Object { $_.Path -like "*\\jamovi *" -or $_.ProcessName -like "jamovi*" } | ForEach-Object { "$($_.Id) $($_.ProcessName) $($_.Path)" }';
  return execFileSync('powershell.exe', ['-NoProfile', '-Command', ps], { encoding: 'utf8' })
    .split(/\r?\n/).filter(Boolean);
}

// The process ids descended from a root, from one snapshot of the process table
function descendants(root) {
  const ps = 'Get-CimInstance Win32_Process | ForEach-Object { "$($_.ProcessId) $($_.ParentProcessId)" }';
  const rows = execFileSync('powershell.exe', ['-NoProfile', '-Command', ps], { encoding: 'utf8' })
    .split(/\r?\n/).filter(Boolean).map(l => l.trim().split(/\s+/).map(Number));
  const found = new Set([root]);
  for (let grew = true; grew;) {
    grew = false;
    for (const [id, parent] of rows) if (found.has(parent) && !found.has(id)) { found.add(id); grew = true; }
  }
  return found;
}

// jamovi is a single instance: a second launch hands its arguments to the
// running one and exits. So nothing may run while the suite does.
export function assertNotRunning() {
  const running = jamoviProcesses();
  if (running.length)
    throw new Error('jamovi is running. Close it first:\n  ' + running.join('\n  '));
}

export class Jamovi {
  constructor(exe, log = console.log) {
    this.exe = exe;
    this.log = log;
    this.prompts = [];
    this.optionsName = null;
    // jamovi's own client exceptions (the page's uncaught errors), logged
    this.pageErrors = [];
    this.onPageError = null;
    // The options panels of the module's analyses are frames named
    // <prefix><analysis> (raidermetrics-fracreg); an item file may name
    // another module (run.mjs sets it from the file's `module`)
    this.prefix = 'raidermetrics-';
  }

  // ---- launch and quit ----------------------------------------------------

  // Launch, optionally opening a file (jamovi takes it as an argument)
  async launch(file) {
    assertNotRunning();
    const env = { ...process.env };
    delete env.ELECTRON_RUN_AS_NODE;
    this.app = await _electron.launch({ executablePath: this.exe, args: file ? [file] : [], env, timeout: 60000 });
    this.pid = this.app.process().pid;
    this.exited = new Promise(r => this.app.process().once('exit', r));
    // An uncaught error in a jamovi window is logged: jamovi's data grid threw
    // in setCells when a filter was added with the grid scrolled sideways,
    // and jamovi then stopped applying the filter (R3 part 2)
    // Each window is named by its launch order and its URL's path, so a
    // report can say which window threw
    let nWin = 0;
    const watch = p => {
      const n = ++nWin;
      p.on('pageerror', e => {
        const t = String(e?.message ?? e).split('\n')[0].slice(0, 300);
        let u = '';
        try { u = new URL(p.url()).pathname; } catch { u = String(p.url()).slice(0, 60); }
        const win = `window ${n} (${u})`;
        this.pageErrors.push({ window: win, text: t });
        this.log(`page error in ${win}: ${t}`);
        if (this.onPageError) this.onPageError(t, win);
      });
    };
    for (const p of this.app.windows()) watch(p);
    this.app.on('window', watch);
    this.app.on('console', m => {
      const t = m.text();
      if (t.startsWith('uitest:')) { this.prompts.push(JSON.parse(t.slice(7))); this.log('main process ' + t); }
    });
    await this.installDialogs();
    await this.installMessageLog();
    this.win = await this.mainWindow();
    await this.win.locator('button.file-tab').waitFor({ state: 'visible', timeout: 60000 });
    // The title is the file's name without its extension (.omv, or .csv for
    // an imported file)
    if (file) await this.waitTitle(file.split(/[\\/]/).pop().replace(/\.[^.]+$/, ''));
    await this.ready();
    return this;
  }

  // Ready signal for a new window: the status bar reads "Ready", the data
  // grid has stopped moving, and the module's menu has been added to the
  // Analyses ribbon (the module list has loaded)
  async ready(timeout = 60000) {
    const w = await this.mainWindow();
    await w_until(async () => /^\s*Ready\b/.test(await w.locator('.jmv-status-bar').first().innerText().catch(() => '')), timeout);
    await settledBox(w.locator('.jmv-table-container').first(), timeout);
    await w.locator('jmv-ribbon-modulemenu').filter({ hasText: 'Econometrics' }).first().waitFor({ state: 'attached', timeout });
  }

  async rowCount() {
    const n = Number((await (await this.mainWindow()).locator('.jmv-status-bar, body').first().innerText()).match(/Row count (\d+)/)?.[1] ?? NaN);
    if (!Number.isFinite(n)) throw new Error('could not read the row count');
    return n;
  }

  // The texts of a column's rendered data cells (rows below the row count)
  async columnTexts(id, rows) {
    const w = await this.mainWindow();
    return w.locator(`.jmv-column[data-id="${id}"] .jmv-column-cell`).evaluateAll((es, rows) =>
      es.filter(e => Number(e.dataset.row) < rows).map(e => [Number(e.dataset.row), e.innerText]), rows);
  }

  // Native dialogs are outside the page, so the main process answers them:
  // the save prompt gets Don't Save, Save As and Open get the next queued
  // path; any other message box is logged and cancelled. The main process
  // also keeps the text of jamovi's last clipboard write, so a copy can be
  // compared with what the clipboard then holds (checkClipboard)
  async installDialogs() {
    await this.app.evaluate(({ dialog, clipboard }) => {
      const say = x => console.log('uitest:' + JSON.stringify(x));
      globalThis.__uitest = { save: [], open: [], copied: null };
      const write = clipboard.write.bind(clipboard);
      clipboard.write = (data, ...rest) => {
        const r = write(data, ...rest);
        globalThis.__uitest.copied = typeof data === 'string' ? data : (data?.text ?? '');
        return r;
      };
      dialog.showMessageBox = async (...a) => {
        const o = a.length > 1 ? a[1] : a[0];
        const buttons = o.buttons ?? [];
        const i = buttons.indexOf("Don't Save");
        const ok = /^Save changes to /.test(o.message ?? '') && i >= 0;
        say({ kind: 'messageBox', message: o.message, buttons, answered: ok ? "Don't Save" : 'Cancel' });
        return { response: ok ? i : (o.cancelId ?? 0) };
      };
      dialog.showSaveDialog = async () => {
        const p = globalThis.__uitest.save.shift();
        say({ kind: 'saveDialog', path: p ?? null });
        return p ? { canceled: false, filePath: p } : { canceled: true };
      };
      dialog.showOpenDialog = async () => {
        const p = globalThis.__uitest.open.shift();
        say({ kind: 'openDialog', path: p ?? null });
        return p ? { canceled: false, filePaths: [p] } : { canceled: true, filePaths: [] };
      };
    });
  }

  async queueSavePath(p) { await this.app.evaluate((_, p) => globalThis.__uitest.save.push(p), p); }

  // The jamovi window in front, with the focus, before every action (added
  // after fracreg item 15's save failed on 2026-11-05 with the window not
  // focused; FRACTIONAL_SPEC Section 6). The main window's BrowserWindow is
  // brought to the front and must then report isFocused() within 3 s;
  // document.hasFocus() is no test, since it stays true while another
  // program is in front (probe of 2026-11-05). Returns false when the window
  // already had the focus, true when it had to be brought back (run.mjs logs
  // it); throws StepError when it cannot be focused. Never retried.
  async ensureFocus(timeout = 3000) {
    if (!this.app) return false;
    await this.mainWindow();
    const focused = () => this.app.evaluate(({ BrowserWindow }) => {
      const b = BrowserWindow.getAllWindows().filter(b => !b.isDestroyed() && b.webContents.getURL().startsWith('http'))
        .sort((x, y) => x.id - y.id).at(-1);
      return !!b && b.isFocused();
    });
    if (await focused()) return false;
    await this.app.evaluate(({ BrowserWindow }) => {
      const b = BrowserWindow.getAllWindows().filter(b => !b.isDestroyed() && b.webContents.getURL().startsWith('http'))
        .sort((x, y) => x.id - y.id).at(-1);
      if (!b) return;
      if (b.isMinimized()) b.restore();
      b.show(); b.moveTop(); b.focus();
    });
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      if (await focused()) return true;
      await sleep(100);
    }
    throw new StepError('jamovi window could not be focused');
  }

  // The SettingsResponse and FSResponse messages the main window has logged
  // since `since` (a Date.now() time), read without removing them from the
  // log that messages.csv is written from
  async savedMessages(since) {
    const w = await this.mainWindow();
    return w.evaluate(since => (window.__uitestMsgs ?? []).filter(m => m.ms >= since && (m.type === 'FSResponse' || m.type === 'SettingsResponse'))
      .map(m => ({ ms: m.ms, type: m.type })), since).catch(() => []);
  }

  // The option-message log (lib/messages.mjs): installed in every page and
  // frame jamovi loads from now on, and in those already loaded
  async installMessageLog() {
    this.messages = [];
    await this.app.context().addInitScript(messageTap);
    for (const p of this.app.windows()) for (const f of p.frames()) await f.evaluate(messageTap).catch(() => {});
  }

  // The pacing of option changes (run.mjs; PANEL_SPEC Section 6, the P6
  // result): make one change, then wait for jamovi's answer to it before
  // anything else is done. The change's request is the first analysis
  // request the main window sends after it (lib/messages.mjs, __uitestRev).
  // The wait ends at the first final response of that analysis, at that
  // revision or a later one, whose analysis status is complete or error.
  // Every option the request changed must come back in the options that
  // answer echoes with the value requested; one that does not was lost by
  // jamovi (the race of the P6 gate, where the answer to an older revision
  // overtook a newer change) and is returned in lost, never set again.
  // Returns { ms, rev, resRev, lost, echoed, changed } (changed: the options
  // the request changed, which run.mjs's check of unrequested changes matches
  // against the panel's messages, lib/unrequested.mjs); { none } when no request
  // followed within requestWithin ms (a change that changed nothing);
  // { timeout } when no final answer came; { untracked } when the page's
  // socket is not tapped (the blank data set jamovi starts with).
  // actionReset (an Action's click, IMPROVEMENTS_SPEC.md Section 8.4): jamovi
  // performs the action on the request's revision and answers it with the
  // option already set back to false (the probe of U2: openData true at
  // revision 20, answered false), so an option requested true and answered
  // false is the action done, not a lost change
  // requestFromChange (resize_image, U5 of 1.4.0): requestWithin counts from
  // the end of the change, not its start, since resizeImage() can take more
  // than 5 s when it sends its keys a second time
  async paced(change, { requestWithin = 5000, timeout = 120000, actionReset = false, requestFromChange = false } = {}) {
    const w = await this.mainWindow();
    const mark = await w.evaluate(() => { const R = window.__uitestRev; return R && R.full ? R.seq : -1; }).catch(() => -1);
    const t0 = Date.now();
    await change();
    if (mark < 0) return { untracked: true, ms: Date.now() - t0 };
    const tq = requestFromChange ? Date.now() : t0;
    let req = null;
    while (!req && Date.now() - tq < requestWithin) {
      req = await w.evaluate(n => window.__uitestRev.reqs.find(q => q.seq > n) ?? null, mark);
      if (!req) await sleep(20);
    }
    if (!req) return { none: true, ms: Date.now() - t0 };
    let res = null;
    while (!res && Date.now() - t0 < timeout) {
      res = await w.evaluate(([id, rev]) => {
        const all = window.__uitestRev.res;
        const i = all.findIndex(r => r.id === id && r.rev >= rev && r.fin && (r.ast === 'COMPLETE' || r.ast === 'ERROR'));
        if (i < 0) return null;
        // The options it echoes: its own, or those of the latest response of
        // the analysis at that revision or later that carried any
        const withOpts = all.slice(0, i + 1).reverse().find(r => r.id === id && r.rev >= rev && r.opts);
        return { ...all[i], opts: withOpts?.opts ?? null };
      }, [req.id, req.rev]);
      if (!res) await sleep(20);
    }
    const ms = Date.now() - t0;
    if (!res) return { timeout: true, rev: req.rev, ms };
    const j = x => JSON.stringify(x);
    // An Output option (1.4.0) is an object whose value the panel sets and
    // whose vars and synced jamovi fills in, so it is compared by its value
    // (U0's probe: a tick sent {value: true, vars: []} and was answered with
    // {value: true, vars: [<the column>], synced: []})
    const out = x => !!x && typeof x === 'object' && !Array.isArray(x) && 'value' in x && ('vars' in x || 'synced' in x);
    const differ = (a, b) => out(a) && out(b) ? j(a.value) !== j(b.value) : j(a) !== j(b);
    const lost = res.opts ? Object.entries(req.changed).filter(([k, x]) => k in res.opts && differ(res.opts[k], x) && !(actionReset && x === true && res.opts[k] === false))
      .map(([k, x]) => `${k}: revision ${req.rev} set ${j(x)}, the answer at revision ${res.rev} carries ${j(res.opts[k])}`) : [];
    return { ms, rev: req.rev, resRev: res.rev, lost, echoed: !!res.opts, changed: req.changed };
  }

  // The messages logged since the last call, oldest first, from every page
  // and frame (and those kept from before a quit)
  async drainMessages() {
    const out = this.messages ?? [];
    this.messages = [];
    for (const p of this.app?.windows() ?? []) {
      if (p.isClosed()) continue;
      for (const f of p.frames()) {
        try { out.push(...await f.evaluate(() => window.__uitestMsgs?.splice(0) ?? [])); } catch { /* navigating or gone */ }
      }
    }
    return out.sort((a, b) => a.ms - b.ms);
  }

  // Quit through jamovi's own path (windows closed, the save prompt answered
  // Don't Save), then confirm every jamovi process is gone. Ends the
  // processes this launch started only if they outlive the quit.
  async quit() {
    if (!this.app) return { clean: true, ms: 0 };
    const t0 = Date.now();
    // Kept for the next drainMessages(), which the runner calls after quit
    this.messages = await this.drainMessages().catch(() => this.messages ?? []);
    const tree = descendants(this.pid);
    try {
      await this.app.evaluate(({ BrowserWindow }) => { for (const w of BrowserWindow.getAllWindows()) w.close(); });
    } catch (e) { this.log('close request failed: ' + e.message); }
    const code = await Promise.race([this.exited, sleep(30000).then(() => 'timeout')]);
    let left = [];
    for (let i = 0; i < 60; i++) { left = jamoviProcesses(); if (!left.length) break; await sleep(500); }
    const clean = code === 0 && !left.length;
    if (left.length) {
      const ours = left.map(l => Number(l.split(' ')[0])).filter(id => tree.has(id));
      this.log(`quit left ${left.length} processes; ending those this launch started: ${ours.join(', ')}`);
      for (const id of ours) { try { execFileSync('taskkill', ['/PID', String(id), '/T', '/F']); } catch { /* gone */ } }
      // Ready signal: no jamovi process left (checked again below)
      await w_until(() => !jamoviProcesses().length, 15000).catch(() => {});
    }
    try { await this.app.close(); } catch { /* already closed */ }
    this.app = null;
    this.optionsName = null;
    const remaining = jamoviProcesses();
    if (remaining.length) throw new Error('jamovi processes remain after quit:\n  ' + remaining.join('\n  '));
    return { clean, code, ms: Date.now() - t0 };
  }

  // ---- windows and frames -------------------------------------------------

  // jamovi replaces the page when a file opens, and File > New opens a new
  // window, so the current window is the newest open one
  async mainWindow() {
    for (let i = 0; i < 120; i++) {
      const w = this.app.windows().filter(p => !p.isClosed() && p.url().startsWith('http')).at(-1);
      if (w) { this.win = w; return w; }
      await sleep(500);
    }
    throw new Error('no main window');
  }

  async waitTitle(text, timeout = 60000) {
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const w = await this.mainWindow();
      try { if ((await w.title()).includes(text)) return w; } catch { /* navigating */ }
      await sleep(300);
    }
    throw new Error(`the window title never contained "${text}"`);
  }

  async title() { return (await this.mainWindow()).title(); }

  async screenshot(path) { await (await this.mainWindow()).screenshot({ path }); }

  // The frame that holds an element, whatever its origin
  async frameWith(selector, timeout = 30000, test = null) {
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const w = await this.mainWindow();
      for (const f of w.frames()) {
        try {
          if (await f.locator(selector).count() && (!test || await test(f))) return f;
        } catch { /* navigating */ }
      }
      await sleep(250);
    }
    throw new Error('no frame contains ' + selector);
  }

  // The options panel being edited: the analysis's frame (named
  // raidermetrics-<analysis>) or jamovi's Data > Weights panel (jmv-weights)
  // When a data edit has hidden the panel, the current analysis is reopened.
  // jamovi hides an analysis's options panel by moving or covering its
  // frame, not by hiding it, so "visible" is not enough: the frame must be
  // the element on top at its own centre in the main window
  async inView(f) {
    try {
      const el = await f.frameElement();
      return await el.evaluate(e => {
        const r = e.getBoundingClientRect();
        if (r.width < 100 || r.height < 100) return false;
        const x = r.left + r.width / 2, y = r.top + Math.min(r.height / 2, 200);
        if (x < 0 || y < 0 || x > window.innerWidth || y > window.innerHeight) return false;
        return document.elementFromPoint(x, y) === e;
      });
    } catch { return false; }
  }

  async options() {
    const find = () => this.frameWith('jmv-selectgrid.silky-variable-supplier', 30000,
      this.optionsName ? async f => f.name() === this.optionsName : null);
    let f = await find();
    if (this.optionsName !== 'jmv-weights' && this.currentAnalysis
        && !(await this.inView(f))) {
      await this.editAnalysis(this.currentAnalysis);
      f = await find();
    }
    return f;
  }

  // The results frames: one per analysis, each holding its group
  async resultsFrames() {
    const w = await this.mainWindow();
    const out = [];
    for (const f of w.frames()) {
      try { if (await f.locator('jmv-results-group#results').count()) out.push(f); } catch { /* navigating */ }
    }
    return out;
  }

  // The results frame of an analysis, by its title (the first heading), or
  // the frame holding a named element when no title is given
  async resultsFrame(analysis, selector) {
    const end = Date.now() + 30000;
    while (Date.now() < end) {
      for (const f of await this.resultsFrames()) {
        try {
          const h = await f.evaluate(() => document.querySelector('jmv-results-group#results h1')?.textContent.trim() ?? '');
          if (analysis ? h === analysis : !selector || await f.locator(selector).count()) return f;
        } catch { /* navigating */ }
      }
      await sleep(250);
    }
    return null;
  }

  // ---- the ready signal and the stale-read check --------------------------
  //
  // While an analysis computes, jamovi gives each results table it is
  // recomputing the class jmv-results-status-inited (or -running) and
  // removes it when the table is complete (seen by probing 2.7.41). Each
  // step arms an observer in every results frame: it records the tables'
  // text at the start of the step and every table that goes busy during it.
  // Before each action the frames are marked, and settle() waits until every
  // marked frame has gone busy and nothing is busy any longer. A frame that
  // does not start computing within startWithin is taken as unaffected.

  // At the start of a step (atStart) the tables' text is recorded; a frame
  // first armed later in the step (a new analysis, a reopened file) appeared
  // during the step, so all its tables count as new.
  async armFrame(f, mark, atStart = false) {
    await f.evaluate(([id, mark, atStart]) => {
      let st = window.__uitestStep;
      if (!st || st.id !== id) {
        st?.obs?.disconnect();
        st = window.__uitestStep = { id, saw: false, marked: 0, tables: {}, pre: {}, appeared: !atStart };
        if (atStart)
          for (const t of document.querySelectorAll('jmv-results-table[data-name]')) st.pre[t.dataset.name] = t.innerText;
        const busy = /jmv-results-status-(inited|running)/;
        st.obs = new MutationObserver(ms => {
          for (const m of ms) {
            const e = m.target;
            if (!busy.test(e.getAttribute('class') ?? '')) continue;
            st.saw = true;
            if (e.tagName === 'JMV-RESULTS-TABLE') st.tables[e.dataset.name] = true;
          }
        });
        st.obs.observe(document.body, { subtree: true, attributes: true, attributeFilter: ['class'] });
      }
      if (mark) { st.saw = false; st.marked = Date.now(); }
    }, [this.stepId, mark, atStart]);
  }

  async beginStep(id) {
    this.stepId = id;
    if (!this.app) return;
    for (const f of await this.resultsFrames()) await this.armFrame(f, false, true).catch(() => {});
  }

  // Before an action: every frame then present must recompute or time out
  async markAll() {
    if (!this.app) return;
    for (const f of await this.resultsFrames()) await this.armFrame(f, true).catch(() => {});
  }

  async settle({ timeout = 120000, startWithin = 5000 } = {}) {
    const end = Date.now() + timeout;
    let idle = 0;
    while (Date.now() < end) {
      let waiting = false;
      for (const f of await this.resultsFrames()) {
        try {
          const s = await f.evaluate(() => ({
            busy: !!document.querySelector('[class*="jmv-results-status-inited"], [class*="jmv-results-status-running"]'),
            saw: window.__uitestStep?.saw ?? true,
            marked: window.__uitestStep?.marked ?? 0,
          }));
          if (s.busy || (s.marked && !s.saw && Date.now() - s.marked < startWithin)) waiting = true;
        } catch { waiting = true; }
      }
      // Two idle polls in a row, so a gap between statuses is not taken as the end
      idle = waiting ? 0 : idle + 1;
      if (idle >= 2) return true;
      await sleep(250);
    }
    return false;
  }

  // Was this table produced after the step began? Yes if it went busy during
  // the step, did not exist when the step began, or its text has changed.
  // A frame created during the step (a new analysis, a reopened file) has
  // no observer from this step, and all its tables are new.
  async fresh(name, analysis) {
    const b64 = Buffer.from(name).toString('base64');
    const f = await this.resultsFrame(analysis, `jmv-results-table[data-name="${b64}"]`);
    if (!f) return { fresh: false, why: 'table not found' };
    return f.evaluate(([b64, id]) => {
      const st = window.__uitestStep;
      if (!st || st.id !== id || st.appeared) return { fresh: true, why: 'new in this step' };
      if (st.tables[b64]) return { fresh: true, why: 'recomputed' };
      if (!(b64 in st.pre)) return { fresh: true, why: 'new in this step' };
      const t = document.querySelector(`jmv-results-table[data-name="${b64}"]`);
      return t && t.innerText !== st.pre[b64] ? { fresh: true, why: 'changed' } : { fresh: false, why: 'not recomputed and unchanged since the step began' };
    }, [b64, this.stepId]);
  }

  // ---- files and analyses -------------------------------------------------

  // File > Open > Data Library > raidermetrics. The library's files are
  // .silky-bs-fslist-item elements whose data-name is the title (the
  // .silky-bs-fslist-entry elements are the Recent list).
  // The file menu (jamovi's "backstage"), opened only if it is not open yet
  async fileMenu() {
    const w = await this.mainWindow();
    const tab = w.locator('button.file-tab');
    if ((await tab.getAttribute('aria-expanded')) !== 'true') await tab.click();
    return w;
  }

  // Close the file menu with its back arrow
  async closeFileMenu() {
    const w = await this.mainWindow();
    if ((await w.locator('button.file-tab').getAttribute('aria-expanded')) === 'true')
      await w.locator('.silky-bs-back-button').filter({ visible: true }).first().click();
    await w.locator('button.file-tab[aria-expanded="true"]').waitFor({ state: 'detached', timeout: 10000 }).catch(() => {});
  }

  async showLibrary() {
    const w = await this.fileMenu();
    await w.getByText('Open', { exact: true }).first().click();
    await w.locator(".silky-bs-op-place[aria-label='Data Library']:visible").click();
    // The library opens at its top level unless jamovi remembers the folder;
    // wait for one or the other before deciding
    const ols = w.locator('.silky-bs-fslist-item[data-name="Simulated OLS data"]').filter({ visible: true });
    const folder = w.locator('.silky-bs-fslist-item[data-name="raidermetrics"]').filter({ visible: true });
    await ols.or(folder).first().waitFor({ state: 'visible', timeout: 30000 });
    if (!(await ols.count())) await folder.first().click();
    await ols.first().waitFor({ state: 'visible', timeout: 30000 });
    return w;
  }

  async libraryEntries() {
    const w = await this.showLibrary();
    return w.locator('.silky-bs-fslist-item').filter({ visible: true }).evaluateAll(es => es.map(e => e.dataset.name));
  }

  // The description a Data Library entry shows under its title (the
  // module's jamovi/0000.yaml)
  async libraryDescription(title) {
    const w = await this.showLibrary();
    const e = w.locator(`.silky-bs-fslist-item[data-name=${JSON.stringify(title)}]`).filter({ visible: true }).first();
    return (await e.locator('.description').first().innerText()).trim();
  }

  // Ready signal: the window title changes to the file's title
  async openLibrary(title) {
    const pages = () => this.app.windows().filter(p => !p.isClosed() && p.url().startsWith('http'));
    const before = pages();
    const same = (await (await this.mainWindow()).title().catch(() => '')).includes(title);
    const w = await this.showLibrary();
    await w.locator(`.silky-bs-fslist-item[data-name=${JSON.stringify(title)}]`).filter({ visible: true }).first().click();
    if (same) {
      // The window already shows this data set (a second setup in one item),
      // so jamovi opens it in a new window: wait for that window, then for
      // its title and its data, before anything acts on it
      await w_until(async () => pages().some(p => !before.includes(p)), 60000);
      await this.waitTitle(title, 60000);
      await this.ready();
      return;
    }
    await this.waitTitle(title, 60000);
  }

  async newFile() {
    const before = this.app.windows().length;
    const w = await this.fileMenu();
    await w.getByText('New', { exact: true }).first().click();
    for (let i = 0; i < 60 && this.app.windows().filter(p => !p.isClosed()).length <= before; i++) await sleep(250);
    const nw = await this.mainWindow();
    await nw.locator('button.file-tab').waitFor({ state: 'visible', timeout: 60000 });
    await this.ready();
  }

  // File > Save As > Browse, answered with a path by the main process
  // Save As through jamovi's panel and the native dialog's stand-in. The
  // order of jamovi 2.7.41's messages (probe of 2026-11-05): opening Save As
  // lists the folder (FSRequest, FSResponse) and is followed by one
  // SettingsResponse; Browse then returns the path, and the save is
  // confirmed by a second SettingsResponse and the window title. In fracreg
  // item 15 of 2026-11-05, Browse was clicked about 0.2 s after the first
  // SettingsResponse and the save never followed. So:
  // - before Browse, the panel has settled: the listing's FSResponse and the
  //   SettingsResponse after it have come, and the listed entries are drawn
  //   and have stopped moving;
  // - after Browse, the step's signal is the save's confirmation: the dialog
  //   stand-in has returned this path, a SettingsResponse has come after it,
  //   the title names the file, and the file is on disk at a stable size.
  // Anything missing within its time fails the step with "save did not
  // complete", never retried.
  async saveAs(path) {
    const name = path.split(/[\\/]/).pop().replace(/\.omv$/, '');
    const fail = what => { throw new StepError(`save did not complete: ${what}`); };
    await this.queueSavePath(path);
    const w = await this.fileMenu();
    const opened = Date.now();
    await w.getByText('Save As', { exact: true }).first().click();
    try {
      await w_until(async () => {
        const m = await this.savedMessages(opened);
        const listed = m.findIndex(x => x.type === 'FSResponse');
        return listed >= 0 && m.slice(listed + 1).some(x => x.type === 'SettingsResponse');
      }, 30000);
    } catch { fail("the Save As panel's folder listing did not arrive"); }
    const browse = w.locator('button.silky-bs-fslist-browse-button').filter({ visible: true }).first();
    try {
      await w.locator('.silky-bs-fslist-item').filter({ visible: true }).first().waitFor({ state: 'visible', timeout: 10000 });
      await settledBox(w.locator('.silky-bs-fslist-item').filter({ visible: true }).first(), 10000);
      await settledBox(browse, 10000);
    } catch { fail("the Save As panel's folder listing was not drawn"); }
    const prompts = this.prompts.length;
    const clicked = Date.now();
    await browse.click();
    try {
      await w_until(() => this.prompts.slice(prompts).some(p => p.kind === 'saveDialog' && p.path === path), 10000);
    } catch { fail('the save dialog was not opened by Browse'); }
    try {
      await w_until(async () => (await this.savedMessages(clicked)).some(x => x.type === 'SettingsResponse'), 60000);
    } catch { fail("jamovi did not confirm the save (no SettingsResponse after the dialog)"); }
    try { await this.waitTitle(name, 30000); } catch { fail(`the window title never contained "${name}"`); }
    // The file is on disk and its size has stopped changing
    let last = -1;
    try {
      await w_until(() => { const s = fs.existsSync(path) ? fs.statSync(path).size : -1; const done = s > 0 && s === last; last = s; return done; }, 30000);
    } catch { fail(`${name}.omv is not on disk at a stable size`); }
  }

  // A ribbon menu, then one of its items; the new analysis's options frame
  // becomes the panel being edited
  async openAnalysis(menu, item) {
    const w = await this.mainWindow();
    await w.locator('#tab-analyses').click();
    // Ready signal: the menu button reports aria-expanded="true" (28.14 can
    // miss a click made while the ribbon is still settling, so click again)
    const button = w.locator('jmv-ribbon-modulemenu').filter({ hasText: menu }).filter({ visible: true }).first();
    for (let attempt = 0; attempt < 3; attempt++) {
      if ((await button.getAttribute('aria-expanded')) !== 'true') await button.click();
      try { await w.locator('jmv-ribbon-modulemenu[aria-expanded="true"]').first().waitFor({ timeout: 3000 }); break; } catch { /* not open yet */ }
    }
    await w.locator('button.jmv-ribbon-menu-item').filter({ visible: true }).filter({ hasText: item }).first().click();
    this.optionsName = null;
    const f = await this.frameWith('jmv-selectgrid.silky-variable-supplier', 30000, async f => f.name().startsWith(this.prefix) && await this.inView(f));
    this.optionsName = f.name();
    this.currentAnalysis = await this.analysisTitleOf(item);
    // Ready signal: the options panel has stopped sliding in
    await settledBox(await f.frameElement());
  }

  // The results title of the analysis just opened from a menu item (the
  // newest results frame's heading)
  async analysisTitleOf(item) {
    await this.settle({ timeout: 20000 });
    const frames = await this.resultsFrames();
    for (const f of frames.reverse()) {
      const h = await f.evaluate(() => document.querySelector('jmv-results-group#results h1')?.textContent.trim() ?? '');
      if (h && h.startsWith(item.split(' (')[0])) return h;
    }
    return item;
  }

  // Edit an existing analysis: click its title in the results
  async editAnalysis(title) {
    const f = await this.resultsFrame(title);
    if (!f) throw new Error(`no analysis titled "${title}" in the results`);
    const panel = async timeout => {
      try {
        return await this.frameWith('jmv-selectgrid.silky-variable-supplier', timeout, async f => f.name().startsWith(this.prefix) && await this.inView(f));
      } catch { return null; }
    };
    // The title is editable text, so click the analysis's first table, with
    // the mouse at a computed point: a locator click inside the results frame
    // waits for the element to be stable, and it never was once the main page
    // had scrolled (by about 18 px). Clicking a selected analysis deselects
    // it, so click again if its panel does not come into view.
    const w = await this.mainWindow();
    const point = async () => {
      const r = await f.evaluate(() => {
        const t = document.querySelector('jmv-results-table');
        t.scrollIntoView({ block: 'center' });
        const b = t.getBoundingClientRect();
        return { x: b.left + 12, y: b.top + 12 };
      });
      await w.evaluate(() => { document.scrollingElement.scrollTop = 0; document.scrollingElement.scrollLeft = 0; });
      const fb = await (await f.frameElement()).boundingBox();
      return { x: fb.x + r.x, y: fb.y + r.y };
    };
    let o = null;
    for (let attempt = 0; attempt < 2 && !o; attempt++) {
      const p = await point();
      await w.mouse.click(p.x, p.y);
      o = await panel(5000);
    }
    if (!o) throw new Error(`the options of "${title}" did not open`);
    this.optionsName = o.name();
    this.currentAnalysis = title;
  }

  // ---- the options panel --------------------------------------------------

  // A variable box by its label (each box is marked with its label text)
  async box(o, label) {
    await o.evaluate(() => {
      for (const g of document.querySelectorAll('jmv-selectgrid[aria-labelledby]'))
        g.dataset.uitestBox = document.getElementById(g.getAttribute('aria-labelledby'))?.textContent.trim() ?? '';
    });
    return o.locator(`jmv-selectgrid[data-uitest-box=${JSON.stringify(label)}]`);
  }

  // The arrow of a variable box, found by the box's label: the arrow is the
  // transfer button level with the box
  async arrowFor(o, label) {
    const i = await o.evaluate(label => {
      const box = [...document.querySelectorAll('jmv-selectgrid[aria-labelledby]')]
        .find(g => document.getElementById(g.getAttribute('aria-labelledby'))?.textContent.trim() === label);
      if (!box) return -1;
      const b = box.getBoundingClientRect();
      // The box's arrow is level with it and directly to its left. A
      // collapsed section's arrows keep a position too (Zero Inflation's, in
      // the count analyses, lie level with the conditional effects' boxes but
      // at the panel's left edge), so the nearest arrow to the left is taken
      let best = -1, gap = Infinity;
      [...document.querySelectorAll('button.jmv-variable-transfer')].forEach((a, i) => {
        const r = a.getBoundingClientRect();
        const y = (r.top + r.bottom) / 2;
        const g = b.left - r.right;
        if (y >= b.top && y <= b.bottom && g >= -2 && g < gap) { best = i; gap = g; }
      });
      return best;
    }, label);
    if (i < 0) throw new Error(`no arrow for the box "${label}"`);
    return o.locator('button.jmv-variable-transfer').nth(i);
  }

  // Select variables in a list (the first plainly, the rest with Ctrl)
  async selectIn(list, vars) {
    for (const [k, v] of vars.entries()) {
      const item = list.locator('.silky-list-item-value').filter({ hasText: exact(v) }).first();
      await item.scrollIntoViewIfNeeded();
      await settledBox(item);
      await item.click(k ? { modifiers: ['Control'] } : {});
    }
  }

  // The panel's main variable list: the first supplier grid (an analysis
  // can have a second supplier, such as ordreg's "Predictors in the model")
  mainList(o) { return o.locator('jmv-selectgrid.silky-variable-supplier').first(); }

  async assign(label, vars) {
    const o = await this.options();
    const box = await this.box(o, label);
    if (!(await box.count())) throw new Error(`no box labelled "${label}"`);
    await this.selectIn(this.mainList(o), vars);
    const arrow = await this.arrowFor(o, label);
    await arrow.click();
    // A (IMPROVEMENTS_SPEC.md, Section 8.2): the focus off the arrow, with no
    // click and no key, so that nothing is left for a second activation of
    // the arrow to act on (the 1.3.0 gate's run 3, 28.14 fracreg item 19:
    // the Factors arrow kept the focus, and a second move followed)
    await arrow.blur();
    await this.boxHolds(label, vars, true);
  }

  // Ready signal for a move into or out of a box: the box lists, or no
  // longer lists, every one of the variables
  async boxHolds(label, vars, held) {
    await w_until(async () => { const c = await this.boxContents(label); return vars.every(v => c.includes(v) === held); }, 10000);
  }

  // Move variables from a second supplier into a box: select them in that
  // supplier, then its arrow level with the box. The supplier is named by its
  // label, or by its place among the panel's suppliers (a number, 1 the main
  // list) when it has none, as the count analyses' Zero Inflation supplier.
  // Ready signal: the arrow's label counts the selection ("Add item ...",
  // "Add 2 items")
  async assignFrom(supplier, label, vars) {
    const o = await this.options();
    const list = typeof supplier === 'number'
      ? o.locator('jmv-selectgrid.silky-variable-supplier').nth(supplier - 1)
      : await this.box(o, supplier);
    if (!(await list.count())) throw new Error(typeof supplier === 'number' ? `no supplier number ${supplier}` : `no supplier labelled "${supplier}"`);
    await this.selectIn(list, vars);
    const arrow = await this.arrowFor(o, label);
    // "Add item x1 variable to ...", "Add 2 items to ...", or for a box that
    // takes one variable (1.1.0's Focal variable and Moderator) "Add items to ..."
    await w_until(async () => /Add (item |\d+ items|items to )/.test(await arrow.getAttribute('aria-label') ?? ''), 5000);
    await arrow.click();
    // A, as in assign()
    await arrow.blur();
    await this.boxHolds(label, vars, true);
  }

  // A supplier's items: a used item stays as a blank slot when the supplier
  // does not keep items (persistentItems: false), so blanks are left out
  async supplierContents(label) {
    return (await this.boxContents(label)).filter(s => s !== '');
  }

  // Try to put variables in a box that may refuse them: jamovi disables the
  // arrow for a variable the box does not permit. Returns whether it did.
  async tryAssign(label, vars) {
    const o = await this.options();
    await this.selectIn(this.mainList(o), vars);
    const arrow = await this.arrowFor(o, label);
    if ((await arrow.getAttribute('aria-disabled')) === 'true') return false;
    await arrow.click();
    // Ready signal: the box may still refuse the variables, so wait for its
    // contents to stop changing (the same over three polls), whatever they are
    let last = null, same = 0;
    await w_until(async () => { const now = JSON.stringify(await this.boxContents(label)); same = now === last ? same + 1 : 0; last = now; return same >= 2; }, 10000);
    return true;
  }

  async unassign(label, vars) {
    const o = await this.options();
    await this.selectIn(await this.box(o, label), vars);
    await (await this.arrowFor(o, label)).click();
    await this.boxHolds(label, vars, false);
  }

  // ---- 1.1.0's Model Builder and transformations (X8) ----------------------

  // A variable's item in a Model Builder's supplier: "Predictors", or (from
  // 1.3.0) the inflation model's "Inflation predictors"
  async predictorItem(o, v, supplier = 'Predictors') {
    const sup = await this.box(o, supplier);
    return sup.locator(`jmv-layoutcell[aria-label=${JSON.stringify(v + ' variable')}]`).first();
  }

  // A Model Builder's actions button: the count model's is the panel's
  // first; another builder's (1.3.0's inflation model) is the one in the
  // nearest container its supplier shares with an actions button
  async actionsButton(o, supplier = 'Predictors') {
    if (supplier === 'Predictors') return o.locator('button[data-name="transferactions"]').first();
    await this.box(o, supplier);
    const i = await o.evaluate(label => {
      let n = document.querySelector(`jmv-selectgrid[data-uitest-box=${JSON.stringify(label)}]`);
      const all = [...document.querySelectorAll('button[data-name="transferactions"]')];
      while (n && !n.querySelector('button[data-name="transferactions"]')) n = n.parentElement;
      return n ? all.indexOf(n.querySelector('button[data-name="transferactions"]')) : -1;
    }, supplier);
    if (i < 0) throw new StepError(`no actions button for the supplier "${supplier}"`);
    return o.locator('button[data-name="transferactions"]').nth(i);
  }

  // One of a Model Builder's actions on the selected predictors
  // (interaction, maineffects), from its actions menu; the menu is closed
  // after it if it stayed open
  async builderAction(o, name, supplier = 'Predictors') {
    const btn = await this.actionsButton(o, supplier);
    // Another builder (1.3.0's inflation model): its button's click does not
    // always open its menu in 2.7.41, though the menu's items are drawn
    // (Y4's probes), so the action is taken from the menu the button names
    // (aria-controls), with a forced click; the count model's path is 1.1.0's
    if (supplier !== 'Predictors') {
      // Y5: the button is clicked until its menu shows (up to four clicks,
      // 500 ms each, so that the action stays within the pacing's 5 s). A
      // hidden menu lies over the variable lists, and the forced click lands
      // on what is beneath its item: in 28.14, after a square through the
      // power box, a list item, which changed the selection, so Interaction
      // was disabled and nothing was added (Poisson Regression's Y2, the full
      // run of 2026-11-28); the second click showed the menu. A menu that does
      // not show is still clicked through, as before
      for (let k = 0; k < 4 && (await btn.getAttribute('aria-expanded')) !== 'true'; k++) {
        await btn.click();
        await w_until(async () => (await btn.getAttribute('aria-expanded')) === 'true', 500).catch(() => {});
      }
      const menu = await btn.getAttribute('aria-controls');
      const m = o.locator(`[id=${JSON.stringify(menu)}] button[data-name="${name}"]`).first();
      await m.waitFor({ state: 'attached', timeout: 10000 });
      if ((await m.getAttribute('aria-disabled')) === 'true') throw new StepError(`the Model Builder's action "${name}" is disabled`);
      await m.click({ force: true });
      await w_until(async () => (await btn.getAttribute('aria-expanded')) !== 'true', 1500).catch(() => {});
      if ((await btn.getAttribute('aria-expanded')) === 'true') await (await this.mainWindow()).keyboard.press('Escape');
      return;
    }
    for (let k = 0; k < 4 && (await btn.getAttribute('aria-expanded')) !== 'true'; k++) {
      await btn.click();
      await w_until(async () => (await btn.getAttribute('aria-expanded')) === 'true', 1500).catch(() => {});
    }
    if ((await btn.getAttribute('aria-expanded')) !== 'true') throw new StepError("the Model Builder's actions menu did not open");
    const b = o.locator(`jmv-menu button[data-name="${name}"]`).filter({ visible: true }).first();
    await b.waitFor({ state: 'visible', timeout: 10000 });
    if ((await b.getAttribute('aria-disabled')) === 'true') throw new StepError(`the Model Builder's action "${name}" is disabled`);
    await b.click({ force: true });
    await w_until(async () => (await btn.getAttribute('aria-expanded')) !== 'true', 1500).catch(() => {});
    if ((await btn.getAttribute('aria-expanded')) === 'true') await (await this.mainWindow()).keyboard.press('Escape');
  }

  // A predictor's power box set to n (the up and down buttons); ready signal:
  // the box shows n
  async power(it, n) {
    for (let k = 0; k < 8; k++) {
      const cur = parseInt((await it.locator('.power-box .value').textContent()).trim(), 10);
      if (cur === n) return;
      await it.locator(cur < n ? '.power-box .up' : '.power-box .down').click();
      await w_until(async () => parseInt((await it.locator('.power-box .value').textContent()).trim(), 10) !== cur, 3000);
    }
    throw new StepError(`the power box did not reach ${n}`);
  }

  // An interaction of the predictors (Interaction on them, selected
  // together), in the count model's builder or another (`b`: its supplier
  // and terms box). Ready signal: the terms box has changed
  async interaction(vars, b = { supplier: 'Predictors', terms: 'Model Terms' }) {
    const o = await this.options();
    const before = JSON.stringify(await this.boxContents(b.terms));
    for (const [k, v] of vars.entries()) {
      const it = await this.predictorItem(o, v, b.supplier);
      await it.scrollIntoViewIfNeeded();
      await settledBox(it);
      await it.locator('.silky-list-item-value').click(k ? { modifiers: ['Control'] } : {});
    }
    await this.builderAction(o, 'interaction', b.supplier);
    await w_until(async () => JSON.stringify(await this.boxContents(b.terms)) !== before, 10000);
  }

  // A square through the power box (X6's probe: power 2, then Main
  // Effects), the power set back to 1 after, so that a later interaction is
  // of the variable itself. Ready signal: the Model Terms box has changed
  async square(v, b = { supplier: 'Predictors', terms: 'Model Terms' }) {
    const o = await this.options();
    const before = JSON.stringify(await this.boxContents(b.terms));
    const it = await this.predictorItem(o, v, b.supplier);
    await it.scrollIntoViewIfNeeded();
    await settledBox(it);
    await it.locator('.silky-list-item-value').click();
    await this.power(it, 2);
    if ((await it.getAttribute('aria-selected')) !== 'true') await it.locator('.silky-list-item-value').click();
    await this.builderAction(o, 'maineffects', b.supplier);
    await w_until(async () => JSON.stringify(await this.boxContents(b.terms)) !== before, 10000);
    await this.power(it, 1);
  }

  // A covariate's row of Transformations. The list's cells are flat (the
  // covariate's name in one list-item cell, its select in the next), so the
  // row's select is the unlabelled one (the outcome's select has a label of
  // its own) level with the cell that names the covariate
  async transformSelect(o, v) {
    const id = await o.evaluate(v => {
      const sels = [...document.querySelectorAll('select.silky-option-combo-input')]
        .filter(s => !document.querySelector(`label[for=${JSON.stringify(s.id)}]`));
      const names = [...document.querySelectorAll('jmv-layoutcell.list-item-cell')]
        .filter(c => !c.querySelector('select') && (c.innerText ?? '').trim() === v);
      for (const c of names) {
        const r = c.getBoundingClientRect();
        const y = (r.top + r.bottom) / 2;
        const s = sels.find(s => { const q = s.getBoundingClientRect(); return y >= q.top - 2 && y <= q.bottom + 2; });
        if (s) return s.id;
      }
      return null;
    }, v);
    if (!id) throw new StepError(`no transformation row for ${v}`);
    return o.locator(`[id=${JSON.stringify(id)}]`);
  }

  async transform(v, fn) {
    const o = await this.options();
    const s = await this.transformSelect(o, v);
    await s.scrollIntoViewIfNeeded();
    await s.selectOption({ label: String(fn) });
    await w_until(async () => (await s.evaluate(e => e.options[e.selectedIndex]?.text ?? '')) === String(fn), 5000);
  }

  async transformValue(v) {
    const o = await this.options();
    return (await this.transformSelect(o, v)).evaluate(e => e.options[e.selectedIndex]?.text ?? '');
  }

  async boxContents(label) {
    const o = await this.options();
    return (await this.box(o, label)).locator('.silky-list-item-value').allInnerTexts().then(a => a.map(s => s.trim()));
  }

  // A radio button by option name and value (jamovi ids them <name>_<value>)
  async radio(option, value) {
    const o = await this.options();
    const r = o.locator(`#${option}_${value}`);
    await r.scrollIntoViewIfNeeded();
    await r.check();   // Playwright confirms the button is checked
  }

  // Whether a radio button is the selected one, as the panel shows it (a
  // default is shown selected without any click)
  async radioChecked(option, value) {
    const o = await this.options();
    const r = o.locator(`#${option}_${value}`);
    await r.scrollIntoViewIfNeeded();
    return r.isChecked();
  }

  // Whether a radio button is disabled by its enable: rule
  async radioDisabled(option, value) {
    const o = await this.options();
    return o.locator(`#${option}_${value}`).isDisabled();
  }

  // A label may end in "#n", the n-th control with that label in the panel
  // (1.2.0's margins and effect plots share "Range", "From", "To",
  // "Confidence band" and "Table of plotted values", and the elasticities and
  // the margins plot "Other variables"); without it, the first, as before
  checkboxInput(o, label) {
    const { text, n } = nthLabel(label);
    return o.locator('label').filter({ hasText: exact(text) }).locator('input[type=checkbox]').nth(n - 1);
  }

  async checkbox(label, on) {
    const o = await this.options();
    const c = this.checkboxInput(o, label);
    await c.scrollIntoViewIfNeeded();
    await c.setChecked(on);   // Playwright confirms the new state
  }

  // Read back for the option guard (run.mjs): whether a checkbox is ticked,
  // and what a text box holds
  async checkboxChecked(label) {
    const o = await this.options();
    return this.checkboxInput(o, label).isChecked();
  }

  async textValue(label) {
    const o = await this.options();
    return (await this.labelled(o, label)).inputValue();
  }

  // Whether a checkbox is disabled, or a text box (labelled by for=) when no
  // checkbox has the label
  async checkboxDisabled(label) {
    const o = await this.options();
    const c = this.checkboxInput(o, label);
    if (await c.count()) return c.isDisabled();
    return (await this.labelled(o, label)).isDisabled();
  }

  // A text box or combo box by its label (labels name their control by for=)
  async labelled(o, label) {
    const { text, n } = nthLabel(label);
    const id = await o.locator('label').filter({ hasText: exact(text) }).nth(n - 1).getAttribute('for');
    if (!id) throw new Error(`no control labelled "${label}"`);
    return o.locator(`[id=${JSON.stringify(id)}]`);
  }

  async text(label, value) {
    const o = await this.options();
    const t = await this.labelled(o, label);
    await t.scrollIntoViewIfNeeded();
    await t.fill(String(value));
    await t.press('Enter');
    // Ready signal: the box holds the value after Enter has committed it
    await w_until(async () => shows(await t.inputValue(), value), 5000);
  }

  async select(label, value) {
    const o = await this.options();
    const s = await this.labelled(o, label);
    await s.selectOption({ label: String(value) });
    await w_until(async () => (await s.evaluate(e => e.options[e.selectedIndex]?.text ?? '')) === String(value), 5000);
  }

  async selected(label) {
    const o = await this.options();
    const s = await this.labelled(o, label);
    return s.evaluate(e => e.options[e.selectedIndex]?.text ?? '');
  }

  // Every option a select box lists, in order (a LevelSelector: "- None -"
  // when allowNone, then the variable's levels)
  async selectOptions(label) {
    const o = await this.options();
    const s = await this.labelled(o, label);
    return s.evaluate(e => [...e.options].map(x => x.text));
  }

  // Whether a collapsible section of the options panel is open
  async isExpanded(section) {
    const o = await this.options();
    const b = o.locator('button.silky-options-collapse-button').filter({ hasText: exact(section) }).first();
    return (await b.getAttribute('aria-expanded')) === 'true';
  }

  // The status bar reads "Ready" (waited for, as in ready())
  async statusReady(timeout = 30000) {
    const w = await this.mainWindow();
    await w_until(async () => /^\s*Ready\b/.test(await w.locator('.jmv-status-bar').first().innerText().catch(() => '')), timeout);
    return true;
  }

  // Open a collapsed section of the options panel
  async expand(section) {
    const o = await this.options();
    const b = o.locator('button.silky-options-collapse-button').filter({ hasText: exact(section) }).first();
    await b.scrollIntoViewIfNeeded();
    if ((await b.getAttribute('aria-expanded')) !== 'true') await b.click();
    // Ready signal: the section reports itself expanded
    await o.locator('button.silky-options-collapse-button[aria-expanded="true"]').filter({ hasText: exact(section) }).first().waitFor({ timeout: 10000 });
  }

  // ---- results ------------------------------------------------------------

  // A results table: its header rows, body rows and notes (texts), found by
  // its results name, which jamovi stores base64-encoded
  async table(name, analysis) {
    const sel = `jmv-results-table[data-name="${Buffer.from(name).toString('base64')}"]`;
    const f = await this.resultsFrame(analysis, sel);
    if (!f || !(await f.locator(sel).count())) return null;
    return f.locator(sel).first().evaluate(t => {
      // A cell's own text: without its footnote markers (the superscript
      // letters in .jmv-results-table-sup), with non-breaking spaces as
      // spaces. jamovi draws an empty cell as a lone &nbsp;, so it reads as
      // "", while a missing value reads as "."
      const text = c => {
        const k = c.cloneNode(true);
        for (const s of k.querySelectorAll('.jmv-results-table-sup')) s.remove();
        return k.textContent.replace(/ /g, ' ').replace(/\s+/g, ' ').trim();
      };
      const cells = tr => [...tr.querySelectorAll('th, td')].filter(c => !c.classList.contains('table-note')).map(text);
      return {
        visible: t.checkVisibility(),
        // The table's title, as jamovi draws it above the columns
        title: (t.querySelector('.jmv-results-table-title-text')?.textContent ?? '').replace(/�/g, ' ').replace(/\s+/g, ' ').trim(),
        head: [...t.querySelectorAll('thead tr')].map(cells),
        body: [...t.querySelectorAll('tbody tr')].map(cells).filter(r => r.length),
        notes: [...t.querySelectorAll('td.table-note')].map(c => c.innerText.replace(/ /g, ' ').trim().replace(/^Note\.\s*/, '')),
      };
    });
  }

  // A results image (1.2.0's plots; V7's image check), found by its results
  // name, which jamovi stores base64-encoded as for tables. jamovi draws it as
  // the background of .jmv-results-image-image, a URL on its own server that
  // changes at every redraw (V4's probe). Returns whether the element is
  // there and shown, its status classes, the URL, and, once loaded, the
  // PNG's SHA-256, size and number of pixels not fully transparent. The
  // bytes are fetched from Node (the results frame may be another origin)
  async image(name, analysis) {
    const sel = `jmv-results-image[data-name="${Buffer.from(name).toString('base64')}"]`;
    const f = await this.resultsFrame(analysis, sel);
    if (!f || !(await f.locator(sel).count())) return { found: false, visible: false, url: null };
    const out = await f.locator(sel).first().evaluate(e => {
      const i = e.querySelector('.jmv-results-image-image');
      const bg = i ? getComputedStyle(i).backgroundImage : 'none';
      const m = /^url\("?(.*?)"?\)$/.exec(bg);
      const busy = /jmv-results-status-(inited|running)/.test(String(e.className));
      const error = /error/.test(String(e.className)) || !!e.querySelector('.jmv-results-error, [class*="error-message"]');
      return { found: true, visible: e.checkVisibility(), busy, error, cls: String(e.className).slice(0, 120), url: m ? m[1] : null,
               box: i ? [i.clientWidth, i.clientHeight] : [0, 0], dpr: window.devicePixelRatio };
    });
    if (!out.url || !/^https?:/.test(out.url)) return out;
    try {
      const r = await fetch(out.url, { cache: 'no-store' });
      out.status = r.status;
      if (r.ok) Object.assign(out, pngInfo(Buffer.from(await r.arrayBuffer())));
    } catch (e) { out.fetchError = String(e.message ?? e); }
    return out;
  }

  async notices(analysis) {
    const f = await this.resultsFrame(analysis, 'jmv-results-group#results');
    if (!f) return [];
    return f.evaluate(() => [...document.querySelectorAll('jmv-results-notice')].filter(n => n.checkVisibility()).map(n => ({
      // jamovi's results view sets the icon class from the Notice's type:
      // error, warning-1 (STRONG_WARNING), warning-2 (WARNING), info
      type: ({ 'error': 'error', 'warning-1': 'strong-warning', 'warning-2': 'warning', 'info': 'info' })[
        [...(n.querySelector('.icon')?.classList ?? [])].find(c => c !== 'icon')] ?? 'unknown',
      text: n.querySelector('.content')?.innerText.trim() ?? n.innerText.trim(),
    })));
  }

  // The References section at the end of the results panel (main window,
  // not an analysis frame): its lines of text and its links. follow: each
  // link to `follow` is clicked with shell.openExternal replaced by a
  // recorder (no browser opens), and the URLs it would have opened are
  // returned. D1's probe (MANUAL_SPEC.md Section 13.8) read it the same way;
  // D5b drafted this method, and D6 added it (the owner's decision 6 on D5b).
  // The entries (D6b): jamovi's jmv-references element (2.7.41 and 28.14)
  // builds its list in an open shadow root, one jmv-reference element per
  // entry, each with a shadow root of its own whose span.ref holds the
  // entry's text and its links. innerText of the host reads none of it, so
  // each entry's line is read from its span.ref, and the links from the same
  // span.ref elements, through Playwright's CSS locators, which pierce open
  // shadow roots
  async references(follow = null) {
    const w = await this.mainWindow();
    const r = w.locator('jmv-references').first();
    if (!(await r.count())) return { found: false, lines: [], links: [], opened: [] };
    await r.scrollIntoViewIfNeeded().catch(() => {});
    const entries = w.locator('jmv-references jmv-reference span.ref');
    const lines = await entries.evaluateAll(es => es.map(e => e.textContent.replace(/\s+/g, ' ').trim()).filter(Boolean));
    const links = await w.locator('jmv-references jmv-reference span.ref a').evaluateAll(as => as.map(a => ({ href: a.getAttribute('href'), target: a.getAttribute('target'), text: a.textContent.trim() })));
    let opened = [];
    if (follow) {
      await this.app.evaluate(({ shell }) => {
        globalThis.__uitestOpened = [];
        if (!globalThis.__uitestOpenExternal) globalThis.__uitestOpenExternal = shell.openExternal;
        shell.openExternal = async u => { globalThis.__uitestOpened.push(String(u)); return true; };
      });
      const a = w.locator(`jmv-references jmv-reference span.ref a[href="${follow}"]`).first();
      if (await a.count()) { await a.click({ timeout: 5000 }); await sleep(1500); }
      opened = await this.app.evaluate(({ shell }) => {
        shell.openExternal = globalThis.__uitestOpenExternal;
        return globalThis.__uitestOpened;
      });
    }
    return { found: true, lines, links, opened };
  }

  async errors(analysis) {
    const f = await this.resultsFrame(analysis, 'jmv-results-group#results');
    if (!f) return [];
    return f.evaluate(() => [...document.querySelectorAll('.jmv-results-error-message')].filter(e => e.checkVisibility()).map(e => e.innerText.trim()).filter(Boolean));
  }

  async syntax(analysis) {
    const f = await this.resultsFrame(analysis, '.jmv-results-syntax-text');
    if (!f) return null;
    return f.locator('.jmv-results-syntax-text').first().innerText();
  }

  // Watch tables while actions run: flags any moment at which a table has
  // gone (or all its numeric cells are blank or ".") after having values
  async watchTables(names, analysis) {
    const f = await this.resultsFrame(analysis, 'jmv-results-group#results');
    if (!f) return async () => ({});
    const b64 = names.map(n => Buffer.from(n).toString('base64'));
    await f.evaluate(([names, b64]) => {
      const state = {};
      names.forEach(n => state[n] = { blanked: false });
      const look = () => names.forEach((n, i) => {
        const t = document.querySelector(`jmv-results-table[data-name="${b64[i]}"]`);
        const nums = t ? [...t.querySelectorAll('td.jmv-results-table-cell-number, td.jmv-results-table-cell-integer')].map(c => c.innerText.trim()) : [];
        const filled = nums.some(x => /\d/.test(x));
        if (!t || !t.checkVisibility() || !filled) state[n].blanked = true;
      });
      window.__uitestWatch = { state, observer: new MutationObserver(look) };
      window.__uitestWatch.observer.observe(document.body, { subtree: true, childList: true, characterData: true, attributes: true });
    }, [names, b64]);
    return async () => {
      try {
        return await f.evaluate(() => { window.__uitestWatch.observer.disconnect(); return window.__uitestWatch.state; });
      } catch (e) { return { error: e.message }; }
    };
  }

  // ---- 1.4.0: the Action's window and a resized image ------------------------
  // (IMPROVEMENTS_SPEC.md, Sections 8.4 and 8.5)

  // The open windows of data (the pages jamovi serves), oldest first
  dataWindows() { return this.app.windows().filter(p => !p.isClosed() && p.url().startsWith('http')); }

  // Click an Action button of the options panel by its label ("Label#2" for
  // the second so labelled). The click only: run.mjs paces it, since it sends
  // the option change on which jamovi performs the action
  async clickAction(label) {
    const { text, n } = nthLabel(label);
    const o = await this.options();
    const b = o.getByText(text, { exact: true }).nth(n - 1);
    if (!(await b.count())) throw new StepError(`no Action button "${label}"`);
    await b.scrollIntoViewIfNeeded();
    await settledBox(b);
    await b.click();
  }

  // A window opened since `before` (the windows open before the click) whose
  // title contains `title`, once its data are drawn: the status bar at
  // "Ready" with a row count, and a still grid. mainWindow() then returns it,
  // so the checks that follow read it. No such window fails the step.
  async waitDataWindow(before, title, timeout = 60000) {
    let nw;
    try { await w_until(() => (nw = this.dataWindows().find(p => !before.includes(p))) !== undefined, timeout); }
    catch { throw new StepError(`open_data: no new window within ${timeout / 1000} s`); }
    try { await w_until(async () => (await nw.title().catch(() => '')).includes(title), timeout); }
    catch { throw new StepError(`open_data: the new window's title never contained "${title}" (it reads "${await nw.title().catch(() => '')}")`); }
    try {
      await w_until(async () => { const s = await nw.locator('.jmv-status-bar').first().innerText().catch(() => ''); return /^\s*Ready\b/.test(s) && /Row count \d+/.test(s); }, timeout);
      await settledBox(nw.locator('.jmv-table-container').first(), timeout);
    } catch { throw new StepError("open_data: the new window's data were not drawn"); }
    this.win = nw;
    return nw;
  }

  // Close the newest window (the Action's data set) through jamovi's own
  // path, its save prompt answered Don't Save (installDialogs()); ready
  // signal: that page is closed, and the window before it is the newest again
  async closeDataWindow(timeout = 30000) {
    const all = this.dataWindows();
    if (all.length < 2) throw new StepError('close_data: no second window to close');
    const nw = all.at(-1);
    await this.app.evaluate(({ BrowserWindow }) => {
      const b = BrowserWindow.getAllWindows().filter(b => !b.isDestroyed() && b.webContents.getURL().startsWith('http')).sort((x, y) => x.id - y.id).at(-1);
      if (b) b.close();
    });
    try { await w_until(() => nw.isClosed(), timeout); }
    catch { throw new StepError(`close_data: the window did not close within ${timeout / 1000} s`); }
    await this.mainWindow();
  }

  // Resize a results image by the keyboard, as a user does: its element
  // focused, then Ctrl+Arrow keys, each 10 px (Right and Down enlarge, Left
  // and Up shrink), as U0's probe did (jamovi_dev\u0_work\u0_probe.mjs).
  // The owner, U5 of 1.4.0 (2026-12-04), after the 28.14 run of mnreg item
  // U3, where no request followed the keys though the focus check had passed:
  // the focus is read again 300 ms after the click and set once more if
  // something took it (no key has been sent yet); and a key sequence that no
  // analysis request at all follows within 5 s is sent once more, never a third
  // time. Returns { refocused, retried, noRequest }: where the focus was when
  // each happened (null when it did not), for run.mjs's log and failure detail
  async resizeImage(name, analysis, right, down) {
    const sel = `jmv-results-image[data-name="${Buffer.from(name).toString('base64')}"]`;
    const f = await this.resultsFrame(analysis, sel);
    if (!f || !(await f.locator(sel).count())) throw new StepError(`resize_image: no image "${name}" in the results`);
    const el = f.locator(sel).first();
    await el.scrollIntoViewIfNeeded();
    // A click on the image first, with the mouse at a point computed in the
    // main window, as editAnalysis() clicks (a locator click inside the
    // results frame waits for the element to be stable, and it never was in
    // U2's second probe run). A focus() alone, from a script in the results
    // frame, did not reach the image in U2's first probe run: no request
    // followed the keys. The click selects the analysis, as a user's does
    const w = await this.mainWindow();
    const r = await el.evaluate(e => { e.scrollIntoView({ block: 'center' }); const b = e.getBoundingClientRect(); return { x: b.left + b.width / 2, y: b.top + b.height / 2 }; });
    await w.evaluate(() => { document.scrollingElement.scrollTop = 0; document.scrollingElement.scrollLeft = 0; });
    const fb = await (await f.frameElement()).boundingBox();
    await w.mouse.click(fb.x + r.x, fb.y + r.y);
    const focusImage = () => el.evaluate(e => { if (e.tabIndex < 0) e.tabIndex = 0; e.focus(); return document.hasFocus() && document.activeElement === e; });
    const onImage = () => el.evaluate(e => document.hasFocus() && document.activeElement === e);
    // Where the focus is: the results frame's and the main window's active
    // element, by tag, id and first class
    const where = async () => {
      const inFrame = await el.evaluate(e => {
        const a = document.activeElement;
        const d = !a ? 'none' : a === e ? 'the image' : a.tagName.toLowerCase() + (a.id ? '#' + a.id : '') + (typeof a.className === 'string' && a.className.trim() ? '.' + a.className.trim().split(/\s+/)[0] : '');
        return `results frame ${document.hasFocus() ? 'focused' : 'not focused'}, active ${d}`;
      }).catch(err => `results frame unreadable (${String(err.message).split('\n')[0]})`);
      const inMain = await w.evaluate(() => {
        const a = document.activeElement;
        const d = !a ? 'none' : a.tagName.toLowerCase() + (a.id ? '#' + a.id : '') + (typeof a.className === 'string' && a.className.trim() ? '.' + a.className.trim().split(/\s+/)[0] : '');
        return `main window ${document.hasFocus() ? 'focused' : 'not focused'}, active ${d}`;
      }).catch(err => `main window unreadable (${String(err.message).split('\n')[0]})`);
      return `${inFrame}; ${inMain}`;
    };
    const info = { refocused: null, retried: null, noRequest: null };
    if (!(await focusImage())) throw new StepError(`resize_image: ${name} did not take the focus`);
    await sleep(300);
    if (!(await onImage())) {
      info.refocused = await where();
      if (!(await focusImage())) throw new StepError(`resize_image: ${name} lost the focus after the click and did not take it again (${info.refocused})`);
    }
    // jamovi's image (its results view, in 2.7.41 and 28.14) sets manualResize
    // on a Ctrl+Arrow keydown and clears it on any keyup with Ctrl held; its
    // ResizeObserver marks the image for a request only while manualResize is
    // set, and observers run in a frame's rendering step. So each arrow is held
    // down across two animation frames of the results frame before its keyup
    // (U5 of 1.4.0: press() sent the keyup before a frame was drawn, and no
    // request followed in 28.14's mnreg and ordreg item U3). The frames' wait
    // gives up after 1 s, so a frame that draws nothing cannot hold the step
    const frames = () => el.evaluate(() => new Promise(r => { requestAnimationFrame(() => requestAnimationFrame(() => r(true))); setTimeout(() => r(false), 1000); }));
    const arrow = async key => { await w.keyboard.down(key); await frames(); await w.keyboard.up(key); };
    const keys = async () => {
      await w.keyboard.down('Control');
      try {
        for (let i = 0; i < Math.abs(right); i++) await arrow(right > 0 ? 'ArrowRight' : 'ArrowLeft');
        for (let i = 0; i < Math.abs(down); i++) await arrow(down > 0 ? 'ArrowDown' : 'ArrowUp');
      } finally { await w.keyboard.up('Control'); }
    };
    const seq = () => w.evaluate(() => { const R = window.__uitestRev; return R && R.full ? R.seq : -1; }).catch(() => -1);
    const requested = async (mark, ms) => {
      const t0 = Date.now();
      while (Date.now() - t0 < ms) {
        if (await w.evaluate(n => window.__uitestRev.reqs.some(q => q.seq > n), mark)) return true;
        await sleep(20);
      }
      return false;
    };
    let mark = await seq();
    await keys();
    // An untracked page (no socket tap) cannot tell; paced() counts it
    if (mark < 0 || await requested(mark, 5000)) return info;
    info.retried = await where();
    await focusImage();
    mark = await seq();
    await keys();
    if (!(await requested(mark, 5000))) info.noRequest = await where();
    return info;
  }

  // The scales jamovi sent for a resized image, results/<name>/widthScale and
  // heightScale, from the analysis requests behind messages.csv (each
  // analysis's latest request, lib/messages.mjs); 1 and 1 when none carries them
  async imageScales(name) {
    const w = await this.mainWindow();
    return w.evaluate(name => {
      const out = { width: 1, height: 1, found: false };
      for (const o of Object.values(window.__uitestRev?.last ?? {})) {
        const ws = o?.[`results/${name}/widthScale`], hs = o?.[`results/${name}/heightScale`];
        if (ws !== undefined || hs !== undefined) Object.assign(out, { width: ws ?? 1, height: hs ?? 1, found: true });
      }
      return out;
    }, name);
  }

  // ---- preferences --------------------------------------------------------

  async syntaxMode(on) {
    const w = await this.mainWindow();
    // Ready signals: the menu's checkbox appears, then goes when it closes
    await w.locator('jmv-appmenu').first().click();
    await w.locator('#syntaxMode').waitFor({ state: 'visible', timeout: 10000 });
    await w.locator('#syntaxMode').setChecked(on);
    await w.keyboard.press('Escape');
    await w.locator('#syntaxMode').waitFor({ state: 'hidden', timeout: 10000 });
  }

  // ---- data ---------------------------------------------------------------

  cell(w, id, row) { return w.locator(`.jmv-column[data-id="${id}"] .jmv-column-cell[data-row="${row}"]`); }

  // Every column, from the Variables view (the grid renders only the columns
  // in view)
  async columns() {
    const w = await this.mainWindow();
    await w.locator('#tab-variables').click();
    await settledBox(w.locator('.jmv-variables-body').first());
    const cols = await w.evaluate(() => [...document.querySelectorAll('.jmv-variables-body .cell[data-index]')]
      .filter(c => c.querySelector('.name')).map(c => ({ name: c.querySelector('.name').textContent.trim(), ...c.dataset })));
    await w.locator('#tab-data').click();
    await settledBox(w.locator('.jmv-table-container').first());
    return cols;
  }

  // Select a cell of a column by keyboard (a cell of the first column, then
  // right), which also scrolls the column into view
  async selectCell(name, row = 0) {
    const cols = await this.columns();
    const c = cols.find(c => c.name === name);
    if (!c) throw new Error(`no column "${name}"`);
    const w = await this.mainWindow();
    // Leave any cell edit first: in 28.14 a click on the selected cell starts
    // an edit, and the edit box then takes the arrow keys
    await w.keyboard.press('Escape');
    const header = w.locator(`.jmv-table-header .jmv-column-header[data-id="${c.id}"]`);
    const target = this.cell(w, c.id, row);
    // The grid renders only the cells in view: for a column out of view,
    // scroll to the top left and bring the column in with the arrow keys
    if (!(await header.count()) || !(await target.count())) {
      await w.evaluate(() => { for (const e of document.querySelectorAll('.jmv-table-container, .jmv-table-body')) { e.scrollLeft = 0; e.scrollTop = 0; } });
      const first = this.cell(w, cols.find(c => c.index === '0').id, 0);
      await first.waitFor({ state: 'attached', timeout: 15000 });
      await first.click({ force: true });
      await w.keyboard.press('Escape');
      for (let i = 0; i < Number(c.index); i++) await w.keyboard.press('ArrowRight');
    }
    await header.waitFor({ state: 'attached', timeout: 10000 });
    await settledBox(header);
    await target.waitFor({ state: 'attached', timeout: 10000 });
    // Then the column's own cell is clicked, so a lost or extra key press
    // cannot leave the selection elsewhere; the selected column's header is
    // highlighted (one retry, after leaving any edit)
    const highlighted = async () => (await header.getAttribute('class') ?? '').includes('highlighted');
    for (let attempt = 0; attempt < 2; attempt++) {
      await target.click({ force: true });
      try { await w_until(highlighted, 3000); break; } catch { await w.keyboard.press('Escape'); }
    }
    if (!(await highlighted())) throw new Error(`could not select the column "${name}"`);
    return c;
  }

  // 1.4.0's column check (IMPROVEMENTS_SPEC.md, Section 8.3): the texts of a
  // column's cells at the given rows (1-based, as in jamovi), the column
  // found by its name. The column is brought into view by selectCell() on its
  // first cell, and a row the grid has not rendered by scrolling the grid
  // (scrollToRow()); nothing is typed. { found: false, columns } when no
  // column has the name.
  async columnCells(name, rows) {
    const cols = await this.columns();
    const c = cols.find(c => c.name === name);
    if (!c) return { found: false, columns: cols.map(c => c.name) };
    await this.selectCell(name, 0);
    const w = await this.mainWindow();
    const cells = {};
    for (const r of rows) {
      const cell = this.cell(w, c.id, r - 1);
      if (!(await cell.count())) await this.scrollToRow(w, c.id, r - 1);
      cells[r] = (await cell.innerText()).trim();
    }
    return { found: true, id: c.id, measuretype: c.measuretype, cells };
  }

  // Bring a row (0-based) of a column into the rendered grid: the grid's
  // scrolling element moved to the row's height times its index, the row
  // then mid-view. Ready signal: the cell is in the page
  async scrollToRow(w, id, row) {
    await w.evaluate(([id, row]) => {
      const cell = document.querySelector(`.jmv-column[data-id="${id}"] .jmv-column-cell`);
      const h = cell ? cell.getBoundingClientRect().height : 0;
      const box = [...document.querySelectorAll('.jmv-table-container, .jmv-table-body')].find(e => e.scrollHeight > e.clientHeight + 1);
      if (box && h > 0) box.scrollTop = Math.max(0, row * h - box.clientHeight / 2);
    }, [id, row]);
    try { await w_until(async () => (await this.cell(w, id, row).count()) > 0, 10000); }
    catch { throw new StepError(`row ${row + 1} of the column was not drawn after scrolling the grid`); }
  }

  // Rows are 1-based and inclusive, as in the spec
  // A data edit ends with a new mark: the analysis's rerun may start only once
  // the data have changed, so settle() gets a fresh window from that moment
  async clearCells(column, [from, to]) {
    const c = await this.selectCell(column, from - 1);
    const w = await this.mainWindow();
    for (let r = from; r < to; r++) await w.keyboard.press('Shift+ArrowDown');
    await w.keyboard.press('Delete');
    // Ready signal: the cleared cells read ""
    const n = await this.rowCount();
    await w_until(async () => (await this.columnTexts(c.id, n)).filter(([r]) => r >= from - 1 && r <= to - 1).every(([, t]) => shows(t, '')), 30000);
    await this.markAll();
  }

  async setCells(column, [from, to], value) {
    const w = await this.mainWindow();
    for (let r = from; r <= to; r++) {
      const c = await this.selectCell(column, r - 1);
      await w.keyboard.type(String(value));
      await w.keyboard.press('Enter');
      // Ready signal: the cell shows the value
      await w_until(async () => shows(await this.cell(w, c.id, r - 1).innerText().catch(() => null), value), 30000);
    }
    await this.markAll();
  }

  // Paste one value into every row of a column, from row 1
  async fillColumn(column, value) {
    const n = await this.rowCount();
    if (!n) throw new Error('the data have no rows');
    const text = Array(n).fill(String(value)).join('\n');
    await this.app.evaluate(({ clipboard }, t) => clipboard.writeText(t), text);
    await this.checkClipboard(text, `filling ${column}`);
    const c = await this.selectCell(column, 0);
    await (await this.mainWindow()).keyboard.press('Control+V');
    // Ready signal: every rendered cell of the column shows the value (the
    // paste is one change to the data, so all rows change together)
    await w_until(async () => { const t = await this.columnTexts(c.id, n); return t.length > 0 && t.every(([, s]) => shows(s, value)); }, 60000);
    await this.markAll();
  }

  editor(w) { return w.locator('.jmv-variable-editor'); }

  async closeEditor() {
    const w = await this.mainWindow();
    const b = this.editor(w).locator('button.jmv-variable-editor-ok').filter({ visible: true });
    // Ready signal: the editor's OK button is gone
    if (await b.count()) {
      await b.first().click();
      await b.first().waitFor({ state: 'hidden', timeout: 10000 });
      await settledBox(w.locator('.jmv-table-container').first());
    }
  }

  // Open the variable editor on a column (Data > Setup)
  async setup(column) {
    await this.selectCell(column, 0);
    const w = await this.mainWindow();
    // Ready signal: the editor shows this column's name. Setup toggles the
    // editor, so a click made while it was still open closes it: click
    // again if it is not showing the column
    const title = this.editor(w).locator('input.jmv-variable-editor-widget-title').filter({ visible: true }).first();
    let shown = null;
    for (let attempt = 0; attempt < 2 && shown !== column; attempt++) {
      await w.locator('button[data-name="editvar"]').filter({ visible: true }).first().click();
      try { await w_until(async () => (shown = await title.inputValue().catch(() => null)) === column, 4000); } catch { /* try again */ }
    }
    if (shown !== column) throw new Error(`the variable editor shows "${shown}", not "${column}"`);
    await settledBox(this.editor(w).first());
    return this.editor(w);
  }

  async compute(name, formula) {
    const cols = await this.columns();
    const before = await this.selectCell(cols.at(-1).name, 0);
    const w = await this.mainWindow();
    await w.locator('button[data-name="compute"]').filter({ visible: true }).first().click();
    const ed = this.editor(w);
    await settledBox(ed.locator('div.formula[contenteditable=true]').filter({ visible: true }).first());
    const title = ed.locator('input.jmv-variable-editor-widget-title').filter({ visible: true }).first();
    await title.fill(name);
    await title.press('Enter');
    await ed.locator('div.formula[contenteditable=true]').filter({ visible: true }).first().click();
    await w.keyboard.type(formula);
    await w.keyboard.press('Enter');
    // Ready signal: the new column, which is the selected one (not the column
    // selected before), shows its first computed value. Only then does the
    // editor accept OK (28.14 ignored an earlier click)
    await w_until(async () => (await w.evaluate(prev => {
      const h = [...document.querySelectorAll('.jmv-column-header[data-id]')].find(h => h.className.includes('highlighted'));
      if (!h || h.dataset.id === prev) return '';
      return document.querySelector(`.jmv-column[data-id="${h.dataset.id}"] .jmv-column-cell[data-row="0"]`)?.innerText.trim() ?? '';
    }, before.id)) !== '', 30000);
    await this.closeEditor();
    await this.markAll();
  }

  // ---- R3 part 2: rows added, a column deleted, a row filter --------------
  // (RELEASE_1_0_PLAN.md, "R3 part 2")

  // The status bar's counts: Row count, Filtered, Added, Deleted, Filters
  async statusCounts() {
    const t = await (await this.mainWindow()).locator('.jmv-status-bar, body').first().innerText();
    const n = k => Number(t.match(new RegExp(k + ' ([0-9]+)'))?.[1] ?? NaN);
    return { rows: n('Row count'), filtered: n('Filtered'), added: n('Added'), deleted: n('Deleted'), filters: n('Filters') };
  }

  // Rows appended below the last one, by typing past the end, as a user
  // does: for each row, for each column, the column's first cell, Ctrl+Down
  // to the last row, Down into the row past the end (or, for the row's later
  // columns, already in it), the value and Enter. jamovi adds a row when a
  // value is entered past the end. rows: one object per row, {column: value},
  // every row with the same columns. Ready signal: each typed cell shows its
  // value, and the row count has grown by the number of rows
  async addRows(rows) {
    if (!rows.length) return;
    const w = await this.mainWindow();
    const n0 = await this.rowCount();
    for (let i = 0; i < rows.length; i++) {
      const cols = Object.keys(rows[i]);
      for (let k = 0; k < cols.length; k++) {
        const c = await this.selectCell(cols[k], 0);
        await w.keyboard.press('Control+ArrowDown');
        // The first column of a row goes past the end; the later ones are
        // already in the row the first one added (the last row)
        if (k === 0) await w.keyboard.press('ArrowDown');
        await w.keyboard.type(String(rows[i][cols[k]]));
        await w.keyboard.press('Enter');
        await w_until(async () => shows(await this.cell(w, c.id, n0 + i).innerText().catch(() => null), rows[i][cols[k]]), 30000)
          .catch(() => { throw new Error(`added row ${n0 + i + 1}: ${cols[k]} does not show ${rows[i][cols[k]]}`); });
      }
      await w_until(async () => (await this.rowCount()) === n0 + i + 1, 30000)
        .catch(async () => { throw new Error(`the row count is ${await this.rowCount()}, not ${n0 + i + 1}`); });
    }
    await w.keyboard.press('Escape');
    await this.markAll();
  }

  // Data > Delete (the variable's column), confirmed in jamovi's dialog
  // ("Delete column '<name>'?"): its OK is button.ok in 2.7.41 and an
  // unclassed button in dialog.msgdialog in 28.14. Ready signal: the
  // column is gone
  async deleteColumn(column) {
    await this.selectCell(column, 0);
    const w = await this.mainWindow();
    await w.locator('button[data-name="delvar"]').filter({ visible: true }).first().click();
    const ok = w.locator('dialog.msgdialog[open] button, button.ok').filter({ hasText: /^\s*OK\s*$/, visible: true }).first();
    await ok.waitFor({ state: 'visible', timeout: 10000 });
    await ok.click();
    await w_until(async () => !(await this.columns()).some(c => c.name === column), 30000)
      .catch(() => { throw new Error(`the column "${column}" was not deleted`); });
    await this.markAll();
  }

  // The first of a locator's matches that is on screen: its centre lies in
  // the window and hit-tests to it. jamovi keeps closed editors in the page,
  // off screen, where Playwright still counts them visible
  async onScreen(loc) {
    const n = await loc.count();
    for (let i = 0; i < n; i++) {
      const hit = await loc.nth(i).evaluate(e => {
        const r = e.getBoundingClientRect(), x = r.x + r.width / 2, y = r.y + r.height / 2;
        if (!r.width || !r.height || x < 0 || y < 0 || x > innerWidth || y > innerHeight) return false;
        const h = document.elementFromPoint(x, y);
        return !!h && (h === e || e.contains(h));
      }).catch(() => false);
      if (hit) return loc.nth(i);
    }
    return null;
  }

  // The row filters' editor (Data > Filters), shown in the variable
  // editor's panel. Opened with the Filters button, closed with the panel's
  // OK arrow (the Filters button does not close it). Ready signal: the
  // filter's formula box is on screen and settled, or no longer on screen
  async filterEditor(open) {
    const w = await this.mainWindow();
    await w.locator('#tab-data').click();
    const formula = w.locator('jmv-filters-editor .formula');
    if (!open) {
      await this.closeEditor();
      await w_until(async () => !(await this.onScreen(formula)), 10000)
        .catch(() => { throw new Error('the filters editor did not close'); });
      return null;
    }
    if (!(await this.onScreen(formula))) await w.locator('button[data-name="editfilters"]').filter({ visible: true }).first().click();
    let f = null;
    await w_until(async () => !!(f = await this.onScreen(formula)), 10000)
      .catch(() => { throw new Error('the filters editor did not open'); });
    await settledBox(f);
    return f.locator('xpath=ancestor::jmv-filters-editor[1]');
  }

  // The grid scrolled to its top left, with the first column's first cell
  // selected. jamovi's data grid (2.7.41 and 28.14) throws (setCells, then reshape) when
  // a filter's column is inserted while the grid is scrolled sideways, and
  // then stops applying the filter's switch (R3 part 2, probes p10 and p11)
  async gridHome() {
    const w = await this.mainWindow();
    await w.locator('#tab-data').click();
    await w.evaluate(() => { for (const e of document.querySelectorAll('.jmv-table-container, .jmv-table-body')) { e.scrollLeft = 0; e.scrollTop = 0; } });
    const first = (await this.columns()).find(c => c.index === '0');
    await this.selectCell(first.name, 0);
  }

  // A row filter: the formula typed into the first filter, which jamovi
  // creates when the editor first opens. Ready signal: the status bar's
  // Filtered count has changed (the item's formula must exclude rows)
  async filter(formula) {
    const before = await this.statusCounts();
    await this.gridHome();
    const ed = await this.filterEditor(true);
    const w = await this.mainWindow();
    await (await this.onScreen(ed.locator('.formula'))).click();
    await w.keyboard.type(formula);
    await w.keyboard.press('Enter');
    await w_until(async () => (await this.statusCounts()).filtered !== before.filtered, 30000)
      .catch(() => { throw new Error(`the filter ${formula} excluded no rows`); });
    await this.filterEditor(false);
    await this.markAll();
  }

  // The first filter switched on or off with its "active" switch. Ready
  // signal: the status bar's Filtered count is 0 when off, above 0 when on
  async filterActive(on) {
    const ed = await this.filterEditor(true);
    const sw = await this.onScreen(ed.locator('div.switch'));
    if (!sw) throw new Error('the filter\'s active switch is not on screen');
    await sw.click();
    await w_until(async () => { const s = await this.statusCounts(); return on ? s.filtered > 0 : s.filtered === 0; }, 30000)
      .catch(async () => { throw new Error(`the filter did not switch ${on ? 'on' : 'off'} (Filtered ${(await this.statusCounts()).filtered})`); });
    await this.filterEditor(false);
    await this.markAll();
  }

  async rename(column, to) {
    const ed = await this.setup(column);
    const title = ed.locator('input.jmv-variable-editor-widget-title').filter({ visible: true }).first();
    await title.fill(to);
    await title.press('Enter');
    await this.closeEditor();
  }

  async relabel(column, map) {
    const ed = await this.setup(column);
    for (const [from, to] of Object.entries(map)) {
      const inputs = ed.locator('input.jmv-variable-editor-level-label').filter({ visible: true });
      const n = await inputs.count();
      let done = false;
      for (let i = 0; i < n && !done; i++) {
        if ((await inputs.nth(i).inputValue()) === from) {
          await inputs.nth(i).fill(to);
          await inputs.nth(i).press('Enter');
          done = true;
        }
      }
      if (!done) throw new Error(`no level "${from}" in ${column}`);
      // Ready signal: the level list shows the new label and has stopped
      // changing (the editor redraws the list once the change is applied)
      let last = null;
      await w_until(async () => {
        const now = JSON.stringify(await ed.locator('input.jmv-variable-editor-level-label').filter({ visible: true }).evaluateAll(es => es.map(e => e.value)));
        const done = now === last && JSON.parse(now).includes(to);
        last = now;
        return done;
      }, 10000);
    }
    await this.closeEditor();
  }

  // Put a variable's levels in the given order in Setup: for each place in
  // turn, select the level that belongs there (its row, clicked with force:
  // the row is never reported stable) and move it up with the editor's
  // move-up button, enabled once a level is selected. Ready signal: the
  // level labels read in the new order
  async reorderLevels(column, order) {
    const ed = await this.setup(column);
    const labels = () => ed.locator('input.jmv-variable-editor-level-label').filter({ visible: true }).evaluateAll(es => es.map(e => e.value));
    for (let i = 0; i < order.length; i++) {
      let now = await labels();
      let k = now.indexOf(order[i]);
      if (k < 0) throw new Error(`no level "${order[i]}" in ${column}`);
      if (k === i) continue;
      await ed.locator('jmv-level.jmv-variable-editor-level').filter({ visible: true }).nth(k).click({ force: true });
      const up = ed.locator('button.jmv-variable-editor-widget-move-up:not(.disabled)').filter({ visible: true }).first();
      for (; k > i; k--) {
        await up.click();
        await w_until(async () => (await labels()).indexOf(order[i]) === k - 1, 5000);
      }
    }
    const got = await labels();
    if (JSON.stringify(got) !== JSON.stringify(order)) throw new Error(`levels of ${column} are ${got.join(', ')}`);
    // While a level is selected an overlay (div.tarp) covers the editor's
    // OK button; Escape ends the selection
    const w = await this.mainWindow();
    await w.keyboard.press('Escape');
    // Ready signal: the overlay is gone
    await w_until(async () => !(await w.locator('div.tarp').filter({ visible: true }).count()), 10000);
    await this.closeEditor();
  }

  // Values set as missing in a column's setup (Setup > Missing values > Add
  // Missing Value), one "== value" condition each, as a user sets a code
  // such as 99 ("refused") as missing. Ready signal: each condition shows
  // its value, and the panel has closed
  async missingValues(column, values) {
    const ed = await this.setup(column);
    const w = await this.mainWindow();
    await ed.locator('.missing-values button.list').filter({ visible: true }).first().click();
    const list = w.locator('jmv-missing-value-list').filter({ visible: true }).first();
    await list.waitFor({ state: 'visible', timeout: 10000 });
    for (const v of values) {
      const n = await list.locator('jmv-missing-value-item').count();
      await list.locator('.add-missing-value').first().click();
      const f = list.locator('jmv-missing-value-item .formula').nth(n);
      await f.waitFor({ state: 'visible', timeout: 10000 });
      await f.click();
      await w.keyboard.type(String(v));
      await w.keyboard.press('Enter');
      await w_until(async () => (await list.locator('jmv-missing-value-item').nth(n).innerText()).includes(String(v)), 5000);
    }
    // The list stays in a focus mode after a condition is entered (class
    // super-focus), and in 28.14 the panel's OK button cannot be clicked
    // until it ends; Escape ends it and keeps the conditions (probed in I5)
    if (/super-focus/.test((await list.getAttribute('class')) ?? '')) {
      await w.keyboard.press('Escape');
      await w_until(async () => !/super-focus/.test((await list.getAttribute('class')) ?? ''), 5000);
    }
    await w.locator('button.jmv-editor-panel-ok').filter({ visible: true }).first().click();
    await list.waitFor({ state: 'hidden', timeout: 10000 });
    await this.closeEditor();
    await this.markAll();
  }

  async levels(column) {
    const ed = await this.setup(column);
    const v = await ed.locator('input.jmv-variable-editor-level-label').filter({ visible: true }).evaluateAll(es => es.map(e => e.value));
    await this.closeEditor();
    return v;
  }

  async measure(column, type) {
    const ed = await this.setup(column);
    const sel = ed.locator('.measure-box select').filter({ visible: true }).first();
    await sel.selectOption(type);
    await w_until(async () => (await sel.inputValue()) === type);
    await this.closeEditor();
  }

  async dataType(column, type) {
    const ed = await this.setup(column);
    const sel = ed.locator('.jmv-vareditor-datatype select').filter({ visible: true }).first();
    await sel.selectOption(type);
    await w_until(async () => (await sel.inputValue()) === type);
    await this.closeEditor();
  }

  // A new data column holding a copy of another column's values (copied and
  // pasted, so a computed column's values become data), then given a measure
  // type. The new column is Continuous when the values are pasted, so that
  // setting it to Nominal follows the spec's path (a Continuous variable set
  // to Nominal). jamovi 2.7.41 then sorts integer levels by value, in the
  // direction of the first two distinct values from the top, not in order of
  // first appearance: fzn, whose values begin 2, 2, 1, gets 3, 2, 1, and ybin
  // gets 1, 0 (observed in jamovi 2.7.41 from probed columns, not read from
  // source). No result checked depends on it: where the order changes a
  // result, the item sets it with reorderLevels, which confirms the order.
  // The clipboard must hold exactly the text just copied to it. It does not
  // while the session is locked: the write is dropped without an error
  // (FRACTIONAL_SPEC, Section 6, the release gate of 0.6.0), so the step
  // fails at once instead of going on with an empty paste
  async checkClipboard(expected, what) {
    const got = await this.app.evaluate(({ clipboard }) => clipboard.readText());
    const norm = s => s.replace(/\r\n/g, '\n');
    if (norm(got) === norm(expected)) return;
    const a = norm(expected).split('\n'), b = norm(got).split('\n');
    const cut = s => JSON.stringify(s.length > 40 ? s.slice(0, 40) + '...' : s);
    throw new Error(`clipboard copy did not take: ${what} put ${a.length} lines on it (first ${cut(a[0])}, last ${cut(a.at(-1))}), `
      + `and it holds ${b.length} (first ${cut(b[0])}, last ${cut(b.at(-1))})`);
  }

  async copyToData(from, name, measure) {
    const w = await this.mainWindow();
    const n = await this.rowCount();
    await this.selectCell(from, 0);
    await w.keyboard.press('Control+Shift+ArrowDown');
    // Ready signal: jamovi has written the whole column to the clipboard, one
    // line per row (copied again if the selection had not yet reached the
    // last row); then the clipboard must hold exactly that text
    const copied = () => this.app.evaluate(() => globalThis.__uitest.copied ?? '');
    const lines = s => s.split(/\r?\n/).length;
    let text = '';
    for (let attempt = 0; attempt < 3 && lines(text) < n; attempt++) {
      await this.app.evaluate(({ clipboard }) => { globalThis.__uitest.copied = null; clipboard.writeText(''); });
      await w.keyboard.press('Control+C');
      try { await w_until(async () => lines(text = await copied()) >= n, 3000); } catch { /* copy again */ }
    }
    if (lines(text) < n) throw new Error(`copying ${from}: jamovi put ${lines(text)} lines on the clipboard, not ${n}`);
    await this.checkClipboard(text, `copying ${from}`);
    await this.closeEditor();
    await w.locator('#tab-data').click();
    // Ready signal: the Add button reports its menu open (aria-expanded);
    // a click can open and at once close it, so click again if needed
    const add = w.locator('button[data-name="addvar"]').filter({ visible: true }).first();
    for (let attempt = 0; attempt < 3 && (await add.getAttribute('aria-expanded')) !== 'true'; attempt++) {
      await add.click();
      try { await w_until(async () => (await add.getAttribute('aria-expanded')) === 'true', 3000); } catch { /* click again */ }
    }
    // The menu holds each entry twice in 28.14, once without its label
    const append = w.locator('button[data-name="appendvar"]').filter({ visible: true }).filter({ hasText: 'Append' }).first();
    await append.waitFor({ timeout: 10000 });
    await append.click();
    await settledBox(this.editor(w).locator('input.jmv-variable-editor-widget-title').filter({ visible: true }).first());
    await this.closeEditor();
    const last = (await this.columns()).at(-1);
    await this.measure(last.name, 'continuous');
    const c = await this.selectCell(last.name, 0);
    await w.keyboard.press('Control+V');
    // Ready signal: the new column's first cell shows the first copied value
    const first = text.split(/\r?\n/)[0];
    await w_until(async () => shows(await this.cell(await this.mainWindow(), c.id, 0).innerText().catch(() => null), first), 60000);
    await this.rename(last.name, name);
    if (measure) await this.measure(name, measure);
    await this.markAll();
  }

  // jamovi's Data > Weights: a panel with one box, "Weight Variable"
  async dataWeights(variable) {
    const w = await this.mainWindow();
    await w.locator('#tab-data').click();
    await w.locator('button[data-name="weights"]').filter({ visible: true }).first().click();
    // Ready signal: the Weights panel's frame is on top
    const panel = await this.frameWith('jmv-selectgrid.silky-variable-supplier', 15000, async f => f.name() === 'jmv-weights' && await this.inView(f));
    const keep = this.optionsName;
    this.optionsName = 'jmv-weights';
    const current = await this.boxContents('Weight Variable');
    if (current.length) await this.unassign('Weight Variable', current);
    if (variable) await this.assign('Weight Variable', [variable]);
    // Close the panel (its back arrow) and wait for it to go, then return
    // to the analysis
    const back = panel.locator('button.silky-sp-back-button').filter({ visible: true });
    if (await back.count()) await back.first().click();
    await w_until(async () => !(await this.inView(panel)));
    this.optionsName = keep;
  }
}
