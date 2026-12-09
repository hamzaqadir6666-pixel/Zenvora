// Real inference only. Never uses a mock and fails if assets/model output are missing.
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const { createApp } = require('../server/app.cjs');
const { verifyAssets } = require('../server/assets.cjs');
(async () => {
  const isolated = process.argv.includes('--require-isolated-network');
  if (isolated) {
    assert.equal(process.platform, 'linux', 'Network namespace check is Linux-only.');
    const interfaces = Object.keys(require('node:os').networkInterfaces()).sort();
    assert.deepEqual(interfaces, ['lo'], 'Offline verification requires a fresh network namespace containing only loopback.');
    const devices = (await fs.readFile('/proc/net/dev', 'utf8')).split('\n').slice(2).filter(line => line.includes(':')).map(line => line.split(':')[0].trim());
    assert.deepEqual(devices, ['lo'], 'Non-loopback network devices must not exist, including down interfaces.');
  }
  await verifyAssets(path.join(__dirname, '..', 'resources'));
  const { readCompletion } = await import('../ui/stream.mjs');
  const app = await createApp();
  try {
    await app.engine.start();
    assert.equal(app.engine.status().state, 'ready', app.engine.status().detail);
    const bytes = await fs.readFile(path.join(__dirname, '..', 'ui', 'assets', 'sample-fruit.jpg'));
    const result = await fetch(app.url + '/api/chat', {
      method: 'POST', signal: AbortSignal.timeout(180000),
      headers: { 'Content-Type': 'application/json', 'X-Zenvora-Token': app.token },
      body: JSON.stringify({ prompt: 'Describe the image briefly.', image: `data:image/jpeg;base64,${bytes.toString('base64')}`, maxTokens: 128 })
    });
    assert.equal(result.status, 200, `Local inference failed: ${result.status}`);
    let answer = '';
    await readCompletion(result, delta => { answer += delta; });
    assert.ok(answer.trim().length > 5, 'The real vision model returned no meaningful text.');
    console.log('Actual SmolVLM response:', answer.trim());
    console.log(isolated ? 'PASS: real model → loopback HTTP → sample image → streamed output, with all non-loopback networking unavailable.' : 'PASS: real local model inference. Network isolation was NOT enforced; use scripts/test-offline-linux.sh for the air-gap check.');
  } catch (error) {
    if (process.env.GITHUB_ACTIONS === 'true') {
      const diagnostic = `${error.message}\n${(app.engine.log || '').slice(-2500)}`.replaceAll(app.engine.key, '[redacted]');
      const escaped = diagnostic.replaceAll('%', '%25').replaceAll('\r', '%0D').replaceAll('\n', '%0A');
      console.log(`::error title=Real inference failed::${escaped}`);
    }
    throw error;
  } finally { await app.close(); }
})().catch(error => { console.error(`Offline smoke test FAILED: ${error.message}`); process.exitCode = 1; });
