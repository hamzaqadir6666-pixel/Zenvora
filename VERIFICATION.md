# Verification record

Date: **2026-12-09**. Environment: Linux x86_64, Node.js 22.22.3,
Python 3.11.2. These are observed results, not a claim of an offline-ready release.

## Passed

### Unit / integration / protocol tests

`npm test` — **26 passed, 0 failed, 0 skipped** on Linux.

Coverage includes:

- Missing assets, wrong architecture, corrupt SHA-256, incomplete shared-library
  inventory, unsafe manifest paths, and small GGUF placeholders are rejected.
- A clearly identified **protocol fixture** child becomes ready only after an
  authenticated response, and is reaped on shutdown.
- Busy ports are rejected; stopping during initialization cannot orphan a child.
- Executable permission errors and initialization timeouts fail cleanly.
- HTTP API session-token validation, foreign-origin rejection, and Host-header
  validation against DNS rebinding.
- The actual bundled JPG is encoded and forwarded with the question through the
  HTTP adapter; streaming content is a **test fixture**, not model inference.
- Invalid media data, external image URLs, prompts, content types, JSON and token
  limits are rejected; unavailable engines return 503, without fake responses.
- Concurrent inference is rejected, disconnect cancellation propagates upstream,
  and upstream error details are not leaked.
- SSE parsing handles one-byte chunks, split UTF-8, CRLF and malformed/interrupted
  output correctly. Incomplete streams cannot appear successfully completed.

### Browser tests, external requests blocked

`npm run test:ui` — **passed** with a locally available headless Chromium.

The sandbox lacked Chromium's system NSS libraries and access to browser download
hosts. For this run only, a test Chromium and its accompanying libraries were
obtained through the allowed npm registry (`@sparticuz/chromium`), extracted to
temporary storage, and supplied with `BROWSER_EXECUTABLE_PATH`/`LD_LIBRARY_PATH`.
This workaround is not part of the application or distributable. Normal build
hosts can use `npx playwright install chromium`.

Observed checks:

- All non-loopback browser requests blocked; **zero external requests attempted**.
- Local fonts, CSS, scripts, and bundled image load without CDNs.
- Missing/unavailable state is visible and does not claim model readiness.
- Preset selection, JPG upload, temporary image library, new-session clearing.
- Responsive rendering at 1440 × 1040 and 390 × 844; no mobile horizontal overflow.
- Streamed protocol fixture appears as safe text (HTML is not executed).
- Clipboard copy and text download work.
- Simulated camera capture works; video tracks end after capture/dialog close.
- No browser runtime errors.

These tests use a fake camera and an explicitly marked protocol fixture. They
**do not verify actual camera hardware, native Electron, or SmolVLM accuracy**.

### Static checks

- `git diff --check` — passed.
- Node syntax checks for main/server/UI modules — passed.
- `python -m py_compile scripts/fetch_assets.py` — passed.

## Attempted but blocked / correctly rejected

| Command / operation | Observed outcome |
|---|---|
| Hugging Face model URL via curl | TLS connection failure: host is not permitted by the sandbox's network allowlist |
| Official GitHub runtime release URL via curl | GitHub responds with a release asset redirect; connection to `objects.githubusercontent.com` fails |
| `python scripts/fetch_assets.py` | Both model and runtime tasks fail with TLS EOF errors; exits nonzero, no ready manifest produced |
| `npm run dist:dir` | Refuses to package: required bundled model assets are not installed |
| `npm run test:smoke` | Fails immediately: verified model/runtime assets are not installed |

The installed-app code never attempts to recover by downloading missing files.
The unavailable status and failed packaging/smoke checks are intentional.

## Not yet verified

1. Actual SmolVLM output with either GGUF model file — weights unavailable.
2. Real pipeline with native llama-server in a network-isolated namespace.
3. Real Electron launch, runtime compatibility, minimum RAM, CPU speed/quality.
4. Completed AppImage/NSIS/DMG creation, final package contents, and air-gapped
   installation/launch on each native target OS.
5. Real hardware webcam permission behavior across Windows/macOS/Linux.
6. Signing, notarization, and behavior of final signed installers.
7. GitHub Actions workflow execution — authored, **not triggered** in this session.

## Automated next gate

The repository contains a no-manual-download release path:

```sh
npm ci
npm run release:local
```

It fetches and verifies the official assets, tests, performs real local inference,
and builds the native installer on a build host that can reach the required
artifact hosts. The supplied Linux workflow additionally runs
`scripts/test-offline-linux.sh`, placing both the app backend and its real model
child in a network namespace with **only loopback**. It asserts that no other
interfaces exist, submits the real sample image, requires a complete non-empty
streamed response, and cleans up the child process.

Until these real-model/native build gates pass, this delivery must be described
as an **implemented application and automated build pipeline with missing binary
assets**, not a completed offline application package.
