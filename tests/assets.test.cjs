const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const { fixtureAssets } = require('./helpers.cjs');
const { verifyAssets, MODEL } = require('../server/assets.cjs');

test('missing assets are rejected, never downloaded at runtime', async () => {
  await assert.rejects(verifyAssets('/nonexistent-zenvora-assets'), /not installed/);
});
test('complete local inventory passes integrity verification', async t => {
  const { root } = await fixtureAssets(t);
  assert.ok((await verifyAssets(root)).executable.endsWith(process.platform === 'win32' ? '.exe' : 'llama-server'));
});
test('wrong OS/architecture is rejected', async t => {
  const { root } = await fixtureAssets(t);
  await assert.rejects(verifyAssets(root, { arch: 'unsupported' }), /not for/);
});
test('corrupt model content fails SHA-256 verification', async t => {
  const { root } = await fixtureAssets(t);
  const file = await fs.open(path.join(root, 'models', MODEL), 'r+');
  await file.write(Buffer.from('bad'), 0, 3, 8); await file.close();
  await assert.rejects(verifyAssets(root), /Checksum mismatch/);
});
test('LFS pointers or small placeholder GGUFs are rejected', async t => {
  const { root, manifest, writeManifest } = await fixtureAssets(t);
  await fs.writeFile(path.join(root, 'models', MODEL), 'GGUF');
  manifest.files.find(entry => entry.path.endsWith(MODEL)).size = 4;
  await writeManifest();
  await assert.rejects(verifyAssets(root), /Invalid GGUF/);
});
test('manifest cannot reference files outside the resource directory', async t => {
  const { root, manifest, writeManifest } = await fixtureAssets(t);
  manifest.files.push({ path: '../secret', size: 1, sha256: 'a'.repeat(64) }); await writeManifest();
  await assert.rejects(verifyAssets(root), /Unsafe/);
});
test('a missing shared library fails integrity verification', async t => {
  const { root, manifest, writeManifest } = await fixtureAssets(t);
  manifest.files.push({ path: 'bin/libllama.so', size: 1, sha256: 'a'.repeat(64) }); await writeManifest();
  await assert.rejects(verifyAssets(root), /Missing or incomplete/);
});
