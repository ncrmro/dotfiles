# Personal Stow package selector bridging ncrmro/dotfiles into ks.systems/terminal.
# All installation and validation belong to ks.systems/terminal (`ks-stow-dotfiles`).
{ dotfilesSource }:
{
  config,
  lib,
  ...
}:
{
  options.dotfiles.packages = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Personal Stow packages selected by this user's host and features.";
  };

  config = {
    keystone.terminal.dotfiles = {
      enable = true;
      bootstrap.enable = false;
      source = lib.mkDefault dotfilesSource;
      repoPath = lib.mkDefault (
        let
          selected = builtins.getEnv "KS_DEV_DOTFILES_CHECKOUT";
        in
        if selected != "" then selected else "${config.home.homeDirectory}/repos/ncrmro/dotfiles"
      );
    };
    keystone.terminal.dotfiles.packages = lib.mkForce config.dotfiles.packages;
  };
}
