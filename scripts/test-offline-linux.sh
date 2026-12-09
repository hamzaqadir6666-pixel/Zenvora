#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# This requires Linux CAP_SYS_ADMIN (normal GitHub-hosted Ubuntu runners support sudo).
# Both Node and its real llama-server child inherit the namespace: no NIC, DNS or default route.
sudo env GITHUB_ACTIONS="${GITHUB_ACTIONS:-false}" unshare --net -- bash -c 'ip link set dev lo up; exec "$1" scripts/offline-smoke.cjs --require-isolated-network' _ "$(command -v node)"
