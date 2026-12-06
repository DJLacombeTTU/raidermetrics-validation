// probe.mjs
//
// Development aid: launch a test jamovi, run the default export of a step
// file (an async function of the Jamovi object), print what it returns,
// save a screenshot, and quit. Refuses to start while jamovi is running.
// Usage: node probe.mjs <step file> [--series 2.7.41|28.14] [--out <png>]

import { pathToFileURL } from 'node:url';
import { Jamovi, SERIES } from './lib/jamovi.mjs';

const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const step = (await import(pathToFileURL(args[0]).href)).default;
const j = new Jamovi(SERIES[opt('--series', '2.7.41')]);
try {
  await j.launch();
  const value = await step(j);
  console.log('PROBE ' + JSON.stringify(value, null, 1));
} catch (e) {
  console.log('PROBE ERROR ' + String(e.stack || e).split('\n').slice(0, 6).join('\n'));
} finally {
  try { await (await j.mainWindow()).screenshot({ path: opt('--out', 'results/probe/last.png') }); } catch { /* closed */ }
  console.log('QUIT ' + JSON.stringify(await j.quit()));
}
