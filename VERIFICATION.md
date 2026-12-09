# Verification record

Date: **2026-12-09**.

## Successful native release build

**All four native jobs completed successfully.**

- Run: https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274
- Built source commit: `9a46aefe8503a8b786c7cee4706148c90ebf36a2`
- Workflow: `.github/workflows/desktop.yml`, triggered by push to the session branch.

| Runner | Package artifact | Real inference | Packaging and upload |
|---|---|---|---|
| Ubuntu 22.04 x64 | `zenvora-linux-x64` (AppImage) | **Passed with only loopback networking available** | Passed |
| Windows Server 2022 x64 | `zenvora-windows-x64` (NSIS installer) | Passed, actual local model | Passed |
| macOS 15 Apple silicon | `zenvora-macos-arm64` (DMG) | Passed, actual local model | Passed |
| macOS 15 Intel | `zenvora-macos-x64` (DMG) | Passed, actual local model | Passed |

Every job automatically downloaded both requested GGUF files and the official
pinned native llama.cpp b5932 CPU archive, verified upstream hashes, included
licenses, ran tests, initialized the actual native runtime, submitted the bundled
JPG through the app's HTTP API, required a complete non-empty streamed response,
and produced/uploaded a package. `afterPack` re-verified the packaged model,
runtime, shared-library and license inventory.

The Linux inference test ran under `sudo unshare --net`, with `lo` enabled and
assertions that **no non-loopback interfaces existed**, including down devices.
Both Node and its real llama-server child inherited that network namespace. The
pipeline passed without any external networking being possible. Windows and
macOS passed local inference but did not run an OS-level network isolation test.

### Downloaded artifact ZIP metadata

These sizes and SHA-256 digests are from GitHub's artifact API for the successful
run. They describe the **artifact ZIP**, not the inner installer file. Artifact
downloads require GitHub login and expire under repository retention settings.

| Artifact | ID | ZIP size (bytes) | SHA-256 |
|---|---|---:|---|
| `zenvora-windows-x64` | `16287943731` | 395840651 | `02ae1137dec4d937b6f36213f7517950ec86ea529d6f545103668d5cfa5f2d89` |
| `zenvora-linux-x64` | `16288876036` | 401666080 | `82d7c223970b79980f6decd6690bbed11879da3cf58384b7f4239ffab49777d3` |
| `zenvora-macos-arm64` | `16289035898` | 394398759 | `05b6cb9368597741696f6dc174d98e63415a6404afcc6a0b5a5ad36c6718c2c7` |
| `zenvora-macos-x64` | `16289660059` | 415916721 | `bc42af258b797e94af2aa154c9674462224c1d68b9fabc62c69fa123c28c097f` |

Direct downloads and installation instructions: [INSTALL.md](INSTALL.md).

## Unit / integration / protocol tests

Local environment: Linux x86_64, Node.js 22.22.3, Python 3.11.2.

- `npm test` — **27 passed, 0 failed, 0 skipped** on Linux.
- `python -m unittest discover -s tests -p 'test_*.py'` — **3 passed**.
- Both suites also passed on each native CI target. Tests that execute Unix
  shebang-based fixture children are explicitly skipped on Windows; real Windows
  native-engine inference is separately required by the smoke-test step.

Coverage includes:

- Missing assets, wrong architecture, corrupt SHA-256, incomplete shared-library
  inventory, unsafe manifest paths, and small GGUF placeholders are rejected.
- A clearly identified **protocol fixture** child becomes ready only after an
  authenticated response and successful engine health check, and is reaped on
  shutdown. The model alias alone cannot indicate readiness while loading.
- Busy ports are rejected; stopping during initialization cannot orphan a child.
- Executable permission errors and initialization timeouts fail cleanly.
- HTTP API session-token validation, foreign-origin rejection, and Host-header
  validation against DNS rebinding.
- The actual bundled JPG is encoded and forwarded with the question through the
  HTTP adapter. Unit-test streamed content is a fixture, not model output.
- Invalid media data, external image URLs, prompts, content types, JSON and token
  limits are rejected; unavailable engines return 503 without fake responses.
- Concurrent inference is rejected, disconnect cancellation propagates upstream,
  and upstream error details are not leaked.
- SSE parsing handles one-byte chunks, split UTF-8, CRLF and malformed/interrupted
  output correctly. Incomplete streams cannot appear successfully completed.
- An upstream LICENSE file is preferred; the canonical Apache 2.0 fallback is
  allowed only with an explicit matching upstream declaration and verified local
  license bytes. Missing/other declarations are not guessed.

## Browser tests, external requests blocked

`npm run test:ui` passed locally and in the successful Linux CI job.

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

These UI tests use a fake camera and explicitly marked protocol fixture. They do
not test physical camera hardware or certify output quality. Actual SmolVLM
inference is verified separately by the native smoke tests above.

For the local browser test only, Chromium and its accompanying NSS libraries
were obtained through the permitted npm registry (`@sparticuz/chromium`), extracted
to temporary storage and supplied via `BROWSER_EXECUTABLE_PATH`/`LD_LIBRARY_PATH`.
This workaround is not part of the application/package. CI installed the normal
Playwright browser and system dependencies.

## Build failures diagnosed and fixed before the successful run

1. The coding sandbox could not reach Hugging Face or GitHub release-asset hosts.
   The implementation was committed/pushed to the current branch, and GitHub
   Actions performed all official asset downloads on native hosted runners.
2. An unsupported macOS 14 runner label was replaced with supported macOS 15.
3. Upstream declares Apache 2.0 in its model card but does not provide a separate
   LICENSE file. Acquisition now verifies that declaration and bundles the exact
   canonical license plus source/revision notice; it never assumes a license.
4. Shared unauthenticated GitHub API quotas intermittently blocked license
   retrieval. The exact pinned upstream MIT license is now bundled in source and
   SHA-256 checked, avoiding that unnecessary build-time API request.
5. Windows Git line-ending conversion changed canonical license hashes. Explicit
   `.gitattributes` LF rules now preserve those bytes on all platforms.
6. llama-server can advertise its model alias before finishing initialization.
   Readiness now requires both `/health` reporting `ok` and the authenticated
   model alias, with a regression test for the initial loading state.

Earlier failed/cancelled Actions runs are retained for diagnosis. Use the fully
successful run linked at the top for downloads, not an older partial build.

## Remaining validation boundaries

The following are **not claimed complete** by this CI evidence:

- Manual installation and launch of the final packaged Electron GUI on physical
  Windows/macOS/Linux computers, including camera permissions/drivers.
- OS-level air-gap testing of the final installer/GUI on Windows or macOS.
- Accuracy, OCR quality, minimum RAM/performance, and broad CPU/OS compatibility.
- Code signing/notarization: current development installers are unsigned.
- Source checkout inference inside this restricted coding sandbox: weights remain
  Git-ignored and absent here, so the hosted preview still shows missing assets.

The completed installers contain the real model/runtime even though the source
checkout does not. Large binary assets are intentionally distributed via package
artifacts rather than Git history. Users of those installers need no developer
tools or separate model downloads.

## Repeat the verification/build

On a native build machine with access to the official download hosts:

```sh
npm ci
npm run release:local
```

For the stronger Linux network-isolation check after asset acquisition:

```sh
bash scripts/test-offline-linux.sh
```

See README.md and INSTALL.md for prerequisites, exact commands and troubleshooting.
