# Testing and `packages/bin` conventions

## Running tests

- Wrapper checks: `./tests/install-wrapper.sh`
- Full package-content and fleet-composition suite: `./tests/run.sh`

`./tests/run.sh` requires `ks-stow-dotfiles` on `PATH`, GNU coreutils, Zsh, and
`ssh-agent`. The Hyprland composition test also builds pinned Hyprland and Lua
5.4 via Nix unless both `HYPRLAND_BIN` and `LUA_BIN` are set to compatible
local executables. Tests run against disposable homes and package copies.

Shared installer behavior tests live in `ks.systems/terminal`.

## `packages/bin` — small shell scripts

Plain shell scripts that need only Bash and coreutils live in
`packages/bin/.local/bin/` and stow onto `$HOME/.local/bin` (with
`--no-folding`, so existing binaries there are untouched):

- Start with `#!/usr/bin/env bash` and `set -euo pipefail`, and commit the file
  executable (`chmod +x`).
- Call tools by bare name, never by `/nix/store` path — Nix owns provisioning.
- Keep scripts idempotent.
- If a script grows a real dependency, provision it in `ks-config` rather than
  hardcoding a store path.

Current scripts include `claude-work` (runs Claude Code against `~/.claude-work`
while sharing session paths with `~/.claude`) and `headless-desktop` (see
[headless-desktop.md](headless-desktop.md)).
