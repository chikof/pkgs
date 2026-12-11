{
  lib,
  maintainers,
  fetchFromGitHub,
  buildPythonApplication,
  python,
  setuptools,
  versionCheckHook,
  networkx,
  numpy,
  pyyaml,
  rapidfuzz,
  tree-sitter,
  tree-sitter-sql,
  tree-sitter-grammars,
}:
buildPythonApplication (finalAttrs: {
  __structuredAttrs = true;
  pname = "graphify";
  pyproject = true;

  version = "0.9.129";

  src = fetchFromGitHub {
    owner = "safishamsi";
    repo = "graphify";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Wl7ur6YZYxA3NRYmWPUwfsi9QfqmbRio03g6OoBCb6c=";
  };

  dontCheckRuntimeDeps = true;
  nativeCheckInputs = [versionCheckHook];

  pythonImportsCheck = ["graphify" "numpy" "rapidfuzz" "tree_sitter_bash" "tree_sitter_fortran" "tree_sitter_groovy" "tree_sitter_json" "tree_sitter_objc" "tree_sitter_sql" "yaml"];

  # graphify re-execs itself via `sys.executable -m graphify` unless PYTHONHASHSEED is set;
  # the nix wrapper adds site dirs in-process only, so the child cannot import graphify
  makeWrapperArgs = ["--set" "PYTHONHASHSEED" "0"];

  build-system = [
    setuptools
  ];

  dependencies =
    [
      networkx
      numpy
      pyyaml
      rapidfuzz
      tree-sitter
      tree-sitter-sql
    ]
    ++ (with tree-sitter-grammars; [
      tree-sitter-bash
      tree-sitter-c
      tree-sitter-c-sharp
      tree-sitter-cpp
      tree-sitter-elixir
      tree-sitter-fortran
      tree-sitter-go
      tree-sitter-groovy
      tree-sitter-java
      tree-sitter-javascript
      tree-sitter-json
      tree-sitter-julia
      tree-sitter-kotlin
      tree-sitter-lua
      tree-sitter-objc
      tree-sitter-php
      tree-sitter-powershell
      tree-sitter-python
      tree-sitter-ruby
      tree-sitter-rust
      tree-sitter-scala
      tree-sitter-swift
      tree-sitter-typescript
      tree-sitter-verilog
      tree-sitter-zig
    ]);

  # omp has no upstream platform; expose the `agents` skill bundle (uses the Task tool) as a skills dir
  postInstall = ''
    site=$out/${python.sitePackages}/graphify
    skill=$out/share/graphify/skills/graphify
    mkdir -p "$skill"
    cp "$site/skill-agents.md" "$skill/SKILL.md"
    cp -r "$site/skills/agents/references" "$skill/references"
  '';

  meta = {
    description = "AI coding assistant skill. Turn any folder of code, docs, papers, images, or videos into a queryable knowledge graph.";
    homepage = "https://github.com/safishamsi/graphify";
    changelog = "https://github.com/safishamsi/graphify/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [maintainers.chiko];
    mainProgram = "graphify";
  };
})
