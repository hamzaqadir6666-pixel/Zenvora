const { app, BrowserWindow, session, dialog, systemPreferences } = require('electron');
const path = require('node:path');
const { createApp } = require('../server/app.cjs');
app.commandLine.appendSwitch('disable-background-networking');
app.commandLine.appendSwitch('disable-component-update');
app.commandLine.appendSwitch('disable-domain-reliability');
app.commandLine.appendSwitch('disable-sync');
app.commandLine.appendSwitch('no-pings');
app.commandLine.appendSwitch('disable-features', 'MediaRouter,OptimizationHints,AutofillServerCommunication');

let localApp, window, quitting = false;
if (!app.requestSingleInstanceLock()) { app.quit(); }
else {
  app.on('second-instance', () => { if (window) { if (window.isMinimized()) window.restore(); window.focus(); } });
  app.whenReady().then(async () => {
    localApp = await createApp({ resourceRoot: app.isPackaged ? path.join(process.resourcesPath, 'local') : path.join(__dirname, '..', 'resources') });
    const origin = localApp.url;
    const localSession = session.fromPartition('zenvora-private'); // Non-persistent session: no disk cache/history.
    localSession.webRequest.onBeforeRequest((details, callback) => {
      let allowed = false;
      try { allowed = new URL(details.url).origin === origin || /^(data|blob):/.test(details.url); } catch { /* reject */ }
      callback({ cancel: !allowed });
    });
    localSession.setPermissionCheckHandler((webContents, permission, requestingOrigin, details) => permission === 'media' && requestingOrigin === origin && details?.mediaType !== 'audio');
    localSession.setPermissionRequestHandler(async (webContents, permission, callback, details) => {
      const mediaTypes = details.mediaTypes || [];
      if (permission !== 'media' || new URL(webContents.getURL()).origin !== origin || !mediaTypes.includes('video') || mediaTypes.includes('audio')) return callback(false);
      if (process.platform === 'darwin') return callback(await systemPreferences.askForMediaAccess('camera'));
      callback(true);
    });
    window = new BrowserWindow({ width: 1440, height: 980, minWidth: 980, minHeight: 720, backgroundColor: '#f7f8f5', title: 'Zenvora — Local vision', icon: path.join(__dirname, '..', 'ui', 'assets', 'icon.png'), autoHideMenuBar: true,
      webPreferences: { partition: 'zenvora-private', nodeIntegration: false, contextIsolation: true, sandbox: true, webSecurity: true, spellcheck: false, devTools: !app.isPackaged } });
    window.webContents.setWindowOpenHandler(() => ({ action: 'deny' }));
    window.webContents.on('will-navigate', (event, url) => { if (new URL(url).origin !== origin) event.preventDefault(); });
    window.webContents.on('will-attach-webview', event => event.preventDefault());
    await window.loadURL(origin);
  }).catch(async error => {
    dialog.showErrorBox('Unable to start Zenvora', error.message);
    app.quit();
  });
  app.on('window-all-closed', () => app.quit());
  app.on('before-quit', event => {
    if (quitting || !localApp) return;
    event.preventDefault();
    quitting = true;
    localApp.close().finally(() => app.quit());
  });
  for (const signal of ['SIGINT', 'SIGTERM']) process.once(signal, () => app.quit());
}
