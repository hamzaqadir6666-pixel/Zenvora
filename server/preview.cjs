const { createApp } = require('./app.cjs');
(async () => {
  const app = await createApp({ host: process.env.HOST || '127.0.0.1', port: Number(process.env.PORT || 3000), allowPreviewHost: process.env.HOST === '0.0.0.0' });
  console.log(`Zenvora workspace: ${app.url}`);
  const close = async () => { await app.close(); process.exit(0); };
  process.once('SIGINT', close);
  process.once('SIGTERM', close);
})().catch(error => { console.error(error.message); process.exitCode = 1; });
