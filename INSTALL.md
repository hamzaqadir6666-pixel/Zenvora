# Install or build Zenvora — step by step

## Completed build — direct downloads

The native build of commit `9a46aefe8503a8b786c7cee4706148c90ebf36a2` completed
successfully on **2026-12-09** for all four targets. Download an installer below;
there is no need to build it yourself just to use the app.

- [Windows Intel/AMD 64-bit — approximately 396 MB ZIP](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16287943731)
- [Linux Intel/AMD 64-bit — approximately 402 MB ZIP](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16288876036)
- [Mac Apple silicon — approximately 394 MB ZIP](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16289035898)
- [Mac Intel — approximately 416 MB ZIP](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274/artifacts/16289660059)

[Build results and Artifacts section](https://github.com/hamzaqadir6666-pixel/Zenvora/actions/runs/48310703274).
Sign in to GitHub to download. Sizes are decimal MB of the artifact ZIP, not
installed size. All packages include the two model files, native runtime and
libraries. They are unsigned/not notarized; see the security notes below.

## Option 1: Get an installer from GitHub Actions (no developer tools)

1. Sign in to GitHub and open this repository's **Actions** tab:
   https://github.com/hamzaqadir6666-pixel/Zenvora/actions
2. Open the successful build linked above, or a newer successful
   **Build offline desktop packages** run for branch **`arena/7d80a1b7-zenvora`**.
3. Wait until the job for your operating system has finished successfully.
   A green job means its downloads, integrity checks, real inference smoke test,
   packaging, and artifact upload all passed. Linux additionally runs the backend
   in an isolated network namespace. This is not equivalent to a manual hardware
   test of the final installed application.
4. Scroll to the run's **Artifacts** section. Download the matching ZIP:

   | Your computer | Artifact name | File to open after extracting |
   |---|---|---|
   | Windows PC, Intel/AMD 64-bit | `zenvora-windows-x64` | `Zenvora Setup … .exe` |
   | Mac with M1/M2/M3/M4 or newer Apple silicon | `zenvora-macos-arm64` | `.dmg`, then drag Zenvora into Applications |
   | Mac with Intel processor | `zenvora-macos-x64` | `.dmg`, then drag Zenvora into Applications |
   | Linux PC, Intel/AMD 64-bit | `zenvora-linux-x64` | `.AppImage` |

   Artifact downloads normally require a GitHub login and expire according to
   GitHub's artifact retention policy. Do not look under Releases: these builds
   are uploaded as **Actions artifacts**, not published GitHub releases.
5. Extract the ZIP before installing/running. On Linux mark the AppImage executable
   in the file's Properties → Permissions, or run `chmod +x Zenvora-*.AppImage` in
   the extracted directory, then open it. If the distribution lacks FUSE, follow
   its AppImage documentation or build an unpacked app with `npm run dist:dir`.
6. These development installers are unsigned/not notarized. Your OS may show an
   unknown-publisher warning or block launch. Verify the repository and build
   provenance before deciding whether to trust them; do not disable antivirus
   or system-wide security protections. Signed public installers are a separate
   release step and are not currently provided.

**If the job is red or there are no artifacts, no usable installer was produced.**
Open the failing job/step for the error. A partially completed run must not be
considered a working offline release. The current run status on GitHub is the
source of truth; this guide is not a claim that a build has succeeded.

## Option 2: Build on your own computer

Use this if an Actions build is unavailable or you prefer to build from source.
**Internet is needed while building, not after installing the resulting app.**
Use the native OS/architecture you want to run the app on.

### A. Install build tools once

Install these from their official sites:

- Node.js **22 or newer**, including npm: https://nodejs.org/
- Python **3.11 or newer**: https://www.python.org/downloads/
- Git: https://git-scm.com/downloads

On Windows, enable the Python installer's **Add python.exe to PATH** option and
reopen your terminal after installing tools. Use Command Prompt for the commands
below (not the Python `>>>` prompt). If PowerShell blocks `npm.ps1`, use `npm.cmd`
instead of `npm`; do not change system-wide execution policy just for this app.
On macOS/Linux, use Terminal. No `pip install`, Hugging Face token, model account,
Docker, or separately installed llama.cpp is required.

Check:

```text
node --version
npm --version
```

Then `python --version` on Windows, or `python3 --version` on macOS/Linux.
Make sure they satisfy the versions above. Close and reopen the terminal if a
newly installed command is not found.

### B. Download the correct source branch

In a folder where you want to keep the project:

```sh
git clone --single-branch --branch arena/7d80a1b7-zenvora https://github.com/hamzaqadir6666-pixel/Zenvora.git Zenvora-offline
cd Zenvora-offline
```

This explicitly gets the implementation branch. Cloning `main` alone may not
include this application until the branch is merged.

### C. Install dependencies and build automatically

```sh
npm ci
npm run release:local
```

The second command automatically downloads both GGUF files and the native CPU
runtime, verifies hashes, includes licenses, runs tests and actual image inference,
and makes the native package. Keep the terminal open until it exits. The model
must initialize successfully; the command deliberately stops on an error.

Allow several GB of free disk space for tools, weights, temporary files, and the
installer. The final download is larger than the weights alone because it also
contains Electron. Download/build time and inference speed depend on your machine
and connection; a fixed completion time is not guaranteed.

The build network must allow `registry.npmjs.org`, GitHub release assets,
`huggingface.co` and the model CDN hosts it redirects to. If a network filter,
corporate proxy, firewall or ISP blocks those hosts, use a network that allows
these official downloads. Do not disable TLS certificate verification or download
model/executable files from unknown mirrors.

### D. Find and install the result

After the build succeeds, open **`Zenvora-offline/release/`**:

- Windows: run the NSIS `.exe` installer.
- macOS: open the `.dmg` and drag Zenvora to Applications.
- Linux: make the `.AppImage` executable and run it.

Copy the complete installer/AppImage to another compatible computer if desired;
it includes all required inference assets. Do not copy only the JavaScript source
or `llama-server` executable. The installed user does not need Node, Python, Git,
or internet access.

## Verify the actual app is offline

1. Install/open the packaged application, **not** the hosted browser preview.
2. Disconnect Wi-Fi/Ethernet or block outbound network access for Zenvora.
3. Wait for **100% Offline Mode — Local Model Ready**.
4. Upload the included sample or a JPG/PNG/WebP photo.
5. Click **Describe image**, then **Explore image**. A generated response should
   stream into the response panel. Test a second question while still offline.
6. Close the app. Its owned `llama-server` process should exit too.

The UI's ready badge confirms that the local model is loaded; it is not by itself
proof that an OS firewall is blocking all outbound traffic. For a stronger automated
Linux check from the source folder, after acquiring assets:

```sh
bash scripts/test-offline-linux.sh
```

That requires `sudo`, `unshare` and `ip`, and runs the actual backend and model
child with only the loopback network interface available.

## Troubleshooting

| Error/symptom | What to do |
|---|---|
| `Local model assets are not installed` | In the source folder run `npm run assets:fetch`, then `npm run assets:verify`. Rebuild the package with `npm run release:local`; the installed app never downloads missing assets. |
| TLS/connection/timeout/403 while downloading | Check whether your build network permits the official host named in the error. Re-run acquisition after connectivity is restored. Do not bypass certificate validation. |
| SHA-256 mismatch / incomplete GGUF | Re-run `npm run assets:fetch`. It reuses verified model files and replaces incorrect downloads. Do not edit hashes to force a pass. |
| `Port 8080 is already in use` | Close the other app/server using that port, then restart Zenvora. It intentionally refuses to trust an unrelated local server. |
| Runtime exits / fails to initialize | Check available RAM, CPU/OS compatibility, and whether the bundled runtime matches the computer's architecture. No real hardware support matrix has been certified yet. |
| Camera denied/unavailable | Grant camera permission in your OS privacy settings, reconnect the camera, or use Upload image. Audio permission is never required. |
| Hosted preview says assets missing | That preview uses the development sandbox. Build/install the native package; uploading a model through the UI is not supported. |
| Output is incorrect or OCR is weak | This is a small 256M model. Use a clear, close-up image, keep questions simple, and verify important details. It is not a reliable document OCR system. |

If a command fails, retain the exact command and its complete error text. Do not
share passwords, access tokens, signing keys, or private image contents when
reporting an issue.
