# Map UHK workspace keys on workstation

Commit the existing workstation-only Ctrl+Left and Ctrl+Right bindings to
previous/next numbered workspaces, matching the UHK macOS profile. These global
bindings take precedence over applications' Ctrl+arrow text navigation. The
common Hyprland configuration already uses the same relative-workspace focus
dispatchers. No shared starter-template default changes.

Validation: Lua parser and git diff whitespace checks passed. No duplicate
Ctrl+Left/Right bindings were found in the tracked Hyprland packages. This
session has no Hyprland instance connection, so live keypress behavior was not
verified. Reviewed and committed without changing the supplied bindings.
