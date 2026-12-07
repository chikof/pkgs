#!/usr/bin/env bash
# One markdown digest of the known advisories (osv.dev) across packages.
#   scripts/advisories.sh <out.md> [attr...]   default: every package
# Prints "<advisories> <packages>" on stdout; a package whose scan failed is a ::warning:: and left out.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$1
shift
attrs=("$@")
[ ${#attrs[@]} -gt 0 ] || mapfile -t attrs < <(scripts/list.sh)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
total=0 pkgs=0
for a in "${attrs[@]}"; do
  if ! scripts/vulns.sh scan "$a" >"$tmp/$a.json"; then
    echo "::warning::$a: advisory scan failed; not in this digest"
    continue
  fi
  n=$(jq length "$tmp/$a.json")
  [ "$n" -gt 0 ] || continue
  total=$((total + n))
  pkgs=$((pkgs + 1))
  printf '%s\t%s\n' "$n" "$a" >>"$tmp/counts"
done
{
  if [ "$total" -gt 0 ]; then
    printf 'Known advisories in the lockfiles each package ships on main. `scripts/update.sh` and `scripts/promote.sh` block a bump that adds one, so these clear when upstream updates the dependency.\n\n| Package | Advisories |\n| --- | --- |\n'
    sort -rn "$tmp/counts" | while IFS=$'\t' read -r n a; do printf '| `%s` | %s |\n' "$a" "$n"; done
    # an issue body holds 65536 chars (scripts/issue.sh cuts at 60000): list whole packages until the budget is spent
    size=$(wc -c <"$tmp/counts")
    sort -rn "$tmp/counts" | while IFS=$'\t' read -r n a; do
      block=$(printf '\n<details><summary><code>%s</code> (%s)</summary>\n\n%s\n\n</details>\n' "$a" "$n" "$(scripts/vulns.sh table "$tmp/$a.json")")
      size=$((size + ${#block}))
      if [ "$size" -gt 50000 ]; then printf '\nMore in `scripts/vulns.sh scan %s`.\n' "$a"; continue; fi
      printf '%s\n' "$block"
    done
  fi
} >"$out"
echo "$total $pkgs"
