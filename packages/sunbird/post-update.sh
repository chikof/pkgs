#!/usr/bin/env bash
# Re-pin sunhook to the rev the new sunbird src's Cargo.lock names, and the Discord build to the one web/discord.json pins. usage: post-update.sh <new src> <package.nix>
set -euo pipefail
src=$1 file=$2
rev=$(grep -o 'sunhook#[0-9a-f]\{40\}' "$src/Cargo.lock" | head -n 1 | cut -d'#' -f2)
[ -n "$rev" ] || { echo "no sunhook rev in $src/Cargo.lock" >&2; exit 1; }
if ! grep -q "rev = \"$rev\"" "$file"; then
  base32=$(nix-prefetch-url --unpack "https://github.com/sunbird-tools/sunhook/archive/$rev.tar.gz")
  hash=$(nix hash convert --hash-algo sha256 --to sri "$base32")
  sed -i "/repo = \"sunhook\"/,/};/{s|rev = \"[0-9a-f]*\"|rev = \"$rev\"|;s|hash = \"[^\"]*\"|hash = \"$hash\"|}" "$file"
  echo "sunhook re-pinned to $rev"
fi

# the Discord build Sunbird's patches are tested against: Discord's own package, hashed by upstream
pin=$(jq -c '.distros["linux-x86_64"]' "$src/web/discord.json")
version=$(jq -r .version <<<"$pin") url=$(jq -r .url <<<"$pin")
case $url in "https://"*.dl2.discordapp.net/distro/phoenix/*/linux/x64/"$version"/full.distro) ;; *) echo "unexpected Discord pin url: $url" >&2; exit 1 ;; esac
hash=$(nix hash convert --hash-algo sha256 --to sri "$(jq -r .sha256 <<<"$pin")")
sed -i "/discord = discord-canary.overrideAttrs/,/});/{s|version = \"[^\"]*\"|version = \"$version\"|;s|url = \"[^\"]*\"|url = \"$url\"|;s|hash = \"[^\"]*\"|hash = \"$hash\"|}" "$file"
echo "Discord pinned to $version"
