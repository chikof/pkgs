#!/usr/bin/env bash
# Package attrs for the current system, one per line.
#   scripts/attrs.sh all
#   scripts/attrs.sh updatable        without passthru.noUpdate
#   scripts/attrs.sh cacheable        neither unfree nor passthru.noCache
#   scripts/attrs.sh python           built by nixpkgs' Python builders
#   scripts/attrs.sh changed <rev>    derivation differs from <rev>, so a nixpkgs bump marks everything it reaches;
#                                     a <rev> that is empty or unknown to git yields all
set -euo pipefail
cd "$(dirname "$0")/.."
sys=$(nix eval --raw --impure --expr builtins.currentSystem)
info() { nix eval --json "$1#legacyPackages.$sys" --apply "$(cat scripts/attrs.nix)"; }
case ${1:-} in
all) info . | jq -r 'keys[]' ;;
updatable) info . | jq -r 'to_entries[] | select(.value.update).key' ;;
cacheable) info . | jq -r 'to_entries[] | select(.value.cache).key' ;;
python) info . | jq -r 'to_entries[] | select(.value.python).key' ;;
changed)
  base=${2:-}
  if [ -z "$base" ] || ! base=$(git rev-parse -q --verify "$base^{commit}"); then
    echo "attrs.sh: base '${2:-}' unavailable, listing every package" >&2
    exec scripts/attrs.sh all
  fi
  echo "attrs.sh: comparing against $base" >&2
  old=$(info "git+file://$PWD?rev=$base&shallow=1")
  info . | jq -r --argjson old "$old" 'to_entries[] | select(.value.drv != $old[.key].drv).key'
  ;;
*)
  echo "usage: scripts/attrs.sh all | updatable | cacheable | python | changed <rev>" >&2
  exit 2
  ;;
esac
