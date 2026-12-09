// Browser/UI protocol tests. This does NOT claim real-model inference verification.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createApp } = require('../server/app.cjs');
const { fakeEngine } = require('./helpers.cjs');
const { setTimeout: delay } = require('node:timers/promises');
(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.BROWSER_EXECUTABLE_PATH || undefined,
    args: ['--no-sandbox', '--disable-dev-shm-usage', '--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream'], headless: true
  });
  const errors = [], external = [];
  let app;
  const context = await browser.newContext({ viewport: { width: 1440, height: 1040 }, permissions: ['camera', 'clipboard-read', 'clipboard-write'], acceptDownloads: true });
  await context.route('**/*', route => {
    const url = new URL(route.request().url());
    if (url.hostname === '127.0.0.1' || ['data:', 'blob:'].includes(url.protocol)) return route.continue();
    external.push(url.origin); return route.abort('internetdisconnected');
  });
  const page = await context.newPage();
  page.on('pageerror', error => errors.push(error.message));
  try {
    app = await createApp({ engine: fakeEngine('unavailable') });
    await page.goto(app.url);
    await page.waitForFunction(() => document.getElementById('status-text').textContent.includes('unavailable'));
    await page.waitForFunction(() => document.getElementById('image-preview').naturalWidth === 512);
    assert.equal(await page.locator('#setup-notice').isVisible(), true);
    await page.getByRole('button', { name: 'Describe image', exact: true }).click();
    assert.equal(await page.locator('#prompt').inputValue(), 'Describe this image in detail.');
    await page.locator('#run-button').click();
    await page.locator('#model-status-detail').waitFor();
    assert.match(await page.locator('#model-status-detail').textContent(), /missing/);
    await page.locator('#close-info').click();
    await page.locator('#file-input').setInputFiles(path.join(__dirname, '..', 'ui/assets/sample-fruit.jpg'));
    await page.waitForFunction(() => document.getElementById('file-name').textContent === 'sample-fruit.jpg');
    assert.equal(await page.locator('#sample-tag').isVisible(), false);
    await page.locator('#nav-library').click();
    assert.equal(await page.locator('#choose-current').isVisible(), true);
    await page.locator('#choose-sample').click();
    await page.locator('#sample-tag').waitFor();
    await page.screenshot({ path: 'artifacts/ui-desktop.png', fullPage: true });
    await page.setViewportSize({ width: 390, height: 844 });
    await page.screenshot({ path: 'artifacts/ui-mobile.png', fullPage: true });
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth), false, 'No horizontal overflow on mobile');
    await page.setViewportSize({ width: 1440, height: 1040 });
    page.once('dialog', dialog => dialog.accept());
    await page.locator('#new-session').click();
    assert.equal(await page.locator('#image-preview').isVisible(), false);
    assert.equal(await page.locator('#prompt').inputValue(), '');
    await app.close();

    const engine = fakeEngine();
    const fixture = 'UI PROTOCOL FIXTURE ONLY: <img src=x onerror=alert(1)> café 🍋';
    engine.complete = async function(body) {
      this.requests.push(body);
      return new Response(`data: ${JSON.stringify({ choices: [{ delta: { content: fixture } }] })}\n\ndata: [DONE]\n\n`);
    };
    app = await createApp({ engine });
    await page.goto(app.url);
    await page.waitForFunction(() => document.getElementById('status-text').textContent.includes('Local Model Ready'));
    await page.waitForFunction(() => document.getElementById('image-preview').src.startsWith('data:'));
    await page.locator('[data-preset]').first().click();
    await page.locator('#run-button').click();
    await page.waitForFunction(() => document.getElementById('response-meta').textContent.includes('Generated locally'));
    assert.equal(await page.locator('#response-text').textContent(), fixture);
    assert.equal(await page.locator('#response-text img').count(), 0, 'Model output must render as text, never HTML');
    assert.equal(engine.requests.length, 1);
    await page.locator('#copy-response').click();
    assert.equal(await page.evaluate(() => navigator.clipboard.readText()), fixture);
    const downloadEvent = page.waitForEvent('download');
    await page.locator('#save-response').click();
    assert.equal((await downloadEvent).suggestedFilename(), 'zenvora-response.txt');

    await page.locator('#camera-button').click();
    await page.waitForFunction(() => !document.getElementById('capture-button').disabled);
    await page.evaluate(() => { window.__testCameraTracks = document.getElementById('camera-video').srcObject.getTracks(); });
    await page.locator('#capture-button').click();
    await page.waitForFunction(() => document.getElementById('file-name').textContent === 'camera-capture.jpg');
    await page.waitForFunction(() => window.__testCameraTracks.every(track => track.readyState === 'ended'));
    assert.equal(await page.locator('#camera-dialog').isVisible(), false);
    assert.equal(await page.locator('#image-preview').evaluate(image => image.naturalWidth > 0), true);
    await delay(100);
    assert.deepEqual(errors, [], 'No browser runtime errors');
    assert.deepEqual(external, [], 'No external network requests attempted');
    console.log('PASS: offline UI, responsive layout, presets, upload, temporary library, truthful missing-assets state, streaming protocol fixture, safe text rendering, copy/export, fake-camera capture and track cleanup.');
    console.log('No external requests attempted. Real-model inference is covered ONLY by test:smoke after asset acquisition.');
  } finally {
    await context.close(); await browser.close(); await app?.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
