{
  lib,
  fetchFromGitHub,
  rustPlatform,
  cacert,
  versionCheckHook,
  maintainers,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "podkit";
  version = "0.3.2";

  src = fetchFromGitHub {
    owner = "podoes";
    repo = "podkit";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RjsS+xPpnevPnhHku7L2uJ8mYxresUxYOarG0mZ0PAU=";
  };

  cargoHash = "sha256-yM5nRT39RLuyNlHTK+XSOuujxS4ElUzRRNa5HJaGgKI=";

  # the workspace also holds the server and the agent, which are deployed as containers
  cargoBuildFlags = ["--package=cli"];
  cargoTestFlags = ["--package=cli"];
  # the tests build a real HTTPS client, which refuses to start without a certificate store
  nativeCheckInputs = [cacert];

  nativeInstallCheckInputs = [versionCheckHook];
  versionCheckProgramArg = "version";
  doInstallCheck = true;

  meta = {
    description = "Command line and MCP relay for podkit, a self-hosted deployment platform";
    homepage = "https://github.com/podoes/podkit";
    changelog = "https://github.com/podoes/podkit/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.agpl3Plus;
    maintainers = [maintainers.chiko];
    mainProgram = "podkit";
  };
})
