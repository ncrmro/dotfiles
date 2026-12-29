# Graphical desktop layer on top of the personal terminal profile.
# Stow package selection comes from stow.json ("desktop" + "hyprland" layers).
{
  terminalModule,
}:
{
  lib,
  ...
}:
{
  imports = [
    terminalModule
  ];

  dotfiles.profile = lib.mkDefault "desktop";
}
