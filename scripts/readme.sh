#!/usr/bin/env bash
# Regenerate the package table in README.md from meta.description.  --check only reports whether it is current.
set -euo pipefail
cd "$(dirname "$0")/.."
sys=$(nix eval --raw --impure --expr builtins.currentSystem)
table=$(nix eval --json ".#legacyPackages.$sys" --apply '
  let
    flatten = prefix: set: builtins.concatLists (map (n: let p = set.${n}; in
      if p.type or "" == "derivation" then [ { name = prefix + n; inherit (p.meta) description; } ]
      else flatten "${prefix}${n}." p) (builtins.attrNames set));
  in flatten ""' | jq -r '"| Name | Description |", "| --- | --- |", (.[] | "| `\(.name)` | \(.description) |")')
new=$(TABLE=$table awk '
  /^<!-- packages:end -->$/ { skip = 0 }
  !skip
  /^<!-- packages:start/ { print ENVIRON["TABLE"]; skip = 1 }' README.md)
if [ "${1:-}" = --check ]; then
  diff README.md <(echo "$new") || { echo "README.md is stale: run scripts/readme.sh" >&2; exit 1; }
else
  echo "$new" >README.md
fi
