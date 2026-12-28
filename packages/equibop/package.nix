{
  fetchFromGitHub,
  git,
  lib,
  nodejs,
  pnpm_12,
  fetchPnpmDeps,
  pnpmConfigHook,
  stdenv,
  maintainers,
  buildWebExtension ? false,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "equicord";
  version = "0-unstable-2026-12-08";

  src = fetchFromGitHub {
    owner = "Equicord";
    repo = "Equicord";
    rev = "d4e64e006cc0c6172ff1069b598ddb76d9a94441";
    hash = "sha256-DAy8wFNYT4EAHsZRzT97ceX8XCQ9r+agXxxWC0EJXjo=";
  };

  # nixpkgs' pnpm 12.9 cannot parse `<name>:peer` overrides; the lockfile already has their result, so drop them from both files
  postPatch = ''
    sed -i -E "/^ +[^ ]+:peer[\"']?: /d" pnpm-workspace.yaml pnpm-lock.yaml
  '';

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src postPatch;
    pnpm = pnpm_12;
    fetcherVersion = 5;
    hash = "sha256-bqjPMcJ31w77w1H3MuEwVdHBOSKedabpbaKFWmgUVy4=";
  };

  nativeBuildInputs = [
    git
    nodejs
    pnpmConfigHook
    pnpm_12
  ];

  env = {
    EQUICORD_REMOTE = "${finalAttrs.src.owner}/${finalAttrs.src.repo}";
    EQUICORD_HASH = "${finalAttrs.src.rev}";
  };

  buildPhase = ''
    runHook preBuild

    pnpm run ${
      if buildWebExtension
      then "buildWeb"
      else "build"
    } \
      -- --standalone --disable-updater

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    cp -r dist/${lib.optionalString buildWebExtension "chromium-unpacked/"} $out

    runHook postInstall
  '';

  passthru.updateArgs = ["--version=branch"];

  meta = {
    description = "Other cutest Discord client mod";
    homepage = "https://github.com/Equicord/Equicord";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.unix;
    maintainers = [maintainers.chiko];
  };
})
