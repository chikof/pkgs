#!/usr/bin/env bash
# Pin version and hash to Discord's newest canary Phoenix package. usage: update.sh <package.nix>
set -euo pipefail
file=$1
full=$(curl -fsS 'https://discord.com/api/updates/distributions/phoenix/manifests/latest?channel=canary&platform=linux&arch=x64' | jq .full)
version=$(jq -r '.host_version | join(".")' <<<"$full")
[ -n "$version" ] || { echo "no host_version in the canary manifest" >&2; exit 1; }
[ "$(jq -r .url <<<"$full")" = "https://canary.dl2.discordapp.net/distro/phoenix/canary/linux/x64/$version/full.distro" ] ||
  { echo "canary package URL no longer follows package.nix's pattern" >&2; exit 1; }
hash=$(nix hash convert --hash-algo sha256 --to sri "$(jq -r .package_sha256 <<<"$full")")
sed -i -E "s|(version = \")[^\"]*\"|\1$version\"|; s|(hash = \")[^\"]*\"|\1$hash\"|" "$file"
