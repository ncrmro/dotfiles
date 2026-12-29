# Keystone-independent personal shell, Stow, and AI CLI defaults.
{
  dotfilesModule,
  aiModule,
}:
{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    dotfilesModule
    aiModule
  ];

  home.username = lib.mkDefault "ncrmro";
  home.homeDirectory = lib.mkDefault (
    if pkgs.stdenv.hostPlatform.isDarwin then
      "/Users/${config.home.username}"
    else
      "/home/${config.home.username}"
  );
  home.stateVersion = lib.mkDefault "25.05";

  programs.home-manager.enable = true;

  home.packages = [
    pkgs.nodejs
    pkgs.typescript-language-server
    pkgs.lsof
  ];

  home.shellAliases = {
    killport = "function _killp(){ lsof -nti:$1 | xargs kill -9 };_killp";
  };

  home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    NIXOS_OZONE_WL = "1";
  };

  # Stow owns .zprofile/.zshrc; load Nix through the terminal runtime hooks on Darwin.
  xdg.configFile."keystone/shell.d/00-nix-daemon.zsh" = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    text = ''
      if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      fi
    '';
  };
}
