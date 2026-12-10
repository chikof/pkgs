{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  maintainers,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "security-audit-skill";
  version = "0-unstable-2026-12-09";

  src = fetchFromGitHub {
    owner = "cloudflare";
    repo = "security-audit-skill";
    rev = "b76cf16b6b6b9d386f37ca15dbc8b4d292c9a7f6";
    hash = "sha256-aruBfxcPaPqbQvc4b80a+5+ZWjoXQpQSZVLpSP8vQ3E=";
  };

  dontBuild = true;

  # agent skills dir for omp `skills.customDirectories`; the validators in it need node on PATH
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/security-audit-skill/skills
    cp -r skills/security-audit $out/share/security-audit-skill/skills/
    runHook postInstall
  '';

  passthru.updateArgs = ["--version=branch"];

  meta = {
    description = "Agent skill for multi-phase security audits with independently verified findings";
    homepage = "https://github.com/cloudflare/security-audit-skill";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    platforms = lib.platforms.all;
  };
})
