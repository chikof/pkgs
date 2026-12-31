{
  lib,
  fetchFromGitHub,
  rustPlatform,
  versionCheckHook,
  vimUtils,
  maintainers,
}: let
  version = "2.3.30";
  src = fetchFromGitHub {
    owner = "vyfor";
    repo = "cord.nvim";
    tag = "v${version}";
    hash = "sha256-tfD6CBn/0DrKnrbdKNtxLIUBkXkijQLRWVnmLHS1XNg=";
  };
  cord-server = rustPlatform.buildRustPackage {
    pname = "cord";
    inherit src version;
    cargoHash = "sha256-MXKCHaRU3BYQE9+TJOiwQY+oN27Hz78ot5xr/KpcOsw=";

    # The version in .github/server-version.txt differs from the one in Cargo.toml
    postPatch = ''
      echo "${version}" > .github/server-version.txt
    '';

    # cord depends on nightly features
    RUSTC_BOOTSTRAP = 1;

    # upstream denies warnings, so any lint a newer rustc adds breaks the build
    env.RUSTFLAGS = "--cap-lints warn";

    nativeInstallCheckInputs = [
      versionCheckHook
    ];
    doInstallCheck = true;

    meta.mainProgram = "cord";
  };
in
  vimUtils.buildVimPlugin {
    pname = "cord.nvim";
    inherit src version;

    # Patch the logic used to find the path to the cord server
    # This still lets the user set config.advanced.server.executable_path
    # https://github.com/vyfor/cord.nvim/blob/v2.2.3/lua/cord/server/fs/init.lua#L10-L15
    postPatch = ''
      substituteInPlace lua/cord/server/fs/init.lua \
        --replace-fail \
          "or M.get_data_path()" \
          "or '${cord-server}'"
      echo "${version}" > .github/server-metadata.txt
    '';

    nvimSkipModules = [
      "cord.api.log.file"
    ];

    passthru = {
      # cargoHash lives on the server; scripts/update.sh bumps it as a subpackage
      updateArgs = ["--subpackage" "cord-server"];

      # nix-update --subpackage resolves this
      inherit cord-server;
    };

    meta = {
      description = "Discord Rich Presence for Neovim";
      homepage = "https://github.com/vyfor/cord.nvim";
      license = lib.licenses.asl20;
      changelog = "https://github.com/vyfor/cord.nvim/releases/tag/v${version}";
      maintainers = [maintainers.chiko];
    };
  }
