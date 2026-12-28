{
  lib,
  fetchFromGitHub,
  gitMinimal,
  rustPlatform,
  aws-lc,
  pkg-config,
  versionCheckHook,
  maintainers,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "fallow";

  version = "4.1.0";

  src = fetchFromGitHub {
    owner = "fallow-rs";
    repo = "fallow";
    tag = "v${finalAttrs.version}";
    hash = "sha256-nPABzKL/W+53Ua0ZxnRgAdq1mj1FiGNhFKaErCXGvI8=";
  };

  cargoHash = "sha256-3U2r00jUFT54hhbOWhroNKXuiYiHY1XGawzKW4h1drk=";

  doCheck = false;

  __structuredAttrs = true;

  buildAndTestSubdir = "crates/cli";

  # aws-lc-sys, a dependency since 4.0: nixpkgs tells it to use the system library
  nativeBuildInputs = [pkg-config];
  buildInputs = [aws-lc];

  nativeCheckInputs = [
    gitMinimal
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [versionCheckHook];

  meta = {
    description = "Rust-native codebase intelligence for TypeScript and JavaScript";
    homepage = "https://docs.fallow.tools";
    changelog = "https://github.com/fallow-rs/fallow/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    mainProgram = "fallow";
  };
})
