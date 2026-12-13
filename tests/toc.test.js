'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const addon = path.join(__dirname, '..', 'addons', 'BanzaiSland');

function readToc(name) {
  const fields = {};
  const files = [];
  for (const raw of fs.readFileSync(path.join(addon, name), 'utf8').split(/\r?\n/)) {
    const line = raw.trim();
    const metadata = line.match(/^##\s*([^:]+):\s*(.*)$/);
    if (metadata) fields[metadata[1]] = metadata[2];
    else if (line && !line.startsWith('#')) files.push(line);
  }
  return { fields, files };
}

test('the selected Mainline TOC and fallback support Retail and Forever', () => {
  const mainline = readToc('BanzaiSland_Mainline.toc');
  const fallback = readToc('BanzaiSland.toc');
  for (const toc of [mainline, fallback]) {
    // Retail 12.1.7 and 12.1.5, Forever 1.60.1 (numeric sort)
    assert.deepEqual(toc.fields.Interface.split(',').map(s => Number(s.trim())).sort((x, y) => x - y),
      [16001, 120105, 120107]);
    assert.equal(toc.fields.Version, '1.1.0');
    assert.equal(toc.fields['X-Curse-Project-ID'], '1793377');
    assert.equal(toc.fields['X-Wago-ID'], undefined, 'Wago is retired');
    assert.equal(toc.fields['X-Website'], 'https://hardkorhpvp.cloud');
    assert.match(toc.fields.Notes, /included in BANZAI UI/);
    assert.equal(toc.fields.Dependencies, undefined);
    assert.equal(toc.fields.RequiredDeps, undefined);
    assert.equal(toc.fields.AllowLoadGameType, undefined);
    assert.equal(toc.fields.ExcludeLoadGameType, undefined);
    assert.equal(toc.fields.SavedVariables, 'BanzaiSlandDB');
    assert.equal(toc.fields.SavedVariablesPerCharacter, 'BanzaiSlandCharDB');
    for (const file of toc.files) {
      assert.ok(fs.statSync(path.join(addon, file)).isFile(), `missing TOC entry: ${file}`);
    }
  }
  assert.deepEqual(mainline.files, fallback.files);
  assert.ok(mainline.files.includes('FontBakeoff.lua'));
  // 1.1.0: the BANZAI UI notice loads last, after everything it uses
  assert.equal(mainline.files[mainline.files.length - 1], 'Bundle.lua');
});

test('the code fallback version matches the TOC version', () => {
  const guard = fs.readFileSync(path.join(addon, 'Guard.lua'), 'utf8');
  const fallback = guard.match(/GetAddOnMetadata\(ADDON, "Version"\)\) or "([^"]+)"/);
  assert.ok(fallback, 'fallback version not found in Guard.lua');
  assert.equal(fallback[1], readToc('BanzaiSland_Mainline.toc').fields.Version);
});

test('the release workflow publishes to GitHub and CurseForge only', () => {
  const workflow = fs.readFileSync(path.join(__dirname, '..', '.github', 'workflows', 'release.yml'), 'utf8');
  assert.doesNotMatch(workflow, /WAGO_API_TOKEN/);
  assert.match(workflow, /CF_API_TOKEN: \$\{\{ secrets\.CF_API_KEY \}\}/);
  assert.match(workflow, /GITHUB_OAUTH: \$\{\{ secrets\.GITHUB_TOKEN \}\}/);
});
