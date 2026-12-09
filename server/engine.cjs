const { spawn } = require('node:child_process');
const { randomBytes } = require('node:crypto');
const net = require('node:net');
const path = require('node:path');
const { setTimeout: delay } = require('node:timers/promises');
const { verifyAssets } = require('./assets.cjs');

async function checkPort(port) {
  await new Promise((resolve, reject) => {
    const probe = net.createServer();
    probe.once('error', () => reject(new Error(`Port ${port} is already in use. Close the other application and retry. Zenvora will never attach to an unknown server.`)));
    probe.listen(port, '127.0.0.1', () => probe.close(resolve));
  });
}

class Engine {
  constructor(root, { port = 8080, startupTimeout = 120000 } = {}) {
    this.root = root;
    this.port = port;
    this.startupTimeout = startupTimeout;
    this.key = randomBytes(32).toString('hex');
    this.state = 'starting';
    this.detail = 'Checking bundled model and runtime…';
    this.log = '';
    this.stopping = false;
  }
  status() {
    return { state: this.state, detail: this.detail, model: 'SmolVLM-256M-Instruct', quantization: 'Q8_0', runtime: 'llama.cpp · CPU', offline: true };
  }
  async start() {
    if (this.startPromise) return this.startPromise;
    this.startPromise = this._start();
    return this.startPromise;
  }
  async _start() {
    try {
      const files = await verifyAssets(this.root);
      if (this.stopping) return;
      await checkPort(this.port);
      if (this.stopping) return;
      this.detail = 'Loading the local vision model. First launch can take a moment…';
      // Do not inherit llama/HF configuration which could redirect a local model to a URL.
      const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^(LLAMA_|HF_|HUGGINGFACE_|HTTP_PROXY|HTTPS_PROXY|ALL_PROXY|NO_PROXY)/i.test(key)));
      env.HF_HUB_OFFLINE = '1';
      env.TRANSFORMERS_OFFLINE = '1';
      env.LD_LIBRARY_PATH = path.join(this.root, 'bin');
      env.DYLD_LIBRARY_PATH = path.join(this.root, 'bin');
      const args = ['-m', files.model, '--mmproj', files.projector, '--host', '127.0.0.1', '--port', String(this.port), '--api-key', this.key, '--alias', 'smolvlm', '--no-webui', '--n-gpu-layers', '0', '--no-mmproj-offload', '--ctx-size', '4096', '--parallel', '1'];
      this.child = spawn(files.executable, args, { cwd: path.dirname(files.executable), env, windowsHide: true, stdio: ['ignore', 'ignore', 'pipe'] });
      this.child.stderr.on('data', chunk => { this.log = (this.log + chunk.toString()).slice(-6000); });
      this.child.once('error', error => this.fail(`Unable to launch bundled runtime: ${error.message}`));
      this.child.once('exit', (code, signal) => {
        if (!this.stopping && this.state !== 'unavailable') this.fail(`The local engine exited (${signal || code}). Check CPU compatibility and available memory, then restart Zenvora.`);
      });
      const deadline = Date.now() + this.startupTimeout;
      while (!this.stopping && this.state === 'starting' && Date.now() < deadline) {
        try {
          const requestOptions = { headers: { Authorization: `Bearer ${this.key}` }, signal: AbortSignal.timeout(1500), redirect: 'error' };
          // /v1/models may advertise an alias BEFORE weights/projector finish loading.
          // The health endpoint remains 503 until the complete engine is ready.
          const health = await fetch(`http://127.0.0.1:${this.port}/health`, requestOptions);
          const healthBody = health.ok ? await health.json() : null;
          if (healthBody?.status !== 'ok') { await delay(300); continue; }
          const response = await fetch(`http://127.0.0.1:${this.port}/v1/models`, { ...requestOptions, signal: AbortSignal.timeout(1500) });
          const body = response.ok ? await response.json() : null;
          if (body?.data?.some(model => model.id === 'smolvlm')) {
            this.state = 'ready';
            this.detail = '100% Offline Mode — Local Model Ready';
            return;
          }
        } catch { /* The process is still loading. */ }
        await delay(300);
      }
      if (!this.stopping && this.state === 'starting') this.fail('The local model did not initialize within two minutes. Check available RAM and restart.');
      await this.killChild();
    } catch (error) {
      if (!this.stopping) this.fail(error.message);
      await this.killChild();
    }
  }
  fail(message) { this.state = 'unavailable'; this.detail = message; }
  async complete(body, signal) {
    if (this.state !== 'ready') throw new Error(this.detail);
    return fetch(`http://127.0.0.1:${this.port}/v1/chat/completions`, {
      method: 'POST', redirect: 'error', signal,
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${this.key}` },
      body: JSON.stringify(body)
    });
  }
  async killChild() {
    const child = this.child;
    if (!child?.pid || child.exitCode !== null || child.signalCode !== null) return;
    await new Promise(resolve => {
      let timer;
      const done = () => { clearTimeout(timer); resolve(); };
      child.once('exit', done);
      child.kill('SIGTERM');
      timer = setTimeout(() => { child.kill('SIGKILL'); }, 3000);
      timer.unref();
    });
  }
  async stop() {
    this.stopping = true;
    await this.killChild();
    await this.startPromise;
    this.state = 'stopped';
  }
}
module.exports = { Engine, checkPort };
