{
  lib,
  stdenv,
  fetchurl,
  brotli,
  autoPatchelfHook,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  libGL,
  libX11,
  libXcomposite,
  libXcursor,
  libXdamage,
  libXext,
  libXfixes,
  libXi,
  libXrandr,
  libpulseaudio,
  libva,
  libxcb,
  libxkbcommon,
  mesa,
  nspr,
  nss,
  pango,
  patchelf,
  systemd,
  curl,
  fontconfig,
  gst_all_1,
  pipewire,
  addDriverRunpath,
  glib-networking,
  vulkan-loader,
  wayland,
  maintainers,
}: let
  # libs the executables name in DT_NEEDED: autoPatchelfHook finds these
  needed = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    glib
    libX11
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXrandr
    libpulseaudio
    libxcb
    libxkbcommon
    mesa
    nspr
    nss
    pango
    systemd
    stdenv.cc.cc.lib
  ];
  # libs Discord and CEF dlopen at runtime (graphics, windowing, VA-API), put on LD_LIBRARY_PATH by the wrapper
  dlopened = [
    curl
    fontconfig
    libGL
    libXcursor
    libXi
    libva
    pipewire
    vulkan-loader
    wayland
  ];
  # Discord dlopens libgstreamer for video playback, and GStreamer loads its elements from these at runtime;
  # -bad carries the Vulkan/VA decoders, -libav the H.264/AAC decoders
  gstPlugins = with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-libav
  ];
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "discord-canary";
    version = "2.0.101493";

    # Discord's own Phoenix package for the canary channel: the file the launcher in nixpkgs' discord-canary
    # (1.0.x) downloads at first start. `update.sh` re-pins version and hash from the manifest.
    src = fetchurl {
      url = "https://canary.dl2.discordapp.net/distro/phoenix/canary/linux/x64/${finalAttrs.version}/full.distro";
      hash = "sha256-5e0OHjPwp5i04+HKT42Ye7xC+o6wZRKe21Z1bx+qwHE=";
    };

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    nativeBuildInputs = [brotli autoPatchelfHook patchelf makeWrapper copyDesktopItems];
    buildInputs = needed;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/opt/discord-canary
      # a brotli-compressed tar of `files/` (the app) and delta_manifest.json (for Discord's own updater)
      brotli -dc $src | tar -x -C $out/opt/discord-canary --strip-components=1 files
      # the sandboxed OpenH264 helper runs with a scrubbed environment and links only libc and libgcc_s, yet the
      # libopenh264 it dlopens needs libstdc++: link it into the helper so it is already loaded by then
      patchelf --add-needed libstdc++.so.6 $out/opt/discord-canary/lib/discord-phoenix/discord-openh264-helper
      mkdir -p $out/bin
      makeWrapper $out/opt/discord-canary/bin/discord-phoenix $out/bin/discord-canary \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath (dlopened ++ [gst_all_1.gstreamer gst_all_1.gst-plugins-base])} \
        --suffix LD_LIBRARY_PATH : ${addDriverRunpath.driverLink}/lib \
        --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" gstPlugins} \
        --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules
      runHook postInstall
    '';

    desktopItems = [
      (makeDesktopItem {
        name = "discord-canary";
        desktopName = "Discord Canary";
        comment = "All-in-one voice and text chat";
        exec = "discord-canary %U";
        # Discord installs this icon into ~/.local/share/icons on its first run
        icon = "com.discord.libdiscord";
        categories = ["Network" "InstantMessaging"];
        mimeTypes = ["x-scheme-handler/discord"];
        startupWMClass = "com.discord.libdiscord";
      })
    ];

    passthru.updateCommand = ./update.sh;

    meta = {
      description = "Discord Canary, the Phoenix client, from Discord's own package";
      homepage = "https://discord.com";
      license = lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      maintainers = [maintainers.chiko];
      mainProgram = "discord-canary";
      platforms = ["x86_64-linux"];
    };
  })
