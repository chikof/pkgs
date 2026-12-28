#!/usr/bin/env bash
# One markdown digest of the known advisories (osv.dev) across packages.
#   scripts/advisories.sh <out.md> [attr...]   default: every package
# Prints "<confirmed> <unconfirmed> <packages>" on stdout, unconfirmed being the lockfile entries the build does not prove; a package whose scan failed is a ::warning:: and left out.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$1
shift
attrs=("$@")
[ ${#attrs[@]} -gt 0 ] || mapfile -t attrs < <(scripts/attrs.sh all)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
PATH=$(nix build -f default.nix nixploit --no-link --print-out-paths)/bin:$PATH
# its own database: one in ~/.cache may hold other feeds, which would add matches the weekly run does not have
export NIXPLOIT_CACHE_DIR=$tmp/nixploit
nixploit --cache-dir "$NIXPLOIT_CACHE_DIR" update --provider osv --ecosystem PyPI >&2
python=$(scripts/attrs.sh python)
confirmed=0 unconfirmed=0 pkgs=0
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
  c=$(jq '[.[] | select(.source == "shipped" or .source == "closure")] | length' "$tmp/$a.json")
  confirmed=$((confirmed + c))
  unconfirmed=$((unconfirmed + n - c))
  pkgs=$((pkgs + 1))
  printf '%s\t%s\t%s\n' "$c" "$((n - c))" "$a" >>"$tmp/counts"
done
{
  if [ "$pkgs" -gt 0 ]; then
    printf 'Known advisories in the packages on main. Those marked `shipped` are in the built package. Those marked with a lockfile are unconfirmed: the build does not say whether it contains them, and lockfiles also list development tools. Both clear when upstream updates the dependency; `scripts/update.sh` and `scripts/promote.sh` block a bump that adds one. Those marked `closure` are Python dependencies from nixpkgs and clear with a nixpkgs bump.\n\n| Package | Confirmed | Unconfirmed |\n| --- | --- | --- |\n'
    sort -k1,1nr -k2,2nr "$tmp/counts" | while IFS=$'\t' read -r c u a; do printf '| `%s` | %s | %s |\n' "$a" "$c" "$u"; done
    # an issue body holds 65536 chars (scripts/issue.sh cuts at 60000): list whole packages until the budget is spent
    size=$(wc -c <"$tmp/counts")
    sort -k1,1nr -k2,2nr "$tmp/counts" | while IFS=$'\t' read -r c u a; do
      block=$(printf '\n<details><summary><code>%s</code> (%s)</summary>\n\n%s\n\n</details>\n' "$a" "$((c + u))" "$(scripts/vulns.sh table "$tmp/$a.json")")
      size=$((size + ${#block}))
      if [ "$size" -gt 50000 ]; then printf '\nToo long to list: `%s`, see `scripts/vulns.sh`.\n' "$a"; continue; fi
      printf '%s\n' "$block"
    done
  fi
} >"$out"
echo "$confirmed $unconfirmed $pkgs"
