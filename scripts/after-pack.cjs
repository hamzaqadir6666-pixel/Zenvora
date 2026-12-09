const path = require('node:path');
const { verifyAssets } = require('../server/assets.cjs');
module.exports = async context => {
  const resources = context.electronPlatformName === 'darwin'
    ? path.join(context.appOutDir, `${context.packager.appInfo.productFilename}.app`, 'Contents', 'Resources')
    : path.join(context.appOutDir, 'resources');
  await verifyAssets(path.join(resources, 'local'), { platform: context.electronPlatformName, arch: ['ia32', 'x64', 'armv7l', 'arm64'][context.arch] });
};
