# Every packages/<name>/package.nix, called with nixpkgs plus the other packages here; a directory without a
# package.nix is a nested set, so packages/vimPlugins/cord-nvim is `vimPlugins.cord-nvim`.
pkgs: let
  packages = pkgs.lib.packagesFromDirectoryRecursive {
    callPackage = pkgs.newScope ({maintainers = import ./lib/maintainers.nix;} // packages);
    directory = ./packages;
  };
in
  packages
