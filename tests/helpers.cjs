const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const crypto = require('node:crypto');
const { MODEL, PROJECTOR } = require('../server/assets.cjs');

// A clearly identified protocol fixture, NOT a vision model or production inference fallback.
async function fixtureAssets(t, { runtime = true, healthDelay = 0 } = {}) {
  const root = await fs.mkdtemp(path.join(os.tmpdir(), 'zenvora-test-'));
  t.after(() => fs.rm(root, { recursive: true, force: true }));
  await Promise.all(['bin', 'models', 'licenses'].map(dir => fs.mkdir(path.join(root, dir))));
  const model = Buffer.alloc(1024 * 1024 + 4); model.write('GGUF');
  await Promise.all([MODEL, PROJECTOR].map(name => fs.writeFile(path.join(root, 'models', name), model)));
  await fs.writeFile(path.join(root, 'licenses', 'model-LICENSE'), 'Test license');
  await fs.writeFile(path.join(root, 'licenses', 'llama-LICENSE'), 'Test license');
  const executable = process.platform === 'win32' ? 'llama-server.exe' : 'llama-server';
  const fixture = `#!${process.execPath}
const http = require('node:http');
const arg = flag => process.argv[process.argv.indexOf(flag) + 1];
const loadedAt = Date.now() + ${healthDelay};
const server = http.createServer((req, res) => {
 if (req.headers.authorization !== 'Bearer ' + arg('--api-key')) {res.writeHead(401);return res.end();}
 if (req.url === '/health') {const ready = Date.now() >= loadedAt;res.writeHead(ready ? 200 : 503, {'Content-Type':'application/json'});return res.end(JSON.stringify({status:ready ? 'ok' : 'loading model'}));}
 if (req.url === '/v1/models') {res.setHeader('Content-Type','application/json');return res.end(JSON.stringify({data:[{id:'smolvlm'}]}));}
 res.writeHead(200,{'Content-Type':'text/event-stream'});
 res.end('data: '+JSON.stringify({choices:[{delta:{content:'PROTOCOL FIXTURE ONLY'}}]})+'\\n\\ndata: [DONE]\\n\\n');
});
server.listen(Number(arg('--port')), '127.0.0.1');
process.on('SIGTERM',()=>server.close(()=>process.exit(0)));
`;
  await fs.writeFile(path.join(root, 'bin', executable), runtime ? fixture : 'not executable', { mode: 0o755 });
  const manifest = { schema: 1, platform: process.platform, arch: process.arch, files: [] };
  for (const name of [`models/${MODEL}`, `models/${PROJECTOR}`, `bin/${executable}`, 'licenses/model-LICENSE', 'licenses/llama-LICENSE']) {
    const contents = await fs.readFile(path.join(root, name));
    manifest.files.push({ path: name, size: contents.length, sha256: crypto.createHash('sha256').update(contents).digest('hex') });
  }
  const writeManifest = () => fs.writeFile(path.join(root, 'manifest.json'), JSON.stringify(manifest));
  await writeManifest();
  return { root, manifest, writeManifest };
}
function fakeEngine(state = 'ready') {
  return {
    requests: [], stopped: false,
    start: async () => {}, stop: async function() { this.stopped = true; },
    status: () => ({ state, detail: state === 'ready' ? '100% Offline Mode — Local Model Ready' : 'Test: assets missing', offline: true }),
    async complete(body) {
      this.requests.push(body);
      return new Response(`data: ${JSON.stringify({ choices: [{ delta: { content: 'PROTOCOL FIXTURE ONLY' } }] })}\n\ndata: [DONE]\n\n`, { headers: { 'Content-Type': 'text/event-stream' } });
    }
  };
}
module.exports = { fixtureAssets, fakeEngine };
