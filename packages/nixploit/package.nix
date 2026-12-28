{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  sqlite,
  maintainers,
}:
rustPlatform.buildRustPackage {
  pname = "nixploit";
  version = "0.1.0-unstable-2026-11-14";

  src = fetchFromGitHub {
    owner = "manic-systems";
    repo = "nixploit";
    rev = "bf0698f5981d0126655ee9f41d845c05706fc390";
    hash = "sha256-JwW9tmHvCXsi2SY4soAQoQLnjs2V70+r8q/oob/aFB8=";
  };

  cargoHash = "sha256-pWqkgAmAGWIJtPZ5ZCidgtbxLRFvNUAT2nGHqxQtfi0=";

  nativeBuildInputs = [pkg-config];
  buildInputs = [sqlite];

  passthru.updateArgs = ["--version=branch"];

  meta = {
    description = "Vulnerability scanner for Nix closures, against NVD and OSV";
    homepage = "https://github.com/manic-systems/nixploit";
    license = lib.licenses.eupl12;
    maintainers = [maintainers.chiko];
    mainProgram = "nixploit";
  };
}
