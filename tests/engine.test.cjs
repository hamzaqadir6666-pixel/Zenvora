const { test } = require('node:test');
const assert = require('node:assert/strict');
const net = require('node:net');
const { once } = require('node:events');
const { fixtureAssets } = require('./helpers.cjs');
const { Engine, checkPort } = require('../server/engine.cjs');
async function freePort() {
  const server = net.createServer().listen(0, '127.0.0.1'); await once(server, 'listening');
  const port = server.address().port; await new Promise(resolve => server.close(resolve)); return port;
}
test('engine missing assets reports unavailable and never launches a child', async () => {
  const engine = new Engine('/missing-assets');
  await engine.start(); assert.equal(engine.status().state, 'unavailable'); assert.equal(engine.child, undefined);
  await engine.stop();
});
test('engine rejects a busy loopback port instead of attaching to an unknown server', async t => {
  const server = net.createServer().listen(0, '127.0.0.1'); await once(server, 'listening');
  t.after(() => new Promise(resolve => server.close(resolve)));
  await assert.rejects(checkPort(server.address().port), /already in use/);
});
test('fixture child is authenticated, becomes ready, and is reaped on app shutdown', { skip: process.platform === 'win32' }, async t => {
  const { root } = await fixtureAssets(t);
  const engine = new Engine(root, { port: await freePort(), startupTimeout: 10000 });
  t.after(() => engine.stop());
  await engine.start(); assert.equal(engine.status().state, 'ready');
  assert.match(engine.status().detail, /100% Offline Mode/);
  const response = await engine.complete({}, AbortSignal.timeout(2000));
  assert.match(await response.text(), /PROTOCOL FIXTURE ONLY/);
  const child = engine.child;
  await engine.stop(); assert.notEqual(child.exitCode, null); assert.equal(engine.status().state, 'stopped');
});
test('stopping while asset checks are in progress cannot orphan a child', async t => {
  const { root } = await fixtureAssets(t);
  const engine = new Engine(root, { port: await freePort() });
  const start = engine.start(); await engine.stop(); await start;
  assert.equal(engine.child, undefined); assert.equal(engine.status().state, 'stopped');
});
test('a runtime launch permission error fails cleanly without hanging', { skip: process.platform === 'win32' }, async t => {
  const fs = require('node:fs/promises'); const path = require('node:path');
  const { root } = await fixtureAssets(t);
  await fs.chmod(path.join(root, 'bin', 'llama-server'), 0o644);
  const engine = new Engine(root, { port: await freePort(), startupTimeout: 2000 });
  await engine.start();
  assert.equal(engine.status().state, 'unavailable');
  assert.match(engine.status().detail, /Unable to launch/);
  await engine.stop();
});
test('initialization timeout terminates a hung child and never shows ready', { skip: process.platform === 'win32' }, async t => {
  const fs = require('node:fs/promises'); const path = require('node:path'); const crypto = require('node:crypto');
  const { root, manifest, writeManifest } = await fixtureAssets(t);
  const script = `#!${process.execPath}\nsetInterval(()=>{},1000);\n`;
  await fs.writeFile(path.join(root, 'bin', 'llama-server'), script, { mode: 0o755 });
  const entry = manifest.files.find(file => file.path === 'bin/llama-server');
  entry.size = Buffer.byteLength(script); entry.sha256 = crypto.createHash('sha256').update(script).digest('hex');
  await writeManifest();
  const engine = new Engine(root, { port: await freePort(), startupTimeout: 300 });
  t.after(() => engine.stop());
  await engine.start(); assert.equal(engine.status().state, 'unavailable');
  assert.match(engine.status().detail, /did not initialize/);
  assert.notEqual(engine.child.exitCode ?? engine.child.signalCode, null);
});
test('advertised model alias cannot mark an engine ready while health still reports loading', { skip: process.platform === 'win32' }, async t => {
  const { setTimeout: delay } = require('node:timers/promises');
  const { root } = await fixtureAssets(t, { healthDelay: 1200 });
  const engine = new Engine(root, { port: await freePort(), startupTimeout: 5000 });
  t.after(() => engine.stop());
  const started = engine.start();
  await delay(600);
  assert.equal(engine.status().state, 'starting');
  await started;
  assert.equal(engine.status().state, 'ready');
});
