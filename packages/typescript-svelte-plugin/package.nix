{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs,
  maintainers,
}:
buildNpmPackage (finalAttrs: {
  pname = "typescript-svelte-plugin";
  version = "0.3.56";

  src = fetchurl {
    url = "https://registry.npmjs.org/typescript-svelte-plugin/-/typescript-svelte-plugin-${finalAttrs.version}.tgz";
    hash = "sha256-V3ASAbZOLDncibQ7PoRIx6wzpOqpJ1lGPV4xH90Ge5Y=";
  };

  sourceRoot = "package";

  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./typescript-svelte-plugin-package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-LtrgZMYrcFlwGpEgFrieN7LGVg2QFzLX7ML/Ne8KtSA=";

  # scripts/update.sh regenerates the lockfile (devDependencies stripped, as in postPatch) on each bump
  passthru.npmLock = {
    file = "packages/typescript-svelte-plugin/typescript-svelte-plugin-package-lock.json";
    jq = "del(.devDependencies, .scripts)";
  };

  # dist/ is prebuilt in the tarball
  dontNpmBuild = true;
  npmFlags = ["--ignore-scripts"];

  # tsserver only logs a plugin that fails to load, so a missing dependency would go unnoticed
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    ${lib.getExe nodejs} -e 'require(process.argv[1])' $out/lib/node_modules/typescript-svelte-plugin
    runHook postInstallCheck
  '';

  meta = {
    description = "TypeScript plugin for Svelte";
    homepage = "https://github.com/sveltejs/language-tools/tree/master/packages/typescript-plugin";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
  };
})
