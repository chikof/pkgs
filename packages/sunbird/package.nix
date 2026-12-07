{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeDesktopItem,
  copyDesktopItems,
  clang,
  appimage-run,
  libnotify,
  runtimeShell,
  maintainers,
}: let
  # sunhook-sys compiles shadowhook's C from `../../shadowhook`, relative to the crate in the git checkout; cargo's
  # vendoring keeps only the crate. Pinned by hand: when upstream bumps sunhook, the preBuild check fails with the new rev.
  sunhook = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunhook";
    rev = "76bcec8a0327cc9bc8bd3015106879b45590a902";
    hash = "sha256-h/p1DNJd2gfhzq351GmE03WPmHyIEtfkspYdRi4NB8g=";
  };
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "sunbird";
    version = "0.1.0-unstable-2026-12-07";

    src = fetchFromGitHub {
      owner = "sunbird-tools";
      repo = "sunbird";
      rev = "8cc24e8a5bf801419b3dc3fff19a95b03f26bf2c";
      hash = "sha256-ONcZPWZyNW/SDE+LhbtuIsI+zvZTy/sgSriNKZjw33A=";
    };

    cargoHash = "sha256-Pn1tiRIcPBvOtcI52GDDW1XcZQ2GlWSoenD9zbHFiMY=";
    cargoBuildFlags = ["-p" "phoenix-loader"];

    # workspace tests cover the Android patcher and UI codecs, not the Linux loader
    doCheck = false;

    # the patch is applied here, not through `patches`: nix-update builds the package with the new src and the
    # old cargoHash to find patches upstream already merged, and that build dies on the stale vendor hash
    #
    # release-scanned-pages: scanning for hooks leaves all 422 MB of Discord's binary resident; https://github.com/chikof/sunbird/tree/hook/release-scanned-pages
    #
    # the runtime string-compares its version with the site's date-based version; `nix-` sorts after every date,
    # so it never asks for a restart over a loader update that only a package bump delivers
    postPatch = ''
      patch -p1 < ${./release-scanned-pages.patch}
      substituteInPlace crates/runtime/build.rs \
        --replace-fail '"0".to_owned()' '"nix-${finalAttrs.version}".to_owned()'
    '';

    # the loader runs inside Discord's process: keep SQLite bundled as upstream ships it, not the system one cargoSetupHook picks
    preBuild = ''
      grep -q 'sunhook#${sunhook.rev}' Cargo.lock || {
        echo "sunhook pin drifted from Cargo.lock; set rev and hash in packages/sunbird/package.nix to:" >&2
        grep -o 'sunhook#[0-9a-f]*' Cargo.lock >&2
        exit 1
      }
      cp -r --no-preserve=mode ${sunhook}/shadowhook "$NIX_BUILD_TOP/$(stripHash ${finalAttrs.cargoDeps})/shadowhook"
      export LIBSQLITE3_SYS_USE_PKG_CONFIG=0
    '';

    # sunhook-sys builds shadowhook with a compiler it names explicitly
    nativeBuildInputs = [copyDesktopItems clang];

    postInstall = ''
      mkdir -p $out/bin
      substitute ${./sunbird.sh} $out/bin/sunbird \
        --replace-fail @runtimeShell@ ${runtimeShell} \
        --replace-fail @loader@ $out/lib/libphoenix.so \
        --replace-fail @appimageRun@ ${lib.getExe finalAttrs.passthru.runner} \
        --replace-fail @notifySend@ ${lib.getExe' libnotify "notify-send"}
      chmod +x $out/bin/sunbird
    '';

    desktopItems = [
      (makeDesktopItem {
        name = "sunbird";
        desktopName = "Sunbird";
        comment = "Discord Phoenix with Sunbird";
        exec = "sunbird %U";
        # Discord installs this icon into ~/.local/share/icons on its first run
        icon = "com.discord.libdiscord";
        categories = ["Network" "InstantMessaging"];
        mimeTypes = ["x-scheme-handler/discord"];
        startupWMClass = "com.discord.libdiscord";
      })
    ];

    # what the loader (tray, notifications) and Discord (VA-API) look for and stock appimage-run lacks
    passthru.runner = appimage-run.override {
      extraPkgs = p: [
        # the tray script runs `python3 -I`, which ignores PYTHONPATH
        (p.python3.withPackages (ps: [ps.pygobject3]))
        p.gobject-introspection
        p.libayatana-appindicator
        p.libnotify
        p.libva
      ];
    };

    passthru.updateArgs = ["--version=branch"];
    passthru.postUpdate = ./post-update.sh;

    meta = {
      description = "Plugin runtime and unlock for Discord Phoenix, preloaded into your own AppImage";
      longDescription = ''
        Discord Phoenix is not redistributable: download its AppImage yourself.
        `sunbird` uses `$SUNBIRD_APPIMAGE`, or else the newest `*discord*.AppImage`
        in the current directory, `~/Applications`, `~/Downloads` or `~/Desktop`,
        or else the AppImage Discord last ran from.
        Set `SUNBIRD_GATE_ONLY=1` to open only the access gate without the plugin runtime.
      '';
      homepage = "https://github.com/sunbird-tools/sunbird";
      license = lib.licenses.mit;
      maintainers = [maintainers.chiko];
      mainProgram = "sunbird";
      platforms = ["x86_64-linux"];
    };
  })
