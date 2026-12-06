// race_probe.mjs
//
// Development probe, not an item file: the option race of the P6 gate
// (PANEL_SPEC Section 6, the P6 result). In intreg item 18 two checkboxes
// were ticked 138 ms apart; the answer to the first change's revision came
// after the second change was sent, carried the second option unchanged, and
// the panel took it, so the second box went back to off.
//
// It opens Simulated 401(k) contributions and Interval Regression with item
// 18's model (both bounds, x1 and x2, f1, robust standard errors, the limits
// 0 and 15), then runs trials. Each trial unticks both boxes (each change
// paced, so the trial starts settled), ticks "Observed mean, E(y)" (meYstar),
// waits the gap, ticks "Probability between the limits, Pr(a < y < b)"
// (mePr), waits for the analysis to settle, and reads both boxes back. A box
// that reads off is a revert. The two ticks are clicks made inside the
// options frame, the second by setTimeout(gap) after the first, so the gap
// is the time between them (Playwright's own clicks put about 140 to 190 ms
// between two ticks, which no gap could shorten). With --paced each tick is
// made through Jamovi.paced(), as the runner now makes every option change,
// and the gap is waited after the first one's answer; a change paced()
// reports lost counts as a revert too.
// The gaps are taken in turn within each round, so a drift over the run
// falls on every gap alike.
//
// One jamovi launch for the whole run; refuses to start while jamovi runs.
// It saves nothing: the data are left unsaved at the quit (Don't Save).
// %APPDATA%\jamovi is not restored by the probe: snapshot it before and
// restore it after (CLAUDE.md, "Common commands").
//
// Usage, from uitest/:
//   node race_probe.mjs --series 2.7.41|28.14 --out <csv> [--paced] [--n 20] [--gaps 0,50,100,150,200,300]
// The CSV has one row per trial: the gap asked for, the time between the two
// changes' requests, whether the second request left before the first
// change's first answer arrived, the updateOptions messages the panel got,
// both boxes as read back, and the result.

import fs from 'node:fs';
import { Jamovi, SERIES, sleep } from './lib/jamovi.mjs';

const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const series = opt('--series', '2.7.41');
const out = opt('--out');
const paced = args.includes('--paced');
const n = Number(opt('--n', '20'));
const gaps = opt('--gaps', '0,50,100,150,200,300').split(',').map(Number);
if (!SERIES[series] || !out) { console.error('Usage: node race_probe.mjs --series 2.7.41|28.14 --out <csv> [--paced] [--n 20] [--gaps 0,50,...]'); process.exit(2); }

const A = 'Observed mean, E(y)', B = 'Probability between the limits, Pr(a < y < b)';
const log = s => console.log(`${new Date().toISOString().slice(11, 23)} ${s}`);
const j = new Jamovi(SERIES[series], s => log('  ' + s));
const cols = ['series', 'mode', 'trial', 'round', 'gap_ms', 'req_gap_ms', 'a_answer_ms', 'b_before_a_answer', 'a_rev', 'b_rev', 'update_options', 'a_on', 'b_on', 'lost', 'result'];

// Clicks inside the options frame: one box, or two with a gap between them
const FIND = `(l => { const lab = [...document.querySelectorAll('label')].find(x => x.textContent.replace(/\\s+/g, ' ').trim() === l);
  const i = lab && lab.querySelector('input[type=checkbox]'); if (!i) throw new Error('no checkbox ' + l); return i; })`;
const clickOne = (f, label) => f.evaluate(([find, l]) => { eval(find)(l).click(); }, [FIND, label]);
const clickTwo = (f, a, b, gap) => f.evaluate(([find, a, b, gap]) => new Promise(res => {
  const ia = eval(find)(a), ib = eval(find)(b);
  ia.click(); setTimeout(() => { ib.click(); res(); }, gap);
}), [FIND, a, b, gap]);
fs.writeFileSync(out, cols.join(',') + '\n');

// The revision record (lib/messages.mjs): requests and responses after seq
const revsAfter = (w, seq) => w.evaluate(s => {
  const R = window.__uitestRev;
  return { seq: R.seq, reqs: R.reqs.filter(q => q.seq > s), res: R.res.filter(r => r.seq > s) };
}, seq);
const seqNow = w => w.evaluate(() => window.__uitestRev?.full ? window.__uitestRev.seq : -1);

let reverts = 0, trial = 0;
const t0 = Date.now();
try {
  await j.launch();
  await j.openLibrary('Simulated 401(k) contributions');
  await j.openAnalysis('Econometrics', 'Interval Regression');
  await j.assign('Lower Bound (Bounds in two variables)', ['contrib_lo']);
  await j.assign('Upper Bound (Bounds in two variables)', ['contrib_hi']);
  await j.assign('Covariates', ['x1', 'x2']);
  await j.assign('Factors', ['f1']);
  await j.radio('seType', 'robust');
  await j.expand('Marginal Effects');
  await j.checkbox('Lower limit', true);
  await j.checkbox('Upper limit', true);
  await j.text('Lower value', 0);
  await j.text('Upper value', 15);
  await j.settle();
  const w = await j.mainWindow();
  if ((await seqNow(w)) < 0) throw new Error('the socket is not tapped: the revisions cannot be read');
  log(`set up in ${((Date.now() - t0) / 1000).toFixed(1)} s; ${paced ? 'paced' : 'unpaced'}, ${n} rounds of gaps ${gaps.join(', ')} ms`);
  const f = await j.options();
  const lostOf = [];
  const tickPaced = async label => {
    const p = await j.paced(() => clickOne(f, label));
    if (p.timeout || p.none) throw new Error(`no answer to ${label}: ${JSON.stringify(p)}`);
    if (p.lost?.length) lostOf.push(...p.lost);
  };
  for (let round = 1; round <= n; round++) {
    for (const gap of gaps) {
      trial++;
      // A settled start: both boxes off, each change answered
      for (const l of [A, B]) if (await j.checkboxChecked(l)) { const p = await j.paced(() => j.checkbox(l, false)); if (p.timeout) throw new Error('no answer to the reset'); }
      await j.settle();
      await j.drainMessages();
      lostOf.length = 0;
      const seq = await seqNow(w);
      await j.markAll();
      if (paced) { await tickPaced(A); await sleep(gap); await tickPaced(B); }
      else await clickTwo(f, A, B, gap);
      await j.settle();
      await sleep(300);
      const r = await revsAfter(w, seq);
      const msgs = await j.drainMessages();
      const reqs = r.reqs.filter(q => q.perform === 'INIT' || q.perform === 'RUN');
      const ra = reqs.find(q => 'meYstar' in q.changed), rb = reqs.find(q => 'mePr' in q.changed);
      const aAnswer = ra ? r.res.find(x => x.id === ra.id && x.rev >= ra.rev) : null;
      const aOn = await j.checkboxChecked(A), bOn = await j.checkboxChecked(B);
      const reverted = !aOn || !bOn || lostOf.length > 0;
      if (reverted) reverts++;
      const row = {
        series, mode: paced ? 'paced' : 'unpaced', trial, round, gap_ms: gap,
        req_gap_ms: ra && rb ? rb.ms - ra.ms : '', a_answer_ms: ra && aAnswer ? aAnswer.ms - ra.ms : '', b_before_a_answer: ra && rb ? (aAnswer ? rb.ms < aAnswer.ms : true) : '',
        a_rev: ra?.rev ?? '', b_rev: rb?.rev ?? '', update_options: msgs.filter(m => m.type === 'updateOptions').length,
        a_on: aOn, b_on: bOn, lost: lostOf.join(' | '), result: reverted ? 'REVERT' : 'ok',
      };
      fs.appendFileSync(out, cols.map(c => { const s = String(row[c]); return /[",]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; }).join(',') + '\n');
      if (reverted) log(`trial ${trial} (gap ${gap} ms): REVERT, ${A} ${aOn ? 'on' : 'off'}, ${B} ${bOn ? 'on' : 'off'}${lostOf.length ? '; lost: ' + lostOf.join('; ') : ''}`);
    }
    log(`round ${round}/${n} done, ${trial} trials, ${reverts} reverts`);
  }
} catch (e) {
  log('PROBE ERROR ' + String(e.stack || e).split('\n').slice(0, 6).join(' / '));
  process.exitCode = 1;
} finally {
  const q = await j.quit().catch(e => ({ clean: false, error: e.message }));
  log(`quit: ${JSON.stringify(q)}`);
  log(`RESULT: ${trial} trials, ${reverts} reverts, ${((Date.now() - t0) / 60000).toFixed(1)} min`);
}
