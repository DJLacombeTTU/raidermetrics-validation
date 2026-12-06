// lib/messages.mjs
//
// The option-message log, written to messages.csv in each run's results
// folder (run.mjs). It only listens: nothing is sent, delayed or changed.
// Each row is one message, logged where it is received:
// - between the main window and its frames (jamovi's frame messages,
//   {msgType, args}): onOptionsChanged from an options panel carries the
//   options it changed; updateOptions (the main window passing on options
//   echoed with results) and initialiseOptions (a full reload of the panel)
//   carry the panel's option values
// - between the main window and the server (the websocket's protobuf
//   ComsMessage): AnalysisRequest and AnalysisResponse with their analysis
//   id, revision, perform or status, and option values. A response's values
//   are written as "=" when they equal the previous response's for the same
//   analysis. The websocket is tapped from the first page jamovi loads after
//   launch, which is every page that opens a file; on the blank data set
//   jamovi starts with, only the frame messages are logged.
// The decoding follows the jamovi.proto embedded in jamovi 2.7.41's client.
// It was added after a Probit click in mnreg item 3 reverted to Logit in the
// 2.7.41 gate of 2026-11-03 (FRACTIONAL_SPEC, Section 6), so that a revert
// carries its own trace.

export const MESSAGE_COLS = ['time_utc', 'ms', 'where', 'frame', 'direction', 'type', 'analysis', 'revision', 'detail', 'values'];

// Installed in every page and frame (Playwright init script, and evaluated
// once in the pages already loaded at launch); self-contained
export function messageTap() {
  if (window.__uitestMsgs) return;
  const L = window.__uitestMsgs = [];
  const top = window === window.top;
  const role = top ? 'main' : /analysisui/.test(location.pathname) ? `options:${window.name}` : /resultsview/.test(location.pathname) ? 'results' : (window.name || 'frame');
  const json = v => { try { return JSON.stringify(v); } catch { return '(unserializable)'; } };
  const push = o => L.push({ ms: Date.now(), frame: role, ...o });

  // Frame messages, at the receiving end
  const carried = (type, a) => type === 'onOptionsChanged' ? a?.values : type === 'updateOptions' ? a : type === 'initialiseOptions' ? a?.options : undefined;
  window.addEventListener('message', e => {
    const d = e.data;
    if (!d || typeof d.msgType !== 'string' || d.msgType === 'onFrameMouseEvent') return;
    let from = 'main';
    if (top) {
      const f = [...document.querySelectorAll('iframe')].find(f => f.contentWindow === e.source);
      from = f ? (f.name || f.className || 'frame') : 'unknown';
    }
    const a = d.args?.[0];
    const v = carried(d.msgType, a);
    push({ direction: top ? `${from} -> main` : `main -> ${role}`, type: d.msgType, analysis: d.msgType === 'initialiseOptions' ? a?.id ?? '' : '', values: v === undefined ? '' : json(v) });
  }, true);

  if (!top) return;

  // The websocket (protobuf), main window only
  const rd = u => {
    const out = []; let p = 0;
    const varint = () => { let r = 0, s = 0, b; do { b = u[p++]; r += (b & 0x7f) * 2 ** s; s += 7; } while (b & 0x80 && p < u.length); return r; };
    while (p < u.length) {
      const tag = varint(), f = Math.floor(tag / 8), w = tag & 7;
      let v;
      if (w === 0) v = varint();
      else if (w === 1) { v = new DataView(u.buffer, u.byteOffset + p, 8).getFloat64(0, true); p += 8; }
      else if (w === 2) { const n = varint(); v = u.subarray(p, p + n); p += n; }
      else if (w === 5) { v = new DataView(u.buffer, u.byteOffset + p, 4).getFloat32(0, true); p += 4; }
      else break;
      out.push([f, v]);
    }
    return out;
  };
  const str = u => new TextDecoder().decode(u);
  const i32 = n => n > 2 ** 31 ? n - 2 ** 64 : n;
  const option = u => {
    for (const [f, v] of rd(u)) {
      if (f === 1) return i32(v);
      if (f === 2) return v;
      if (f === 3) return str(v);
      if (f === 4) return v === 1 ? true : v === 0 ? false : null;
      if (f === 5) return options(v);
    }
    return null;
  };
  const options = u => {
    const vals = [], names = []; let named = false;
    for (const [f, v] of rd(u)) { if (f === 1) vals.push(option(v)); else if (f === 2) named = !!v; else if (f === 3) names.push(str(v)); }
    if (!named) return vals;
    const o = {}; names.forEach((n, i) => { o[n] = vals[i]; }); return o;
  };
  const STATUS = ['COMPLETE', 'IN_PROGRESS', 'ERROR'];
  const ASTATUS = ['NONE', 'INITED', 'RUNNING', 'COMPLETE', 'ERROR', 'RENDERING'];
  const PERFORM = { 0: 'INIT', 1: 'RUN', 4: 'RENDER', 5: 'SAVE', 6: 'DELETE', 7: 'DUPLICATE' };
  const lastResp = {};
  // The analysis revisions, for the pacing of option changes (jamovi.mjs,
  // paced()): each request the main window sends, with the options it
  // changes against the same analysis's previous request, and each response,
  // with its analysis status and the options it echoes. The newest 300 of
  // each are kept. full is set once a socket has been made after the tap was
  // installed, so that responses are seen as well as requests.
  const R = window.__uitestRev = { seq: 0, full: false, reqs: [], res: [], last: {} };
  const keep = a => { if (a.length > 300) a.shift(); };
  const ws = (data, out) => {
    try {
      const u = data instanceof ArrayBuffer ? new Uint8Array(data) : ArrayBuffer.isView(data) ? new Uint8Array(data.buffer, data.byteOffset, data.byteLength) : null;
      if (!u) return;
      let payload = null, ptype = '', status = 0;
      for (const [f, v] of rd(u)) { if (f === 3) payload = v; else if (f === 4) ptype = str(v); else if (f === 5) status = v; }
      const direction = out ? 'client -> server' : 'server -> client';
      if (ptype === 'AnalysisRequest' && payload) {
        let id = 0, rev = 0, perform = 0, opts = null; const changed = [];
        for (const [f, v] of rd(payload)) { if (f === 2) id = v; else if (f === 5) perform = v; else if (f === 6) opts = options(v); else if (f === 8) changed.push(str(v)); else if (f === 9) rev = v; }
        push({ direction, type: `AnalysisRequest ${PERFORM[perform] ?? perform}`, analysis: id, revision: rev, detail: changed.length ? `changed: ${changed.join(' ')}` : '', values: opts ? json(opts) : '' });
        if (out && opts && !Array.isArray(opts)) {
          const prev = R.last[id], diff = {};
          for (const [k, x] of Object.entries(opts)) if (!prev || json(prev[k]) !== json(x)) diff[k] = x;
          R.last[id] = opts;
          R.reqs.push({ seq: ++R.seq, ms: Date.now(), id, rev, perform: PERFORM[perform] ?? perform, changed: diff }); keep(R.reqs);
        }
      } else if (ptype === 'AnalysisResponse' && payload) {
        let id = 0, rev = 0, ast = 0, fin = false, opts = null;
        for (const [f, v] of rd(payload)) { if (f === 2) id = v; else if (f === 6) opts = options(v); else if (f === 8) ast = v; else if (f === 10) fin = !!v; else if (f === 11) rev = v; }
        let values = opts ? json(opts) : '';
        if (values && lastResp[id] === values) values = '='; else if (values) lastResp[id] = values;
        push({ direction, type: 'AnalysisResponse', analysis: id, revision: rev, detail: `${STATUS[status] ?? status} ${ASTATUS[ast] ?? ast}${fin ? ' final' : ''}`, values });
        if (!out) { R.res.push({ seq: ++R.seq, ms: Date.now(), id, rev, ast: ASTATUS[ast] ?? ast, fin, opts }); keep(R.res); }
      } else if (ptype) push({ direction, type: ptype, detail: STATUS[status] ?? String(status) });
    } catch (e) { push({ direction: out ? 'client -> server' : 'server -> client', type: 'undecoded', detail: String(e) }); }
  };
  const send = WebSocket.prototype.send;
  WebSocket.prototype.send = function (data) { ws(data, true); return send.call(this, data); };
  const W = window.WebSocket;
  window.WebSocket = class extends W {
    constructor(...a) { super(...a); R.full = true; this.addEventListener('message', e => ws(e.data, false)); }
  };
}

// One CSV line of a logged message
export function messageLine(m, where) {
  const q = x => { const s = String(x ?? ''); return /[",\n\r]/.test(s) ? `"${s.replace(/"/g, '""').replace(/\r?\n/g, ' ')}"` : s; };
  const row = { ...m, time_utc: new Date(m.ms).toISOString(), where };
  return MESSAGE_COLS.map(c => q(row[c])).join(',');
}
