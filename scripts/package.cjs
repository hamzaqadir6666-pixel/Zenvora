const { spawnSync } = require('node:child_process');
const path = require('node:path');
const { verifyAssets } = require('../server/assets.cjs');
(async () => {
  await verifyAssets(path.join(__dirname, '..', 'resources'));
  const cli = require.resolve('electron-builder/out/cli/cli.js');
  const result = spawnSync(process.execPath, [cli, ...process.argv.slice(2)], { stdio: 'inherit' });
  process.exitCode = result.status ?? 1;
})().catch(error => { console.error(`Packaging refused: ${error.message}`); process.exitCode = 1; });
