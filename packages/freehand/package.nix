{
  lib,
  maintainers,
  fetchFromGitHub,
  buildPythonApplication,
  setuptools,
  versionCheckHook,
  prompt-toolkit,
  rich,
  anthropic,
  pillow,
}: let
  # freehand pins anthropic <2: SDK 2.x changes API-key authentication, which breaks x-api-key endpoints
  anthropic1 = anthropic.overridePythonAttrs (old: rec {
    version = "1.17.0";
    src = fetchFromGitHub {
      owner = "anthropics";
      repo = "anthropic-sdk-python";
      tag = "v${version}";
      hash = "sha256-A4MOxZKCsc9LFiVDH1pL6ejDchOopJ4jHQiZQAwfbVU=";
    };
  });
in
  buildPythonApplication (finalAttrs: {
    pname = "freehand";
    version = "0.1.5";
    pyproject = true;

    src = fetchFromGitHub {
      owner = "microsoft";
      repo = "FreeHand";
      tag = "v${finalAttrs.version}";
      hash = "sha256-dmyw5A4gMvWS39Z15o/U+H92z6XePCk11onMnrd+0hg=";
    };

    build-system = [setuptools];

    dependencies = [
      prompt-toolkit
      rich
      anthropic1
      pillow
    ];

    nativeCheckInputs = [versionCheckHook];
    pythonImportsCheck = ["freehand"];

    # shortcut: CLI and web UI only; the Electron desktop app (desktop/) is not built, add it when wanted
    meta = {
      description = "Agent harness that leaves the decisions to the model: one bash tool, a ~200-word prompt, self-managed context";
      homepage = "https://github.com/microsoft/FreeHand";
      changelog = "https://github.com/microsoft/FreeHand/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.mit;
      maintainers = [maintainers.chiko];
      mainProgram = "freehand";
    };
  })
