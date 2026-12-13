'use strict';

// Runs the offline Lua suites (tests/*.test.lua) in the client stand-in (tests/harness, LuaJIT = Lua 5.1 as
// the game) for Retail and Forever through both TOCs, and syntax-checks every Lua file of the addon.
// Skipped when LuaJIT is not installed.

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const root = path.join(__dirname, '..');
const addon = path.join(root, 'addons', 'BanzaiSland');
const runner = path.join(__dirname, 'harness', 'run.lua');
const luajit = process.env.LUAJIT || 'luajit';
const hasLua = spawnSync(luajit, ['-v'], { encoding: 'utf8' }).status === 0;

function luaFiles(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...luaFiles(full));
    else if (entry.name.endsWith('.lua')) out.push(full);
  }
  return out;
}

function run(toc, flavor, island, suite) {
  const result = spawnSync(luajit, [runner, addon, path.join(addon, toc), flavor, island, path.join(__dirname, suite)],
    { cwd: root, encoding: 'utf8' });
  const output = `${result.stdout}${result.stderr}`;
  assert.equal(result.status, 0, output);
  assert.match(output, / passed, 0 failed /);
}

test('every addon Lua file compiles', { skip: !hasLua && 'LuaJIT not installed' }, () => {
  const files = luaFiles(addon);
  assert.ok(files.length > 50);
  for (const file of files) {
    // compile only (loadfile does not run the chunk); a JSON string is a valid Lua string literal here
    const result = spawnSync(luajit, ['-e', `assert(loadfile(${JSON.stringify(file)}))`], { encoding: 'utf8' });
    assert.equal(result.status, 0, `${file}: ${result.stderr}`);
  }
});

for (const toc of ['BanzaiSland_Mainline.toc', 'BanzaiSland.toc']) {
  for (const flavor of ['retail', 'forever']) {
    test(`${toc} on ${flavor}: upgrade from 1.0.1`, { skip: !hasLua && 'LuaJIT not installed' },
      () => run(toc, flavor, '0', 'upgrade.test.lua'));
    test(`${toc} on ${flavor}: BANZAI UI notice and version guard`, { skip: !hasLua && 'LuaJIT not installed' },
      () => run(toc, flavor, '0', 'bundle.test.lua'));
    test(`${toc} on ${flavor}: Island guard`, { skip: !hasLua && 'LuaJIT not installed' },
      () => run(toc, flavor, '1', 'guard.test.lua'));
  }
}
