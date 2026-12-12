// manual/tools/check_build.mjs: the manual's build checks (MANUAL_SPEC.md,
// Section 5, item 5; phase D5b), run on a rendered book. From the repository
// root, after manual\render.ps1:
//   & "%USERPROFILE%\Desktop\jamovi_dev\tools\node\node.exe" manual\tools\check_build.mjs [--book manual\_book] [--out <folder>]
//
// Each check fails loudly: it prints FAIL with what it found, and the script
// exits 1. The script ends with "BUILD CHECKS PASSED" only when every check
// passed. The checks:
//   1. alt text      every <img> of every web page has a non-empty alt, and
//                    every shot of shots.yaml has an alt field;
//   2. internal links every link inside the book resolves: the file exists
//                    and, for a #fragment, an element with that id is in it;
//   3. external links every absolute http(s) link of the web pages is
//                    requested (HEAD, then GET when HEAD is refused). The
//                    addresses that cannot resolve until the release is
//                    published (the manual's site, the two public
//                    repositories, their Releases and issues pages) are
//                    listed as expected and reported with their status,
//                    never skipped; any other link that does not answer
//                    below 400 fails;
//   4. veraPDF       the PDF passes veraPDF's PDF/UA-1 validation;
//   5. axe           every web page has no axe violation: axe-core as Quarto
//                    bundles it (share/formats/html/axe/axe.min.js), run in
//                    headless Chrome with the options of Quarto's own
//                    axe-check.js (runAxeScan(): the tabster exclusion, the
//                    cssom preload, the default rule set);
//   6. messages      every message code of messages/catalog.json has a
//                    non-empty explanation in messages/explanations.yaml,
//                    and no explanation is left without its code;
//   7. one appendix  the second package's name appears nowhere outside
//                    Appendix C: in the web pages' text (the navigation's
//                    entry for the appendix aside), in the PDF's text (its
//                    contents entry aside) and in the sources under manual/
//                    (chapters/c-stata.qmd and this file aside);
//   8. the citation  CITATION.cff's version against DESCRIPTION's: equal,
//                    or ahead until release step 1 sets DESCRIPTION's
//                    (reported as expected); behind fails.
// The site (MD-24, D5c): the raidermetrics Quick Start Guide is the site's
// root, <book>, and the raidermetrics Reference Manual is <book>/reference,
// both PDFs at <book>, as render.ps1 assembles them. The guide passes the
// same checks as the manual:
// its pages are in the alt text, link, axe and request checks; its PDF in
// veraPDF's; and the one-appendix scan covers all of it, with no exception,
// since the guide names no other statistical package anywhere. Besides:
//   9. the site      a link to the manual's site (the guide's links to the
//                    manual, the manual's to the guide) is checked against
//                    this build, file and #fragment, not requested: the
//                    site serves this build. A guide link to a section of
//                    the manual (class rm-manual-link, filters/manual-links.lua)
//                    must also give the number the manual's page shows there
//                    ("Section 4.3.4 of the Reference Manual", "Chapter 15
//                    of the Reference Manual");
//  10. references    no page holds an unresolved cross-reference ("?@sec-");
//  11. the site      the root's index.html is the guide's home page, the old
//                    address quick/index.html redirects to the root, and
//                    reference/index.html redirects to the manual's Preface;
//                    the guide PDF's page count is reported.
// The messages check also counts the `fix` fields (the guide's "When
// something goes wrong") and fails on an empty one.
// No request goes to another host from the pages themselves (the web
// book's own check since D1) is checked with the axe pass: any request
// from a page to a host other than the local server fails.
//
// Tools, each overridable by an environment variable set in the same
// command: RM_QUARTO (quarto.exe, for the bundled axe; default
// ..\tools\quarto-1.11.9\bin\quarto.exe), RM_JAVA_HOME (Java for veraPDF;
// default ..\tools\temurin-jre-21), RM_VERAPDF (verapdf.bat; default
// %LOCALAPPDATA%\quarto\verapdf\verapdf.bat), RM_PDFTOTEXT (default
// C:\Program Files\Git\ucrt64\bin\pdftotext.exe), RM_MANUAL_LIB (the
// manual's R library, for the messages check; default ..\tools\r_manual_lib).
// Chrome headless comes from the UI suite's playwright-core
// (uitest/node_modules, from npm ci in uitest/).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync, spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const MANUAL = path.resolve(HERE, '..');
const ROOT = path.resolve(MANUAL, '..');
const TOOLS = path.resolve(ROOT, '..', 'tools');
const args = process.argv.slice(2);
const opt = k => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : undefined; };
const BOOK = path.resolve(opt('--book') ?? path.join(MANUAL, '_book'));
const OUT = opt('--out') ? path.resolve(opt('--out')) : null;
const QUARTO = process.env.RM_QUARTO ?? path.join(TOOLS, 'quarto-1.11.9', 'bin', 'quarto.exe');
const JAVA = process.env.RM_JAVA_HOME ?? path.join(TOOLS, 'temurin-jre-21');
const VERAPDF = process.env.RM_VERAPDF ?? path.join(process.env.LOCALAPPDATA ?? '', 'quarto', 'verapdf', 'verapdf.bat');
const PDFTOTEXT = process.env.RM_PDFTOTEXT ?? 'C:\\Program Files\\Git\\ucrt64\\bin\\pdftotext.exe';
const RLIB = process.env.RM_MANUAL_LIB ?? path.join(TOOLS, 'r_manual_lib');
const RSCRIPT = 'C:\\Program Files\\R\\R-4.5.3\\bin\\Rscript.exe';
const AXE = path.join(path.dirname(path.dirname(QUARTO)), 'share', 'formats', 'html', 'axe', 'axe.min.js');
const PDF = path.join(BOOK, 'raidermetrics_reference_manual.pdf');
const GPDF = path.join(BOOK, 'raidermetrics_quick_start_guide.pdf');
const SITE = 'https://djlacombettu.github.io/raidermetrics/';
// The second package's name, built so that this file holds no match of its own
const NAME = new RegExp(['s', 't', 'a', 't', 'a'].join(''), 'i');
const TITLE_C = 'Correspondence with ' + 'S' + 'tata';

// The addresses that resolve only once the release is published (MANUAL_SPEC.md,
// Sections 6 and 7): the two public repositories (private until the manual's
// release) with their pages. The manual's site is this build, and its links
// are checked against it (check 9)
const PENDING = [/^https:\/\/github\.com\/DJLacombeTTU\/raidermetrics(-validation)?(\/|$|#)/];

const results = [];
const record = (check, pass, detail, extra = {}) => {
  results.push({ check, pass, detail, ...extra });
  console.log(`${pass ? 'PASS' : 'FAIL'} ${check}: ${detail}`);
};

for (const [what, p] of [['book', BOOK], ['PDF', PDF], ['guide', path.join(BOOK, 'index.html')], ['Reference Manual', path.join(BOOK, 'reference', 'index.reference.html')], ['guide PDF', GPDF], ['axe-core', AXE], ['veraPDF', VERAPDF], ['Java', path.join(JAVA, 'bin', 'java.exe')],
  ['pdftotext', PDFTOTEXT], ['manual library', RLIB]]) {
  if (!fs.existsSync(p)) { console.log(`FAIL setup: ${what} not found at ${p}`); process.exit(1); }
}
const require = createRequire(path.join(ROOT, 'uitest', 'package.json'));
const { chromium } = require('playwright-core');

// ---- the pages ---------------------------------------------------------------
// The Reference Manual's pages, under reference/: its Preface
// (index.reference.html; reference/index.html is Quarto's redirect to it,
// check 11) and its chapters
const manualPages = ['reference/index.reference.html', ...fs.readdirSync(path.join(BOOK, 'reference', 'chapters')).filter(f => f.endsWith('.html')).sort().map(f => `reference/chapters/${f}`)];
// The guide's pages: its home page at the root and its chapters in quick/
// (quick/index.html is the redirect from the old address, check 11)
const guidePages = ['index.html', ...fs.readdirSync(path.join(BOOK, 'quick')).filter(f => f.endsWith('.html') && f !== 'index.html').sort().map(f => `quick/${f}`)];
const isGuide = rel => !rel.startsWith('reference/');
const APPENDIX_C = 'reference/chapters/c-' + 's' + 'tata.html';
const pages = [...manualPages, ...guidePages];
const idsOf = new Map();
const htmlIds = rel => {
  if (!idsOf.has(rel)) {
    const s = fs.readFileSync(path.join(BOOK, rel), 'utf8');
    idsOf.set(rel, new Set([...s.matchAll(/\sid="([^"]+)"/g)].map(m => m[1])));
  }
  return idsOf.get(rel);
};

const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml',
  '.png': 'image/png', '.json': 'application/json', '.ttf': 'font/ttf', '.woff': 'font/woff', '.woff2': 'font/woff2', '.pdf': 'application/pdf' };
const server = http.createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (p.endsWith('/')) p += 'index.html';
  const f = path.join(BOOK, p);
  if (!f.startsWith(BOOK) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(res);
});
await new Promise(r => server.listen(0, '127.0.0.1', r));
const base = `http://127.0.0.1:${server.address().port}/`;
const browser = await chromium.launch({ channel: 'chrome', headless: true });
const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } });

const noAlt = [], broken = [], external = new Map(), axeViolations = [], offHost = [], nameHits = [];
const siteBroken = [], numberWrong = [], unresolved = [];
let images = 0, internal = 0, axePages = 0, siteLinks = 0, manualLinks = 0;
// A link to the manual's site, checked against this build (check 9)
// A guide link to the manual is counted and reported once, by the loop over
// all links; the loop over those links only resolves it (record false)
const checkSite = (rel, href, record = true) => {
  const siteBroken_ = record ? siteBroken : [];
  if (record) siteLinks++;
  const url = new URL(href);
  let target = decodeURIComponent(url.pathname).replace(/^\/raidermetrics\/?/, '');
  if (target === '' || target.endsWith('/')) target += 'index.html';
  if (!fs.existsSync(path.join(BOOK, target))) { siteBroken_.push(`${rel}: ${href} (no file ${target} in the build)`); return null; }
  const frag = decodeURIComponent(url.hash.replace(/^#/, ''));
  if (frag && target.endsWith('.html') && !htmlIds(target).has(frag)) { siteBroken_.push(`${rel}: ${href} (no id "${frag}" in ${target})`); return null; }
  return { target, frag };
};
// The number a guide link to the manual gives, against the manual's page
const checkNumber = (rel, href, text, t) => {
  manualLinks++;
  const html = fs.readFileSync(path.join(BOOK, t.target), 'utf8');
  const m = text.match(/^(Section|Chapter|Appendix) ([0-9A-Z.]+) of the Reference Manual$/);
  if (!m) { if (!/^“.+” in the Reference Manual$/.test(text)) numberWrong.push(`${rel}: "${text}" (${href}): not a section, chapter or appendix of the Reference Manual`); return; }
  let shown;
  if (m[1] === 'Section') shown = html.match(new RegExp(`<section id="${t.frag}" class="level\\d[^"]*" data-number="([^"]+)"`))?.[1];
  else if (m[1] === 'Chapter') shown = html.match(/<span class="chapter-number">([^<]+)<\/span>/)?.[1];
  else shown = html.match(/class="quarto-section-identifier">Appendix ([A-Z])\b/)?.[1];
  if (shown !== m[2]) numberWrong.push(`${rel}: "${text}" but the manual shows ${shown ?? 'no number'} at ${t.target}${t.frag ? '#' + t.frag : ''}`);
};
for (const rel of pages) {
  const page = await ctx.newPage();
  page.on('request', r => { const u = r.url(); if (!u.startsWith(base) && !u.startsWith('data:') && !u.startsWith('blob:')) offHost.push(`${rel}: ${u}`); });
  // index.html at the site's root, as GitHub Pages serves it (Quarto's script
  // rewrites the skip link against the page's own address)
  await page.goto(rel === 'index.html' ? base : base + rel, { waitUntil: 'load' });
  const info = await page.evaluate(() => ({
    imgs: [...document.querySelectorAll('img')].map(i => ({ src: i.getAttribute('src'), alt: i.getAttribute('alt') })),
  }));
  // The links as published: from the page's HTML file, not from the DOM,
  // which Quarto's script rewrites into absolute local addresses
  const unescape = h => h.replace(/&amp;/g, '&').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>');
  const src = fs.readFileSync(path.join(BOOK, rel), 'utf8');
  info.links = [...src.matchAll(/<a\b[^>]*?\shref="([^"]*)"/g)].map(m => unescape(m[1]));
  for (const im of info.imgs) { images++; if (!im.alt || !im.alt.trim()) noAlt.push(`${rel}: ${im.src}`); }
  // The guide's links to the manual's sections, with their text (check 9)
  for (const m of src.matchAll(/<a\b([^>]*)>(.*?)<\/a>/gs)) {
    if (!/class="[^"]*\brm-manual-link\b/.test(m[1])) continue;
    const href = unescape(m[1].match(/\shref="([^"]*)"/)?.[1] ?? '');
    const text = unescape(m[2].replace(/<[^>]+>/g, '')).replace(/&nbsp;| /g, ' ').replace(/\s+/g, ' ').trim();
    const t = href.startsWith(SITE) ? checkSite(rel, href, false) : null;
    if (!href.startsWith(SITE)) numberWrong.push(`${rel}: "${text}" links to ${href}, not the manual's site`);
    else if (t) checkNumber(rel, href, text, t);
    if (!isGuide(rel)) numberWrong.push(`${rel}: a guide link in the manual`);
  }
  for (const href of info.links) {
    if (href.startsWith(SITE)) { checkSite(rel, href); continue; }
    if (/^(https?:)?\/\//i.test(href)) { const u = href.startsWith('//') ? 'https:' + href : href; if (!external.has(u)) external.set(u, new Set()); external.get(u).add(rel); continue; }
    if (/^(mailto|tel|javascript|data):/i.test(href)) continue;
    internal++;
    const url = new URL(href, base + rel);
    let target = decodeURIComponent(url.pathname).replace(/^\//, '');
    if (target === '' || target.endsWith('/')) target += 'index.html';
    if (!fs.existsSync(path.join(BOOK, target))) { broken.push(`${rel}: ${href} (no file ${target})`); continue; }
    const frag = decodeURIComponent(url.hash.replace(/^#/, ''));
    if (frag && target.endsWith('.html') && !htmlIds(target).has(frag)) broken.push(`${rel}: ${href} (no id "${frag}" in ${target})`);
  }
  // The second package's name in the page's text, without the navigation
  // (the sidebar's and the previous/next links' entry for Appendix C)
  // In the guide nothing is set aside: it names no other package anywhere
  if (rel !== APPENDIX_C) {
    const text = await page.evaluate(guide => {
      const body = document.body.cloneNode(true);
      if (!guide) body.querySelectorAll('#quarto-sidebar, .page-navigation, #quarto-search-results, script, style').forEach(e => e.remove());
      else body.querySelectorAll('script, style').forEach(e => e.remove());
      return body.innerText;
    }, isGuide(rel));
    for (const line of text.split('\n')) if (NAME.test(line)) nameHits.push(`web ${rel}: ${line.trim().slice(0, 160)}`);
  }
  // An unresolved cross-reference, which Quarto prints as ?@sec-... (check 10)
  {
    const text = await page.evaluate(() => document.body.innerText);
    for (const line of text.split('\n')) if (/\?@(sec|fig|tbl)-/.test(line)) unresolved.push(`${rel}: ${line.trim().slice(0, 160)}`);
  }
  // axe, as Quarto's axe-check.js runs it
  await page.addScriptTag({ path: AXE });
  const v = await page.evaluate(async () => {
    const r = await window.axe.run({ exclude: ['[data-tabster-dummy]'] }, { preload: { assets: ['cssom'], timeout: 50000 } });
    return r.violations.map(x => ({ id: x.id, impact: x.impact, help: x.help, nodes: x.nodes.length, first: x.nodes[0]?.target?.join(' ') }));
  });
  axePages++;
  for (const x of v) axeViolations.push(`${rel}: ${x.id} (${x.impact}, ${x.nodes} node(s)): ${x.help}; first ${x.first}`);
  await page.close();
}
await browser.close();
server.close();

// 1. alt text: the web pages, and every shot of shots.yaml
const shotsYaml = fs.readFileSync(path.join(MANUAL, 'shots.yaml'), 'utf8');
const shotIds = [...shotsYaml.matchAll(/^  - id: *(\S+)/gm)].map(m => m[1]);
const shotBlocks = shotsYaml.split(/^  - id: */m).slice(1);
const shotsNoAlt = shotBlocks.filter(b => !/^    alt: *\S/m.test(b)).map(b => b.split('\n')[0].trim());
record('alt text', noAlt.length === 0 && shotsNoAlt.length === 0,
  `${images} images on ${pages.length} pages, ${noAlt.length} without alt text; ${shotIds.length} shots in shots.yaml, ${shotsNoAlt.length} without alt` +
  (noAlt.length ? ` | ${noAlt.join(' | ')}` : '') + (shotsNoAlt.length ? ` | shots: ${shotsNoAlt.join(', ')}` : ''));

// 2. internal links
record('internal links', broken.length === 0, `${internal} links inside the manual and the guide (${manualPages.length} and ${guidePages.length} pages), ${broken.length} broken${broken.length ? ' | ' + broken.join(' | ') : ''}`);

// 9. links to the manual's site, and the numbers of the guide's links to the manual
record('site links', siteBroken.length === 0, `${siteLinks} links to ${SITE}, checked against this build; ${siteBroken.length} broken${siteBroken.length ? ' | ' + siteBroken.join(' | ') : ''}`);
record('guide links to the manual', numberWrong.length === 0 && manualLinks > 0,
  `${manualLinks} links, each giving the number the manual shows; ${numberWrong.length} wrong${numberWrong.length ? ' | ' + numberWrong.slice(0, 30).join(' | ') : ''}`);

// 10. unresolved cross-references
record('cross-references', unresolved.length === 0, `${pages.length} pages, ${unresolved.length} unresolved${unresolved.length ? ' | ' + unresolved.slice(0, 20).join(' | ') : ''}`);

// 11. the site: the guide at the root, the redirects from the old /quick/
// and from reference/ to the manual's Preface
{
  const read = rel => { const f = path.join(BOOK, rel); return fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : ''; };
  const home = /id="sec-qs-about"/.test(read('index.html'));
  const quick = /http-equiv="refresh" content="0; url=\.\.\/"/.test(read(path.join('quick', 'index.html')));
  const ref = /index\.reference\.html/.test(read(path.join('reference', 'index.html'))) && htmlIds('reference/index.reference.html').has('sec-edition');
  const bad = [home ? '' : 'index.html is not the guide\'s home page', quick ? '' : 'quick/index.html does not redirect to the root',
    ref ? '' : 'reference/index.html does not redirect to the Preface (index.reference.html)'].filter(Boolean);
  record('site layout', bad.length === 0, bad.length ? bad.join(' | ') : 'the guide at the root; quick/index.html redirects to the root; reference/index.html redirects to reference/index.reference.html');
}

// 3. external links
async function probe(u) {
  const tryOne = async method => {
    const ac = new AbortController(); const t = setTimeout(() => ac.abort(), 20000);
    try {
      const r = await fetch(u, { method, redirect: 'follow', signal: ac.signal, headers: { 'User-Agent': 'Mozilla/5.0 (manual link check)' } });
      return { status: r.status, final: r.url };
    } catch (e) { return { status: 0, error: String(e.cause?.code ?? e.name ?? e) }; } finally { clearTimeout(t); }
  };
  let r = await tryOne('HEAD');
  if (r.status === 0 || r.status === 405 || r.status === 403 || r.status === 404 || r.status >= 500) r = await tryOne('GET');
  return r;
}
const extRows = [];
for (const [u, from] of [...external].sort()) {
  const r = await probe(u);
  const pending = PENDING.some(re => re.test(u));
  const ok = r.status > 0 && r.status < 400;
  extRows.push({ url: u, status: r.status, error: r.error ?? '', pending, from: [...from].join(' ') });
}
const extFailed = extRows.filter(r => !r.pending && !(r.status > 0 && r.status < 400));
const extPending = extRows.filter(r => r.pending);
record('external links', extFailed.length === 0,
  `${extRows.length} distinct addresses; ${extRows.length - extPending.length - extFailed.length} answered below 400; ${extPending.length} expected to wait for publishing` +
  (extFailed.length ? ` | failed: ${extFailed.map(r => `${r.url} (${r.status || r.error}; ${r.from})`).join(' | ')}` : ''));
for (const r of extPending) console.log(`  expected until publishing: ${r.url} -> ${r.status || r.error} (${r.from.split(' ').length} page(s))`);

// 4. veraPDF, PDF/UA-1: the manual's PDF and the guide's
for (const [label, pdf] of [['veraPDF PDF/UA-1', PDF], ['veraPDF PDF/UA-1 (guide)', GPDF]]) {
  const env = { ...process.env, PATH: path.join(JAVA, 'bin') + ';' + process.env.PATH, JAVA_HOME: JAVA };
  const r = spawnSync('cmd.exe', ['/d', '/s', '/c', `""${VERAPDF}" --flavour ua1 --format text "${pdf}""`], { env, encoding: 'utf8', windowsVerbatimArguments: true, maxBuffer: 64 << 20 });
  const out = (r.stdout ?? '') + (r.stderr ?? '');
  const pass = /^PASS\s/m.test(out) && !/^FAIL\s/m.test(out);
  record(label, pass, out.trim().split('\n').filter(l => /^(PASS|FAIL)\s/.test(l)).join(' | ') || out.trim().slice(0, 400));
}

// 5. axe, and requests to other hosts
record('axe', axeViolations.length === 0, `${axePages} pages, ${axeViolations.length} violation(s)${axeViolations.length ? ' | ' + axeViolations.join(' | ') : ''}`);
record('no request to another host', offHost.length === 0, `${offHost.length} request(s)${offHost.length ? ' | ' + offHost.slice(0, 20).join(' | ') : ''}`);

// 6. messages: through R with the manual's library (yaml, jsonlite)
{
  const code = [
    "cat <- jsonlite::fromJSON('manual/messages/catalog.json', simplifyVector = FALSE)$codes",
    "keys <- vapply(cat, function(x) paste(x$kind, x$code), '')",
    "ex <- yaml::read_yaml('manual/messages/explanations.yaml')",
    "empty <- names(ex)[!vapply(ex, function(e) is.character(e$explanation) && nzchar(trimws(paste(e$explanation, collapse = ''))), TRUE)]",
    "hasfix <- vapply(ex, function(e) !is.null(e$fix), TRUE)",
    "empty <- c(empty, paste0(names(ex)[hasfix & !vapply(ex, function(e) is.character(e$fix) && nzchar(trimws(paste(e$fix, collapse = ''))), TRUE)], ' (fix)'))",
    "empty <- empty[empty != ' (fix)']",
    "cat2 <- function(...) base::cat(..., sep = '')",
    "cat2('codes ', length(keys), '\\n', 'explanations ', length(ex), '\\n', 'fixes ', sum(hasfix), '\\n', 'missing ', paste(setdiff(keys, names(ex)), collapse = ', '), '\\n',",
    "  'orphaned ', paste(setdiff(names(ex), keys), collapse = ', '), '\\n', 'empty ', paste(empty, collapse = ', '), '\\n')"].join('\n');
  const rdir = fs.mkdtempSync(path.join(process.env.TEMP ?? ROOT, 'rmcheck-'));
  fs.writeFileSync(path.join(rdir, 'messages.R'), code);
  const r = spawnSync(RSCRIPT, ['--vanilla', path.join(rdir, 'messages.R')], { cwd: ROOT, env: { ...process.env, R_LIBS: RLIB }, encoding: 'utf8' });
  fs.rmSync(rdir, { recursive: true, force: true });
  const o = Object.fromEntries((r.stdout ?? '').trim().split('\n').map(l => { const i = l.indexOf(' '); return [l.slice(0, i), l.slice(i + 1).trim()]; }));
  const pass = r.status === 0 && o.codes && o.codes === o.explanations && !o.missing && !o.orphaned && !o.empty;
  record('messages', !!pass, r.status === 0 ? `${o.codes} codes, ${o.explanations} explanations, ${o.fixes} with a fix; missing: ${o.missing || 'none'}; orphaned: ${o.orphaned || 'none'}; empty: ${o.empty || 'none'}`
    : `R failed: ${(r.stderr ?? '').trim().slice(0, 400)}`);
}

// 7. the second package's name outside Appendix C: the PDF's text and the sources
{
  const txt = execFileSync(PDFTOTEXT, ['-enc', 'UTF-8', PDF, '-'], { encoding: 'utf8', maxBuffer: 256 << 20 });
  const pdfPages = txt.split('\f');
  const isLine = (p, s) => p.split('\n').some(l => l.trim() === s);
  const start = pdfPages.findIndex(p => isLine(p, 'C ' + TITLE_C));
  const end = pdfPages.findIndex((p, i) => i > start && /^D\s+\S/m.test(p) && p.split('\n').some(l => /^D\s+[A-Z]/.test(l.trim())));
  if (start < 0 || end < 0) record('one appendix (PDF)', false, `Appendix C's pages not found (start ${start + 1}, end ${end + 1})`);
  else {
    pdfPages.forEach((p, i) => {
      if (i >= start && i < end) return;
      // the contents entry: the appendix's title followed by its dot leaders
      const t = p.split(TITLE_C + ' . .').join('');
      for (const line of t.split('\n')) if (NAME.test(line)) nameHits.push(`PDF page ${i + 1}: ${line.trim().slice(0, 160)}`);
    });
  }
  // The guide's PDF, all of it (MD-23: the guide names no other package)
  const gtxt = execFileSync(PDFTOTEXT, ['-enc', 'UTF-8', GPDF, '-'], { encoding: 'utf8', maxBuffer: 256 << 20 });
  const gPages = gtxt.split('\f');
  gPages.forEach((p, i) => { for (const line of p.split('\n')) if (NAME.test(line)) nameHits.push(`guide PDF page ${i + 1}: ${line.trim().slice(0, 160)}`); });
  record('guide PDF', gPages.length - 1 > 0, `${gPages.length - 1} pages`);
  const tracked = execFileSync('git', ['-C', ROOT, 'ls-files', '-co', '--exclude-standard', 'manual'], { encoding: 'utf8' }).trim().split('\n');
  const self = path.relative(ROOT, fileURLToPath(import.meta.url)).replace(/\\/g, '/');
  const textual = /\.(qmd|R|ya?ml|json|md|scss|typ|lua|ps1|csv|mjs|js|css|txt)$/i;
  let scanned = 0;
  for (const f of tracked) {
    if (!textual.test(f) || f === 'manual/chapters/c-stata.qmd' || f === self) continue;
    scanned++;
    fs.readFileSync(path.join(ROOT, f), 'utf8').split('\n').forEach((l, k) => {
      // the book's chapter list names Appendix C's file: the navigation's entry
      if (f === 'manual/_quarto-manual.yml' && l.trim() === '- chapters/c-' + 's' + 'tata.qmd') return;
      if (NAME.test(l)) nameHits.push(`source ${f}:${k + 1}: ${l.trim().slice(0, 160)}`);
    });
  }
  record('one appendix', start >= 0 && end >= 0 && nameHits.length === 0,
    `${manualPages.length - 1} manual web pages besides Appendix C and ${guidePages.length} guide pages, manual PDF pages outside ${start + 1} to ${end} of ${pdfPages.length - 1}, the guide's PDF (${gPages.length - 1} pages) whole, ${scanned} source files: ${nameHits.length} hit(s)` +
    (nameHits.length ? ' | ' + nameHits.slice(0, 30).join(' | ') : ''));
}

// 8. the citation's version
{
  const cff = fs.readFileSync(path.join(ROOT, 'CITATION.cff'), 'utf8').match(/^version:\s*"?([^"\s]+)"?\s*$/m)?.[1];
  const desc = fs.readFileSync(path.join(ROOT, 'DESCRIPTION'), 'utf8').match(/^Version:\s*(\S+)/m)?.[1];
  const cmp = (a, b) => { const x = a.split('.').map(Number), y = b.split('.').map(Number); for (let i = 0; i < 3; i++) if ((x[i] ?? 0) !== (y[i] ?? 0)) return (x[i] ?? 0) - (y[i] ?? 0); return 0; };
  const c = cff && desc ? cmp(cff, desc) : NaN;
  record('citation version', c >= 0, `CITATION.cff ${cff}, DESCRIPTION ${desc}${c > 0 ? ' (expected until release step 1 sets DESCRIPTION\'s version)' : c === 0 ? '' : ' (CITATION.cff is behind)'}`);
}

if (OUT) {
  fs.mkdirSync(OUT, { recursive: true });
  fs.writeFileSync(path.join(OUT, 'check_build.json'), JSON.stringify({ book: BOOK, results, external: extRows }, null, 1));
}
const failed = results.filter(r => !r.pass);
console.log(failed.length ? `BUILD CHECKS FAILED: ${failed.map(r => r.check).join(', ')}` : 'BUILD CHECKS PASSED');
process.exit(failed.length ? 1 : 0);
