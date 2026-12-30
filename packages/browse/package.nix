{
  lib,
  fetchFromGitHub,
  rustPlatform,
  makeBinaryWrapper,
  versionCheckHook,
  maintainers,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "browse";
  version = "0.5.3";

  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "browse";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pWARYbeOSxqMENiM6oErx3ard4wwbpgR9vVRzpCbDjg=";
  };

  cargoRoot = "rust";
  buildAndTestSubdir = "rust";
  cargoHash = "sha256-mdMFt78qWv3b2deqweMnn72cVfIHYAxcU1tnuxhXeWM=";

  env.BROWSE_VERSION = finalAttrs.version;
  cargoBuildFlags = ["--package=browse"];
  # the workspace tests drive real browsers and local servers
  doCheck = false;

  nativeBuildInputs = [makeBinaryWrapper];
  # updates come from this repo; without this it tells agents to install a self-updating copy
  postInstall = ''
    wrapProgram $out/bin/browse --set-default OPENCODE_BROWSER_AUTO_UPDATE off
  '';

  nativeInstallCheckInputs = [versionCheckHook];
  versionCheckProgramArg = "--version";
  doInstallCheck = true;

  meta = {
    description = "MCP server and CLI that let AI agents use your real browser";
    homepage = "https://github.com/anomalyco/browse";
    changelog = "https://github.com/anomalyco/browse/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    mainProgram = "browse";
  };
})
