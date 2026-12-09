const http = require('node:http');
const fs = require('node:fs/promises');
const path = require('node:path');
const { randomBytes, timingSafeEqual } = require('node:crypto');
const { once } = require('node:events');
const { Engine } = require('./engine.cjs');
const MAX_BODY = 16 * 1024 * 1024;
const MIME = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.woff2': 'font/woff2' };

function json(res, code, value) {
  res.writeHead(code, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(value));
}
function validateInput(data) {
  if (typeof data.prompt !== 'string' || !data.prompt.trim() || data.prompt.length > 4000) throw new Error('Enter a question between 1 and 4,000 characters.');
  if (typeof data.image !== 'string') throw new Error('Choose a JPG, PNG, or WebP image first.');
  const match = /^data:image\/(jpeg|png|webp);base64,([A-Za-z0-9+/]+={0,2})$/.exec(data.image);
  if (!match || match[2].length % 4 !== 0) throw new Error('The image must be a base64-encoded JPG, PNG, or WebP.');
  const bytes = Buffer.from(match[2], 'base64');
  const valid = match[1] === 'png' ? bytes.subarray(0, 8).equals(Buffer.from([137,80,78,71,13,10,26,10])) : match[1] === 'jpeg' ? bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255 : bytes.toString('ascii', 0, 4) === 'RIFF' && bytes.toString('ascii', 8, 12) === 'WEBP';
  if (!valid || bytes.length > 10 * 1024 * 1024) throw new Error('Invalid image, or image exceeds 10 MB.');
  const maxTokens = data.maxTokens ?? 384;
  if (!Number.isInteger(maxTokens) || maxTokens < 32 || maxTokens > 1024) throw new Error('Response length must be between 32 and 1,024 tokens.');
  return { model: 'smolvlm', messages: [{ role: 'user', content: [{ type: 'image_url', image_url: { url: data.image } }, { type: 'text', text: data.prompt.trim() }] }], stream: true, max_tokens: maxTokens, temperature: 0.2 };
}
async function readJson(req) {
  if (!req.headers['content-type']?.startsWith('application/json')) throw Object.assign(new Error('Content-Type must be application/json.'), { status: 415 });
  let size = 0;
  const chunks = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_BODY) throw Object.assign(new Error('Image payload is too large. Maximum image size is 10 MB.'), { status: 413 });
    chunks.push(chunk);
  }
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8')); }
  catch { throw Object.assign(new Error('Invalid JSON request.'), { status: 400 }); }
}

async function createApp({ host = '127.0.0.1', port = 0, allowPreviewHost = false, resourceRoot = path.join(__dirname, '..', 'resources'), uiRoot = path.join(__dirname, '..', 'ui'), engine = new Engine(resourceRoot) } = {}) {
  const token = randomBytes(32).toString('hex');
  let busy = false;
  const controllers = new Set();
  const server = http.createServer(async (req, res) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Cache-Control', 'no-store');
    res.setHeader('Content-Security-Policy', "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data: blob:; media-src 'self' blob:; connect-src 'self'; font-src 'self'; object-src 'none'; base-uri 'none'; form-action 'none'");
    try {
      const requestHost = new URL(`http://${req.headers.host || 'invalid'}`).hostname;
      const isLoopback = ['127.0.0.1', 'localhost', '[::1]'].includes(requestHost);
      const isPreview = allowPreviewHost && /^[a-z0-9-]+\.e2b\.app$/.test(requestHost);
      if (!isLoopback && !isPreview) return json(res, 403, { error: 'Untrusted host.' });
      const url = new URL(req.url, 'http://local');
      if (url.pathname.startsWith('/api/')) {
        const supplied = req.headers['x-zenvora-token'];
        if (typeof supplied !== 'string' || supplied.length !== token.length || !timingSafeEqual(Buffer.from(supplied), Buffer.from(token))) return json(res, 403, { error: 'Invalid local session.' });
        const origin = req.headers.origin;
        if (origin && new URL(origin).host !== req.headers.host) return json(res, 403, { error: 'Cross-origin requests are not allowed.' });
        if (url.pathname === '/api/status' && req.method === 'GET') return json(res, 200, engine.status());
        if (url.pathname !== '/api/chat' || req.method !== 'POST') return json(res, 404, { error: 'Not found.' });
        if (engine.status().state !== 'ready') return json(res, 503, { error: engine.status().detail });
        if (busy) return json(res, 409, { error: 'The local model is busy. Stop the current response first.' });
        // Reserve before reading the body to avoid concurrent requests racing the model slot.
        busy = true;
        const controller = new AbortController();
        controllers.add(controller);
        const abort = () => controller.abort();
        res.once('close', abort);
        const timeout = setTimeout(abort, 180000);
        try {
          let payload;
          try { payload = validateInput(await readJson(req)); }
          catch (error) { return json(res, error.status || 400, { error: error.message }); }
          const upstream = await engine.complete(payload, controller.signal);
          if (!upstream.ok || !upstream.body) {
            await upstream.body?.cancel();
            return json(res, 502, { error: `The local engine could not process this image (HTTP ${upstream.status}). Try a smaller image or a shorter question.` });
          }
          res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache, no-transform', 'X-Accel-Buffering': 'no' });
          for await (const chunk of upstream.body) {
            if (!res.write(chunk)) await once(res, 'drain', { signal: controller.signal });
          }
          res.end();
        } catch (error) {
          if (!res.destroyed) {
            const message = error.name === 'AbortError' ? 'Generation stopped or timed out.' : 'The local engine disconnected. Restart the app and try again.';
            if (res.headersSent) res.end(`event: error\ndata: ${JSON.stringify({ error: message })}\n\n`);
            else json(res, 502, { error: message });
          }
        } finally {
          clearTimeout(timeout);
          res.off('close', abort);
          controllers.delete(controller);
          busy = false;
        }
        return;
      }
      if (req.method !== 'GET' && req.method !== 'HEAD') return json(res, 405, { error: 'Method not allowed.' });
      const relative = decodeURIComponent(url.pathname === '/' ? '/index.html' : url.pathname);
      const file = path.resolve(uiRoot, `.${relative}`);
      if (!file.startsWith(path.resolve(uiRoot) + path.sep)) return json(res, 404, { error: 'Not found.' });
      let content;
      try { content = await fs.readFile(file); } catch { return json(res, 404, { error: 'Not found.' }); }
      if (file.endsWith('index.html')) content = Buffer.from(content.toString().replace('__SESSION_TOKEN__', token));
      res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream' });
      res.end(req.method === 'HEAD' ? undefined : content);
    } catch { if (!res.headersSent) json(res, 400, { error: 'Invalid request.' }); else res.end(); }
  });
  server.requestTimeout = 200000;
  server.headersTimeout = 15000;
  server.listen(port, host);
  await once(server, 'listening');
  void engine.start();
  let closing;
  return {
    server, token, engine,
    url: `http://127.0.0.1:${server.address().port}`,
    close() {
      if (closing) return closing;
      closing = (async () => {
        for (const controller of controllers) controller.abort();
        const closed = new Promise(resolve => server.close(resolve));
        server.closeAllConnections();
        await Promise.all([closed, engine.stop()]);
      })();
      return closing;
    }
  };
}
module.exports = { createApp, validateInput, readJson };
