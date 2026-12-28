{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  pkg-config,
  boost,
  SDL2,
  ffmpeg,
  glib-networking,
  gst_all_1,
  gtk3,
  libtorrent-rasterbar,
  libxext,
  mpv-unwrapped,
  openssl,
  python3,
  sqlite,
  webkitgtk_4_1,
  yt-dlp,
  zenity,
  maintainers,
}: let
  # webkitgtk plays media through GStreamer and aborts its web process without an audio sink
  gstPluginPath = lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
  ]);
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "opal";
    version = "0.9.10";

    # for the torrent wrapper only: the released one links libtorrent 2.0, which nixpkgs no longer has
    src = fetchFromGitHub {
      owner = "OpalPlayer";
      repo = "OpalPlayer";
      tag = "v${finalAttrs.version}";
      hash = "sha256-cKH1YztqTD3UGCChbwDt1RbvYmx9QCHuru1oB1h49UI=";
    };

    # building Opal itself needs network-fetched Zig packages, so this is upstream's release tarball
    passthru.binary = fetchurl {
      # gives this fetch a position in this file; nix-update --subpackage rewrites its hash there
      meta.description = "opal release tarball";
      url = "https://github.com/OpalPlayer/OpalPlayer/releases/download/v${finalAttrs.version}/opal-${finalAttrs.version}-linux-x86_64.tar.gz";
      hash = "sha256-ySaDjEv9h7gKDv6dh4SLnhXVRZMTkhUH56MJ5hiS2q4=";
    };

    passthru.updateArgs = ["--subpackage" "binary" "--version-regex=v([0-9.]+)"];

    nativeBuildInputs = [autoPatchelfHook makeWrapper pkg-config];

    buildInputs = [
      SDL2
      boost
      libtorrent-rasterbar
      mpv-unwrapped
      openssl
      sqlite
      stdenv.cc.cc.lib
    ];

    # dlopen'd by the built-in browser
    runtimeDependencies = [
      gtk3
      libxext
      webkitgtk_4_1
    ];

    dontConfigure = true;
    # the released binaries are already stripped, and stripping can corrupt Zig's ELF output
    dontStrip = true;

    buildPhase = ''
      runHook preBuild

      $CXX -std=c++17 -O3 -shared -fPIC -Wl,-soname,libtorrent_wrapper.so \
        $(pkg-config --cflags libtorrent-rasterbar) src/torrent_wrapper.cpp \
        -o libtorrent_wrapper.so $(pkg-config --libs libtorrent-rasterbar)

      runHook postBuild
    '';

    # Opal finds engines/, web/ and the manifests next to its own binary
    installPhase = ''
      runHook preInstall

      mkdir -p $out/lib/opal release
      tar -xzf ${finalAttrs.passthru.binary} -C release --strip-components=1
      install -Dm755 libtorrent_wrapper.so $out/lib/opal/libtorrent_wrapper.so
      cd release
      cp -r engines scripts web *.json opal opal-mcp $out/lib/opal/
      install -Dm444 opal.desktop $out/share/applications/opal.desktop
      install -Dm444 opal.svg $out/share/icons/hicolor/scalable/apps/opal.svg
      install -Dm444 -t $out/share/licenses/opal LICENSE NOTICE.md licenses/*

      runHook postInstall
    '';

    preFixup = ''
      addAutoPatchelfSearchPath $out/lib/opal
    '';

    # suffix, so tools the user already has win
    postFixup = ''
      makeWrapper $out/lib/opal/opal $out/bin/opal \
        --suffix PATH : ${lib.makeBinPath [ffmpeg python3 yt-dlp zenity]} \
        --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules \
        --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${gstPluginPath}
      ln -s $out/lib/opal/opal-mcp $out/bin/opal-mcp
    '';

    meta = {
      description = "Media player and streaming hub for torrents, IPTV, anime, Plex and Jellyfin";
      homepage = "https://github.com/OpalPlayer/OpalPlayer";
      changelog = "https://github.com/OpalPlayer/OpalPlayer/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.gpl3Only;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      maintainers = [maintainers.chiko];
      mainProgram = "opal";
      platforms = ["x86_64-linux"];
    };
  })
