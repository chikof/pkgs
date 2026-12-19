{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  versionCheckHook,
  maintainers,
}:
buildNpmPackage (finalAttrs: {
  pname = "figma-developer-mcp";
  version = "0.13.3";

  src = fetchurl {
    url = "https://registry.npmjs.org/figma-developer-mcp/-/figma-developer-mcp-${finalAttrs.version}.tgz";
    hash = "sha256-BFUmamKyYcP2j9ZzzUFOK9F/n15/JooSsYl8EUKwC6Q=";
  };

  sourceRoot = "package";

  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./figma-developer-mcp-package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-9Bu+T4zPiML9uU/gfP9SETt0jsxFCqPPR1+cT8ohhuo=";

  # scripts/update.sh regenerates the lockfile (devDependencies stripped, as in postPatch) on each bump
  passthru.npmLock = {
    file = "packages/figma-developer-mcp/figma-developer-mcp-package-lock.json";
    jq = "del(.devDependencies, .scripts)";
  };

  # dist/ is prebuilt in the tarball
  dontNpmBuild = true;
  npmFlags = ["--ignore-scripts"];

  nativeInstallCheckInputs = [versionCheckHook];
  doInstallCheck = true;

  meta = {
    description = "Figma MCP server (Framelink) that reads designs through a personal access token; works with any MCP client";
    homepage = "https://github.com/GLips/Figma-Context-MCP";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    mainProgram = "figma-developer-mcp";
  };
})
