# pkgs

Custom Nix packages.

## Packages

| Name                                   | Description                                                     |
| -------------------------------------- | --------------------------------------------------------------- |
| `equibop`                              | Other cutest Discord client mod                                 |
| `vimPlugin.cord-nvim`                  | Discord Rich Presence for Neovim                                |
| `unfetch`                              | Simple and customizable system fetch                            |
| `nano-ffmpeg`                          | Ffmpeg made easy (TUI)                                          |
| `g`                                    | minimal yet styled git wrapper.                                 |
| `cavemem`                              | Cross-agent persistent memory for AI coding assistants          |
| `typescript-svelte-plugin`             | TypeScript plugin for Svelte                                    |
| `fallow`                               | Rust-native codebase intelligence for TypeScript and JavaScript |
| `bacon-ls`                             | LSP server exposing cargo/bacon diagnostics for Rust            |
| `grompt`                               | starship.rs killer                                              |
| `graphify`                             | AI coding assistant skill.                                      |
| `freehand`                             | Agent harness that leaves the decisions to the model            |
| `taste-skill`                          | Anti-slop frontend design skill for coding agents               |
| `security-audit-skill`                 | Multi-phase security audit skill with verified findings         |
| `google-sans-flex`                     | Google Sans Flex variable font (OFL)                            |
| `tersio`                               | Token saver and usage tracker for coding agents                 |
| `headroom`                             | Context compression proxy for coding agents                     |
| `lightpanda`                           | Headless browser for AI agents (CDP server, no rendering)       |
| `mcp-for-blender`                      | MCP server for driving Blender, with its addon bundled          |
| `blender-mcp`                          | Blender GUI that auto-loads the mcp-for-blender addon           |
| `symposium`                            | AI the Rust Way: per-crate skills, hooks and MCP for agents     |
| `symposium-rust-analyzer`              | MCP server exposing rust-analyzer LSP features                  |
| `opal`                                 | Media player and streaming hub (torrents, IPTV, Plex, Jellyfin) |
| `sonora`                               | Native, familiar music streaming client                         |
| `stremio-native`                       | Fast native Stremio client in Rust with an in-process server    |
| `discord-canary`                       | Discord Canary, the Phoenix client, from Discord's own package  |
| `sunbird`                              | Plugin runtime for Discord Phoenix, on the build it supports    |
| `duvet-desktop`                        | Duvet desktop client (Electrobun + SvelteKit)                   |
| `duvet-desktop-gpui`                   | Duvet desktop client (the GPUI port, built from source)         |
| `wooting-bg-service`                   | Wooting Background Service for Wootility                        |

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

## Development

```bash
nix develop   # enter shell with nix-update, alejandra, etc.
nix fmt       # format all nix files
nix flake check
```

## Automation

Sources are inlined in each `packages/*.nix` (no nvfetcher). Everything runs on GitHub Actions:

| Workflow     | Trigger            | What it does                                                                                  |
| ------------ | ------------------ | --------------------------------------------------------------------------------------------- |
| `update.yml` | daily + manual     | one job per package: `nix-update`, build, commit + push only if the build passes; then bump `flake.lock` if every package still builds |
| `ci.yml`     | push / PR          | `alejandra --check`, `nix flake check`, build matrix over every package                       |

Run an update locally (tree must be clean, commits on success):

```bash
nix develop -c scripts/update.sh <attr>   # fallow | vimPlugins.cord-nvim | ...
nix develop -c scripts/list.sh            # all attrs
```

Per-package knobs live in `passthru`, read by `scripts/update.sh`:

- `updateArgs = [...]`: extra `nix-update` args (`--version=branch` for git-tracked packages, `--version-regex=...`, `--subpackage ...`).
- `npmLock = {file; jq;}`: checked-in `package-lock.json`; regenerated from the new tarball (with `jq` stripping deps, as in `postPatch`) on each bump.

Not auto-updated (versions pinned to what REA verifies): `rea-*`, `kuna`, `wakaru`, `jadx-headless-mcp`. Bump by hand.

Optional repo settings: `CACHIX_CACHE` variable + `CACHIX_AUTH_TOKEN` secret to push builds to a binary cache. Set the variable only after the cache exists, or every job fails when it tries to `cachix use` it. `duvet-desktop` (unfree) is filtered out of the push.
