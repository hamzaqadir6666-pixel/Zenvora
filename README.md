# Zenvora

**Local vision. A fresh perspective, without sharing your images.**

An Electron desktop application for **Windows, macOS, and Linux**, using a bundled
SmolVLM-256M-Instruct Q8_0 model and a private llama.cpp CPU inference process.
The installed desktop app is designed to need **no internet, account, API key,
Python installation, or separately installed inference engine**.

## Download the built application

**All four native build jobs succeeded on 2026-12-09**, including automatic
model/runtime acquisition, integrity checks, actual image inference and packaging.
The Linux job also passed actual backend/model inference in a network namespace
with only loopback available.

**[Successful build and all downloads](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274)**

| Your computer | Download (ZIP containing the installer) |
|---|---|
| Windows, Intel/AMD 64-bit | [zenvora-windows-x64](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16287943731) |
| Linux, Intel/AMD 64-bit | [zenvora-linux-x64](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16288876036) |
| Mac, Apple silicon | [zenvora-macos-arm64](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16289035898) |
| Mac, Intel | [zenvora-macos-x64](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16289660059) |

Sign in to GitHub, download the correct artifact, extract the ZIP, and run the
included installer/AppImage. **These packages already contain the model and
runtime; no Node, Python, Git or model downloads are required by the installed
user.** See [INSTALL.md](INSTALL.md) for step-by-step instructions.

The packages are unsigned/not notarized development builds. CI verified the real
inference backend and packaged file integrity; manual final-installation, native
GUI/camera and hardware compatibility tests remain necessary. See
[VERIFICATION.md](VERIFICATION.md) for the exact scope and artifact digests.
GitHub artifact links require login and expire under the repository's retention
policy; these are Actions artifacts, not public GitHub Releases.

This coding sandbox still cannot download Hugging Face or release binaries, so
**the source checkout/hosted preview still has no local model weights**. To finish
the builds, the implementation was pushed to the session branch and executed on
GitHub-hosted native runners. Download those completed packages to use the real
model. Large model/runtime binaries remain intentionally excluded from source
Git history, but are included in each installer through `extraResources`.

## Features

- JPG, PNG, and WebP upload, drag-and-drop, or camera capture (video only).
- Input limit: 10 MB / 48 megapixels; large images resized to at most 1600 px
  on the longest edge before inference. Uploaded/captured image metadata is
  discarded by local re-encoding.
- Custom question box, Describe image / Extract text (OCR) / List objects presets.
- Concise, balanced, and detailed response budgets, incremental streamed output,
  cancellation, clipboard copy, and explicit text export.
- Bundled fruit sample and a temporary image library. No automatic disk history.
- Live starting/ready/unavailable state. The exact badge
  **“100% Offline Mode — Local Model Ready”** appears only after the authenticated
  local model endpoint confirms the loaded `smolvlm` alias.
- Clean engine termination, an exclusive inference slot, busy-port detection,
  input limits, and explicit initialization/generation timeouts.
- No analytics, external fonts, CDN imports, cloud inference, update checks, or
  remote model fallback in application code. Renderer external requests blocked.

SmolVLM is a compact 256M-parameter model, **not a reliable document OCR engine**.
Descriptions, object identification, and transcription may be inaccurate. Verify
important details, especially small text. CPU performance varies by hardware.

## Development / inspect the UI

Build prerequisites: **Node.js 22+, npm, Python 3.11+**. Python uses only its
standard library. No Hugging Face account or token is necessary for public assets.

```sh
npm ci
npm run preview
# Browser: http://127.0.0.1:3000
```

If Electron's own build-time download is blocked, the UI and protocol tests still
work with `ELECTRON_SKIP_BINARY_DOWNLOAD=1 npm ci` on Unix (PowerShell:
`$env:ELECTRON_SKIP_BINARY_DOWNLOAD='1'; npm ci`). This does **not** install a
usable Electron executable and cannot create a desktop package.

The preview shares the desktop UI/backend but is not itself a distributable. The
normal preview binds to loopback; for a hosted dev preview only:

```sh
HOST=0.0.0.0 PORT=3000 npm run preview
```

Hosted preview requests use relative URLs; the browser never calls its own
`localhost` to reach the sandbox. The hosted preview displays an explicit notice
that the backend is in the development sandbox. **On-device privacy claims refer
to the installed desktop application, not a remotely hosted preview.**

## Automated asset acquisition

```sh
npm run assets:fetch
npm run assets:verify
```

The fetch command detects the native platform/architecture. Supported pinned CPU
runtimes: Linux x64, Windows x64/arm64, macOS x64/arm64. Linux arm64 is not currently
configured. It automatically:

1. Resolves the model repository commit, obtains upstream LFS SHA-256 checksums,
   downloads the two requested GGUF files, and verifies their bytes and sizes.
2. Downloads the official **llama.cpp b5932** archive, verifies a pinned official
   release SHA-256, rejects unsafe archive paths, and retains **all accompanying
   shared libraries**, not just `llama-server`.
3. Includes the canonical Apache 2.0 license only after verifying the upstream
   model-card license declaration, plus the exact pinned llama.cpp MIT license.
4. Writes an inventory with per-file sizes/hashes and source revisions only after
   every step succeeds. A partial download never creates a valid manifest.

Build-time network access must include Hugging Face and its model/CDN redirects,
GitHub API/releases and release asset hosts, npm and Electron/builder artifact
hosts. TLS validation is never disabled. Downloaded files and large release
artifacts are intentionally Git-ignored rather than checked into the source repo.
They are included in release packages via electron-builder `extraResources`.

An immutable model revision can be selected for reproducible builds:

```sh
npm run assets:fetch -- --model-revision <hugging-face-commit-sha>
```

The default resolves `main` once at build time and records that exact revision in
the bundled manifest. Release archive and file hashes are checked again before
packaging, after packing, and on app startup.

## Build a standalone distributable

On each target OS, with build-time network access:

```sh
npm ci
npm run release:local
```

This automatically fetches the assets, verifies them, runs protocol/unit tests,
runs a **real** image inference smoke test, and packages the desktop app. No user
file downloads are needed. Equivalent explicit commands:

```sh
npm run assets:fetch
npm run assets:verify
npm test
npm run test:smoke
npm run dist
```

Outputs under `release/`:

| Native build host | Output | Model/runtime location inside package |
|---|---|---|
| Linux x64 | One `.AppImage` | `resources/local/` |
| Windows x64/arm64 | One NSIS `.exe` installer | `resources/local/` |
| macOS Intel/Apple silicon | One `.dmg` | `Zenvora.app/Contents/Resources/local/` |

Each includes the Electron UI runtime, both GGUF models, llama-server, shared
libraries, licenses, and manifest. **No assets are fetched on installation or
launch.** The download size includes Electron as well as the model files and is
not limited to the approximate 275 MB weight estimate. Allow several GB of disk
space while building. A practical starting recommendation is 4 GB available RAM;
actual minimums and wider hardware compatibility are not certified by these CI builds.

Use `npm run dist:dir` to make an unpacked native test build. Cross-compiling a
runtime for another architecture from a different host is intentionally rejected
by the asset verifier; build on each native target. The workflow
`.github/workflows/desktop.yml` defines Linux x64, Windows x64, and macOS x64/arm64
jobs, real inference checks, Linux air-gap verification, and artifact uploads.
It also runs on code pushes to the implementation branch. Documentation-only
pushes do not trigger redundant builds. Manual dispatch is available when GitHub
recognizes the workflow on the selected branch; version tags also trigger it.

Generated builds are **unsigned/not notarized by default**. Public distribution
requires platform signing/notarization with the release owner's credentials.
The runtime directory is excluded from Electron's recursive signing so its
verified binary hashes are not silently altered. Any different signing strategy
must deliberately regenerate and validate the asset manifest before sealing the
outer app. Test final signed builds on the actual target OS. No signing keys are
requested or stored by this project.

## Offline verification

```sh
npm test                            # no assets/network required
python3 -m unittest discover -s tests -p "test_*.py" # license tests; Windows: python
npx playwright install chromium     # build/test setup only
npm run test:ui                     # all non-loopback browser requests blocked
npm run test:smoke                  # real model only; requires verified assets
bash scripts/test-offline-linux.sh  # real pipeline with ONLY loopback available
```

The final command requires Linux `unshare`, `ip`, `sudo`, and network namespace
privileges. It starts a new namespace, enables only `lo`, asserts no other
network interface exists, then launches both Node and its real llama-server
child there. It submits the bundled JPG through the app HTTP route, consumes a
complete streamed response, and exits nonzero on missing assets, startup failure,
empty/interrupted output, or a non-isolated network. This verifies the **backend
and actual native model process**, not just a browser's simulated offline flag.
The GitHub Linux job runs this check before packaging. The smoke test without
this flag explicitly reports that it did not enforce network isolation.

Browser tests use clearly identified protocol fixtures and a fake camera. They
validate the UI and transport, **not real SmolVLM quality**. Real hardware camera
and native Electron behavior still need target-device testing. To use an already
installed Chromium in test environments, set `BROWSER_EXECUTABLE_PATH`.

## Architecture & privacy boundary

```text
Sandboxed Electron renderer (local HTML/CSS/fonts; no Node integration)
  └─ relative /api/chat, authenticated per-launch token, streaming SSE
      └─ Node HTTP service on 127.0.0.1:<ephemeral-port>
          └─ authenticated HTTP to 127.0.0.1:8080/v1/chat/completions
              └─ bundled llama-server + local GGUF model + mmproj
```

Only `scripts/fetch_assets.py` contains model/runtime acquisition logic; it is not
included in the packaged app. On startup the main process verifies bundled
integrity, checks that port 8080 is free, and spawns the server with absolute model
paths, an unguessable API key, `--no-webui`, and CPU-only inference flags. It strips
inherited Hugging Face/llama/proxy configuration and sets offline environment
flags. It never attaches to an unknown server occupying 8080. Startup failure is
visible; no synthetic inference fallback exists.

The UI server requires a per-launch session token on API calls, rejects foreign
origins and untrusted Host headers, limits input sizes, accepts only inline image
data (not URLs), and aborts inference when the client cancels. Electron is
sandboxed, disallows new windows, blocks remote navigation/requests, disables
spellcheck/background update services, and uses a non-persistent browser session.
Camera permission is scoped to video from this app's local origin only. No
prompts, image bytes, or response text are written to application logs. Copying
or exporting is explicitly user-initiated. The OS itself, clipboard manager,
swap/crash reporting, and camera drivers remain outside the application's control.

Normal closing, signals, startup timeout, and runtime errors all clean up the
owned model child; force-killing the Electron process at OS level can bypass
normal cleanup, as with other child-process applications.

## Repository layout

```text
desktop/main.cjs              Electron window, network/permission policy, lifecycle
server/{app,engine,assets}.cjs HTTP adapter, engine ownership, integrity verifier
ui/                          Entirely local UI, fonts, icons, sample image
resources/models/            Build-time GGUF download destination (Git-ignored)
resources/bin/               Native executable + libraries (Git-ignored)
resources/licenses/          Acquired model/runtime licenses (Git-ignored)
resources/manifest.json      Verified build inventory (generated, Git-ignored)
scripts/                     Automated fetch, verify, smoke, air-gap, packaging
tests/                       Unit/integration, SSE and browser protocol tests
.github/workflows/desktop.yml Native build/test/package automation
```

Zenvora code: MIT. Model, runtime, fonts, and image credits/licenses:
[THIRD_PARTY.md](THIRD_PARTY.md).
