{
  config,
  pkgs,
  ...
}:
{
  home = {
    username = "ncrmro";
    homeDirectory = "/Users/ncrmro";
    stateVersion = "25.05";
    packages = [
      pkgs.nodejs
      pkgs.github-mcp-server
      pkgs.mcp-k8s-go
    ];
    sessionVariables.NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.local";
  };

  keystone.terminal.ai.enable = false;

  programs.ghostty = {
    enable = true;
    package = pkgs.ghostty-bin;
  };
}
