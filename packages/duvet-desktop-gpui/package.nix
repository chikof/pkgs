{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  cmake,
  nasm,
  makeWrapper,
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
  maintainers,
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
    version = "0.2.3";

    src = fetchFromGitHub {
      owner = "duvetchat";
      repo = "desktop-gpui";
      tag = "v${finalAttrs.version}";
      hash = "sha256-ozC6KxgW7OrmZcECM8nYvJrdX7S3SNh+6BJGFvoprUk=";
    };

    cargoHash = "sha256-qTt8eTyhm32mvyFQliWBMs4pV/vOvq/KzhXlPOdnzOM=";
    cargoBuildFlags = ["--bin" "duvet-desktop"];

    # tests need a display, the network and the checkout's assets
    doCheck = false;

    nativeBuildInputs = [pkg-config cmake nasm makeWrapper autoPatchelfHook];

    buildInputs =
      runtimeLibraries
      ++ [zstd stdenv.cc.cc.lib];

    # no DUVET_CHANNEL: the app then never checks for updates on its own, and keeps its data under the stable folder's name
    installPhase = ''
      runHook preInstall
      app=$out/lib/duvet-desktop-gpui
      install -Dm755 target/*/release/duvet-desktop $app/duvet-desktop
      # the end-to-end encryption core, vendored in the repository as a prebuilt library pinned by native/core/SOURCE.json;
      # the app looks for it in native/core beside its own executable
      install -Dm755 native/core/linux-x64/libduvet_e2e_ffi.so $app/native/core/linux-x64/libduvet_e2e_ffi.so
      mkdir -p $out/bin
      makeWrapper $app/duvet-desktop $out/bin/duvet-desktop-gpui \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibraries} \
        --suffix LD_LIBRARY_PATH : /run/opengl-driver/lib
      runHook postInstall
    '';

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
