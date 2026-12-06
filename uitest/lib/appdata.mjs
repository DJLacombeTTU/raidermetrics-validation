// lib/appdata.mjs
//
// Snapshot and restore of jamovi's per-user folder, %APPDATA%\jamovi, which
// every series shares. Before a run the suite copies every file outside the
// modules folder (settings.json with the Recent list, the remembered Data
// Library folder and the syntax-mode preference, and Electron's own state
// and caches) to a snapshot folder outside the repository. After the run it
// puts those files back, deletes files the run added, and confirms the tree
// matches the snapshot byte for byte (SHA-256 of every file). The modules
// folder is never written: it is only hashed before and after, to report
// whether anything else changed it.

import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

export const APPDATA_JAMOVI = path.join(process.env.APPDATA, 'jamovi');
const MODULES = 'modules';

function walk(root, skipTop) {
  const files = [], dirs = [];
  const visit = rel => {
    for (const e of fs.readdirSync(path.join(root, rel), { withFileTypes: true })) {
      const r = rel ? path.join(rel, e.name) : e.name;
      if (!rel && skipTop && e.name === skipTop) continue;
      if (e.isDirectory()) { dirs.push(r); visit(r); } else if (e.isFile()) files.push(r);
    }
  };
  visit('');
  return { files, dirs };
}

const sha = file => createHash('sha256').update(fs.readFileSync(file)).digest('hex');

function hashTree(root, files) {
  const out = {};
  for (const f of files) out[f] = sha(path.join(root, f));
  return out;
}

export function hashModules() {
  const root = path.join(APPDATA_JAMOVI, MODULES);
  if (!fs.existsSync(root)) return {};
  return hashTree(root, walk(root).files);
}

// Copy everything outside modules/ to <dir>/files and record its hashes
export function snapshot(dir) {
  const { files, dirs } = walk(APPDATA_JAMOVI, MODULES);
  const dest = path.join(dir, 'files');
  fs.mkdirSync(dest, { recursive: true });
  for (const d of dirs) fs.mkdirSync(path.join(dest, d), { recursive: true });
  for (const f of files) fs.copyFileSync(path.join(APPDATA_JAMOVI, f), path.join(dest, f));
  const manifest = { root: APPDATA_JAMOVI, files: hashTree(APPDATA_JAMOVI, files), dirs, modules: hashModules(), taken: new Date().toISOString() };
  fs.writeFileSync(path.join(dir, 'manifest.json'), JSON.stringify(manifest, null, 1));
  return manifest;
}

// Put the snapshot back outside modules/, then compare byte for byte
export function restore(dir) {
  const manifest = JSON.parse(fs.readFileSync(path.join(dir, 'manifest.json'), 'utf8'));
  const src = path.join(dir, 'files');
  const now = walk(APPDATA_JAMOVI, MODULES);
  let removed = 0, written = 0;
  for (const f of now.files) {
    if (!(f in manifest.files)) { fs.rmSync(path.join(APPDATA_JAMOVI, f), { force: true }); removed++; }
  }
  for (const d of now.dirs.filter(d => !manifest.dirs.includes(d)).sort((a, b) => b.length - a.length))
    fs.rmSync(path.join(APPDATA_JAMOVI, d), { recursive: true, force: true });
  for (const d of manifest.dirs) fs.mkdirSync(path.join(APPDATA_JAMOVI, d), { recursive: true });
  for (const [f, h] of Object.entries(manifest.files)) {
    const target = path.join(APPDATA_JAMOVI, f);
    if (!fs.existsSync(target) || sha(target) !== h) { fs.copyFileSync(path.join(src, f), target); written++; }
  }
  return { removed, written, ...verify(manifest) };
}

export function verify(manifest) {
  const now = walk(APPDATA_JAMOVI, MODULES);
  const hashes = hashTree(APPDATA_JAMOVI, now.files);
  const differ = [];
  for (const [f, h] of Object.entries(manifest.files)) if (hashes[f] !== h) differ.push(f);
  for (const f of now.files) if (!(f in manifest.files)) differ.push(f + ' (added)');
  const dirsDiffer = now.dirs.filter(d => !manifest.dirs.includes(d)).concat(manifest.dirs.filter(d => !now.dirs.includes(d)));
  const modulesNow = hashModules();
  const modulesChanged = Object.keys({ ...modulesNow, ...manifest.modules }).filter(f => modulesNow[f] !== manifest.modules[f]);
  return {
    files: Object.keys(manifest.files).length,
    identical: differ.length === 0 && dirsDiffer.length === 0,
    differ, dirsDiffer, modulesChanged,
  };
}
