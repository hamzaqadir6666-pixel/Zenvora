const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { createApp, validateInput } = require('../server/app.cjs');
const { fakeEngine } = require('./helpers.cjs');
const image = `data:image/jpeg;base64,${fs.readFileSync(path.join(__dirname, '..', 'ui/assets/sample-fruit.jpg')).toString('base64')}`;
async function setup(t, engine = fakeEngine()) {
  const app = await createApp({ engine });
  t.after(() => app.close());
  return { app, engine, request: (route, options = {}) => fetch(app.url + route, { ...options, headers: { 'X-Zenvora-Token': app.token, ...options.headers } }), chat: data => fetch(app.url + '/api/chat', { method: 'POST', headers: { 'X-Zenvora-Token': app.token, 'Content-Type': 'application/json' }, body: JSON.stringify(data) }) };
}
test('page serves bundled fonts, image, JS and strict offline CSP', async t => {
  const { request, app } = await setup(t);
  const page = await request('/'); const text = await page.text();
  assert.match(text, new RegExp(app.token)); assert.ok(!text.includes('__SESSION_TOKEN__'));
  assert.match(page.headers.get('content-security-policy'), /connect-src 'self'/);
  for (const asset of ['/assets/inter.woff2', '/assets/sample-fruit.jpg', '/app.js', '/stream.mjs', '/style.css']) assert.equal((await request(asset)).status, 200);
  assert.match((await request('/stream.mjs')).headers.get('content-type'), /javascript/);
});
test('API requests require a per-launch secret', async t => {
  const { app, request } = await setup(t);
  assert.equal((await fetch(app.url + '/api/status')).status, 403);
  assert.equal((await request('/api/status')).status, 200);
});
test('cross-origin requests are rejected even with a secret', async t => {
  const { request } = await setup(t);
  assert.equal((await request('/api/status', { headers: { Origin: 'https://untrusted.example' } })).status, 403);
});
test('real sample image is sent with validated custom prompt and streamed through local adapter', async t => {
  const { chat, engine } = await setup(t);
  const response = await chat({ image, prompt: ' What fruit is visible? ', maxTokens: 128 });
  assert.equal(response.status, 200);
  assert.match(await response.text(), /PROTOCOL FIXTURE ONLY/);
  assert.equal(engine.requests[0].messages[0].content[0].image_url.url, image);
  assert.equal(engine.requests[0].messages[0].content[1].text, 'What fruit is visible?');
  assert.equal(engine.requests[0].stream, true);
});
test('unavailable model returns 503, no simulated inference', async t => {
  const { chat, engine } = await setup(t, fakeEngine('unavailable'));
  assert.equal((await chat({ image, prompt: 'Describe' })).status, 503);
  assert.equal(engine.requests.length, 0);
});
test('input validation rejects URLs, spoofed media, invalid prompts and generation settings', () => {
  for (const input of [
    { image: 'https://external.example/image.jpg', prompt: 'Describe' },
    { image: 'data:image/png;base64,aGVsbG8=', prompt: 'Describe' },
    { image, prompt: '' }, { image, prompt: 'x'.repeat(4001) },
    { image, prompt: 'Describe', maxTokens: 10000 }, { image, prompt: 'Describe', maxTokens: '384' }
  ]) assert.throws(() => validateInput(input));
});
test('invalid content type and JSON yield useful errors', async t => {
  const { request } = await setup(t);
  assert.equal((await request('/api/chat', { method: 'POST', body: '{}' })).status, 415);
  assert.equal((await request('/api/chat', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{' })).status, 400);
});
test('engine errors are surfaced without exposing engine logs', async t => {
  const engine = fakeEngine(); engine.complete = async () => new Response('sensitive debug data', { status: 500 });
  const { chat } = await setup(t, engine);
  const result = await chat({ image, prompt: 'Describe' });
  assert.equal(result.status, 502);
  assert.ok(!(await result.text()).includes('sensitive'));
});
test('concurrent inference is serialized and client cancellation reaches engine', async t => {
  const engine = fakeEngine();
  let activeSignal;
  engine.complete = async (body, signal) => {
    activeSignal = signal;
    const encoder = new TextEncoder();
    return new Response(new ReadableStream({ start(controller) {
      controller.enqueue(encoder.encode('data: {"choices":[{"delta":{"content":"fixture"}}]}\n\n'));
      signal.addEventListener('abort', () => controller.error(new DOMException('Aborted', 'AbortError')), { once: true });
    } }));
  };
  const { chat, app } = await setup(t, engine);
  const abort = new AbortController();
  const first = await fetch(app.url + '/api/chat', { method: 'POST', headers: { 'X-Zenvora-Token': app.token, 'Content-Type': 'application/json' }, body: JSON.stringify({ image, prompt: 'One' }), signal: abort.signal });
  assert.equal(first.status, 200);
  assert.equal((await chat({ image, prompt: 'Two' })).status, 409);
  const aborted = new Promise(resolve => activeSignal.addEventListener('abort', resolve, { once: true }));
  abort.abort(); await aborted;
  assert.equal(activeSignal.aborted, true);
});
test('closing the app shuts down its engine', async t => {
  const { app, engine } = await setup(t);
  await app.close(); assert.equal(engine.stopped, true);
});
test('unknown Host is rejected to prevent DNS rebinding to loopback', async t => {
  const { app } = await setup(t);
  const status = await new Promise((resolve, reject) => {
    require('node:http').get(app.url, { headers: { Host: 'malicious.example' } }, response => { response.resume(); resolve(response.statusCode); }).on('error', reject);
  });
  assert.equal(status, 403);
});
