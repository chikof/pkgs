# The Duvet desktop app: SvelteKit UI built by vite, wrapped by `electrobun build` into a plain
# app directory (launcher + bun + CEF), run through a wrapper that supplies the runtime env.
# Adapted from the nix/ directory upstream ships.
{
  lib,
  stdenv,
  fetchFromGitHub,
  runCommand,
  callPackage,
  bun,
  nodejs,
  cacert,
  makeWrapper,
  wrapGAppsHook3,
  gtk3,
  glib,
  gsettings-desktop-schemas,
  adwaita-icon-theme,
  xdg-utils,
  playerctl,
  maintainers,
  # Which platform the app tells the API it is (X-Duvet-Client and the gateway's identify). null keeps the app's own,
  # desktop-linux, for which production names no end-to-end encryption minimum yet, so DMs stay off. Anything else
  # makes this client claim to be that platform to the server: `duvet-desktop.override {clientPlatform = "desktop-windows";}`.
  clientPlatform ? null,
}: let
  electrobun-runtime = callPackage ./electrobun-runtime.nix {inherit maintainers;};

  # Fixed-output: network is allowed here, and only here. Set `outputHash` to lib.fakeHash,
  # build, and copy the hash from the error after changing either bun.lock or a patch in
  # patches or src/mainview/patches.
  mkNodeModules = {
    src,
    version,
  }: let
    # Only manifests, so editing source never re-downloads node_modules.
    depsSrc = runCommand "duvet-desktop-deps-src" {} ''
      cd ${src}
      mkdir -p $out/src/mainview
      cp -r package.json bun.lock patches $out/
      cp -r src/mainview/package.json src/mainview/bun.lock src/mainview/.npmrc src/mainview/patches $out/src/mainview/
    '';
  in
    stdenv.mkDerivation {
      pname = "duvet-desktop-node-modules";
      inherit version;
      src = depsSrc;
      nativeBuildInputs = [bun];

      dontConfigure = true;
      # Fixup would patch shebangs to store paths, which a fixed-output derivation may not reference.
      dontFixup = true;

      buildPhase = ''
        runHook preBuild
        export HOME=$TMPDIR
        export SSL_CERT_FILE=${cacert}/etc/ssl/certs/ca-bundle.crt
        # Root: electrobun, i18next, i18next-icu and intl-messageformat for the Bun bundle;
        # the lint/format tooling is dev-only.
        bun install --frozen-lockfile --production --ignore-scripts --no-progress
        (cd src/mainview && bun install --frozen-lockfile --ignore-scripts --no-progress)
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p $out/src/mainview
        cp -a node_modules $out/
        cp -a src/mainview/node_modules $out/src/mainview/
        runHook postInstall
      '';

      outputHashMode = "recursive";
      outputHashAlgo = "sha256";
      outputHash = "sha256-BommHru2OhHkrVVq2uZjY1fzbJiDtdbGUwwU7ghjO6s=";
    };
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "duvet-desktop";
    version = "1.2.34";

    src = fetchFromGitHub {
      owner = "duvetchat";
      repo = "desktop-electrobun";
      tag = "v${finalAttrs.version}";
      hash = "sha256-saqtD4zDpzqWA9tNOLe7uDsQMDn+M2jaOAIGZ7lm3b0=";
    };

    passthru.nodeModules = mkNodeModules {inherit (finalAttrs) src version;};
    passthru.updateArgs = ["--subpackage" "nodeModules"];

    # The dev channel probes localhost:5173 and loads whatever answers as the main view, with Bun's RPC and keyring
    # behind it: a Vite server of the user's own would become Duvet's UI. The package always runs its bundled views.
    postPatch = ''
      substituteInPlace src/bun/index.ts \
        --replace-fail 'if (channel === "dev") {' 'if (false) {'
      ${lib.optionalString (clientPlatform != null) ''
        substituteInPlace src/mainview/src/lib/e2e/client.ts \
          --replace-fail 'linux: "desktop-linux"' 'linux: "${clientPlatform}"'
      ''}
    '';

    nativeBuildInputs = [
      bun
      nodejs # svelte-kit and vite start with a node shebang
      makeWrapper
      wrapGAppsHook3 # XDG_DATA_DIRS for GTK dialogs (gsettings schemas, icons), GIO modules
    ];

    buildInputs = [
      gtk3
      glib
      gsettings-desktop-schemas
      adwaita-icon-theme
    ];

    configurePhase = ''
      runHook preConfigure
      cp -r ${finalAttrs.passthru.nodeModules}/. .
      chmod -R u+w node_modules src/mainview/node_modules
      patchShebangs node_modules src/mainview/node_modules
      # electrobun would download these at first run; point it at the patched copies instead.
      cp ${electrobun-runtime}/bin/electrobun node_modules/electrobun/bin/electrobun
      ln -s ${electrobun-runtime}/dist-linux-x64 node_modules/electrobun/dist-linux-x64
      runHook postConfigure
    '';

    buildPhase = ''
      runHook preBuild
      export HOME=$TMPDIR
      (cd src/mainview && bun run build)
      # env=dev yields a plain app directory; the other envs build a self-extracting installer
      # that unpacks into $HOME at first run.
      bun run electrobun build --env=dev
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      app=$out/lib/duvet-desktop
      mkdir -p $app $out/bin $out/share/applications $out/share/icons/hicolor/256x256/apps
      cp -a build/dev-linux-x64/Duvet-dev/. $app/
      # The launcher preloads libcef.so by a path relative to its cwd.
      makeWrapper $app/bin/launcher $out/bin/duvet-desktop \
        --chdir $app/bin \
        --prefix PATH : ${lib.makeBinPath [xdg-utils playerctl]} \
        --suffix LD_LIBRARY_PATH : /run/opengl-driver/lib
      cp icon.iconset/icon_256x256.png $out/share/icons/hicolor/256x256/apps/duvet-desktop.png
      cat > $out/share/applications/duvet-desktop.desktop <<EOF
      [Desktop Entry]
      Type=Application
      Name=Duvet
      Exec=duvet-desktop
      Icon=duvet-desktop
      Terminal=false
      StartupWMClass=desktop
      Categories=Network;Chat;InstantMessaging;
      EOF
      # The Comment in English and in each language the app ships, as the build's postBuild hook wrote
      # them into the bundle's own entry (scripts/localize-bundle.ts).
      grep '^Comment' build/dev-linux-x64/Duvet-dev/Duvet.desktop >> $out/share/applications/duvet-desktop.desktop
      runHook postInstall
    '';

    # The bundled bun is corrupted by strip and by patchelf --shrink-rpath; electrobun-runtime
    # already patched every binary that needs it.
    dontStrip = true;
    dontPatchELF = true;

    meta = {
      description = "Duvet desktop client";
      homepage = "https://github.com/duvetchat/desktop-electrobun";
      # upstream ships no licence file
      license = lib.licenses.unfree;
      sourceProvenance = with lib.sourceTypes; [fromSource binaryNativeCode];
      maintainers = [maintainers.chiko];
      mainProgram = "duvet-desktop";
      platforms = ["x86_64-linux"];
    };
  })
