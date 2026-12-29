# Personal AI coding CLIs owned by the user's dotfiles, independent of Keystone.
# Each user decides which agent CLIs (pi, claude, codex, gemini, opencode) live
# in their own terminal/workstation environment.
{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.ai;
  hasKeystoneAi =
    (options ? keystone) && (options.keystone ? terminal) && (options.keystone.terminal ? ai);
in
{
  options.dotfiles.ai = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install personal AI coding CLIs (pi, claude, codex, gemini, opencode).";
    };

    pi.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install pi-coding-agent.";
    };

    claude.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Claude Code CLI.";
    };

    codex.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Codex CLI.";
    };

    gemini.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Gemini CLI.";
    };

    opencode.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install OpenCode CLI.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      home.packages =
        lib.optional cfg.pi.enable pkgs.pi-coding-agent
        ++ lib.optional cfg.claude.enable pkgs.claude-code
        ++ lib.optional cfg.codex.enable pkgs.codex
        ++ lib.optional cfg.gemini.enable pkgs.gemini-cli
        ++ lib.optional cfg.opencode.enable pkgs.opencode;
    })
    (lib.optionalAttrs hasKeystoneAi {
      # User dotfiles own personal AI CLI selection; prevent Keystone from duplicating them.
      keystone.terminal.ai.enable = lib.mkDefault false;
    })
  ];
}
