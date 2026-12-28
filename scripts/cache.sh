#!/usr/bin/env bash
# Push a built package and its runtime closure to the public binary cache.  usage: scripts/cache.sh <attr>
# Does nothing without CACHIX_AUTH_TOKEN, and for packages that must not be published (scripts/attrs.sh cacheable).
set -euo pipefail
cd "$(dirname "$0")/.."
[ -n "${CACHIX_AUTH_TOKEN:-}" ] || { echo "no CACHIX_AUTH_TOKEN, not pushing $1"; exit 0; }
cacheable=$(scripts/attrs.sh cacheable)
grep -qxF -- "$1" <<<"$cacheable" || { echo "$1 must not be published, not pushing"; exit 0; }
nix build ".#$1" --no-link --print-out-paths | cachix push chiko-pkgs
