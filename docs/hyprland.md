# Hyprland and UWSM

Hyprland 0.56 loads `~/.config/hypr/hyprland.lua`. The `hyprland-common`
package owns the base settings, typed dispatchers, binds, and rules. It loads
these optional customizations in order:

1. `~/.config/themes/current/hyprland.lua`
2. `~/.config/hypr/user.lua`
3. `~/.config/hypr/host.lua`

The theme uses `loadfile` and `pcall` so a theme error is isolated and the base
configuration stays valid. User and host modules use protected `require` calls.
Hyprland 0.56 diagnoses a missing module and records a module parse or runtime
error as a configuration error even when `pcall` catches it.

## Per-host packages

Each Hyprland host adds one host package:

- `hyprland-workstation` — workstation monitors and defaults
- `hyprland-laptop` — laptop panel
- `hyprland-delltop` — test-laptop monitor fallback

## Ghostty under Hyprland

`packages/ghostty` stows `~/.config/ghostty/hyprland.ghostty` instead of
`~/.config/ghostty/config` or `~/.config/ghostty/config.ghostty` so GNOME
sessions keep Ghostty's native defaults (Ghostty reads both default filenames
on every desktop).
`packages/hyprland-common` installs `ghostty-hyprland` onto `~/.local/bin`, and
Hyprland binds call `uwsm app -- ghostty-hyprland` (which passes
`--gtk-single-instance=false --config-default-files=false --config-file=...`).

## UWSM and ecosystem tools

`ks.systems/desktop` generates `~/.config/uwsm/env` for generic session wiring.
This repository keeps `~/.config/uwsm/env-hyprland` for editable Hyprland
cursor preferences. Do not reconstruct profile paths or add manual systemd or
D-Bus environment imports here. Graphical launch binds use `uwsm app --`, and
Keystone's systemd user units own persistent background processes.

Hyprland ecosystem tools keep their own Hyprlang files: `hypridle.conf`,
`hyprlock.conf`, `hyprpaper.conf`, `hyprsunset.conf`, and `xdph.conf`.
Old `hyprland.conf`, `ncrmro.conf`, and `host.conf` links require exact-path
cleanup; see [MIGRATIONS.md](../MIGRATIONS.md).
