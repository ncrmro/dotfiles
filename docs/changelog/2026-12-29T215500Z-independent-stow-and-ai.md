# Independent Stow manifest, personal AI CLIs, and Keystone-independent modules

## Summary

Moved Stow package selection and personal AI coding CLI choices into
`ncrmro/dotfiles` so users can update dotfiles and choose their own terminal
agents independently of `ks-config` and Home Manager.

## Changes

- Added `stow.json` as the single source of truth for Stow package sets
  (`terminal`, `linux`, `desktop`, `hyprland`, and `hosts`, including `agents`
  for `ncrmro-workstation`) and exported it from `flake.nix` as `stowManifest`.
- Updated `install.sh` to resolve `stow.json` directly (supporting `--check`,
  `--list`, `--profile`, `--os`, `--desktop-env`, `--host`, and explicit
  package args) and fall back to GNU `stow` when `ks-stow-dotfiles` is absent.
- Updated `nix/modules/dotfiles.nix` to default
  `keystone.terminal.dotfiles.source` to `null` (removing locked-snapshot diff
  blocking) and read data-only `stow.json` from the live checkout at Home
  Manager activation time (without executing mutable checkout scripts).
- Added `nix/modules/ai.nix` owning personal AI coding CLIs (`pi-coding-agent`,
  `claude-code`, `codex`, `gemini-cli`, `opencode`) from stock `nixpkgs`, with
  per-machine opt-out (`unsup-macbook`).
- Split Keystone-specific glue into `nix/modules/keystone.nix`, kept
  `nix/modules/{base,cli,ai,dotfiles,macos}.nix` Keystone-independent (adding a
  `ncrmro@standalone-linux` profile), and removed cluster-locked Kubernetes
  operator tools (`kubectl`, `kubelogin-oidc`, `kubernetes-helm`, `k9s`,
  `awscli`) from `nix/modules/cli.nix` so they stay owned by the fleet/desktop
  layer.
- Updated `AGENTS.md`, `packages/agents/.agents/AGENTS.md`, and `flake.nix`
  contract checks.

Observability: N/A
Product metrics: N/A
