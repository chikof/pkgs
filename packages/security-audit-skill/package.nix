{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  maintainers,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "security-audit-skill";
  version = "0-unstable-2026-12-15";

  src = fetchFromGitHub {
    owner = "cloudflare";
    repo = "security-audit-skill";
    rev = "8304034de403082b389a20eeef0e19ad4bc2078c";
    hash = "sha256-8Pugij367uxC27D2YjMhm01dzShD7MztH8roxtq3LRc=";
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
