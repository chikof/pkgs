#!/usr/bin/env bash
# One markdown digest of the known advisories (osv.dev) across packages.
#   scripts/advisories.sh <out.md> [attr...]   default: every package
# Prints "<advisories> <packages>" on stdout; a package whose scan failed is a ::warning:: and left out.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$1
shift
attrs=("$@")
[ ${#attrs[@]} -gt 0 ] || mapfile -t attrs < <(scripts/attrs.sh all)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
PATH=$(nix build -f default.nix nixploit --no-link --print-out-paths)/bin:$PATH
nixploit update --provider osv --ecosystem PyPI >&2
python=$(scripts/attrs.sh python)
total=0 pkgs=0
for a in "${attrs[@]}"; do
  if ! scripts/vulns.sh scan "$a" >"$tmp/scan" || ! scripts/vulns.sh shipped "$a" "$tmp/scan" >"$tmp/$a.json"; then
    echo "::warning::$a: advisory scan failed; not in this digest"
    continue
  fi
  if grep -qxF -- "$a" <<<"$python"; then
    if scripts/vulns.sh closure "$a" >"$tmp/closure"; then
      jq -s add "$tmp/$a.json" "$tmp/closure" >"$tmp/merged"
      mv "$tmp/merged" "$tmp/$a.json"
    else
      echo "::warning::$a: closure scan failed; its Python dependencies are not in this digest"
    fi
  fi
  n=$(jq length "$tmp/$a.json")
  [ "$n" -gt 0 ] || continue
  total=$((total + n))
  pkgs=$((pkgs + 1))
  printf '%s\t%s\n' "$n" "$a" >>"$tmp/counts"
done
{
  if [ "$total" -gt 0 ]; then
    printf 'Known advisories in the packages on main. Those marked `shipped` are in the built package. Those marked with a lockfile may not be: the build does not say what it contains, so every entry counts, including development tools. Both clear when upstream updates the dependency; `scripts/update.sh` and `scripts/promote.sh` block a bump that adds one. Those marked `closure` are Python dependencies from nixpkgs and clear with a nixpkgs bump.\n\n| Package | Advisories |\n| --- | --- |\n'
    sort -rn "$tmp/counts" | while IFS=$'\t' read -r n a; do printf '| `%s` | %s |\n' "$a" "$n"; done
    # an issue body holds 65536 chars (scripts/issue.sh cuts at 60000): list whole packages until the budget is spent
    size=$(wc -c <"$tmp/counts")
    sort -rn "$tmp/counts" | while IFS=$'\t' read -r n a; do
      block=$(printf '\n<details><summary><code>%s</code> (%s)</summary>\n\n%s\n\n</details>\n' "$a" "$n" "$(scripts/vulns.sh table "$tmp/$a.json")")
      size=$((size + ${#block}))
      if [ "$size" -gt 50000 ]; then printf '\nToo long to list: `%s`, see `scripts/vulns.sh`.\n' "$a"; continue; fi
      printf '%s\n' "$block"
    done
  fi
} >"$out"
echo "$total $pkgs"
