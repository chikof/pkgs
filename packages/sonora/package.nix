{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  cmake,
  pkg-config,
  makeWrapper,
  patchelf,
  alsa-plugins,
  alsa-lib,
  dbus,
  fontconfig,
  freetype,
  glib-networking,
  gst_all_1,
  libxcb,
  libxcursor,
  libxi,
  libx11,
  libxkbcommon,
  libpulseaudio,
  pipewire,
  sqlite,
  symlinkJoin,
  vulkan-loader,
  wayland,
  webkitgtk_4_1,
  writeShellScript,
  maintainers,
}: let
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
    dbus
    sqlite
    webkitgtk_4_1
    glib-networking
  ];

  # webkitgtk plays media through GStreamer and aborts its web process without an audio sink;
  # autoaudiosink lives in -good, which the webkitgtk closure does not carry
  gstPluginPath = lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
  ]);

  alsaPluginDir = symlinkJoin {
    name = "sonora-alsa-plugins";
    paths = [
      "${pipewire}/lib/alsa-lib"
      "${alsa-plugins}/lib/alsa-lib"
    ];
  };

  # Soloist, Spotify's own player, is an unfree binary sonora downloads and updates itself once the user sets it up
  soloistLauncher = writeShellScript "sonora-soloist" ''
    # its startup check wants a PipeWire client.conf, which NixOS does not put in /etc
    if [[ $HOME && ! -v PIPEWIRE_CONFIG_DIR && ! -v PIPEWIRE_CONFIG_PREFIX && ! -v PIPEWIRE_CONFIG_NAME ]]; then
      for config in "''${XDG_CONFIG_HOME:-$HOME/.config}"/pipewire/{client.conf,client.conf.d/*.conf} \
        "$HOME"/.config/pipewire/{client.conf,client.conf.d/*.conf} \
        /{etc,usr/share}/pipewire/{client.conf,client.conf.d/*.conf}; do
        [[ -r $config ]] && break
      done
      [[ -r $config ]] || export PIPEWIRE_CONFIG_DIR=${pipewire}/share/pipewire
    fi
    exec ${stdenv.cc.bintools.dynamicLinker} \
      --library-path ${lib.makeLibraryPath [stdenv.cc.cc.lib pipewire libpulseaudio]} "$@"
  '';
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "sonora";
    version = "0.55.2";

    src = fetchFromGitHub {
      owner = "sonorahq";
      repo = "sonora";
      tag = "v${finalAttrs.version}";
      hash = "sha256-Vq/ucKQ811aIyoa8uhPp8RaTVUhaP6OxsO09jtiX1Sw=";
    };

    cargoHash = "sha256-sDetFowzT3McNvz7dbumm2PSeDdMOwawZ7rMSPgDsDY=";
    cargoBuildFlags = ["--package" "sonora"];

    # NVIDIA on Wayland answers vkCreateSwapchainKHR with SUBOPTIMAL_KHR; wgpu takes that for a lost device and sonora
    # segfaults while recovering. gfx-rs/wgpu#11337 and #11338, the reason this builds from source: once sonora's wgpu
    # has them the patch stops applying, and the release binary can come back.
    # applied in postPatch, not `patches`: it targets the vendored crate
    postPatch = ''
      patch -p1 -d "$cargoDepsCopy"/*/wgpu-hal-[0-9]* < ${./wgpu-hal-suboptimal.patch}
    '';

    nativeBuildInputs = [cmake pkg-config makeWrapper patchelf];
    buildInputs = [alsa-lib dbus fontconfig libx11 libxcb libxkbcommon pipewire sqlite];

    # read at compile time
    env.SONORA_SOLOIST_LAUNCHER = soloistLauncher;

    # upstream's Nix build skips them too
    doCheck = false;

    postInstall = ''
      install -Dm444 assets/linux/sonora.desktop $out/share/applications/sonora.desktop
      install -Dm444 assets/linux/sonora.svg $out/share/icons/hicolor/scalable/apps/sonora.svg
      for icon in assets/linux/icons/hicolor/*/apps/sonora.png; do
        size="$(basename "$(dirname "$(dirname "$icon")")")"
        install -Dm444 "$icon" "$out/share/icons/hicolor/$size/apps/sonora.png"
      done
      install -Dm444 COPYING $out/share/licenses/sonora/LICENSE
    '';

    # webkitgtk and the GPU/audio stacks are dlopen'd, so they never show up as link-time
    # dependencies and autoPatchelfHook would not find them
    postFixup = ''
      patchelf \
        --add-rpath "${lib.makeLibraryPath (runtimeLibraries ++ [stdenv.cc.cc.lib])}" \
        "$out/bin/sonora"
      wrapProgram "$out/bin/sonora" \
        --set ALSA_PLUGIN_DIR ${alsaPluginDir} \
        --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules \
        --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${gstPluginPath}
    '';

    meta = {
      description = "Native, familiar music streaming client";
      homepage = "https://sonorahq.org";
      changelog = "https://github.com/sonorahq/sonora/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = with lib.licenses; [
        gpl3Plus
        ofl
        isc
      ];
      maintainers = [maintainers.chiko];
      mainProgram = "sonora";
      platforms = ["x86_64-linux"];
    };
  })
