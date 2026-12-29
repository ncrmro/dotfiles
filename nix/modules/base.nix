# Personal shell and Stow defaults, also used on machines with a restricted CLI.
{
  dotfilesModule,
}:
{
  config,
  options,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    dotfilesModule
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

  # A list definition replaces the option default. Hyprland already
  # supplies the terminal catalog alongside its graphical catalogs.
  keystone.terminal.theme.catalogs =
    let
      desktop = config.keystone.desktop or { };
      graphicalCatalogs = (desktop.enable or false) && (desktop.environment or null) == "hyprland";
    in
    lib.mkAfter (
      lib.optionals (!graphicalCatalogs) options.keystone.terminal.theme.catalogs.default
      ++ [
        {
          name = "user";
          path = "${config.xdg.configHome}/keystone/theme-catalogs/user";
        }
      ]
    );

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
