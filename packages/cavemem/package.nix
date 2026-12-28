{
  fetchFromGitHub,
  fetchPnpmDeps,
  lib,
  makeWrapper,
  nodejs_24,
  node-gyp,
  pkg-config,
  pnpm_10,
  pnpmConfigHook,
  python3,
  sqlite,
  stdenv,
  versionCheckHook,
  maintainers,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "cavemem";
  version = "0.2.1";

  src = fetchFromGitHub {
    owner = "JuliusBrussee";
    repo = "cavemem";
    tag = "v${finalAttrs.version}";
    hash = "sha256-0YkpwaBYyH/nJCV0Y2EvaFL1KEvVtgf/tN2h1azwdNg=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_10;
    fetcherVersion = 3;
    hash = "sha256-/C4HE52RMiabYQBhLZbVmVdFUaL1/MrvlAORGWuEfbU=";
  };

  postPatch = ''
    echo "node-linker=hoisted" >> .npmrc
  '';

  nativeBuildInputs = [
    nodejs_24
    pnpm_10
    pnpmConfigHook
    makeWrapper
    python3
    pkg-config
    # its wrapper points at the headers of the Node it was built with
    (node-gyp.override {nodejs = nodejs_24;})
  ];

  buildInputs = [
    sqlite
  ];

  buildPhase = ''
    runHook preBuild
    pnpm --filter cavemem build
    # that needed the dev toolchain; what gets installed is the CLI with its runtime dependencies only
    rm -rf node_modules {apps,packages}/*/node_modules
    pnpm install --filter cavemem --prod --offline --frozen-lockfile --ignore-scripts
    pushd node_modules/better-sqlite3
    node-gyp rebuild
    popd
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/cavemem
    cp -r apps/cli/dist $out/lib/cavemem/
    cp apps/cli/package.json $out/lib/cavemem/
    cp -rL node_modules $out/lib/cavemem/
    mkdir -p $out/bin
    makeWrapper ${nodejs_24}/bin/node $out/bin/cavemem \
      --add-flags "$out/lib/cavemem/dist/index.js"
    runHook postInstall
  '';

  nativeInstallCheckInputs = [versionCheckHook];
  doInstallCheck = true;

  meta = with lib; {
    description = "Cross-agent persistent memory for AI coding assistants";
    homepage = "https://github.com/JuliusBrussee/cavemem";
    license = licenses.mit;
    platforms = platforms.linux ++ platforms.darwin;
    maintainers = [maintainers.chiko];
    mainProgram = "cavemem";
  };
})
