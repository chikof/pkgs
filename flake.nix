{
  description = "My custom nix packages";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs = {
    self,
    nixpkgs,
    systems,
    ...
  }: let
    inherit (nixpkgs) lib;
    forAllSystems = f:
      lib.genAttrs (import systems) (system:
        f system (import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        }));
  in {
    lib.maintainers = import ./lib/maintainers.nix;

    # everything, nested sets (vimPlugins) included; scripts/ and CI read this one
    legacyPackages = forAllSystems (_: import ./packages.nix);

    # `packages` may hold only derivations, and only those that support the system
    packages = forAllSystems (system: pkgs:
      lib.filterAttrs (_: p: lib.isDerivation p && lib.meta.availableOn pkgs.stdenv.hostPlatform p)
      self.legacyPackages.${system});

    checks = forAllSystems (system: _: self.packages.${system} // self.legacyPackages.${system}.vimPlugins);

    overlays.default = _: prev: let
      packages = import ./packages.nix prev;
    in
      packages // {vimPlugins = prev.vimPlugins // packages.vimPlugins;};

    formatter = forAllSystems (_: pkgs: pkgs.alejandra);

    devShells = forAllSystems (_: pkgs: {
      default = pkgs.mkShell {
        packages = with pkgs; [
          actionlint
          alejandra
          dix
          jq
          nix-update
          nodejs
          osv-scanner
          rust-audit-info
          shellcheck
          zizmor
        ];
        # nix-update merges patches with `import <nixpkgs>`
        NIX_PATH = "nixpkgs=${nixpkgs}";
      };
    });
  };
}
