{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  alsa-lib,
  fontconfig,
  freetype,
  libglvnd,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  mpv-unwrapped,
  vulkan-loader,
  wayland,
  maintainers,
}: let
  # slint/winit/skia open these at run time, so they never show up as link-time dependencies
  runtimeLibraries = [
    libglvnd
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    vulkan-loader
    wayland
  ];
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "stremio-native";
    version = "1.0.6";

    # icon and licence; building from source needs a pinned nightly, a static libtorrent and a rust-skia download
    src = fetchFromGitHub {
      owner = "stremio-native";
      repo = "stremio-native";
      tag = "v${finalAttrs.version}";
      hash = "sha256-V3W82JIx39KTW/BrkjAUUUR4tRxPzVOD6nd3LzdAveA=";
    };

    passthru.binary = fetchurl {
      # gives this fetch a position in this file; nix-update --subpackage rewrites its hash there
      meta.description = "stremio-native release binary";
      url = "https://github.com/stremio-native/stremio-native/releases/download/v${finalAttrs.version}/stremio-native-v${finalAttrs.version}-x86_64-unknown-linux-gnu";
      hash = "sha256-+8h37rUMiDsWZml86O2fwJNrh8I1QFhfCof8lPu5fIs=";
    };

    passthru.updateArgs = ["--subpackage" "binary"];

    nativeBuildInputs = [autoPatchelfHook copyDesktopItems makeWrapper];

    buildInputs = [
      alsa-lib
      fontconfig
      freetype
      mpv-unwrapped
      stdenv.cc.cc.lib
    ];

    runtimeDependencies = runtimeLibraries;

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    desktopItems = [
      (makeDesktopItem {
        name = "stremio-native";
        desktopName = "Stremio Native";
        comment = "Ultra-fast, lightweight native Stremio desktop client";
        exec = "stremio-native %U";
        icon = "stremio-native";
        categories = ["AudioVideo" "Video" "Player" "TV"];
        mimeTypes = ["x-scheme-handler/stremio" "x-scheme-handler/magnet"];
      })
    ];

    installPhase = ''
      runHook preInstall

      install -Dm755 ${finalAttrs.passthru.binary} $out/bin/stremio-native
      install -Dm444 app/ui/assets/images/stremio-logo.svg $out/share/icons/hicolor/scalable/apps/stremio-native.svg
      install -Dm444 LICENSE $out/share/licenses/stremio-native/LICENSE

      runHook postInstall
    '';

    # the Flatpak build sets this too: mpv rejects a locale that formats numbers with a comma
    postFixup = ''
      wrapProgram $out/bin/stremio-native --set LC_NUMERIC C
    '';

    meta = {
      description = "Fast, lightweight native Stremio client in Rust with an in-process stream server";
      homepage = "https://github.com/stremio-native/stremio-native";
      changelog = "https://github.com/stremio-native/stremio-native/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.gpl3Only;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      maintainers = [maintainers.chiko];
      mainProgram = "stremio-native";
      platforms = ["x86_64-linux"];
    };
  })
