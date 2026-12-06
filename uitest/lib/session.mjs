// lib/session.mjs
//
// The session around a UI-suite run, used by run.mjs:
// - lib/session.ps1 holds a display-required and system-required request for
//   the length of the run (no power setting is changed) and reports, every
//   second, whether the session is locked and which session it is (ID,
//   connect state, protocol, WinStation name), and the CPU load every 5 s.
// - A run needs one unbroken, unlocked, active session for its whole length,
//   the console or an RDP session (CLAUDE.md, "UI suite"). blocked() gives
//   the reason a run cannot go on, and run.mjs reads it through check()
//   (below) before every launch
//   and step and after every step: the session was not Active at the start;
//   it changed (ID, state, protocol or station: a connect, disconnect or
//   reconnect); it is locked (the suite copies and pastes through the system
//   clipboard, which is unavailable to jamovi then; FRACTIONAL_SPEC, Section
//   6, the release gate of 0.6.0); or, with the session otherwise unchanged,
//   jamovi's window has drawn no frame for more than 10 s, as when an RDP
//   window is minimized and the session is not drawn. A change and a stall
//   stay in force for the rest of the run. The helper is ended on any exit
//   of the runner, and ends itself when the runner is gone, which drops the
//   request.
// - Helper silence (no line for more than 15 s) stops the run only when the
//   runner itself was responsive. The runner's own loop is timed by a tick
//   every 500 ms; when that tick came more than 2 s late since the helper's
//   last line, or is that late now, check() waits for a fresh helper line
//   and logs the wait. The run stops if none comes within 60 s of the last
//   one. Added after the 28.14 run that stopped at 18:38 UTC on 2026-11-07,
//   when the runner and the helper both stalled for several seconds during
//   a quit (CLAUDE.md, "UI suite"). The limit was 5 s until the P6 gate of
//   0.11.0, whose first 2.7.41 run stopped when every PowerShell process on
//   the machine stalled for 5.15 s while the runner kept time; its repeated
//   run had helper gaps of 2.62 to 3.77 s (PANEL_SPEC Section 6, the P6
//   result). A silence shorter than the limit stops the run sooner when the
//   helper resumes with a different session (state, station, desktop or the
//   lock screen): a changed session or a lock stops it at the next check,
//   as at any time.
// - Every gap of more than 2 s in the helper is logged in run.log, "session
//   helper gap: <s> s by its own clock (lines received <s> s apart), ending
//   <time> UTC", and listed in summary.json (helper_gaps). The helper's
//   clock (its line's t) tells a gap in the helper from a delay in the
//   runner's reading of it: lines received over 2 s apart while the helper
//   kept time mean the runner itself was held (a synchronous step: every
//   quit's process listing, 2 to 6 s, and the snapshot of %APPDATA%\jamovi).
//   Those are counted in summary.json (helper_read_late), and logged only
//   when over 15 s, the silence limit ("session helper lines read late").
// - Every 5 s a monitor row goes to monitor.csv in the results folder: the
//   time to the next rendered frame (requestAnimationFrame; -1 when none came
//   within 2 s), document.visibilityState and hasFocus() of the main window,
//   the BrowserWindow's isVisible(), isMinimized() and isFocused(), total and
//   jamovi CPU, the lock state, and the process that owns the operating
//   system's foreground window (foreground, from GetForegroundWindow: the
//   column that shows what is in front). hasFocus() and isFocused()
//   (win_focused) can both stay true while another program is in front, so
//   neither shows it; no run depends on the foreground, since input goes
//   through the DevTools protocol (RELEASE_1_0_PLAN.md, "R5 result"). It is
//   there to show what stops if a screenshot times out again.

import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const within = (p, ms, fallback) => Promise.race([p, new Promise(r => setTimeout(() => r(fallback), ms))]);
const SILENT = 15000;  // no helper line for this long: the helper is silent
const GAP = 2000;      // a gap between helper lines longer than this is logged
const TICK = 500;      // the runner's own tick
const LATE = 2000;     // a tick this late: the runner itself was held
const WAIT = 60000;    // the longest silence waited out after a hold

export class Session {
  constructor(log) {
    this.log = log;
    this.lock = null;          // the latest lock line
    this.lockAt = 0;           // when it came
    this.lockEvents = 0;       // how many times the session has been seen locked
    this.identity = null;      // the session at the start: sid, state, proto, station
    this.changed = null;       // the first change of it, as text (kept for the run)
    this.stallSince = 0;       // when jamovi's window last failed to draw a frame (0: drawing)
    this.stalled = null;       // set once frames have stalled for more than 10 s (kept)
    this.cpu = {};
    this.child = null;
    this.timer = null;
    this.ticker = null;
    this.tickAt = 0;           // when the runner's tick last ran
    this.lateAt = 0;           // when it last came more than 2 s late
    this.lateMs = 0;           // and by how much
    this.gaps = [];            // the helper gaps over 2 s by its own clock (summary.json)
    this.readLate = [];        // lines received over 2 s apart while the helper kept time
  }

  // Start the helper and wait until it has set the request and reported the
  // lock state once
  async start() {
    this.child = spawn('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(HERE, 'session.ps1'), String(process.pid)],
      { stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
    let awake = null, buf = '', err = '';
    this.child.stderr.on('data', d => { err += d; });
    this.child.stdout.on('data', d => {
      buf += d; let i;
      while ((i = buf.indexOf('\n')) >= 0) {
        const l = buf.slice(0, i).trim(); buf = buf.slice(i + 1);
        if (!l) continue;
        let o; try { o = JSON.parse(l); } catch { continue; }
        if (o.kind === 'awake') awake = o.ok;
        else if (o.kind === 'lock') {
          if (o.locked && !this.lock?.locked) this.lockEvents++;
          const now = Date.now();
          if (this.lock) {
            const got = now - this.lockAt, own = typeof o.t === 'number' && typeof this.lock.t === 'number' ? o.t - this.lock.t : null;
            if ((own ?? got) > GAP || got > GAP) {
              const g = { end_utc: new Date(o.t ?? now).toISOString().slice(11, 23), helper_s: own === null ? null : +(own / 1000).toFixed(2), received_s: +(got / 1000).toFixed(2) };
              if ((own ?? got) > GAP) {
                this.gaps.push(g);
                this.log(`session helper gap: ${g.helper_s ?? '?'} s by its own clock (lines received ${g.received_s} s apart), ending ${g.end_utc} UTC`);
              } else {
                this.readLate.push(g);
                if (got > SILENT) this.log(`session helper lines read late: received ${g.received_s} s apart, ${g.helper_s} s apart by the helper's clock (the runner was held), ending ${g.end_utc} UTC`);
              }
            }
          }
          this.lock = o; this.lockAt = now;
          const id = { sid: o.sid, state: o.state, proto: o.proto, station: o.station };
          if (!this.identity) this.identity = id;
          else if (!this.changed && JSON.stringify(id) !== JSON.stringify(this.identity))
            this.changed = `session changed during the run: ${Session.describe(this.identity)} -> ${Session.describe(id)}`;
        }
        else if (o.kind === 'cpu') this.cpu = o;
      }
    });
    // The helper must not keep the runner alive, and must end with it
    this.child.unref(); this.child.stdout.unref(); this.child.stderr.unref();
    process.on('exit', () => this.stop());
    this.tickAt = Date.now();
    this.ticker = setInterval(() => {
      const now = Date.now(), late = now - this.tickAt - TICK;
      if (late > LATE) { this.lateAt = now; this.lateMs = late; }
      this.tickAt = now;
    }, TICK);
    this.ticker.unref();
    const end = Date.now() + 30000;
    while ((awake === null || !this.lock) && Date.now() < end) await new Promise(r => setTimeout(r, 100));
    if (awake !== true || !this.lock) { this.stop(); throw new Error(`the session helper did not start (request set: ${awake}; lock state: ${!!this.lock}) ${err.trim()}`); }
    this.log('display-required and system-required request held for the run (released at its end)');
    this.log(`session at the start: ${Session.describe(this.identity)}`);
  }

  static describe(id) {
    const state = { 0: 'Active', 1: 'Connected', 4: 'Disconnected', 5: 'Idle' }[id.state] ?? `state ${id.state}`;
    const proto = { 0: 'console', 2: 'RDP' }[id.proto] ?? `protocol ${id.proto}`;
    return `session ${id.sid}, ${proto} (${id.station}), ${state}`;
  }

  // A reason the run cannot go on, or null: the session's state has not been
  // reported for 15 s, it was not Active at the start, it changed, it is
  // locked, or jamovi's window stopped drawing
  blocked() {
    if (!this.lock || Date.now() - this.lockAt > SILENT) return 'session state unknown: the session helper stopped reporting';
    if (this.identity && this.identity.state !== 0) return `the session is not active: ${Session.describe(this.identity)}`;
    if (this.changed) return this.changed;
    if (this.lock.locked) return 'session locked: the clipboard is unavailable';
    if (this.stalled) return this.stalled;
    return null;
  }

  // How late the runner's own tick was since the helper's last line, or is
  // now (ms), or 0. Right after a synchronous call the tick has not run yet,
  // so an overdue tick counts as well as a late one.
  runnerLate() {
    const overdue = Date.now() - this.tickAt - TICK;
    if (overdue > LATE) return overdue;
    return this.lateAt >= this.lockAt ? this.lateMs : 0;
  }

  // blocked(), for run.mjs: helper silence after the runner was held is
  // waited out (up to 60 s from the helper's last line) before it decides
  async check() {
    if (this.lock && Date.now() - this.lockAt > SILENT) {
      const late = this.runnerLate();
      if (late) {
        const since = this.lockAt, t0 = Date.now();
        while (this.lockAt === since && Date.now() - since <= WAIT) await new Promise(r => setTimeout(r, 100));
        const s = ms => (ms / 1000).toFixed(1);
        this.log(`session helper silent for ${s(t0 - since)} s after the runner was held (its tick ${s(late)} s late): waited ${s(Date.now() - t0)} s, ` +
          (this.lockAt !== since ? 'a fresh line came' : `no line within ${s(WAIT)} s of the last one`));
      }
    }
    return this.blocked();
  }

  // The frame heartbeat, from the monitor: a frame drawn (ms >= 0), none
  // within 2 s (-1), or no jamovi window to measure (null)
  heartbeat(ms) {
    const now = Date.now();
    if (ms === null || ms >= 0) { this.stallSince = 0; return; }
    if (ms !== -1) return;   // no reply or an error: not counted either way
    if (!this.stallSince) this.stallSince = now - 2000;   // no frame since the request, 2 s ago
    if (!this.stalled && !this.changed && now - this.stallSince > 10000)
      this.stalled = 'the window is not being drawn (RDP window minimized?)';
  }

  // Wait (up to timeout ms) for a lock line newer than now: after a long
  // synchronous task (the snapshot of %APPDATA%\jamovi), the helper's
  // waiting lines are read only once the event loop runs again, so the state
  // is stale until then
  async fresh(timeout = 10000) {
    const since = Date.now(), end = since + timeout;
    while (this.lockAt <= since && Date.now() < end) await new Promise(r => setTimeout(r, 100));
  }

  stop() {
    if (this.timer) { clearInterval(this.timer); this.timer = null; }
    if (this.ticker) { clearInterval(this.ticker); this.ticker = null; }
    if (this.child && this.child.exitCode === null) {
      try { this.child.kill(); } catch { /* gone */ }
      this.log?.('display-required and system-required request released');
    }
    this.child = null;
  }

  // The 5-second monitor; current() returns the jamovi being driven (or
  // null) and where the run is (item and step)
  monitor(file, current) {
    const cols = ['time_utc', 'where', 'frame_ms', 'visibility', 'has_focus', 'win_visible', 'win_minimized', 'win_focused', 'cpu_total', 'cpu_jamovi', 'locked', 'input_desktop', 'logonui', 'session_state', 'protocol', 'station', 'foreground'];
    fs.writeFileSync(file, cols.join(',') + '\n');
    let busy = false;
    const tick = async () => {
      if (busy) return;
      busy = true;
      try {
        const { jamovi: j, where } = current();
        const row = { time_utc: new Date().toISOString(), where, ...this.sample() };
        let page = null;
        if (j?.app) {
          page = j.app.windows().filter(p => !p.isClosed() && p.url().startsWith('http')).at(-1) ?? null;
          if (page) Object.assign(row, await within(page.evaluate(() => new Promise(r => {
            const t0 = performance.now(); let done = false;
            const out = ms => ({ frame_ms: ms, visibility: document.visibilityState, has_focus: document.hasFocus() });
            requestAnimationFrame(() => { done = true; r(out(Math.round(performance.now() - t0))); });
            setTimeout(() => { if (!done) r(out(-1)); }, 2000);
          })).catch(() => ({ frame_ms: 'error' })), 3000, { frame_ms: 'no reply' }));
          Object.assign(row, await within(j.app.evaluate(({ BrowserWindow }) => {
            const w = BrowserWindow.getAllWindows().filter(w => !w.isDestroyed()).at(-1);
            return w ? { win_visible: w.isVisible(), win_minimized: w.isMinimized(), win_focused: w.isFocused() } : {};
          }).catch(() => ({ win_visible: 'error' })), 3000, { win_visible: 'no reply' }));
        }
        this.heartbeat(page && typeof row.frame_ms === 'number' ? row.frame_ms : page ? undefined : null);
        fs.appendFileSync(file, cols.map(c => { const s = String(row[c] ?? ''); return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; }).join(',') + '\n');
      } catch { /* a monitor row is never worth stopping the run */ }
      finally { busy = false; }
    };
    this.timer = setInterval(tick, 5000);
    this.timer.unref();
  }

  sample() {
    return { cpu_total: this.cpu.total ?? '', cpu_jamovi: this.cpu.jamovi ?? '', locked: this.lock?.locked ?? '', input_desktop: this.lock?.desktop ?? '', logonui: this.lock?.logonui ?? '',
             session_state: this.lock?.state ?? '', protocol: this.lock?.proto ?? '', station: this.lock?.station ?? '',
             foreground: this.lock?.foreground ?? '' };
  }
}
