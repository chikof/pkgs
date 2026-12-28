{
  lib,
  fetchFromGitHub,
  rustPlatform,
  versionCheckHook,
  vimUtils,
  maintainers,
}: let
  version = "2.3.29";
  src = fetchFromGitHub {
    owner = "chikof";
    repo = "duvet.nvim";
    tag = "v${version}";
    hash = "sha256-V5HknKS0f0DkCU5wK/NuhudXjLOApg/Pao2xUiP4iEM=";
  };
  duvet-server = rustPlatform.buildRustPackage {
    pname = "duvet";
    inherit src version;
    cargoHash = "sha256-ICmvwqEaSM39+dMWCY3jaUXGrRXvp8xHSYvmT2UWUGE=";

    # upstream denies warnings, so any lint a newer rustc adds breaks the build
    env.RUSTFLAGS = "--cap-lints warn";

    nativeInstallCheckInputs = [versionCheckHook];
    doInstallCheck = true;

    meta.mainProgram = "duvet";
  };
in
  vimUtils.buildVimPlugin {
    pname = "duvet.nvim";
    inherit src version;

    # Point the server lookup at the store path; users can still set advanced.server.executable_path
    # (lua/duvet/server/fs/init.lua: `<dir>/bin/duvet`).
    postPatch = ''
      substituteInPlace lua/duvet/server/fs/init.lua \
        --replace-fail \
          "or M.get_data_path()" \
          "or '${duvet-server}'"
      echo "${version}" > .github/server-metadata.txt
    '';

    nvimSkipModules = [
      "duvet.api.log.file"
    ];

    passthru = {
      # cargoHash lives on the server; scripts/update.sh bumps it as a subpackage
      updateArgs = ["--subpackage" "duvet-server"];

      # nix-update --subpackage resolves this
      inherit duvet-server;
    };

    meta = {
      description = "Duvet Rich Presence for Neovim";
      homepage = "https://github.com/chikof/duvet.nvim";
      license = lib.licenses.asl20;
      maintainers = [maintainers.chiko];
    };
  }
