{
  config,
  pkgs,
  ...
}:
{
  home = {
    username = "nicholas";
    homeDirectory = "/Users/nicholas";
    stateVersion = "25.05";
    packages = [
      pkgs.nodejs
    ];
    sessionVariables = {
      LANG = "en_US.UTF-8";
      LC_ALL = "en_US.UTF-8";
      NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.local";
    };
  };

  keystone.terminal.ai.enable = false;

  programs.aerospace = {
    enable = true;
    launchd.enable = true;

    settings = {
      gaps.outer = {
        left = 8;
        right = 8;
        top = 8;
        bottom = 8;
      };

      mode.main.binding = {
        alt-h = "focus left";
        alt-j = "focus down";
        alt-k = "focus up";
        alt-l = "focus right";
        alt-shift-h = "move left";
        alt-shift-j = "move down";
        alt-shift-k = "move up";
        alt-shift-l = "move right";
      };
    };
  };
}
