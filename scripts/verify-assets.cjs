const path = require('node:path');
const { verifyAssets } = require('../server/assets.cjs');
verifyAssets(path.join(__dirname, '..', 'resources')).then(({ manifest }) => {
  console.log(`Verified ${manifest.files.length} bundled files for ${manifest.platform}/${manifest.arch}.`);
}).catch(error => { console.error(error.message); process.exitCode = 1; });
