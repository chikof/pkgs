{
  lib,
  fetchFromGitHub,
  rustPlatform,
  makeWrapper,
  cargo,
  versionCheckHook,
  maintainers,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "symposium";
  version = "0.7.0";

  src = fetchFromGitHub {
    owner = "symposium-dev";
    repo = "symposium";
    tag = "symposium-v${finalAttrs.version}";
    hash = "sha256-uEquwuGxv9w+LE/keQvlvKJ2cBMMXuxA/gTNr/AelqY=";
  };

  cargoHash = "sha256-AJ3s60ekVaGBPiYrDWCW+T5loDsr4vr2j4PsaTItaQM=";

  passthru.updateArgs = ["--version-regex=symposium-v(.*)"];

  # applied in postPatch, not `patches`: nix-update builds with the new src and the old cargoHash to find patches
  # merged upstream, and that build dies on the stale vendor hash
  # exits 1 with no reason when a plugin hook blocks a call (still the case in 0.7.0); the patch makes it exit 2 with stderr
  postPatch = ''
    patch -p1 < ${./symposium-hook-block-exit-2.patch}
  '';

  # tests fetch crates.io / git sources
  doCheck = false;

  __structuredAttrs = true;

  nativeInstallCheckInputs = [versionCheckHook];
  doInstallCheck = true;

  nativeBuildInputs = [makeWrapper];

  # `cargo agents sync` shells out to `cargo metadata`; suffix so a project toolchain wins
  postInstall = ''
    wrapProgram $out/bin/cargo-agents --suffix PATH : ${lib.makeBinPath [cargo]}
  '';

  meta = {
    description = "Installs per-crate skills, hooks and MCP servers into AI coding agents (cargo agents)";
    homepage = "https://symposium.dev";
    changelog = "https://github.com/symposium-dev/symposium/releases/tag/symposium-v${finalAttrs.version}";
    license = with lib.licenses; [mit asl20];
    maintainers = [maintainers.chiko];
    mainProgram = "cargo-agents";
  };
})
