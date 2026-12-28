# Cross-platform personal terminal profile (Linux + macOS).
# Composes the Stow dotfiles bridge, shared CLI toolkit, and personal terminal defaults.
{
  dotfilesModule,
  cliModule,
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
    cliModule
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

  dotfiles.packages = [
    "bat"
    "btop"
    "git"
    "helix"
    "lazygit"
    "ssh"
    "themes"
    "zellij"
    "zsh"
  ]
  ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    "bin"
    "bottom"
    "htop"
  ];

  keystone.terminal.theme.catalogs = lib.mkAfter [
    {
      name = "user";
      path = "${config.xdg.configHome}/keystone/theme-catalogs/user";
    }
  ];

  home.packages = [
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

  keystone.development = lib.mkDefault true;

  keystone.terminal = {
    enable = lib.mkDefault true;
    git = {
      userName = lib.mkDefault "Nicholas Romero";
      userEmail = lib.mkDefault "ncrmro@gmail.com";
      forgejo = {
        enable = lib.mkDefault true;
        domain = lib.mkDefault "git.ncrmro.com";
        sshPort = lib.mkDefault 2222;
        username = lib.mkDefault "ncrmro";
      };
    };
  };
}
