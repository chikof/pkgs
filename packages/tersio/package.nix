{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  makeWrapper,
  rtk,
  sqlite,
  versionCheckHook,
  maintainers,
}:
buildNpmPackage (finalAttrs: {
  pname = "tersio";
  version = "2.25.23";

  # doctor's subagent-marker check greps the file on PATH; Nix wraps omp, so follow the wrapper's exec to the real binary
  patches = [./doctor-follow-wrapper.patch];

  src = fetchurl {
    url = "https://registry.npmjs.org/@krtclcdy/tersio/-/tersio-${finalAttrs.version}.tgz";
    hash = "sha256-yzJarLkU+p6QAbyrhKntcGAiQuIlLmYp6v/AutNzEww=";
  };

  sourceRoot = "package";

  nativeBuildInputs = [makeWrapper];

  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./tersio-package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-hglxpj4ScPOt0nDTmj2LuAg76TABPQgOTggK5AUFpoc=";

  # scripts/update.sh regenerates the lockfile (devDependencies stripped, as in postPatch) on each bump
  passthru.npmLock = {
    file = "packages/tersio/tersio-package-lock.json";
    jq = "del(.devDependencies)";
  };

  # dist/ is prebuilt in the tarball
  dontNpmBuild = true;

  nativeInstallCheckInputs = [versionCheckHook];
  doInstallCheck = true;

  # omp's own PI_CODING_AGENT_DIR is ignored by tersio (only honored when PI_CODING_AGENT=true), so point the
  # ledger and quota reads at the nix omp's data dir; env overrides still win
  postInstall = ''
    wrapProgram $out/bin/tersio \
      --prefix PATH : ${lib.makeBinPath [rtk sqlite]} \
      --run 'export TERSIO_SESSIONS_DIR="''${TERSIO_SESSIONS_DIR:-$HOME/.local/share/omp/sessions}"' \
      --run 'export TERSIO_AGENT_SESSIONS_DB="''${TERSIO_AGENT_SESSIONS_DB:-$HOME/.local/share/omp/agent.db}"'
  '';

  meta = {
    description = "Token saver and usage tracker for coding agents (caveman, rtk, ponytail, gain dashboard)";
    homepage = "https://github.com/KurutoDenzeru/tersio";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    mainProgram = "tersio";
  };
})
