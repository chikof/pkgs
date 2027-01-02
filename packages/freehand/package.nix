{
  lib,
  maintainers,
  fetchFromGitHub,
  python3Packages,
  versionCheckHook,
}: let
  # freehand pins anthropic <2: SDK 2.x changes API-key authentication, which breaks x-api-key endpoints
  anthropic1 = python3Packages.anthropic.overridePythonAttrs (old: rec {
    version = "1.17.0";
    src = fetchFromGitHub {
      owner = "anthropics";
      repo = "anthropic-sdk-python";
      tag = "v${version}";
      hash = "sha256-A4MOxZKCsc9LFiVDH1pL6ejDchOopJ4jHQiZQAwfbVU=";
    };
  });
in
  python3Packages.buildPythonApplication (finalAttrs: {
    pname = "freehand-ai";
    version = "0.2.3";
    pyproject = true;

    src = fetchFromGitHub {
      owner = "microsoft";
      repo = "FreeHand";
      tag = "v${finalAttrs.version}";
      hash = "sha256-7qa6W7CegWMFiliP3INjkhsJs/b82/qxABkuMDUsu6Q=";
    };

    build-system = [python3Packages.setuptools];

    dependencies = with python3Packages; [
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
