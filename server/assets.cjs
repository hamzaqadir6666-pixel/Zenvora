const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { pipeline } = require('node:stream/promises');
const MODEL = 'SmolVLM-256M-Instruct-Q8_0.gguf';
const PROJECTOR = 'mmproj-SmolVLM-256M-Instruct-Q8_0.gguf';

async function sha256(file) {
  const hash = crypto.createHash('sha256');
  await pipeline(fs.createReadStream(file), hash);
  return hash.digest('hex');
}

async function verifyAssets(root, { platform = process.platform, arch = process.arch, hashes = true } = {}) {
  const manifestPath = path.join(root, 'manifest.json');
  if (!fs.existsSync(manifestPath)) throw new Error('Local model assets are not installed. Run the build-time asset setup (npm run assets:fetch), then rebuild the app. No downloads are performed at runtime.');
  const manifest = JSON.parse(await fs.promises.readFile(manifestPath, 'utf8'));
  if (manifest.schema !== 1 || manifest.platform !== platform || manifest.arch !== arch) {
    throw new Error(`Bundled runtime is not for ${platform}/${arch}. Fetch and package assets on the target platform.`);
  }
  const executable = platform === 'win32' ? 'llama-server.exe' : 'llama-server';
  const required = [`models/${MODEL}`, `models/${PROJECTOR}`, `bin/${executable}`, 'licenses/model-LICENSE', 'licenses/llama-LICENSE'];
  if (!Array.isArray(manifest.files)) throw new Error('Invalid asset manifest.');
  for (const file of required) {
    if (!manifest.files.some(entry => entry.path === file)) throw new Error(`Asset manifest is missing ${file}.`);
  }
  for (const entry of manifest.files) {
    if (typeof entry.path !== 'string' || entry.path.includes('\\') || path.posix.isAbsolute(entry.path) || entry.path.split('/').includes('..')) throw new Error('Unsafe asset manifest path.');
    const file = path.join(root, entry.path);
    const stat = await fs.promises.stat(file).catch(() => null);
    if (!stat?.isFile() || stat.size !== entry.size || !/^[a-f0-9]{64}$/.test(entry.sha256)) throw new Error(`Missing or incomplete bundled file: ${entry.path}.`);
    if (entry.path.endsWith('.gguf')) {
      const handle = await fs.promises.open(file, 'r');
      try {
        const magic = Buffer.alloc(4);
        await handle.read(magic, 0, 4, 0);
        if (magic.toString() !== 'GGUF' || stat.size < 1024 * 1024) throw new Error(`Invalid GGUF model: ${entry.path}.`);
      } finally { await handle.close(); }
    }
    if (hashes && await sha256(file) !== entry.sha256) throw new Error(`Checksum mismatch: ${entry.path}. Re-fetch assets before packaging.`);
  }
  return { manifest, executable: path.join(root, 'bin', executable), model: path.join(root, 'models', MODEL), projector: path.join(root, 'models', PROJECTOR) };
}
module.exports = { verifyAssets, sha256, MODEL, PROJECTOR };
