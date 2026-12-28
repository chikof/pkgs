#!/usr/bin/env bash
# Every check that builds no package; CI runs this same script.  usage: nix develop -c scripts/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."
alejandra -q --check .
shellcheck scripts/*.sh packages/*/*.sh
actionlint -ignore SC2016
zizmor --offline --quiet --min-severity medium .github
scripts/readme.sh --check
nix flake check --no-build --all-systems
