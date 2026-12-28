#!/usr/bin/env bash
# Land the flake.lock commit on main if every package built against it; otherwise one issue lists what broke.
#   scripts/land-lock.sh <commit> <attrs.json> <reports-dir>
# <reports-dir>/<attr>.md comes from build.yml: empty for a build that passed. A missing one counts as broken.
set -euo pipefail
cd "$(dirname "$0")/.."
commit=$1 reports=$3
body=$(mktemp)
trap 'rm -f "$body"' EXIT
broken=()
while read -r attr; do
  report=$reports/$attr.md
  if [ -f "$report" ] && [ ! -s "$report" ]; then continue; fi
  broken+=("$attr")
  printf '## `%s`\n\n%s\n\n' "$attr" "$(cat "$report" 2>/dev/null || echo 'The build job ended without a result; see the run.')" >>"$body"
done < <(jq -r '.[]' <<<"$2")
if [ ${#broken[@]} -gt 0 ]; then
  scripts/issue.sh upsert update-blocked flake.lock "flake.lock: nixpkgs update breaks ${broken[*]}" "$body"
  exit 0
fi
git fetch -q origin main "$commit"
git checkout -q --detach "$commit"
if ! git rebase -q origin/main; then
  git rebase --abort
  echo "::warning::flake.lock: conflicts with main; retrying next run"
elif ! git push -q origin HEAD:main; then
  echo "::warning::flake.lock: main moved; retrying next run"
else
  scripts/issue.sh close update-blocked flake.lock "nixpkgs update landed."
  git push -q origin --delete update/nixpkgs
  # a push made with the workflow token starts no ci run; this one fills the binary cache
  gh workflow run ci.yml --ref main
fi
