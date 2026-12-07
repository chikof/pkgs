#!/usr/bin/env bash
# Re-pin sunhook to the rev the new sunbird src's Cargo.lock names. usage: post-update.sh <new src> <package.nix>
set -euo pipefail
src=$1 file=$2
rev=$(grep -o 'sunhook#[0-9a-f]\{40\}' "$src/Cargo.lock" | head -n 1 | cut -d'#' -f2)
[ -n "$rev" ] || { echo "no sunhook rev in $src/Cargo.lock" >&2; exit 1; }
if grep -q "rev = \"$rev\"" "$file"; then exit 0; fi
base32=$(nix-prefetch-url --unpack "https://github.com/sunbird-tools/sunhook/archive/$rev.tar.gz")
hash=$(nix hash convert --hash-algo sha256 --to sri "$base32")
sed -i "/repo = \"sunhook\"/,/};/{s|rev = \"[0-9a-f]*\"|rev = \"$rev\"|;s|hash = \"[^\"]*\"|hash = \"$hash\"|}" "$file"
echo "sunhook re-pinned to $rev"
