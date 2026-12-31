# Dotfiles editing contract

This repository owns user-editable configuration, its Stow package manifest
(`stow.json`), its independent Stow installer (`install.sh`), and the user's
personal AI coding CLI selections (`nix/modules/ai.nix`). GNU Stow MUST link
editable files into the user's home directory. Nix MUST NOT own or generate an
editable file after initial seeding, and Home Manager MUST NOT block updating
this repository via locked-source diff checks (`keystone.terminal.dotfiles.source`
remains `null`).

`stow.json` is the single source of truth for Stow package selection across
terminal, Linux, desktop, Hyprland, and per-host layers (personal `.agents`
instructions and skills live in `ncrmro/agents` and sync via
`scripts/sync-workstation-agents.sh`, not here). Both `./install.sh` and Home Manager activation read the
live checkout's `stow.json` directly as data (never executing mutable checkout
scripts during Home Manager activation), so users can pull, edit, add, or
remove Stow packages and re-stow at any time without waiting on `ks-config` or
Home Manager.

This repository drives its own `flake.lock` and stays Keystone- and
cluster-independent (`nix/modules/{dotfiles,ai,base,cli,macos}.nix`), with an
optional Keystone adapter (`nix/modules/keystone.nix`) for layering on top of
`ks.systems/terminal` and `ks.systems/desktop`. Cluster/fleet tools with
semver-locked versions (`kubectl`, `kubelogin-oidc`, `kubernetes-helm`, `k9s`)
belong to the fleet/desktop layer (`ks-config` / `ks.systems/services`), not
here.

`ks.systems/terminal` MUST own terminal runtime wiring, services, credentials,
generated runtime fragments, the theme selector, and user-agnostic starter
templates. `ks.systems/desktop` MUST depend on `ks.systems/terminal`. It MAY
extend the theme contract with graphical adapters and reload hooks.

The starter terminal templates and the terminal files in `packages/` MUST stay
in sync. Changes SHOULD start here for rapid iteration. A change MUST also
update the starter template when it changes the default for a new user.

The `themes` Stow package MUST install a sparse, highest-precedence catalog at
`~/.config/keystone/theme-catalogs/user`. It MUST contain only intentional
user overrides and complete user-only themes. It MUST NOT install into
`~/.config/themes`, which Keystone reserves for the generated `current` link.

A headless host MUST support theme selection without the desktop product.
Desktop theme extensions MUST NOT replace the terminal selector or redeclare
`keystone.terminal.theme.name`.
