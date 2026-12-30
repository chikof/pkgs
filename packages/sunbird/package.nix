{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeDesktopItem,
  copyDesktopItems,
  clang,
  makeWrapper,
  fetchurl,
  discord-canary,
  python3,
  libnotify,
  curl,
  glib,
  glib-networking,
  xdg-utils,
  gtk3,
  pango,
  at-spi2-core,
  gdk-pixbuf,
  harfbuzz,
  libayatana-appindicator,
  gobject-introspection,
  maintainers,
}: let
  # sunhook-sys compiles shadowhook's C from `../../shadowhook`, relative to the crate in the git checkout; cargo's
  # vendoring keeps only the crate. Pinned by hand: when upstream bumps sunhook, the preBuild check fails with the new rev.
  sunhook = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunhook";
    rev = "728582a3ea921bc6fa11ca270e015eb7ab9f5872";
    hash = "sha256-hu7tK7YSbHenjsSTvQMwNuf4UwmypnjAXAzG4m9hVus=";
  };
  # Sunbird hooks one Discord build at a time and its patches fail on a newer one (the canary head moves daily), so it
  # runs the build upstream pins in web/discord.json (`distros.linux-x86_64`), not whatever discord-canary is at.
  discord = discord-canary.overrideAttrs (_: {
    version = "2.0.101652";
    src = fetchurl {
      url = "https://stable.dl2.discordapp.net/distro/phoenix/stable/linux/x64/2.0.101652/full.distro";
      hash = "sha256-UXd5pUiBUTFOCiiwI3ZQm+iWwF7L/iNf0GJpO/kaZN0=";
    };
  });
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "sunbird";
    version = "0.1.0-unstable-2026-12-30";

    src = fetchFromGitHub {
      owner = "sunbird-tools";
      repo = "sunbird";
      rev = "84e002bbec6cefbc597e4cc06583339106b3050b";
      hash = "sha256-rzQclDcF2JTB9yUVIzmP6iWINhLT1xzvcdGzJPpNAf4=";
    };

    cargoHash = "sha256-xyyBJtADlLN3SOxr04R6a+hUcJcqb8/UiV9dGGino/M=";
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
    nativeBuildInputs = [copyDesktopItems clang makeWrapper];

    # the loader runs inside Discord and shells out for the tray (`python3 -I` with GTK and AppIndicator bindings),
    # notifications and links, and dlopens libcurl and libgio (with a TLS backend) for its own HTTP and video; Discord's own libraries come from the discord-canary wrapper
    postInstall = ''
      makeWrapper ${lib.getExe discord} $out/bin/sunbird \
        --prefix LD_PRELOAD : $out/lib/libphoenix.so \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [curl glib]} \
        --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules \
        --prefix PATH : ${lib.makeBinPath [(python3.withPackages (ps: [ps.pygobject3])) libnotify xdg-utils]} \
        --prefix GI_TYPELIB_PATH : ${lib.makeSearchPath "lib/girepository-1.0" (map lib.getLib [gtk3 pango at-spi2-core gdk-pixbuf harfbuzz libayatana-appindicator gobject-introspection])}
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

    passthru.updateArgs = ["--version=branch"];
    passthru.noCache = "the closure holds Discord's unfree build";
    passthru.postUpdate = ./post-update.sh;

    meta = {
      description = "Plugin runtime and unlock for Discord Phoenix, preloaded into the Discord build it supports";
      longDescription = ''
        `sunbird` starts the Discord Phoenix build upstream supports with the Sunbird loader preloaded.
        Set `SUNBIRD_GATE_ONLY=1` to open only the access gate without the plugin runtime.
      '';
      homepage = "https://github.com/sunbird-tools/sunbird";
      license = lib.licenses.mit;
      maintainers = [maintainers.chiko];
      mainProgram = "sunbird";
      platforms = ["x86_64-linux"];
    };
  })
