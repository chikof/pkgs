{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  versionCheckHook,
  maintainers,
}:
# Upstream builds from source with zig + a prebuilt V8 archive + crane; the release binary is the cheap pin.
stdenv.mkDerivation rec {
  pname = "lightpanda";
  version = "1.0.10";

  src = fetchurl {
    url = "https://github.com/lightpanda-io/browser/releases/download/${version}/lightpanda-x86_64-linux";
    hash = "sha256-crLQK53t29Fo6a717ldjb9AWWFQT0m9tWEbUiUQ0PoI=";
  };

  dontUnpack = true;
  nativeBuildInputs = [autoPatchelfHook];
  buildInputs = [stdenv.cc.cc.lib];

  nativeInstallCheckInputs = [versionCheckHook];
  versionCheckProgramArg = "version";
  doInstallCheck = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/lightpanda
    runHook postInstall
  '';

  meta = {
    description = "Headless browser built from scratch for AI agents and automation (CDP server)";
    homepage = "https://github.com/lightpanda-io/browser";
    license = lib.licenses.agpl3Only;
    mainProgram = "lightpanda";
    platforms = ["x86_64-linux"];
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    maintainers = [maintainers.chiko];
  };
}
