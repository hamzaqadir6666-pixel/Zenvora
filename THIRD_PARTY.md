# Bundled third-party components

- **SmolVLM-256M-Instruct** — HuggingFaceTB, Apache 2.0. Quantized GGUF distribution: `ggml-org/SmolVLM-256M-Instruct-GGUF` on Hugging Face. The asset acquisition script records the resolved model repository commit and downloads the original model license into `resources/licenses/model-LICENSE`.
- **llama.cpp b5932** — ggml-org contributors, MIT. Official CPU release archive, pinned SHA-256 in `scripts/fetch_assets.py`. All sibling shared libraries are retained, not just the executable. License copied into `resources/licenses/llama-LICENSE` at asset setup.
- **Electron** — Electron contributors, MIT; Chromium and Node.js component licenses are shipped by electron-builder with the Electron distribution. Do not remove Electron's generated license files from releases.
- **Inter** — The Inter Project Authors, SIL Open Font License 1.1. Locally bundled Latin variable font from `@fontsource-variable/inter`. License: `ui/assets/inter-LICENSE.txt`.
- **Manrope** — Mikhail Sharanda, SIL Open Font License 1.1. Locally bundled Latin variable font from `@fontsource-variable/manrope`. License: `ui/assets/manrope-LICENSE.txt`.
- **Fruit sample image** — `samples/data/fruits.jpg` from `opencv/opencv`, tag `4.12.0`, distributed under the repository's Apache 2.0 license. Source: https://github.com/opencv/opencv/blob/4.12.0/samples/data/fruits.jpg. License: `ui/assets/sample-LICENSE.txt`. Renamed to `sample-fruit.jpg` without modifying the source file. Used as an optional, locally bundled inference sample.

Zenvora's logo and UI icons are original project assets. Build/test tools are not included in the packaged application. No third-party CDN, font server, analytics, or model host is used at runtime.
