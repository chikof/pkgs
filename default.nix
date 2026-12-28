# Non-flake entry point (nix-update, nix-build). Uses the nixpkgs pinned in flake.lock.
{
  system ? builtins.currentSystem,
}: let
  n = (builtins.fromJSON (builtins.readFile ./flake.lock)).nodes.nixpkgs.locked;
in
  import ./packages.nix (import (builtins.fetchTarball {
      url = "https://github.com/${n.owner}/${n.repo}/archive/${n.rev}.tar.gz";
      sha256 = n.narHash;
    }) {
      inherit system;
      config.allowUnfree = true;
    })
