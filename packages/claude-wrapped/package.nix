{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  maintainers,
}:
stdenvNoCC.mkDerivation {
  pname = "claude-wrapped";
  version = "0-unstable-2026-12-01";

  src = fetchFromGitHub {
    owner = "nateherkai";
    repo = "claude-wrapped";
    rev = "83ac1a55bb032adff4013f70aed72f4f346928f4";
    hash = "sha256-EaynYZNpaqGzecwRl9hNh1lLfwjEp6Z2YByGQiK6xQc=";
  };

  dontBuild = true;

  # agent skills dir for omp `skills.customDirectories`; docs/ is README screenshots only. Needs node 18+ on PATH; omp-wrapped.mjs adapts omp sessions for the scanner
  installPhase = ''
    runHook preInstall
    d=$out/share/claude-wrapped/skills/claude-wrapped
    mkdir -p $d
    cp -r SKILL.md assets scripts $d/
    install -m755 ${./omp-wrapped.mjs} $d/scripts/omp-wrapped.mjs
    chmod u+w $d/SKILL.md
    cat >> $d/SKILL.md <<'EOF'

    ## Running under omp

    omp keeps sessions in its own format, so in step 3 run `node "<this skill folder>/scripts/omp-wrapped.mjs"` instead of `wrapped.mjs`. It takes the same arguments, converts omp sessions (plus any `~/.claude` history) to a temp dir, and runs the unmodified scanner on it.
    EOF
    runHook postInstall
  '';

  passthru.updateArgs = ["--version=branch"];

  meta = {
    description = "Spotify Wrapped style yearly recap of Claude Code usage, as an agent skill";
    homepage = "https://github.com/nateherkai/claude-wrapped";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    platforms = lib.platforms.all;
  };
}
