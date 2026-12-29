# Optional Keystone Terminal/Desktop adapter layered under personal profiles.
# Kept separate from base/cli/ai/dotfiles so ncrmro/dotfiles remains usable
# without Keystone.
{
  config,
  options,
  lib,
  ...
}:
{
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
