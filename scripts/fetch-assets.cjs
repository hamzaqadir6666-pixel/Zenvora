const { spawnSync } = require('node:child_process');
const path = require('node:path');
const python = process.env.PYTHON || (process.platform === 'win32' ? 'python' : 'python3');
const result = spawnSync(python, [path.join(__dirname, 'fetch_assets.py'), ...process.argv.slice(2)], { stdio: 'inherit' });
if (result.error) console.error(`Could not run Python 3.11+: ${result.error.message}. Install Python or set PYTHON to its executable.`);
process.exitCode = result.status ?? 1;
