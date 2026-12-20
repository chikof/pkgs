{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  maintainers,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "security-audit-skill";
  version = "0-unstable-2026-12-17";

  src = fetchFromGitHub {
    owner = "cloudflare";
    repo = "security-audit-skill";
    rev = "ff8913ca900023b4b50b7d0db54fb9c321d7d29f";
    hash = "sha256-Q1M/AmIcco/0g8SUjOsh2ySOx/I0bWPSLvU85pMOVTY=";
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
