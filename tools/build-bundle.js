#!/usr/bin/env node
'use strict';

// Local build of BanzaiSland from the COMMITTED addon folder (HEAD:addons/BanzaiSland, LF line endings, as the
// GitHub/CurseForge packager sees it):
//
//   dist/BanzaiSland-<version>.zip                 one `BanzaiSland` folder at the ZIP root
//   dist/BanzaiSland-<version>.zip.sha256
//   dist/bundle/BanzaiSland/                       the addon folder, ready for the BANZAI UI editions to vendor
//   dist/bundle/banzaisland-bundle-manifest.json   every file with size and SHA-256, the source commit, the zip hash
//
//   node tools/build-bundle.js                     build (refuses when addons/BanzaiSland has uncommitted changes)
//   node tools/build-bundle.js --verify <folder> [manifest]
//                                                  check a vendored BanzaiSland folder against a manifest
//
// Publishes nothing and writes nothing outside dist/.

const { execFileSync } = require('node:child_process');
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..');
const ADDON_PATH = 'addons/BanzaiSland';
const FOLDER = 'BanzaiSland';
const dist = path.join(root, 'dist');
const bundleDir = path.join(dist, 'bundle');
const manifestPath = path.join(bundleDir, 'banzaisland-bundle-manifest.json');

function git(args, options = {}) {
  return execFileSync('git', ['-c', 'core.autocrlf=false', '-c', 'core.quotepath=off', ...args],
    { cwd: root, maxBuffer: 256 * 1024 * 1024, ...options });
}
const sha256 = buf => crypto.createHash('sha256').update(buf).digest('hex');

function tocFields(text) {
  const fields = {};
  for (const raw of text.split(/\r?\n/)) {
    const m = raw.trim().match(/^##\s*([^:]+):\s*(.*)$/);
    if (m) fields[m[1]] = m[2];
  }
  return fields;
}

function listFiles(dir, base = dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...listFiles(full, base));
    else out.push(path.relative(base, full).split(path.sep).join('/'));
  }
  return out.sort();
}

function verify(folder, manifestFile) {
  const manifest = JSON.parse(fs.readFileSync(manifestFile, 'utf8'));
  const expected = new Map(manifest.files.map(f => [f.path.replace(/^BanzaiSland\//, ''), f]));
  const actual = listFiles(folder);
  const problems = [];
  for (const rel of actual) {
    const want = expected.get(rel);
    if (!want) { problems.push(`extra file: ${rel}`); continue; }
    const buf = fs.readFileSync(path.join(folder, rel));
    if (buf.length !== want.bytes || sha256(buf) !== want.sha256) problems.push(`changed: ${rel}`);
  }
  for (const rel of expected.keys()) if (!actual.includes(rel)) problems.push(`missing: ${rel}`);
  if (problems.length) {
    console.error(`${folder} does NOT match BanzaiSland ${manifest.version} (${manifest.source.commit}):`);
    for (const p of problems) console.error(`  ${p}`);
    process.exit(1);
  }
  console.log(`${folder} matches BanzaiSland ${manifest.version} (${manifest.source.commit}): ${actual.length} files`);
}

function build() {
  const dirty = git(['status', '--porcelain', '--', ADDON_PATH]).toString().trim();
  if (dirty) {
    console.error(`Refusing to build: ${ADDON_PATH} has uncommitted changes (the build uses the committed tree):\n${dirty}`);
    process.exit(1);
  }
  const commit = git(['rev-parse', 'HEAD']).toString().trim();
  const commitDate = git(['show', '-s', '--format=%cI', 'HEAD']).toString().trim();
  const branch = git(['rev-parse', '--abbrev-ref', 'HEAD']).toString().trim();

  const mainline = tocFields(git(['show', `HEAD:${ADDON_PATH}/BanzaiSland_Mainline.toc`]).toString());
  const fallback = tocFields(git(['show', `HEAD:${ADDON_PATH}/BanzaiSland.toc`]).toString());
  const version = mainline.Version;
  if (!version || version !== fallback.Version) throw new Error(`TOC versions differ or are missing: ${mainline.Version} / ${fallback.Version}`);

  // the addon files of the commit: mode, type, blob id, path
  const entries = git(['ls-tree', '-r', '-z', 'HEAD', '--', ADDON_PATH]).toString().split('\0').filter(Boolean)
    .map(line => { const [meta, file] = line.split('\t'); const [, type, id] = meta.split(' '); return { type, id, file }; })
    .filter(e => e.type === 'blob')
    .map(e => ({ id: e.id, rel: e.file.slice(ADDON_PATH.length + 1) }))
    .sort((a, b) => (a.rel < b.rel ? -1 : a.rel > b.rel ? 1 : 0));

  fs.mkdirSync(dist, { recursive: true });
  fs.rmSync(bundleDir, { recursive: true, force: true });
  const target = path.join(bundleDir, FOLDER);
  const files = [];
  let totalBytes = 0;
  for (const e of entries) {
    const buf = git(['cat-file', 'blob', e.id]);
    const out = path.join(target, ...e.rel.split('/'));
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out, buf);
    files.push({ path: `${FOLDER}/${e.rel}`, bytes: buf.length, sha256: sha256(buf) });
    totalBytes += buf.length;
  }

  // the zip: git's own archive of the same tree. A sub-tree has no time of its own (git would stamp the current
  // time), so the entries get the commit time: the same commit always gives the same zip.
  const zipName = `${FOLDER}-${version}.zip`;
  const zipPath = path.join(dist, zipName);
  fs.rmSync(zipPath, { force: true });
  git(['archive', '--format=zip', `--mtime=${commitDate}`, `--prefix=${FOLDER}/`, '-o', zipPath, `HEAD:${ADDON_PATH}`]);
  const zipBuf = fs.readFileSync(zipPath);
  const zipSha = sha256(zipBuf);
  fs.writeFileSync(`${zipPath}.sha256`, `${zipSha}  ${zipName}\n`);

  const treeSha256 = sha256(files.map(f => `${f.sha256}  ${f.path}\n`).join(''));
  const list = value => (value || '').split(',').map(s => s.trim()).filter(Boolean);
  const manifest = {
    name: 'BanzaiSland',
    folder: FOLDER,
    version,
    purpose: 'Bundle-ready BanzaiSland addon folder for the BANZAI UI editions (ElvUI 1.6.0, EllesmereUI 1.2.0). Vendor dist/bundle/BanzaiSland/ unchanged; check it with: node tools/build-bundle.js --verify <vendored BanzaiSland folder> <this manifest>.',
    source: {
      repository: 'https://github.com/HardkorhPVP/BanzaiSland',
      path: ADDON_PATH,
      branch,
      commit,
      commitDate,
    },
    interfaces: {
      'BanzaiSland_Mainline.toc': list(mainline.Interface).map(Number),
      'BanzaiSland.toc': list(fallback.Interface).map(Number),
    },
    savedVariables: list(mainline.SavedVariables),
    savedVariablesPerCharacter: list(mainline.SavedVariablesPerCharacter),
    curseProjectId: mainline['X-Curse-Project-ID'] || null,
    website: mainline['X-Website'] || null,
    api: {
      addonVersion: 'BanzaiSlandAPI.addonVersion / GetAddonVersion() / IsAddonVersionAtLeast(v)',
      extensionApiVersion: 1,
      runningCopyMarker: 'BanzaiSlandLoaded = { addon, version }',
    },
    zip: { file: zipName, bytes: zipBuf.length, sha256: zipSha },
    fileCount: files.length,
    totalBytes,
    treeSha256,
    treeSha256Rule: 'sha256 of the concatenated lines "<file sha256>  <path>\\n" in the order of files[]',
    files,
  };
  fs.writeFileSync(manifestPath, `${JSON.stringify(manifest, null, 2)}\n`);

  console.log(`BanzaiSland ${version} from ${commit} (${branch})`);
  console.log(`zip      ${path.relative(root, zipPath)}  ${zipBuf.length} bytes  sha256 ${zipSha}`);
  console.log(`bundle   ${path.relative(root, target)}  ${files.length} files  ${totalBytes} bytes  tree ${treeSha256}`);
  console.log(`manifest ${path.relative(root, manifestPath)}`);
}

const args = process.argv.slice(2);
if (args[0] === '--verify') {
  if (!args[1]) { console.error('usage: node tools/build-bundle.js --verify <folder> [manifest]'); process.exit(2); }
  verify(path.resolve(args[1]), path.resolve(args[2] || manifestPath));
} else {
  build();
}
