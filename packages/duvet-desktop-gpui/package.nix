{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  cmake,
  nasm,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  autoPatchelfHook,
  stdenv,
  alsa-lib,
  fontconfig,
  freetype,
  libxkbcommon,
  libxcb,
  libx11,
  libxcursor,
  libxi,
  vulkan-loader,
  wayland,
  zstd,
  oniguruma,
  maintainers,
  # Which platform the app tells the API it is (X-Duvet-Client, the gateway's identify, the session renewal). null keeps
  # desktop-linux, for which production names no end-to-end encryption minimum yet, so DMs stay off. Anything else makes
  # this client claim to be that platform to the server: `duvet-desktop-gpui.override {clientPlatform = "desktop-windows";}`.
  clientPlatform ? null,
}: let
  # gpui and the audio stack dlopen these at run time, so they never show up as link-time dependencies
  runtimeLibraries = [
    vulkan-loader
    wayland
    libxkbcommon
    libxcb
    libx11
    libxcursor
    libxi
    fontconfig
    freetype
    alsa-lib
  ];
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "duvet-desktop-gpui";
    version = "0.2.36";

    src = fetchFromGitHub {
      owner = "duvetchat";
      repo = "desktop-gpui";
      tag = "v${finalAttrs.version}";
      hash = "sha256-r3eSIjKKxVu+b4A77RBK+J7cTR4eZ/kDUivgToTf8oY=";
    };

    cargoHash = "sha256-qED28e94hCJbPq3wGpiJXOqbnnrsQgax4wcyrcc0i2s=";
    cargoBuildFlags = ["--bin" "duvet-desktop"];

    # tests need a display, the network and the checkout's assets
    doCheck = false;

    postPatch = lib.optionalString (clientPlatform != null) ''
      substituteInPlace src/common.rs --replace-fail '"desktop-linux"' '"${clientPlatform}"'
    '';

    nativeBuildInputs = [pkg-config cmake nasm makeWrapper autoPatchelfHook copyDesktopItems];

    buildInputs =
      runtimeLibraries
      ++ [zstd oniguruma stdenv.cc.cc.lib];

    # no DUVET_CHANNEL: the app then never checks for updates on its own, and keeps its data under the stable folder's name
    installPhase = ''
      runHook preInstall
      app=$out/lib/duvet-desktop-gpui
      install -Dm755 target/*/release/duvet-desktop $app/duvet-desktop
      # the end-to-end encryption core, vendored in the repository as a prebuilt library pinned by native/core/SOURCE.json;
      # the app looks for it in native/core beside its own executable
      install -Dm755 native/core/linux-x64/libduvet_e2e_ffi.so $app/native/core/linux-x64/libduvet_e2e_ffi.so
      install -Dm644 assets/brand/icon.svg $out/share/icons/hicolor/scalable/apps/duvet-desktop-gpui.svg
      mkdir -p $out/bin
      makeWrapper $app/duvet-desktop $out/bin/duvet-desktop-gpui \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibraries} \
        --suffix LD_LIBRARY_PATH : /run/opengl-driver/lib
      runHook postInstall
    '';

    # the window's app_id is com.duvet.desktop (src/main.rs), which the Electrobun package's window does not use
    desktopItems = [
      (makeDesktopItem {
        name = "duvet-desktop-gpui";
        desktopName = "Duvet (GPUI)";
        comment = "Duvet desktop client";
        exec = "duvet-desktop-gpui";
        icon = "duvet-desktop-gpui";
        categories = ["Network" "Chat" "InstantMessaging"];
        startupWMClass = "com.duvet.desktop";
      })
    ];

    meta = {
      description = "Duvet desktop client, the GPUI port";
      homepage = "https://github.com/duvetchat/desktop-gpui";
      # Cargo.toml says MIT, the repository ships no licence file
      license = lib.licenses.mit;
      sourceProvenance = with lib.sourceTypes; [fromSource binaryNativeCode];
      maintainers = [maintainers.chiko];
      mainProgram = "duvet-desktop-gpui";
      platforms = ["x86_64-linux"];
    };
  })
