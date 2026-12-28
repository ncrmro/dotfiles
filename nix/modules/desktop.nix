# Graphical desktop layer on top of the personal terminal profile.
# Appends desktop Stow packages (Hyprland packages gated on desktop environment).
{
  terminalModule,
}:
{
  config,
  lib,
  ...
}:
{
  imports = [
    terminalModule
  ];

  dotfiles.packages = [
    "ghostty"
  ]
  ++ lib.optionals ((config.keystone.desktop.environment or null) == "hyprland") [
    "clipse"
    "hyprland-common"
    "omarchy"
    "satty"
    "walker"
    "wofi"
  ];
}
