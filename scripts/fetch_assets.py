#!/usr/bin/env python3
"""Build-time only. Acquire verified model weights, CPU runtime, and licenses.

No Python packages, manual browser downloads, or Hugging Face login required.
Large files are intentionally ignored by Git; CI re-acquires them for each package.
"""
import argparse
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import stat
import sys
import tempfile
import urllib.error
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1] / 'resources'
REPO = 'ggml-org/SmolVLM-256M-Instruct-GGUF'
MODELS = ['SmolVLM-256M-Instruct-Q8_0.gguf', 'mmproj-SmolVLM-256M-Instruct-Q8_0.gguf']
TAG = 'b5932'
# Official GitHub release SHA-256 digests. Pinned, never "latest".
RUNTIMES = {
    ('linux', 'x64'): ('ubuntu-x64', '016a3aaf692117d0d55ade3527d71393ac3a2de33c6119aeb3e764589dc21434'),
    ('darwin', 'x64'): ('macos-x64', 'e3c339acda864c65c0b3d0a1f29d4b6d24fa0fa191bc4346499d3c9df4600b7e'),
    ('darwin', 'arm64'): ('macos-arm64', '324e146a7eea308da2fe65b4579abb33df84d56b862730940ed0aaabb223bfe9'),
    ('win32', 'x64'): ('win-cpu-x64', '08ebb316de2bf2902af3ca572ca1a0fb36abaae6344c1a4ed8f2dc50e1a05fa0'),
    ('win32', 'arm64'): ('win-cpu-arm64', '26a9f6732b92728b9c4f189e303c95293bb233ea8b14c26cbbfaaa6fd93567fa'),
}


def digest(file):
    h = hashlib.sha256()
    with open(file, 'rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def request(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Zenvora-build/1.0', 'Accept': 'application/json'}), timeout=30)


def metadata(repo, revision='main'):
    with request(f'https://huggingface.co/api/models/{repo}/revision/{revision}?blobs=true') as response:
        return json.load(response)


def download(url, destination, expected=None, expected_size=None):
    destination = Path(destination)
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.is_file() and expected and digest(destination) == expected:
        print(f'Already verified: {destination.name}', flush=True)
        return
    partial = destination.with_suffix(destination.suffix + '.part')
    print(f'Downloading {destination.name}…', flush=True)
    try:
        with request(url) as response, open(partial, 'wb') as output:
            shutil.copyfileobj(response, output, 1024 * 1024)
        if expected_size and partial.stat().st_size != expected_size:
            raise ValueError(f'Incomplete download: {destination.name}')
        if expected and digest(partial) != expected:
            raise ValueError(f'SHA-256 mismatch: {destination.name}')
        os.replace(partial, destination)
    finally:
        partial.unlink(missing_ok=True)


def fetch_models(revision):
    info = metadata(REPO, revision)
    resolved = info['sha']
    siblings = {entry['rfilename']: entry for entry in info['siblings']}
    for name in MODELS:
        lfs = siblings[name].get('lfs', {})
        expected = lfs.get('sha256') or lfs.get('oid', '').removeprefix('sha256:')
        if len(expected) != 64:
            raise ValueError(f'No upstream LFS SHA-256 for {name}; refusing an unverifiable model.')
        download(f'https://huggingface.co/{REPO}/resolve/{resolved}/{name}', ROOT / 'models' / name, expected, lfs.get('size'))
        with open(ROOT / 'models' / name, 'rb') as model:
            if model.read(4) != b'GGUF':
                raise ValueError(f'{name} is not a GGUF file')
    original = metadata('HuggingFaceTB/SmolVLM-256M-Instruct')
    license_source = install_model_license(original)
    return {'repository': REPO, 'revision': resolved, 'licenseRevision': original['sha'], 'licenseSource': license_source}


def install_model_license(original):
    license_name = next((item['rfilename'] for item in original['siblings'] if item['rfilename'].lower() in ('license', 'license.txt', 'license.md')), None)
    destination = ROOT / 'licenses' / 'model-LICENSE'
    if license_name:
        url = f'https://huggingface.co/HuggingFaceTB/SmolVLM-256M-Instruct/resolve/{original["sha"]}/{license_name}'
        download(url, destination)
        return url
    # This upstream repo declares Apache 2.0 in its model card but has no LICENSE
    # file. Do not infer a license: require that exact upstream declaration.
    declared = original.get('cardData', {}).get('license')
    if declared != 'apache-2.0':
        raise ValueError(f'No model LICENSE file and no explicit Apache 2.0 declaration (found {declared!r}); refusing to package.')
    canonical = Path(__file__).resolve().parent / 'licenses' / 'Apache-2.0.txt'
    if digest(canonical) != 'c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4':
        raise ValueError('Bundled canonical Apache 2.0 license text failed verification.')
    shutil.copyfile(canonical, destination)
    (ROOT / 'licenses' / 'model-NOTICE').write_text(
        'SmolVLM-256M-Instruct — HuggingFaceTB contributors.\n'
        f'Upstream model-card revision: {original["sha"]}\n'
        'https://huggingface.co/HuggingFaceTB/SmolVLM-256M-Instruct\n'
        'The upstream model card explicitly declares license: apache-2.0.\n'
        'Canonical Apache 2.0 license text is included as model-LICENSE.\n', encoding='utf-8')
    return 'apache/.github LICENSE, git blob 261eeb9e9f8b2b4b0d119366dda99c6fd7d35c64; declaration in upstream model-card metadata'


def extract_zip(archive, target):
    # Reject traversal. Preserve symlinks used by shared libraries, but only within the archive.
    with zipfile.ZipFile(archive) as bundle:
        for entry in bundle.infolist():
            destination = target / entry.filename
            if not destination.resolve().is_relative_to(target.resolve()):
                raise ValueError('Unsafe runtime archive entry')
            mode = entry.external_attr >> 16
            if stat.S_ISLNK(mode):
                link = bundle.read(entry).decode()
                if not (destination.parent / link).resolve().is_relative_to(target.resolve()):
                    raise ValueError('Unsafe runtime library link')
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.symlink_to(link)
            else:
                bundle.extract(entry, target)
                if mode and destination.is_file():
                    destination.chmod(mode & 0o777)


def fetch_runtime(target_platform, arch):
    asset, checksum = RUNTIMES[(target_platform, arch)]
    name = f'llama-{TAG}-bin-{asset}.zip'
    executable = 'llama-server.exe' if target_platform == 'win32' else 'llama-server'
    with tempfile.TemporaryDirectory(prefix='zenvora-assets-') as temp:
        temp = Path(temp)
        archive = temp / name
        download(f'https://github.com/ggml-org/llama.cpp/releases/download/{TAG}/{name}', archive, checksum)
        extracted = temp / 'extracted'
        extracted.mkdir()
        extract_zip(archive, extracted)
        server = next(extracted.rglob(executable), None)
        if not server:
            raise ValueError('Official archive does not contain llama-server')
        # Keep the executable with ALL sibling libraries/subdirectories; a binary alone is insufficient.
        target = ROOT / 'bin'
        for child in target.iterdir():
            if child.name == '.gitkeep':
                continue
            if child.is_dir() and not child.is_symlink():
                shutil.rmtree(child)
            else:
                child.unlink()
        shutil.copytree(server.parent, target, symlinks=True, dirs_exist_ok=True)
        if target_platform != 'win32':
            (target / executable).chmod(0o755)
    # Keep the exact pinned upstream license locally; unauthenticated GitHub API
    # quotas are shared across hosted runner IPs and must not break a build.
    license_file = Path(__file__).resolve().parent / 'licenses' / 'llama-MIT.txt'
    if digest(license_file) != 'e562a2ddfaf8280537795ac5ecd34e3012b6582a147ef69ba6a6a5c08c84757d':
        raise ValueError('Pinned llama.cpp b5932 license failed verification.')
    shutil.copyfile(license_file, ROOT / 'licenses' / 'llama-LICENSE')
    return {'tag': TAG, 'asset': name, 'archiveSha256': checksum}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--platform', choices=['linux', 'darwin', 'win32'], default={'Linux': 'linux', 'Darwin': 'darwin', 'Windows': 'win32'}.get(platform.system()))
    parser.add_argument('--arch', choices=['x64', 'arm64'], default='arm64' if platform.machine().lower() in ('arm64', 'aarch64') else 'x64')
    parser.add_argument('--model-revision', default='main', help='Optional immutable Hugging Face commit; the resolved SHA is recorded in the manifest.')
    args = parser.parse_args()
    if (args.platform, args.arch) not in RUNTIMES:
        parser.error('No pinned CPU runtime for this target. Linux currently supports x64 only.')
    for folder in ['models', 'bin', 'licenses']:
        (ROOT / folder).mkdir(parents=True, exist_ok=True)
    # Remove the ready marker first: partial asset setups must never look installable.
    (ROOT / 'manifest.json').unlink(missing_ok=True)
    errors = []
    results = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        tasks = {pool.submit(fetch_models, args.model_revision): 'model', pool.submit(fetch_runtime, args.platform, args.arch): 'runtime'}
        for future in concurrent.futures.as_completed(tasks):
            key = tasks[future]
            try:
                results[key] = future.result()
            except Exception as error:
                errors.append(f'{key}: {error}')
    if errors:
        if os.environ.get('GITHUB_ACTIONS') == 'true':
            for error in errors:
                escaped = error.replace('%', '%25').replace('\r', '%0D').replace('\n', '%0A')
                print(f'::error title=Asset setup failed::{escaped}', flush=True)
        print('\nAsset setup did not complete. No package can be built:\n  ' + '\n  '.join(errors), file=sys.stderr)
        print('Build-time access to huggingface.co and its CDN, github.com and GitHub release assets is required. Installed apps never use those hosts.', file=sys.stderr)
        return 1
    files = []
    for folder in ['models', 'bin', 'licenses']:
        for file in sorted((ROOT / folder).rglob('*')):
            if file.is_file() and file.name != '.gitkeep' and not file.name.endswith('.part'):
                files.append({'path': file.relative_to(ROOT).as_posix(), 'size': file.stat().st_size, 'sha256': digest(file)})
    manifest = {'schema': 1, 'platform': args.platform, 'arch': args.arch, 'sources': results, 'files': files}
    (ROOT / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
    print(f'\nReady: {len(files)} verified local files. Run npm run assets:verify, then npm run dist.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
