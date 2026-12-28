# pkgs

Custom Nix packages.

## Packages

<!-- packages:start (scripts/readme.sh writes this table from each package's meta) -->
| Name | Description |
| --- | --- |
| `aurora-music` | Music player for local files and YouTube Music, with an equalizer, lyrics and shared listening |
| `bacon-ls` | LSP server exposing cargo/bacon diagnostics for Rust |
| `blender-mcp` | Blender GUI that loads the mcp-for-blender addon and starts its localhost server |
| `claude-wrapped` | Spotify Wrapped style yearly recap of Claude Code usage, as an agent skill |
| `discord-canary` | Discord Canary, the Phoenix client, from Discord's own package |
| `duvet-desktop` | Duvet desktop client |
| `duvet-desktop-gpui` | Duvet desktop client, the GPUI port |
| `equibop` | Other cutest Discord client mod |
| `fallow` | Rust-native codebase intelligence for TypeScript and JavaScript |
| `figma-developer-mcp` | Figma MCP server (Framelink) that reads designs through a personal access token; works with any MCP client |
| `freehand` | Agent harness that leaves the decisions to the model: one bash tool, a ~200-word prompt, self-managed context |
| `g` | Minimal yet styled git wrapper |
| `google-sans-flex` | Google Sans Flex variable font (ROND, opsz, slnt, wdth, wght axes) |
| `graphify` | AI coding assistant skill. Turn any folder of code, docs, papers, images, or videos into a queryable knowledge graph. |
| `grompt` | starship.rs killer |
| `headroom` | Context compression proxy for coding agents (tool outputs, logs, files, history) |
| `jadx-headless-mcp` | Headless jadx MCP server fat JAR used by REA |
| `kuna` | Kuna decompiler frontend, prebuilt binary |
| `lightpanda` | Headless browser built from scratch for AI agents and automation (CDP server) |
| `mcp-for-blender` | MCP server that lets coding agents drive Blender through a bundled addon |
| `nano-ffmpeg` | ffmpeg made easy |
| `nixploit` | Vulnerability scanner for Nix closures, against NVD and OSV |
| `opal` | Media player and streaming hub for torrents, IPTV, anime, Plex and Jellyfin |
| `penpot-ai-kit` | Penpot AI Kit: agent skills that drive Penpot through its MCP (tokens, components, screens, decks, audits, Figma migration) |
| `podkit` | Command line and MCP relay for podkit, a self-hosted deployment platform |
| `rea` | Reverse engineer anything with agents: one MCP for binaries, apps and runtime behavior |
| `rea-pwndbg` | pwndbg portable build (bundled gdb and python), pinned for REA |
| `rea-pwntools-python` | Python with the pwntools, pyelftools and unicorn versions REA accepts |
| `rea-sigrok-cli` | Command-line frontend for the sigrok signal analysis software suite |
| `rea-wabt` | WebAssembly Binary Toolkit |
| `roblox-brain` | Roblox Studio knowledge skills for coding agents (Luau, architecture, networking, security, building) |
| `robloxstudio-mcp` | MCP server for Roblox Studio: playtests, runtime eval, screenshots, edits |
| `seanime-denshi` | Desktop app (Electron) for Seanime, a media server for anime and manga |
| `security-audit-skill` | Agent skill for multi-phase security audits with independently verified findings |
| `sonora` | Native, familiar music streaming client |
| `stremio-native` | Fast, lightweight native Stremio client in Rust with an in-process stream server |
| `sunbird` | Plugin runtime and unlock for Discord Phoenix, preloaded into the Discord build it supports |
| `symposium` | Installs per-crate skills, hooks and MCP servers into AI coding agents (cargo agents) |
| `symposium-rust-analyzer` | MCP server exposing rust-analyzer LSP features (Symposium) |
| `taste-skill` | Agent skill that makes coding agents design websites and app screens instead of assembling the average landing page |
| `tersio` | Token saver and usage tracker for coding agents (caveman, rtk, ponytail, gain dashboard) |
| `typescript-svelte-plugin` | TypeScript plugin for Svelte |
| `unfetch` | Simple and customizable system fetch |
| `vimPlugins.cord-nvim` | Discord Rich Presence for Neovim |
| `vimPlugins.duvet-nvim` | Duvet Rich Presence for Neovim |
| `wakaru` | JavaScript decompiler and unminifier, prebuilt binary |
| `wooting-bg-service` | Wooting Background Service for Wootility (App Linking, integrations, status light) |
<!-- packages:end -->

## Install

### Run without installing

```bash
nix run github:chikof/pkgs#<package>
```

### NixOS / home-manager (overlay)

Add to your flake inputs:

```nix
inputs.custom-pkgs.url = "github:chikof/pkgs";
```

Apply the overlay:

```nix
nixpkgs.overlays = [ inputs.custom-pkgs.overlays.default ];
```

Then use `pkgs.<package>` anywhere in your config.

### Build locally

```bash
nix build .#<package>
```

### Binary cache

CI pushes built packages to `chiko-pkgs.cachix.org`. Unfree packages, and `sunbird` because it contains Discord, are never pushed.

```nix
nix.settings = {
  extra-substituters = [ "https://chiko-pkgs.cachix.org" ];
  extra-trusted-public-keys = [ "chiko-pkgs.cachix.org-1:qJSlN7rcHK4WivM/fvDOoKRkb3y6sFJZ81lMQANWhpY=" ];
};
```

## Development

```bash
nix develop                          # shell with nix-update, alejandra, shellcheck, actionlint, ...
nix fmt
nix develop -c scripts/check.sh      # everything CI checks besides the builds
nix develop -c scripts/update.sh <attr>   # bump one package; needs a clean tree, commits on success
```

To add a package, create `packages/<name>/package.nix` and run `scripts/readme.sh`. Nothing else needs registering: its arguments come from nixpkgs and from the other packages here. A directory without a `package.nix` is a nested set, so `packages/vimPlugins/cord-nvim/package.nix` is `vimPlugins.cord-nvim`.

A package tells the automation about itself in `passthru`:

| Attribute | Meaning |
| --- | --- |
| `updateArgs = [...]` | Extra `nix-update` arguments, such as `--version=branch` or `--version-regex=...` |
| `updateCommand = ./update.sh` | Replaces `nix-update` for a source it cannot follow |
| `postUpdate = ./script.sh` | Runs after the bump, to rewrite hand-pinned values |
| `npmLock = {file; jq;}` | Checked-in `package-lock.json`, regenerated on each bump |
| `noUpdate = "<reason>"` | Never updated automatically |
| `noCache = "<reason>"` | Never pushed to the public binary cache; unfree packages never are |

## Automation

| Workflow | Trigger | What it does |
| --- | --- | --- |
| `ci.yml` | push, except to `update/**` | `scripts/check.sh`, then builds the packages whose derivation changed |
| `update.yml` | daily, manual | Bumps each package and opens a PR if it builds and adds no advisory, or an issue if not. PRs land after 3 days. A nixpkgs bump lands the same day if every package builds against it |
| `security.yml` | weekly, manual | One issue with the known advisories of every package, and of the Python dependencies nixpkgs gives them |
| `release-watch.yml` | every 6 hours, manual | Opens an issue once `duvet-desktop` has a Linux release |

`build.yml` is the build matrix `ci.yml` and `update.yml` share. Pushing to the cache needs the `CACHIX_AUTH_TOKEN` secret; without it builds still run.
