import { readCompletion } from './stream.mjs';
const $ = id => document.getElementById(id);
const token = document.querySelector('meta[name="zenvora-session"]').content;
const state = { image: null, imageName: '', imageVersion: 0, engine: { state: 'starting' }, controller: null, answer: '', question: '', camera: null, toast: null };
const fileInput = $('file-input');
if (!['127.0.0.1', 'localhost', '[::1]'].includes(location.hostname)) {
  $('preview-notice').hidden = false;
  document.querySelector('.private-note').lastChild.textContent = ' Desktop app preview';
  document.querySelector('.workspace-footer > span:first-child').lastChild.textContent = ' On-device processing in the installed desktop app.';
}
const api = (url, options = {}) => fetch(url, { ...options, headers: { ...options.headers, 'X-Zenvora-Token': token }, redirect: 'error' });

function toast(message) {
  clearTimeout(state.toast);
  $('toast').textContent = message;
  $('toast').hidden = false;
  state.toast = setTimeout(() => { $('toast').hidden = true; }, 5500);
}
function updatePrompt() {
  $('char-count').textContent = `${$('prompt').value.length.toLocaleString()} / 4,000`;
  document.querySelectorAll('[data-preset]').forEach(button => button.classList.toggle('selected', button.dataset.preset === $('prompt').value));
}
function resetResponse() {
  state.answer = ''; state.question = '';
  $('response-empty').hidden = false;
  $('response-content').hidden = true;
  $('response-text').textContent = '';
  $('question-label').textContent = '';
  $('copy-response').disabled = true;
  $('save-response').disabled = true;
  $('response-meta').textContent = 'Ready for your curiosity';
}
function setImage(data, name, meta, sample = false) {
  if (state.controller) state.controller.abort();
  state.image = data; state.imageName = name;
  $('image-preview').src = data;
  $('image-preview').alt = `Selected image: ${name}`;
  $('image-preview').hidden = false;
  $('empty-upload').hidden = true;
  $('remove-image').hidden = false;
  $('sample-tag').hidden = !sample;
  $('file-name').textContent = name;
  $('file-meta').textContent = meta;
  $('library-count').textContent = sample ? '1' : '2';
  $('session-name').textContent = sample ? 'A fresh perspective' : name;
  resetResponse();
}
function readDataURL(blob) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result);
    reader.onerror = () => reject(new Error('Unable to read this image.'));
    reader.readAsDataURL(blob);
  });
}
async function loadSample() {
  const version = ++state.imageVersion;
  try {
    const response = await fetch('/assets/sample-fruit.jpg');
    if (!response.ok) throw new Error('Sample image could not be loaded.');
    const data = await readDataURL(await response.blob());
    if (state.imageVersion !== version) return;
    setImage(data, 'fruit-study.jpg', '512 × 480 px · Sample from OpenCV', true);
  } catch (error) { toast(error.message); }
}
async function loadFile(file) {
  if (!file) return;
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) return toast('Choose a JPG, PNG, or WebP image.');
  if (file.size > 10 * 1024 * 1024) return toast('This image is larger than 10 MB. Choose a smaller file.');
  const version = ++state.imageVersion;
  let bitmap;
  try {
    bitmap = await createImageBitmap(file);
    const width = bitmap.width, height = bitmap.height;
    if (!width || !height || width * height > 48000000) throw new Error('Please choose an image with fewer than 48 megapixels.');
    // Bound inference memory use and discard camera/EXIF metadata. The original is not saved.
    const scale = Math.min(1, 1600 / Math.max(width, height));
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(width * scale); canvas.height = Math.round(height * scale);
    canvas.getContext('2d').drawImage(bitmap, 0, 0, canvas.width, canvas.height);
    const data = canvas.toDataURL(file.type === 'image/png' ? 'image/png' : 'image/jpeg', 0.92);
    if (state.imageVersion !== version) return;
    const size = file.size < 1024 * 1024 ? `${Math.round(file.size / 1024)} KB` : `${(file.size / 1024 / 1024).toFixed(1)} MB`;
    setImage(data, file.name || 'camera-capture.jpg', `${width.toLocaleString()} × ${height.toLocaleString()} px · ${size}${scale < 1 ? ' · Resized locally' : ''}`);
  } catch (error) { toast(error.message || 'This image could not be decoded. Try a different file.'); }
  finally { bitmap?.close(); fileInput.value = ''; }
}
function removeImage() {
  ++state.imageVersion;
  state.controller?.abort();
  state.image = null; state.imageName = '';
  $('image-preview').removeAttribute('src'); $('image-preview').hidden = true;
  $('empty-upload').hidden = false; $('sample-tag').hidden = true; $('remove-image').hidden = true;
  $('file-name').textContent = 'No image selected'; $('file-meta').textContent = 'JPG, PNG or WebP · up to 10 MB';
  $('library-count').textContent = '1'; $('session-name').textContent = 'A fresh perspective';
  resetResponse();
}
$('upload-button').addEventListener('click', () => fileInput.click());
fileInput.addEventListener('change', () => loadFile(fileInput.files[0]));
$('dropzone').addEventListener('click', event => { if (!event.target.closest('button')) fileInput.click(); });
$('dropzone').addEventListener('keydown', event => { if (event.target === $('dropzone') && ['Enter', ' '].includes(event.key)) { event.preventDefault(); fileInput.click(); } });
$('remove-image').addEventListener('click', event => { event.stopPropagation(); removeImage(); });
let dragDepth = 0;
$('dropzone').addEventListener('dragenter', event => { event.preventDefault(); dragDepth++; $('dropzone').classList.add('dragging'); });
$('dropzone').addEventListener('dragover', event => event.preventDefault());
$('dropzone').addEventListener('dragleave', () => { if (--dragDepth <= 0) { dragDepth = 0; $('dropzone').classList.remove('dragging'); } });
$('dropzone').addEventListener('drop', event => { event.preventDefault(); dragDepth = 0; $('dropzone').classList.remove('dragging'); loadFile(event.dataTransfer.files[0]); });
// Prevent the desktop window from navigating to a dropped file outside the dropzone.
window.addEventListener('dragover', event => event.preventDefault());
window.addEventListener('drop', event => event.preventDefault());
document.querySelectorAll('[data-preset]').forEach(button => button.addEventListener('click', () => {
  $('prompt').value = button.dataset.preset; updatePrompt(); $('prompt').focus();
}));
$('prompt').addEventListener('input', updatePrompt);
$('prompt').addEventListener('keydown', event => { if ((event.ctrlKey || event.metaKey) && event.key === 'Enter') { event.preventDefault(); $('prompt-form').requestSubmit(); } });
$('new-session').addEventListener('click', () => {
  if ((state.answer || $('prompt').value) && !window.confirm('Start fresh? The current question and response will be cleared from memory.')) return;
  removeImage(); $('prompt').value = ''; updatePrompt(); $('prompt').focus(); toast('A fresh start. Nothing from the previous session is saved.');
});

async function refreshStatus() {
  try {
    const response = await api('/api/status', { signal: AbortSignal.timeout(5000) });
    if (!response.ok) throw new Error();
    state.engine = await response.json();
  } catch { state.engine = { state: 'unavailable', detail: 'The local app service is disconnected. Restart Zenvora to reconnect.' }; }
  const ready = state.engine.state === 'ready';
  $('status-button').className = `status-badge ${state.engine.state}`;
  $('status-text').textContent = ready ? '100% Offline Mode — Local Model Ready' : state.engine.state === 'starting' ? 'Initializing local model' : 'Local assets needed';
  if (state.engine.state === 'unavailable' && !state.engine.detail?.includes('not installed')) $('status-text').textContent = 'Local engine unavailable';
  $('status-button').title = state.engine.detail || '';
  $('setup-notice').hidden = state.engine.state !== 'unavailable';
  if (state.engine.state === 'unavailable' && !state.engine.detail?.includes('not installed')) {
    $('setup-notice').querySelector('strong').textContent = 'The local engine needs attention.';
  }
  setTimeout(refreshStatus, state.engine.state === 'starting' ? 1500 : 10000);
}

$('prompt-form').addEventListener('submit', async event => {
  event.preventDefault();
  if (state.controller) return;
  if (!state.image) return toast('Add an image first. You can also choose the sample from your image library.');
  const prompt = $('prompt').value.trim();
  if (!prompt) { $('prompt').focus(); return toast('Write a question or choose a preset to get started.'); }
  if (state.engine.state !== 'ready') { showModel(); return; }
  const controller = new AbortController();
  state.controller = controller; state.answer = ''; state.question = prompt;
  const imageVersion = state.imageVersion;
  $('response-empty').hidden = true; $('response-content').hidden = false;
  $('question-label').textContent = prompt; $('response-text').textContent = '';
  $('response-text').classList.add('generating');
  $('response-meta').textContent = 'Thinking locally…';
  $('copy-response').disabled = true; $('save-response').disabled = true;
  $('run-button').hidden = true; $('stop-button').hidden = false;
  const start = performance.now();
  let outcome = 'Generated locally';
  try {
    const response = await api('/api/chat', { method: 'POST', headers: { 'Content-Type': 'application/json' }, signal: controller.signal,
      body: JSON.stringify({ image: state.image, prompt, maxTokens: Number($('max-tokens').value) }) });
    if (!response.ok) { const error = await response.json(); throw new Error(error.error || 'The local engine is unavailable.'); }
    await readCompletion(response, text => {
      if (state.imageVersion !== imageVersion) return;
      state.answer += text;
      $('response-text').textContent = state.answer;
      $('response-meta').textContent = 'Generating on your device…';
      $('response-content').scrollTop = $('response-content').scrollHeight;
    });
    if (!state.answer) throw new Error('The model returned no text. Try a simpler question.');
  } catch (error) {
    outcome = error.name === 'AbortError' ? 'Stopped · Partial response' : 'Incomplete response';
    if (state.imageVersion === imageVersion) {
      if (error.name !== 'AbortError') toast(error.message);
      if (!state.answer) $('response-text').textContent = error.name === 'AbortError' ? 'Generation was stopped. Your image is still here when you’re ready.' : error.message;
    }
  } finally {
    state.controller = null;
    $('run-button').hidden = false; $('stop-button').hidden = true;
    $('response-text').classList.remove('generating');
    if (state.imageVersion === imageVersion) {
      $('response-meta').textContent = `${outcome} · ${((performance.now() - start) / 1000).toFixed(1)}s`;
      $('copy-response').disabled = !state.answer;
      $('save-response').disabled = !state.answer;
    }
  }
});
$('stop-button').addEventListener('click', () => state.controller?.abort());
$('copy-response').addEventListener('click', async () => {
  try { await navigator.clipboard.writeText(state.answer); toast('Response copied.'); }
  catch { toast('Clipboard access is unavailable. Use Save as text instead.'); }
});
$('save-response').addEventListener('click', () => {
  const blob = new Blob([`Zenvora · Local image analysis\nImage: ${state.imageName}\n\nQuestion: ${state.question}\n\n${state.answer}\n\nAI-generated text may be inaccurate. Verify important details.\n`], { type: 'text/plain;charset=utf-8' });
  const url = URL.createObjectURL(blob); const anchor = document.createElement('a');
  anchor.href = url; anchor.download = 'zenvora-response.txt'; anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
});

function showInfo(html, eyebrow = 'ON YOUR DEVICE') {
  $('dialog-eyebrow').textContent = eyebrow;
  // Templates are static; user/model content is inserted only with textContent below.
  $('dialog-content').innerHTML = html;
  if (!$('info-dialog').open) $('info-dialog').showModal();
}
function showModel() {
  showInfo(`<h2>A small model. Entirely yours.</h2><p>SmolVLM understands an image and a question together, using only the model files packaged with Zenvora.</p><div class="detail-card"><div class="detail-row"><span>Model</span><strong>SmolVLM-256M-Instruct</strong></div><div class="detail-row"><span>Quantization</span><strong>Q8_0 + vision projector</strong></div><div class="detail-row"><span>Engine</span><strong>llama.cpp · Local CPU</strong></div><div class="detail-row"><span>Network</span><strong>Loopback only · 127.0.0.1</strong></div></div><h3>Current engine status</h3><p id="model-status-detail"></p><div id="setup-instructions"><h3>Build-time setup</h3><p>The release builder acquires and verifies all assets automatically before packaging. No downloads happen when an installed app runs.</p><pre><code>npm ci\nnpm run assets:fetch\nnpm run assets:verify\nnpm run test:smoke\nnpm run dist</code></pre><p>Setup needs access to Hugging Face, its model CDN, and GitHub release assets. A build with missing files is deliberately rejected.</p></div><p class="dialog-note">This is a compact 256M model. Image descriptions and text extraction can be imperfect. Always verify important details.</p>`, 'LOCAL MODEL & RUNTIME');
  $('model-status-detail').textContent = state.engine.detail || 'Checking local assets…';
  $('setup-instructions').hidden = state.engine.state === 'ready';
}
function showPrivacy() {
  showInfo('<h2>See more. Share nothing.</h2><p>Your workspace has no analytics, cloud inference, external fonts, accounts, or remote APIs. The desktop renderer blocks external requests.</p><ol><li><strong>Add an image.</strong> Upload a file or capture a photo. Large images are resized locally, and uploaded-image metadata is discarded.</li><li><strong>Ask your question.</strong> A bundled llama.cpp process reads the image and prompt through a private, authenticated loopback connection.</li><li><strong>Keep what matters.</strong> Copy or export a response yourself. Images, questions, and answers are otherwise held in memory, not saved as history.</li></ol><p class="dialog-note">Closing Zenvora stops the model process. The camera stops immediately after capture or when its dialog closes. The included fruit sample comes from OpenCV (Apache 2.0); its license is bundled with the app.</p>', 'PRIVACY BY DESIGN');
}
function showLibrary() {
  showInfo('<h2>A place for your perspective.</h2><p>This library is temporary. Your uploaded image is kept in memory only for the current session.</p><button class="library-image" id="choose-sample"><img src="/assets/sample-fruit.jpg" alt="Colorful sliced fruit"><span><strong>A study in color</strong><small>Bundled sample · 512 × 480 px</small></span></button><button class="library-image" id="choose-current" hidden><img id="current-thumb" alt="Current image"><span><strong id="current-image-title"></strong><small>Current image · In memory only</small></span></button><button class="button secondary" id="library-upload">Upload another image</button>', 'IMAGE LIBRARY');
  if (state.image && $('sample-tag').hidden) {
    $('choose-current').hidden = false; $('current-thumb').src = state.image; $('current-image-title').textContent = state.imageName;
    $('choose-current').addEventListener('click', () => $('info-dialog').close());
  }
  $('choose-sample').addEventListener('click', () => { $('info-dialog').close(); loadSample(); });
  $('library-upload').addEventListener('click', () => { $('info-dialog').close(); fileInput.click(); });
}
$('nav-workspace').addEventListener('click', () => { $('info-dialog').close(); window.scrollTo({ top: 0, behavior: 'smooth' }); });
$('nav-library').addEventListener('click', showLibrary);
for (const id of ['nav-model', 'status-button', 'setup-button']) $(id).addEventListener('click', showModel);
for (const id of ['help-button', 'privacy-button']) $(id).addEventListener('click', showPrivacy);
$('close-info').addEventListener('click', () => $('info-dialog').close());
$('info-dialog').addEventListener('click', event => { if (event.target === $('info-dialog')) { const r = $('info-dialog').getBoundingClientRect(); if (event.clientX < r.left || event.clientX > r.right || event.clientY < r.top || event.clientY > r.bottom) $('info-dialog').close(); } });

let cameraRequest = 0;
function stopCamera() {
  ++cameraRequest;
  state.camera?.getTracks().forEach(track => track.stop()); state.camera = null;
  $('camera-video').srcObject = null; $('capture-button').disabled = true;
}
$('camera-button').addEventListener('click', async () => {
  if (!navigator.mediaDevices?.getUserMedia) return toast('Camera access needs the desktop app or a secure browser context. You can upload an image instead.');
  const request = ++cameraRequest;
  $('camera-dialog').showModal(); $('capture-button').disabled = true;
  try {
    const stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment', width: { ideal: 1280 }, height: { ideal: 960 } }, audio: false });
    if (request !== cameraRequest || !$('camera-dialog').open) { stream.getTracks().forEach(track => track.stop()); return; }
    state.camera = stream; $('camera-video').srcObject = stream;
    await $('camera-video').play();
    if (request === cameraRequest && $('camera-video').videoWidth) $('capture-button').disabled = false;
  } catch (error) {
    if (request !== cameraRequest) return;
    $('camera-dialog').close();
    toast(error.name === 'NotAllowedError' ? 'Camera permission was denied. Allow it in system settings, or upload an image.' : 'No camera is available. Upload an image instead.');
  }
});
$('capture-button').addEventListener('click', () => {
  const video = $('camera-video'); if (!video.videoWidth) return;
  const canvas = document.createElement('canvas'); canvas.width = video.videoWidth; canvas.height = video.videoHeight;
  canvas.getContext('2d').drawImage(video, 0, 0);
  canvas.toBlob(blob => { if (blob) loadFile(new File([blob], 'camera-capture.jpg', { type: 'image/jpeg' })); }, 'image/jpeg', 0.92);
  $('camera-dialog').close();
});
for (const id of ['close-camera', 'cancel-camera']) $(id).addEventListener('click', () => $('camera-dialog').close());
$('camera-dialog').addEventListener('close', stopCamera);
window.addEventListener('pagehide', () => { state.controller?.abort(); stopCamera(); });
void loadSample();
void refreshStatus();
