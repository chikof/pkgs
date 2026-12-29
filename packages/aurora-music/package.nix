{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  wrapGAppsHook3,
  alsa-lib,
  fontconfig,
  gtk3,
  libdrm,
  libepoxy,
  libgbm,
  libglvnd,
  libpulseaudio,
  libsecret,
  procps,
  xdg-utils,
  yt-dlp,
  maintainers,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "aurora-music";
  version = "1.6.1";

  # upstream's release bundle: the Supabase, Last.fm and Discord keys are compiled in and are not in the repository, so
  # a source build has no accounts, online Jam, scrobbling or Discord status
  src = fetchurl {
    url = "https://github.com/kaz-py/auroraMusic/releases/download/v${finalAttrs.version}/Aurora-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-muY0qTghOV3GsauC3VQrfGyvlLAgV5myeU0otXHk3Hc=";
  };

  nativeBuildInputs = [autoPatchelfHook wrapGAppsHook3];

  buildInputs = [
    alsa-lib
    fontconfig
    gtk3
    libdrm
    libepoxy
    libgbm
    libpulseaudio
    libsecret
    stdenv.cc.cc.lib
  ];

  # the Flutter engine dlopens EGL and GLES at startup
  runtimeDependencies = [libglvnd];

  # libdartjni.so, a Java bridge that nothing else in the bundle loads
  autoPatchelfIgnoreMissingDeps = ["libjvm.so"];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  # the app finds data/ and lib/ next to its own binary
  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/aurora-music $out/bin
    cp -r aurora_music data lib $out/lib/aurora-music/
    ln -s $out/lib/aurora-music/aurora_music $out/bin/aurora-music
    install -Dm444 -t $out/share/applications com.aurora.aurora_music.desktop
    install -Dm444 -t $out/share/icons/hicolor/256x256/apps com.aurora.aurora_music.png

    runHook postInstall
  '';

  # yt-dlp resolves and downloads tracks, and pkill stops its children; suffix, so tools the user already has win
  preFixup = ''
    gappsWrapperArgs+=(--suffix PATH : ${lib.makeBinPath [procps xdg-utils yt-dlp]})
  '';

  meta = {
    description = "Music player for local files and YouTube Music, with an equalizer, lyrics and shared listening";
    homepage = "https://github.com/kaz-py/auroraMusic";
    changelog = "https://github.com/kaz-py/auroraMusic/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    maintainers = [maintainers.chiko];
    mainProgram = "aurora-music";
    platforms = ["x86_64-linux"];
  };
})
